import Foundation

struct PinyinCard: Identifiable, Hashable {
    let id: String
    let symbol: String      // 声母/韵母/整体认读
    let example: String     // 例字音节，如 爸
    let examplePinyin: String
    let hint: String
    let emoji: String
}

struct ReadItem: Identifiable, Hashable {
    let id: String
    let hanzi: String
    let pinyin: String
    let emoji: String
    let level: Int // 1 单字 2 词语 3 短句
}

enum Curriculum {
    static let initials: [PinyinCard] = [
        ("b","爸","bà","小收音机，b b b","📻"),("p","婆","pó","爬山坡，p p p","⛰️"),
        ("m","妈","mā","摸一摸，m m m","👩"),("f","佛","fó","大佛像，f f f","🙏"),
        ("d","大","dà","大马跑，d d d","🐴"),("t","特","tè","小伞柄，t t t","☂️"),
        ("n","你","nǐ","一个门洞，n n n","🚪"),("l","乐","lè","小棍赶猪，l l l","🐷"),
        ("g","哥","gē","鸽子飞，g g g","🕊️"),("k","可","kě","蝌蚪游，k k k","🐸"),
        ("h","喝","hē","喝水啦，h h h","💧"),("j","鸡","jī","小鸡叫，j j j","🐥"),
        ("q","七","qī","气球飞，q q q","🎈"),("x","西","xī","切西瓜，x x x","🍉"),
        ("zh","知","zhī","小蜘蛛，zh zh zh","🕷️"),("ch","吃","chī","吃东西，ch ch ch","🍚"),
        ("sh","师","shī","小狮子，sh sh sh","🦁"),("r","日","rì","红日升，r r r","🌅"),
        ("z","字","zì","写大字，z z z","✏️"),("c","次","cì","小刺猬，c c c","🦔"),
        ("s","四","sì","蚕吐丝，s s s","🐛"),("y","一","yī","大树杈，y y y","🌳"),
        ("w","五","wǔ","屋顶尖，w w w","🏠"),
    ].map { PinyinCard(id: "i-\($0.0)", symbol: $0.0, example: $0.1, examplePinyin: $0.2, hint: $0.3, emoji: $0.4) }

    static let singleFinals: [PinyinCard] = [
        ("a","啊","ā","张大嘴巴，a a a","😮"),("o","哦","ō","公鸡叫，o o o","🐓"),
        ("e","鹅","é","大白鹅，e e e","🦢"),("i","衣","yī","一件衣服，i i i","👕"),
        ("u","乌","wū","乌鸦叫，u u u","🐦"),("ü","鱼","yú","小鱼游，ü ü ü","🐟"),
    ].map { PinyinCard(id: "f-\($0.0)", symbol: $0.0, example: $0.1, examplePinyin: $0.2, hint: $0.3, emoji: $0.4) }

    static let compoundFinals: [PinyinCard] = [
        ("ai","爱","ài","挨在一起，ai ai ai","❤️"),("ei","飞","fēi","用力飞，ei ei ei","✈️"),
        ("ui","水","shuǐ","围围巾，ui ui ui","🧣"),("ao","猫","māo","穿棉袄，ao ao ao","🧥"),
        ("ou","欧","ōu","海鸥飞，ou ou ou","🕊️"),("iu","牛","niú","游泳啦，iu iu iu","🏊"),
        ("ie","叶","yè","椰子树，ie ie ie","🌴"),("üe","月","yuè","月亮弯，üe üe üe","🌙"),
        ("er","二","èr","小耳朵，er er er","👂"),
    ].map { PinyinCard(id: "f-\($0.0)", symbol: $0.0, example: $0.1, examplePinyin: $0.2, hint: $0.3, emoji: $0.4) }

    static let nasalFinals: [PinyinCard] = [
        ("an","安","ān","天安门，an an an","🏯"),("en","恩","ēn","摁门铃，en en en","🔔"),
        ("in","音","yīn","树荫下，in in in","🌲"),("un","云","yún","蚊子飞，un un un","🦟"),
        ("ün","云","yún","白云飘，ün ün ün","☁️"),("ang","羊","yáng","小羊叫，ang ang ang","🐑"),
        ("eng","灯","dēng","台灯亮，eng eng eng","💡"),("ing","鹰","yīng","老鹰飞，ing ing ing","🦅"),
        ("ong","龙","lóng","大闹钟，ong ong ong","⏰"),
    ].map { PinyinCard(id: "f-\($0.0)", symbol: $0.0, example: $0.1, examplePinyin: $0.2, hint: $0.3, emoji: $0.4) }

