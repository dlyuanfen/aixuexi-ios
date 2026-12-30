#!/usr/bin/env python3
"""爱学习内置语音包生成：edge-tts 神经语音（晓晓）离线预生成 mp3 打包进 App。

用法：pip install edge-tts && python3 scripts/make-audio.py
产物：App/Audio/*.mp3 + App/Audio/manifest.json，并打包为 App/Audio.zip.b64 入仓
（workflow 里 base64 -D + unzip 还原到 App/Audio/）。
增补内容后重跑即可，已生成的 mp3 会跳过。
"""
import asyncio, base64, hashlib, io, json, os, re, ssl, sys, zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AUDIO_DIR = os.path.join(ROOT, "App", "Audio")
VOICE = "zh-CN-XiaoxiaoNeural"
RATE = "-15%"  # 语速放慢，小孩听清每个音节

FIXED = [
    # 表扬 / 鼓励 / 游戏固定句
    "对啦！", "配对成功！", "全部配对成功，你真厉害！",
    "答对啦，真棒！", "练习完成，你真棒！", "没关系，正确答案是",
    # 数学固定提示
    "数一数，有几个", "看一看钟表，现在是几时", "5角加5角等于多少",
    "找规律，下一个数是几", "找规律，下一个是什么",
    "哪个是三角形", "哪个是圆形", "哪个是正方形", "哪个是长方形",
    "哪个是五角星", "哪个是爱心", "哪个是菱形",
    # 数学题型名
    "10以内加减", "20以内进位加", "20以内退位减", "整十数加减",
    "100以内加减", "比大小", "填空题", "连加连减", "加减混合",
    "看图数数", "认识图形", "认识钟表", "认识人民币", "找规律", "应用题",
]

def collect_texts():
    src = open(os.path.join(ROOT, "App", "Data.swift"), encoding="utf-8").read()
    texts = []
    # 拼音乐园卡片：("b","爸","bà","小收音机，b b b","📻") -> 读「爸。小收音机」
    card_re = re.compile(r'\("([^"]+)","([^"]+)","([^"]+)","([^"]+)","([^"]+)"\)')
    # 只取 Curriculum 卡片区（readItems 之前）
    cards_part = src.split("static let readItems")[0]
    for m in card_re.finditer(cards_part):
        example, hint = m.group(2), m.group(4)
        hanzi_hint = re.sub(r"[A-Za-züÜ]", "", hint).strip(" ，,、")
        texts.append(f"{example}。{hanzi_hint}" if hanzi_hint else example)
    # 跟读单字/词语/短句：("妈","mā","👩") 取汉字
    item_re = re.compile(r'\("([^"]+)","([^"]+)","([^"]+)"\)')
    items_part = src.split("static let readItems")[1].split("static let praises")[0]
    for m in item_re.finditer(items_part):
        texts.append(m.group(1))
    # 表扬语 / 鼓励语
    for name in ("praises", "encourages"):
        seg = src.split(f"static let {name} = [")[1].split("]")[0]
        texts += re.findall(r'"([^"]+)"', seg)
    texts += FIXED
    # 去重保序
    seen, out = set(), []
    for t in texts:
        if t not in seen:
            seen.add(t); out.append(t)
    return out

def filename_for(text):
    return hashlib.sha1(text.encode("utf-8")).hexdigest()[:16] + ".mp3"

async def synth_one(text, path, sem):
    import edge_tts
    async with sem:
        for attempt in range(4):
            try:
                c = edge_tts.Communicate(text, VOICE, rate=RATE,
                                         proxy=os.environ.get("https_proxy"))
                await c.save(path)
                if os.path.getsize(path) > 1000:
                    return True
            except Exception as e:
                print(f"retry {attempt} {text!r}: {type(e).__name__}", flush=True)
                await asyncio.sleep(2 * (attempt + 1))
        return False

async def main():
    # 代理环境下 aiohttp 默认证书校验会失败，用系统 CA bundle
    cafile = os.environ.get("SSL_CERT_FILE")
    if cafile:
        import edge_tts.communicate as comm
        comm.SSL_CTX = ssl.create_default_context(cafile=cafile)
    os.makedirs(AUDIO_DIR, exist_ok=True)
    texts = collect_texts()
    print(f"共 {len(texts)} 条待生成")
    manifest = {t: filename_for(t) for t in texts}
    sem = asyncio.Semaphore(8)
    jobs = []
    for t, fn in manifest.items():
        path = os.path.join(AUDIO_DIR, fn)
        if not (os.path.exists(path) and os.path.getsize(path) > 1000):
            jobs.append(synth_one(t, path, sem))
    print(f"需新生成 {len(jobs)} 条")
    results = await asyncio.gather(*jobs) if jobs else []
    failed = results.count(False)
    if failed:
        print(f"失败 {failed} 条，请重跑"); sys.exit(1)
    with open(os.path.join(AUDIO_DIR, "manifest.json"), "w", encoding="utf-8") as f:
        json.dump(manifest, f, ensure_ascii=False, sort_keys=True)
    # 打 zip + base64 入仓（snapshot push 只支持文本）
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w", zipfile.ZIP_DEFLATED) as z:
        for fn in sorted(set(manifest.values())) + ["manifest.json"]:
            z.write(os.path.join(AUDIO_DIR, fn), f"Audio/{fn}")
    b64 = base64.b64encode(buf.getvalue()).decode()
    # 单文件太大会被推送接口拒绝（413），拆成约 2.8MB 的分片入仓
    for i in range(0, len(b64), 2800000):
        with open(os.path.join(ROOT, "App", f"Audio.zip.b64.part{i//2800000:02d}"), "w") as f:
            f.write(b64[i:i+2800000])
    total = sum(os.path.getsize(os.path.join(AUDIO_DIR, fn)) for fn in set(manifest.values()))
    print(f"完成：{len(manifest)} 条，mp3 总大小 {total/1024/1024:.2f} MB，"
          f"zip {len(buf.getvalue())/1024/1024:.2f} MB，b64 {len(b64)/1024/1024:.2f} MB")

if __name__ == "__main__":
    asyncio.run(main())
