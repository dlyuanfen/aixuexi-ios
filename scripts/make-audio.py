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
    "太棒了，这节课学完啦！", "测验完成，你真棒！",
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


# 拼音本身的呼读音（同音字），与 Data.swift PinyinCard.callReading 保持一致：
# 全部卡片开头先读拼音本身的音，再例字、口诀。
CALL_READING = {
    "b": "玻", "p": "坡", "m": "摸", "f": "佛", "d": "得", "t": "特",
    "n": "讷", "l": "勒", "g": "哥", "k": "科", "h": "喝", "j": "鸡",
    "q": "七", "x": "西", "zh": "知", "ch": "吃", "sh": "诗", "r": "日",
    "z": "字", "c": "词", "s": "思", "y": "衣", "w": "屋",
    "a": "啊", "o": "喔", "e": "鹅", "i": "衣", "u": "乌", "ü": "鱼",
    "ai": "爱", "ei": "诶", "ui": "威", "ao": "熬", "ou": "欧",
    "iu": "优", "ie": "耶", "üe": "约", "er": "儿",
    "an": "安", "en": "恩", "in": "因", "un": "温", "ün": "晕",
    "ang": "昂", "eng": "哼", "ing": "英", "ong": "轰",
    "zhi": "知", "chi": "吃", "shi": "诗", "ri": "日", "zi": "字",
    "ci": "词", "si": "思", "yi": "衣", "wu": "屋", "yu": "鱼",
    "ye": "耶", "yue": "约", "yuan": "园", "yin": "因", "yun": "晕",
    "ying": "英",
}


def blend_syllables():
    """拼读表音节（第一声）：声母 23 × 韵母 24，与 Course.swift BlendData 一致。"""
    initials = ["b","p","m","f","d","t","n","l","g","k","h","j","q","x",
                "zh","ch","sh","r","z","c","s","y","w"]
    finals = ["a","o","e","i","u","ü","ai","ei","ui","ao","ou","iu",
              "ie","üe","er","an","en","in","un","ün","ang","eng","ing","ong"]
    tone1 = {"a":"ā","o":"ō","e":"ē","i":"ī","u":"ū","ü":"ǖ"}
    out = []
    for initial in initials:
        for final in finals:
            f = final.replace("ü", "u") if initial in ("j","q","x","y") else final
            chars = list(f)
            target = ("a" if "a" in chars else "o" if "o" in chars
                      else "e" if "e" in chars
                      else next((c for c in reversed(chars) if c in tone1), None))
            if target:
                i = len(chars) - 1 - chars[::-1].index(target)
                chars[i] = tone1[target]
            out.append(initial + "".join(chars))
    return out

def collect_texts():
    src = open(os.path.join(ROOT, "App", "Data.swift"), encoding="utf-8").read()
    texts = []
    # 拼音乐园卡片：("p","婆","pó","爬山坡，p p p","⛰️") -> 读「坡。婆。爬山坡」
    # 开头先读拼音本身的呼读音，再例字、口诀；呼读音字与例字相同不重复
    card_re = re.compile(r'\("([^"]+)","([^"]+)","([^"]+)","([^"]+)","([^"]+)"\)')
    # 只取 Curriculum 卡片区（readItems 之前）
    cards_part = src.split("static let readItems")[0]
    cards = list(card_re.finditer(cards_part))
    assert len(cards) == 63, f"卡片应为 63 张，实际 {len(cards)}"
    for m in cards:
        symbol, example, hint = m.group(1), m.group(2), m.group(4)
        assert symbol in CALL_READING, f"缺呼读音: {symbol}"
        hanzi_hint = re.sub(r"[A-Za-züÜ]", "", hint).strip(" ，,、")
        parts = [CALL_READING[symbol]]
        if example != parts[-1]:
            parts.append(example)
        if hanzi_hint:
            parts.append(hanzi_hint)
        texts.append("。".join(parts))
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
    texts += blend_syllables()
    # 慢速拆读：声母呼读音、韵母音、整体认读音单独成段播放，需各自的 clip
    texts += list(CALL_READING.values())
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