    static let wholeSyllables: [PinyinCard] = [
        ("zhi","知","zhī","蜘蛛织网","🕷️"),("chi","吃","chī","吃饭香","🍚"),
        ("shi","师","shī","老师好","👩‍🏫"),("ri","日","rì","太阳日","☀️"),
        ("zi","字","zì","写字啦","✏️"),("ci","次","cì","一次就好","👆"),
        ("si","四","sì","四季花","🌸"),("yi","一","yī","一二三","1️⃣"),
        ("wu","五","wǔ","五星红旗","⭐"),("yu","鱼","yú","小鱼游","🐟"),
        ("ye","叶","yè","树叶落","🍂"),("yue","月","yuè","月亮圆","🌕"),
        ("yuan","园","yuán","花园美","🌷"),("yin","音","yīn","音乐响","🎵"),
        ("yun","云","yún","白云飘","☁️"),("ying","鹰","yīng","老鹰飞","🦅"),
    ].map { PinyinCard(id: "w-\($0.0)", symbol: $0.0, example: $0.1, examplePinyin: $0.2, hint: $0.3, emoji: $0.4) }

    static let readItems: [ReadItem] = {
        var items: [ReadItem] = []
        let singles: [(String,String,String)] = [
            ("妈","mā","👩"),("爸","bà","👨"),("我","wǒ","🙋"),("你","nǐ","👉"),("他","tā","🧑"),
            ("大","dà","🐘"),("小","xiǎo","🐜"),("天","tiān","☁️"),("地","dì","🌍"),("人","rén","🧍"),
            ("日","rì","☀️"),("月","yuè","🌙"),("山","shān","⛰️"),("水","shuǐ","💧"),("火","huǒ","🔥"),
            ("木","mù","🌳"),("花","huā","🌸"),("鸟","niǎo","🐦"),("鱼","yú","🐟"),("马","mǎ","🐴"),
            ("牛","niú","🐮"),("羊","yáng","🐑"),("猫","māo","🐱"),("狗","gǒu","🐶"),("书","shū","📖"),
            ("学","xué","🎒"),("校","xiào","🏫"),("老","lǎo","👴"),("师","shī","👩‍🏫"),("爱","ài","❤️"),
            ("口","kǒu","👄"), ("耳","ěr","👂"), ("目","mù","👀"), ("手","shǒu","✋"), ("足","zú","🦶"),
            ("头","tóu","🙂"), ("心","xīn","❤️"), ("门","mén","🚪"), ("窗","chuāng","🪟"), ("桌","zhuō","🪑"),
            ("椅","yǐ","🪑"), ("床","chuáng","🛏️"), ("灯","dēng","💡"), ("伞","sǎn","☂️"), ("车","chē","🚗"),
            ("船","chuán","⛵"), ("桥","qiáo","🌉"), ("路","lù","🛣️"), ("房","fáng","🏠"), ("衣","yī","👕"),
            ("鞋","xié","👟"), ("帽","mào","🧢"), ("袜","wà","🧦"), ("米","mǐ","🍚"), ("面","miàn","🍜"),
            ("茶","chá","🍵"), ("奶","nǎi","🥛"), ("蛋","dàn","🥚"), ("肉","ròu","🍖"), ("菜","cài","🥬"),
            ("瓜","guā","🍈"), ("桃","táo","🍑"), ("梨","lí","🍐"), ("虾","xiā","🦐"), ("蟹","xiè","🦀"),
            ("鸭","yā","🦆"), ("鹅","é","🦢"), ("猪","zhū","🐷"), ("兔","tù","🐰"), ("熊","xióng","🐻"),
            ("象","xiàng","🐘"), ("虎","hǔ","🐯"), ("狮","shī","🦁"), ("猴","hóu","🐵"), ("蛇","shé","🐍"),
            ("蛙","wā","🐸"), ("蝶","dié","🦋"), ("蜂","fēng","🐝"), ("蚁","yǐ","🐜"), ("雪","xuě","❄️"),
        ]
        for (i, s) in singles.enumerated() { items.append(ReadItem(id: "r1-\(i)", hanzi: s.0, pinyin: s.1, emoji: s.2, level: 1)) }
        let words: [(String,String,String)] = [
            ("妈妈","mā ma","👩"),("爸爸","bà ba","👨"),("小猫","xiǎo māo","🐱"),("小狗","xiǎo gǒu","🐶"),
            ("太阳","tài yáng","☀️"),("月亮","yuè liang","🌙"),("星星","xīng xing","⭐"),("花朵","huā duǒ","🌷"),
            ("大树","dà shù","🌳"),("小鸟","xiǎo niǎo","🐦"),("金鱼","jīn yú","🐠"),("苹果","píng guǒ","🍎"),
            ("香蕉","xiāng jiāo","🍌"),("西瓜","xī guā","🍉"),("学校","xué xiào","🏫"),("老师","lǎo shī","👩‍🏫"),
            ("朋友","péng you","👫"),("书包","shū bāo","🎒"),("铅笔","qiān bǐ","✏️"),("飞机","fēi jī","✈️"),
            ("汽车","qì chē","🚗"),("火车","huǒ chē","🚆"),("下雨","xià yǔ","🌧️"),("下雪","xià xuě","❄️"),
            ("吃饭","chī fàn","🍚"),("喝水","hē shuǐ","🥤"),("睡觉","shuì jiào","😴"),("起床","qǐ chuáng","🛏️"),
            ("唱歌","chàng gē","🎤"),("跳舞","tiào wǔ","💃"),
            ("哥哥","gē ge","👦"), ("姐姐","jiě jie","👧"), ("弟弟","dì di","👶"), ("妹妹","mèi mei","👧"), ("爷爷","yé ye","👴"),
            ("奶奶","nǎi nai","👵"), ("同学","tóng xué","🧑‍🤝‍🧑"), ("医生","yī shēng","👨‍⚕️"), ("警察","jǐng chá","👮"), ("司机","sī jī","🚕"),
            ("农民","nóng mín","🧑‍🌾"), ("工人","gōng rén","👷"), ("商店","shāng diàn","🏪"), ("公园","gōng yuán","🏞️"), ("动物","dòng wù","🦁"),
            ("植物","zhí wù","🌱"), ("天空","tiān kōng","🌌"), ("白云","bái yún","☁️"), ("雨伞","yǔ sǎn","☂️"), ("彩虹","cǎi hóng","🌈"),
            ("春天","chūn tiān","🌸"), ("夏天","xià tiān","☀️"), ("秋天","qiū tiān","🍂"), ("冬天","dōng tiān","❄️"), ("早晨","zǎo chen","🌅"),
            ("晚上","wǎn shang","🌃"), ("今天","jīn tiān","📅"), ("明天","míng tiān","📅"), ("昨天","zuó tiān","📅"), ("生日","shēng rì","🎂"),
            ("礼物","lǐ wù","🎁"), ("气球","qì qiú","🎈"), ("风筝","fēng zheng","🪁"), ("皮球","pí qiú","⚽"), ("积木","jī mù","🧱"),
            ("画画","huà huà","🎨"), ("读书","dú shū","📖"), ("写字","xiě zì","✏️"), ("游泳","yóu yǒng","🏊"), ("跑步","pǎo bù","🏃"),
            ("跳绳","tiào shéng","🤸"), ("踢球","tī qiú","⚽"), ("骑车","qí chē","🚲"), ("坐车","zuò chē","🚌"), ("轮船","lún chuán","🚢"),
            ("高铁","gāo tiě","🚄"), ("地铁","dì tiě","🚇"), ("医院","yī yuàn","🏥"), ("超市","chāo shì","🛒"), ("饭店","fàn diàn","🍽️"),
            ("厨房","chú fáng","🍳"), ("卧室","wò shì","🛏️"), ("客厅","kè tīng","🛋️"), ("阳台","yáng tái","🌞"), ("花园","huā yuán","🌷"),
            ("草地","cǎo dì","🌿"), ("森林","sēn lín","🌲"), ("河流","hé liú","🏞️"), ("大海","dà hǎi","🌊"), ("高山","gāo shān","🏔️"),
            ("田野","tián yě","🌾"), ("厕所","cè suǒ","🚻"),
        ]
        for (i, s) in words.enumerated() { items.append(ReadItem(id: "r2-\(i)", hanzi: s.0, pinyin: s.1, emoji: s.2, level: 2)) }
        let sentences: [(String,String,String)] = [
            ("我爱妈妈","wǒ ài mā ma","❤️"),("小猫爱吃鱼","xiǎo māo ài chī yú","🐱"),
            ("太阳出来了","tài yáng chū lái le","🌅"),("我去学校","wǒ qù xué xiào","🎒"),
            ("花儿真美丽","huā er zhēn měi lì","🌸"),("小鸟在唱歌","xiǎo niǎo zài chàng gē","🐦"),
            ("我爱读书","wǒ ài dú shū","📖"),("老师您好","lǎo shī nín hǎo","👩‍🏫"),
            ("月亮弯弯","yuè liang wān wān","🌙"),("星星眨眼睛","xīng xing zhǎ yǎn jing","⭐"),
            ("大树高又大","dà shù gāo yòu dà","🌳"),("我们是朋友","wǒ men shì péng you","👫"),
            ("我要喝水","wǒ yào hē shuǐ","🥤"),("下雨了快回家","xià yǔ le kuài huí jiā","☂️"),
            ("我会读拼音","wǒ huì dú pīn yīn","🎉"),
            ("我是小学生","wǒ shì xiǎo xué sheng","🎒"), ("爸爸去上班","bà ba qù shàng bān","💼"), ("妈妈做饭真香","mā ma zuò fàn zhēn xiāng","🍳"), ("小狗跑得快","xiǎo gǒu pǎo de kuài","🐶"), ("小兔爱吃萝卜","xiǎo tù ài chī luó bo","🥕"),
            ("春天花儿开","chūn tiān huā er kāi","🌸"), ("秋天落叶飘","qiū tiān luò yè piāo","🍂"), ("冬天雪花飞","dōng tiān xuě huā fēi","❄️"), ("夏天真热啊","xià tiān zhēn rè a","☀️"), ("我爱我的家","wǒ ài wǒ de jiā","🏠"),
            ("我们一起玩","wǒ men yì qǐ wán","🎈"), ("请给我一杯水","qǐng gěi wǒ yì bēi shuǐ","🥤"), ("谢谢老师","xiè xie lǎo shī","🙏"), ("对不起没关系","duì bu qǐ méi guān xi","🤝"), ("早上好呀","zǎo shang hǎo ya","🌅"),
            ("晚安妈妈","wǎn ān mā ma","🌙"), ("我会自己穿衣","wǒ huì zì jǐ chuān yī","👕"), ("小手洗干净","xiǎo shǒu xǐ gān jìng","🧼"), ("饭前要洗手","fàn qián yào xǐ shǒu","🧼"), ("红灯停绿灯行","hóng dēng tíng lǜ dēng xíng","🚦"),
            ("过马路看两边","guò mǎ lù kàn liǎng biān","🚸"), ("小鸟飞上天","xiǎo niǎo fēi shàng tiān","🐦"), ("鱼儿水里游","yú er shuǐ lǐ yóu","🐟"), ("星星一闪一闪","xīng xing yì shǎn yì shǎn","⭐"), ("月亮像小船","yuè liang xiàng xiǎo chuán","🌙"),
        ]
        for (i, s) in sentences.enumerated() { items.append(ReadItem(id: "r3-\(i)", hanzi: s.0, pinyin: s.1, emoji: s.2, level: 3)) }
        return items
    }()

    static let praises = ["太棒了！读得真准！", "哇，你真厉害！", "读对啦，你是拼音小达人！", "真好听，再接再厉！", "你真聪明，一下就读对了！"]
    static let encourages = ["没关系，再听一遍，慢慢读。", "差一点点，你可以的！", "别着急，听老师读一次再试试。", "勇敢开口就是最棒的，再来一次！"]
}
