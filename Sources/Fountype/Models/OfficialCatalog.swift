import Foundation

enum OfficialCatalog {
    static let dictionaries: [DictionaryMeta] = [
        DictionaryMeta(
            id: "shenzhen_primary",
            title: "沪教牛津版小学英语 1–6 年级全册",
            shortTitle: "沪教牛津版小学 1–6 年级",
            category: "小学同步",
            filename: "shenzhen_primary_1_6.json",
            wordCountApprox: 1369,
            sizeLabel: "380 KB",
            description: "覆盖上海教育出版社《牛津英语 (Oxford English)》一年级上至六年级下共 12 册核心单词与短语，含自然拼读音节、美/英音标、例句与同步双语短文。"
        ),
        DictionaryMeta(
            id: "us_sight_words",
            title: "美国小学 K–5 完整核心词库 (Dolch + Fry 1000 · 词句文)",
            shortTitle: "美国小学 K–5 核心",
            category: "少儿启蒙",
            filename: "us_sight_words.json",
            wordCountApprox: 2200,
            sizeLabel: "782 KB",
            description: "对标美国小学 K–5 年级课标与《美国儿童标准单词手册》，完整涵盖 Dolch + Fry 1000 视觉词及 K–G5 学科与阅读核心词共 2,200 词，配备音标、例句、音节与双语同步短文。"
        ),
        DictionaryMeta(
            id: "pep_primary",
            title: "人教版 PEP 小学英语 3–6 年级全册 (8 册 · 词句文)",
            shortTitle: "人教版 PEP 小学 3–6 年级",
            category: "小学同步",
            filename: "pep_primary_3_6.json",
            wordCountApprox: 811,
            sizeLabel: "275 KB",
            description: "覆盖人民教育出版社 PEP 小学英语三年级上至六年级下共 8 册同步核心词汇，含音节拆分、美/英音标、双语例句与主题同步短文。"
        ),
        DictionaryMeta(
            id: "pep_junior",
            title: "人教版初中英语 7–9 年级全册 (5 册 · 词句文)",
            shortTitle: "人教版初中 7–9 年级",
            category: "初高中同步",
            filename: "pep_junior_7_9.json",
            wordCountApprox: 2187,
            sizeLabel: "802 KB",
            description: "覆盖人民教育出版社 Go for it! 初中英语七年级上至九年级全一册共 5 册核心词汇与高频短语，配备双语例句、美/英音标、音节拆分与分册主题短文。"
        ),
        DictionaryMeta(
            id: "pep_senior",
            title: "人教版高中英语 必修 1–5 & 选修 6–11 全册 (11 册 · 词句文)",
            shortTitle: "人教版高中 必修+选修",
            category: "初高中同步",
            filename: "pep_senior_1_11.json",
            wordCountApprox: 3422,
            sizeLabel: "1.3 MB",
            description: "覆盖人民教育出版社高中英语必修 1–5 及选修 6–11 全 11 册同步词汇与高考高频短语，配备双语例句、音标、音节与分册同步双语短文。"
        ),
        DictionaryMeta(
            id: "waiyan_primary",
            title: "外研版新标准小学英语 3–6 年级全册 (8 册 · 词句文)",
            shortTitle: "外研版小学 3–6 年级",
            category: "小学同步",
            filename: "waiyan_primary_3_6.json",
            wordCountApprox: 936,
            sizeLabel: "300 KB",
            description: "覆盖外研社新标准小学英语（三年级起点）3–6 年级共 8 册核心词表，配备美/英音标、例句与同步阅读短文。"
        ),
        DictionaryMeta(
            id: "raz_graded",
            title: "RAZ 美国分级阅读核心词库 (AA–G 阶 · 词句文)",
            shortTitle: "RAZ 分级阅读 AA–G",
            category: "少儿启蒙",
            filename: "raz_graded_aa_g.json",
            wordCountApprox: 1917,
            sizeLabel: "644 KB",
            description: "收录美国 Reading A-Z (RAZ) 启蒙至小学流利阶段（AA 至 G 阶）高频阅读词汇，按分级编排并配备自然拼读音节、精简少儿释义、例句与语境短文。"
        ),
        DictionaryMeta(
            id: "word_power_roots",
            title: "Word Power Made Easy · 词根词源 12 主题完整版",
            shortTitle: "Word Power 词根词源",
            category: "词根与进阶",
            filename: "word_power_roots.json",
            wordCountApprox: 1727,
            sizeLabel: "785 KB",
            description: "对标经典《Word Power Made Easy》12 大主题，以拉丁/希腊词根串联 1,727 个核心词及同源词族，配备词根拆解、美/英音标、完整双语例句与主题短文。"
        ),
        DictionaryMeta(
            id: "coder",
            title: "程序员与计算机极客专业英语",
            shortTitle: "程序员词库",
            category: "开发与技术",
            filename: "coder.json",
            wordCountApprox: 1690,
            sizeLabel: "165 KB",
            description: "涵盖系统架构、网络协议、编译原理、算法与日常工程协作的高频专业词汇。"
        ),
        DictionaryMeta(
            id: "cet4",
            title: "大学英语四级核心词汇 (CET-4)",
            shortTitle: "CET-4 四级",
            category: "等级考试",
            filename: "CET4_T.json",
            wordCountApprox: 2607,
            sizeLabel: "488 KB",
            description: "大学英语四级考试核心必背高频词表，按任务分组高效推进。"
        ),
        DictionaryMeta(
            id: "cet6",
            title: "大学英语六级进阶词汇 (CET-6)",
            shortTitle: "CET-6 六级",
            category: "等级考试",
            filename: "CET6_T.json",
            wordCountApprox: 2345,
            sizeLabel: "471 KB",
            description: "大学英语六级进阶阅读与写作词汇全集，适合日常精读强化。"
        ),
        DictionaryMeta(
            id: "ielts",
            title: "雅思核心高频词汇全集 (IELTS)",
            shortTitle: "IELTS 雅思",
            category: "留学备考",
            filename: "IELTS_3_T.json",
            wordCountApprox: 3575,
            sizeLabel: "661 KB",
            description: "雅思学术阅读与听力高频真题核心词汇，覆盖自然科学与社会议题。"
        ),
        DictionaryMeta(
            id: "toefl",
            title: "托福学术高分必背词汇 (TOEFL)",
            shortTitle: "TOEFL 托福",
            category: "留学备考",
            filename: "TOEFL_3_T.json",
            wordCountApprox: 4264,
            sizeLabel: "796 KB",
            description: "托福阅读与讲座高频学术词汇，助力英文原版论文与长难句理解。"
        ),
        DictionaryMeta(
            id: "kaoyan",
            title: "考研英语必背高频词汇全集",
            shortTitle: "考研 2024",
            category: "升学备考",
            filename: "KaoYan_2024.json",
            wordCountApprox: 3728,
            sizeLabel: "769 KB",
            description: "考研英语大纲高频核心词表，适合每日碎片化听写巩固。"
        ),
        DictionaryMeta(
            id: "oxford5000",
            title: "牛津 5000 核心词库 (完整版)",
            shortTitle: "Oxford 5000",
            category: "分级词库",
            filename: "Oxford5000.json",
            wordCountApprox: 5000,
            sizeLabel: "3.7 MB",
            description: "社区整理的 Oxford 5000 进阶英语词表（来源与 GPL-3.0 许可见词库说明）。"
        ),
    ]

    static let defaultBadges: [BadgeItem] = [
        BadgeItem(id: "first_word", name: "首次拼写", desc: "在 Fountype 思涌完成第一个英文单词的准确拼写", symbol: "sparkles", unlocked: false),
        BadgeItem(id: "combo_10", name: "十连节奏", desc: "单次练习达成 10 连击无错拼写", symbol: "flame.fill", unlocked: false),
        BadgeItem(id: "speed_45", name: "极速敲击", desc: "实时打字速度突破 45 WPM", symbol: "bolt.fill", unlocked: false),
        BadgeItem(id: "web_extract", name: "文章捕手", desc: "通过文章提词器提取并练习英文生词", symbol: "doc.text.magnifyingglass", unlocked: false),
        BadgeItem(id: "notebook_clear", name: "错词克星", desc: "在生词本或艾宾浩斯复习中攻克生词", symbol: "checkmark.seal.fill", unlocked: false),
        BadgeItem(id: "task_done", name: "任务达成", desc: "完整通过一整组单词默写任务", symbol: "flag.checkered", unlocked: false),
        BadgeItem(id: "vocab_50", name: "词汇积累", desc: "累计正确拼写超过 50 个英文单词", symbol: "books.vertical.fill", unlocked: false),
        BadgeItem(id: "independent_master", name: "真掌握认证", desc: "在无提示独立模式下零失误通过词汇检验", symbol: "shield.checkered", unlocked: false),
    ]

    static let starterWords: [WordItem] = [
        WordItem(
            id: "starter-1",
            word: "resilient",
            syllables: "re·sil·ient",
            phoneticAmE: "[rɪˈzɪliənt]",
            phoneticBrE: "[rɪˈzɪliənt]",
            pos: "adj.",
            meaning: "有弹性的；具备恢复力的；稳健的",
            sentence: "Teams build resilient software tools to eliminate repetitive friction.",
            sentenceTranslation: "团队打造稳健的软件工具以消除重复摩擦。",
            sourceTitle: "Fountype 精选核心词表",
            difficulty: "hard"
        ),
        WordItem(
            id: "starter-2",
            word: "architecture",
            syllables: "ar·chi·tec·ture",
            phoneticAmE: "[ˈɑːrkɪtektʃər]",
            phoneticBrE: "[ˈɑːkɪtektʃə]",
            pos: "n.",
            meaning: "架构；体系结构",
            sentence: "Clean native architecture balances user privacy and responsive feedback.",
            sentenceTranslation: "清晰的原生架构兼顾了用户隐私与流畅响应。",
            sourceTitle: "Fountype 精选核心词表",
            difficulty: "hard"
        ),
        WordItem(
            id: "starter-3",
            word: "deterministic",
            syllables: "de·ter·min·is·tic",
            phoneticAmE: "[dɪˌtɜːrmɪˈnɪstɪk]",
            phoneticBrE: "[dɪˌtɜːmɪˈnɪstɪk]",
            pos: "adj.",
            meaning: "确定性的；可预测的",
            sentence: "Deterministic tokenization filters ubiquitous stop words in exact reading order.",
            sentenceTranslation: "确定性的分词逻辑会按精确阅读顺序过滤常见停用词。",
            sourceTitle: "Fountype 精选核心词表",
            difficulty: "hard"
        ),
        WordItem(
            id: "starter-4",
            word: "seamless",
            syllables: "seam·less",
            phoneticAmE: "[ˈsiːmləs]",
            phoneticBrE: "[ˈsiːmləs]",
            pos: "adj.",
            meaning: "无缝的；流畅衔接的",
            sentence: "Native macOS shortcuts enable seamless daily vocabulary workflows.",
            sentenceTranslation: "原生 macOS 快捷键让每日背词流程无缝衔接。",
            sourceTitle: "Fountype 精选核心词表",
            difficulty: "medium"
        ),
        WordItem(
            id: "starter-5",
            word: "leverage",
            syllables: "lev·er·age",
            phoneticAmE: "[ˈlevərɪdʒ]",
            phoneticBrE: "[ˈliːvərɪdʒ]",
            pos: "v.",
            meaning: "充分利用；借助",
            sentence: "Learners leverage spaced repetition to consolidate long-term memory.",
            sentenceTranslation: "学习者借助间隔重复来巩固长期记忆。",
            sourceTitle: "Fountype 精选核心词表",
            difficulty: "medium"
        ),
        WordItem(
            id: "starter-6",
            word: "orthography",
            syllables: "or·thog·ra·phy",
            phoneticAmE: "[ɔːrˈθɑːɡrəfi]",
            phoneticBrE: "[ɔːˈθɒɡrəfi]",
            pos: "n.",
            meaning: "拼字法；正确拼写",
            sentence: "Active typing compels the brain to encode precise orthography.",
            sentenceTranslation: "主动打字迫使大脑对精确的拼写结构进行编码。",
            sourceTitle: "Fountype 精选核心词表",
            difficulty: "hard"
        ),
        WordItem(
            id: "starter-7",
            word: "kinesthetic",
            syllables: "kin·es·thet·ic",
            phoneticAmE: "[ˌkɪnɪsˈθetɪk]",
            phoneticBrE: "[ˌkɪnɪsˈθetɪk]",
            pos: "adj.",
            meaning: "动觉的；肌肉运动感觉的",
            sentence: "Touch-typing engages auditory, visual, and kinesthetic pathways together.",
            sentenceTranslation: "盲打练习能够同时调动听觉、视觉和肌肉动觉通路。",
            sourceTitle: "Fountype 精选核心词表",
            difficulty: "hard"
        ),
        WordItem(
            id: "starter-8",
            word: "consolidation",
            syllables: "con·sol·i·da·tion",
            phoneticAmE: "[kənˌsɑːlɪˈdeɪʃn]",
            phoneticBrE: "[kənˌsɒlɪˈdeɪʃn]",
            pos: "n.",
            meaning: "巩固；强化",
            sentence: "Delayed recall after seven days measures true memory consolidation.",
            sentenceTranslation: "七天后的延迟回忆才能衡量真正的记忆巩固程度。",
            sourceTitle: "Fountype 精选核心词表",
            difficulty: "hard"
        ),
        WordItem(
            id: "starter-9",
            word: "sovereignty",
            syllables: "sov·er·eign·ty",
            phoneticAmE: "[ˈsɑːvrənti]",
            phoneticBrE: "[ˈsɒvrənti]",
            pos: "n.",
            meaning: "自主权；主权",
            sentence: "Local storage preserves complete sovereignty over your personal study records.",
            sentenceTranslation: "本地存储让你对个人学习记录拥有完全的自主权。",
            sourceTitle: "Fountype 精选核心词表",
            difficulty: "hard"
        ),
        WordItem(
            id: "starter-10",
            word: "tactile",
            syllables: "tac·tile",
            phoneticAmE: "[ˈtæktl]",
            phoneticBrE: "[ˈtæktaɪl]",
            pos: "adj.",
            meaning: "触觉的；有手感的",
            sentence: "Authentic mechanical switch audio brings tactile satisfaction to every keystroke.",
            sentenceTranslation: "真实的机械轴音效为每一次敲击带来充满手感的反馈。",
            sourceTitle: "Fountype 精选核心词表",
            difficulty: "medium"
        ),
        WordItem(
            id: "starter-11",
            word: "retrieval",
            syllables: "re·triev·al",
            phoneticAmE: "[rɪˈtriːvl]",
            phoneticBrE: "[rɪˈtriːvl]",
            pos: "n.",
            meaning: "提取；主动回忆；检索",
            sentence: "Active retrieval outperforms passive highlighting for durable vocabulary retention.",
            sentenceTranslation: "在持久词汇留存方面，主动提取远胜于被动划线。",
            sourceTitle: "Fountype 精选核心词表",
            difficulty: "hard"
        ),
        WordItem(
            id: "starter-12",
            word: "ubiquitous",
            syllables: "u·biq·ui·tous",
            phoneticAmE: "[juːˈbɪkwɪtəs]",
            phoneticBrE: "[juːˈbɪkwɪtəs]",
            pos: "adj.",
            meaning: "无处不在的；极为常见的",
            sentence: "The extractor filters out ubiquitous stop words so you focus on valuable terms.",
            sentenceTranslation: "提词器会过滤无处不在的停用词，让你聚焦高价值词汇。",
            sourceTitle: "Fountype 精选核心词表",
            difficulty: "hard"
        ),
    ]

    static let sampleArticles: [SampleWebArticle] = [
        SampleWebArticle(
            id: "cognitive-spaced-repetition",
            domain: "nature.com",
            url: "https://www.nature.com/articles/s41539-024-typing-memory-consolidation",
            category: "Cognitive Science",
            title: "Orthographic Recall and Motor Memory in Second-Language Acquisition",
            subtitle: "Empirical insights into why active keyboard dictation strengthens long-term lexical retention.",
            readTime: "3 min read",
            paragraphs: [
                "Passive recognition of an English word inside a familiar paragraph often creates an illusion of mastery. Learners recognize the approximate silhouette of a term yet struggle to reproduce its precise orthography during spontaneous composition.",
                "Active retrieval through touch-typing dictation engages simultaneous auditory, visual, and kinesthetic pathways. Pairing phonetic pronunciation with immediate keystroke feedback compels the brain to encode letter sequences rather than superficial contours.",
                "Brief, deliberate intervals of twenty words prevent cognitive fatigue and sustain accuracy. Tracking error frequency in a dedicated notebook enables targeted reinforcement until formerly difficult vocabulary becomes effortless automatic recall."
            ]
        ),
        SampleWebArticle(
            id: "distributed-systems-latency",
            domain: "engineering.readwise.io",
            url: "https://engineering.readwise.io/articles/local-first-search-engines",
            category: "Systems Design",
            title: "Why Local-First Indexing Outperforms Cloud Lookups for Reading Tools",
            subtitle: "Sub-millisecond dictionary queries, offline reliability, and predictable zero-cost infrastructure.",
            readTime: "5 min read",
            paragraphs: [
                "Latency shapes how effortlessly humans retain new vocabulary while reading complex prose. When a dictionary lookup pauses for four hundred milliseconds across an unstable network, cognitive momentum fractures and readers abandon the habit.",
                "Bundling a compact, normalized lexicon directly inside the client runtime transforms lookup speed into an instantaneous tactile interaction. Deterministic tokenization strips boilerplate navigation, filters ubiquitous stop words, and surfaces domain terminology in exact reading order.",
                "When nuanced contextual interpretation is genuinely required, an optional bring-your-own-key interface allows power users to invoke external language models selectively. This hybrid paradigm guarantees perpetual free accessibility for core practice while preserving complete sovereignty over personal study records."
            ]
        ),
        SampleWebArticle(
            id: "native-macos-craft",
            domain: "developer.apple.com",
            url: "https://developer.apple.com/design/human-interface-guidelines/designing-for-macos",
            category: "macOS Engineering",
            title: "Designing Resilient Native Applications with SwiftUI and Local-First Speed",
            subtitle: "How native architecture balances user privacy, deterministic performance, and tactile workflows.",
            readTime: "4 min read",
            paragraphs: [
                "Modern desktop applications increasingly prioritize responsiveness and minimal resource footprints. Instead of shipping a heavy browser runtime for every utility, developers leverage native AppKit and SwiftUI primitives to ensure instantaneous launch times and crisp typography.",
                "By combining pre-decoded audio buffers with hardware-accelerated vector rendering, tactile typing tutors eliminate perceptible latency while maintaining strict privacy boundaries. Every dictionary lookup executes offline so study sessions remain completely auditable and uninterrupted.",
                "For language learners who read technical documentation daily, pairing a focused desktop workspace with instant lexical extraction eliminates context switching. Readers can capture unfamiliar terminology from any article, reinforce spelling through muscle memory, and preserve personal vocabulary locally."
            ]
        ),
    ]

    struct CoreEntry {
        let phoneticAmE: String
        let phoneticBrE: String
        let pos: String
        let meaning: String
    }

    static let coreOfflineLexicon: [String: CoreEntry] = [
        "resilient": CoreEntry(phoneticAmE: "[rɪˈzɪliənt]", phoneticBrE: "[rɪˈzɪliənt]", pos: "adj.", meaning: "有弹性的；具备恢复力的；稳健的"),
        "architecture": CoreEntry(phoneticAmE: "[ˈɑːrkɪtektʃər]", phoneticBrE: "[ˈɑːkɪtektʃə]", pos: "n.", meaning: "架构；体系结构"),
        "deterministic": CoreEntry(phoneticAmE: "[dɪˌtɜːrmɪˈnɪstɪk]", phoneticBrE: "[dɪˌtɜːmɪˈnɪstɪk]", pos: "adj.", meaning: "确定性的；可预测的"),
        "seamless": CoreEntry(phoneticAmE: "[ˈsiːmləs]", phoneticBrE: "[ˈsiːmləs]", pos: "adj.", meaning: "无缝的；流畅衔接的"),
        "prioritize": CoreEntry(phoneticAmE: "[praɪˈɔːrətaɪz]", phoneticBrE: "[praɪˈɒrətaɪz]", pos: "v.", meaning: "优先考虑；按优先级排序"),
        "minimal": CoreEntry(phoneticAmE: "[ˈmɪnɪməl]", phoneticBrE: "[ˈmɪnɪməl]", pos: "adj.", meaning: "最小的；极简的"),
        "footprint": CoreEntry(phoneticAmE: "[ˈfʊtprɪnt]", phoneticBrE: "[ˈfʊtprɪnt]", pos: "n.", meaning: "占用空间；足迹；影响范围"),
        "leverage": CoreEntry(phoneticAmE: "[ˈlevərɪdʒ]", phoneticBrE: "[ˈliːvərɪdʒ]", pos: "v.", meaning: "充分利用；借助"),
        "latency": CoreEntry(phoneticAmE: "[ˈleɪtənsi]", phoneticBrE: "[ˈleɪtənsi]", pos: "n.", meaning: "延迟；响应时间"),
        "orthography": CoreEntry(phoneticAmE: "[ɔːrˈθɑːɡrəfi]", phoneticBrE: "[ɔːˈθɒɡrəfi]", pos: "n.", meaning: "拼字法；正确拼写"),
        "kinesthetic": CoreEntry(phoneticAmE: "[ˌkɪnɪsˈθetɪk]", phoneticBrE: "[ˌkɪnɪsˈθetɪk]", pos: "adj.", meaning: "动觉的；肌肉运动感觉的"),
        "consolidation": CoreEntry(phoneticAmE: "[kənˌsɑːlɪˈdeɪʃn]", phoneticBrE: "[kənˌsɒlɪˈdeɪʃn]", pos: "n.", meaning: "巩固；强化"),
        "sovereignty": CoreEntry(phoneticAmE: "[ˈsɑːvrənti]", phoneticBrE: "[ˈsɒvrənti]", pos: "n.", meaning: "自主权；主权"),
        "tactile": CoreEntry(phoneticAmE: "[ˈtæktl]", phoneticBrE: "[ˈtæktaɪl]", pos: "adj.", meaning: "触觉的；有手感的"),
        "retrieval": CoreEntry(phoneticAmE: "[rɪˈtriːvl]", phoneticBrE: "[rɪˈtriːvl]", pos: "n.", meaning: "提取；主动回忆；检索"),
        "ubiquitous": CoreEntry(phoneticAmE: "[juːˈbɪkwɪtəs]", phoneticBrE: "[juːˈbɪkwɪtəs]", pos: "adj.", meaning: "无处不在的；极为常见的"),
        "vocabulary": CoreEntry(phoneticAmE: "[vəˈkæbjəleri]", phoneticBrE: "[vəˈkæbjələri]", pos: "n.", meaning: "词汇；词汇量"),
        "terminology": CoreEntry(phoneticAmE: "[ˌtɜːrmɪˈnɑːlədʒi]", phoneticBrE: "[ˌtɜːmɪˈnɒlədʒi]", pos: "n.", meaning: "专业术语"),
        "cognitive": CoreEntry(phoneticAmE: "[ˈkɑːɡnətɪv]", phoneticBrE: "[ˈkɒɡnətɪv]", pos: "adj.", meaning: "认知的"),
        "silhouette": CoreEntry(phoneticAmE: "[ˌsɪluˈet]", phoneticBrE: "[ˌsɪluˈet]", pos: "n.", meaning: "轮廓；剪影"),
        "spontaneous": CoreEntry(phoneticAmE: "[spɑːnˈteɪniəs]", phoneticBrE: "[spɒnˈteɪniəs]", pos: "adj.", meaning: "自发的；即兴的"),
        "auditable": CoreEntry(phoneticAmE: "[ˈɔːdɪtəbl]", phoneticBrE: "[ˈɔːdɪtəbl]", pos: "adj.", meaning: "可审计的；可核查的"),
        "paradigm": CoreEntry(phoneticAmE: "[ˈpærədaɪm]", phoneticBrE: "[ˈpærədaɪm]", pos: "n.", meaning: "范式；典范"),
        "perpetual": CoreEntry(phoneticAmE: "[pərˈpetʃuəl]", phoneticBrE: "[pəˈpetʃuəl]", pos: "adj.", meaning: "永久的；持续的"),
        "deliberate": CoreEntry(phoneticAmE: "[dɪˈlɪbərət]", phoneticBrE: "[dɪˈlɪbərət]", pos: "adj.", meaning: "刻意的；审慎的"),
        "reinforcement": CoreEntry(phoneticAmE: "[ˌriːɪnˈfɔːrsmənt]", phoneticBrE: "[ˌriːɪnˈfɔːsmənt]", pos: "n.", meaning: "强化；巩固"),
        "documentation": CoreEntry(phoneticAmE: "[ˌdɑːkjumənˈteɪʃn]", phoneticBrE: "[ˌdɒkjumənˈteɪʃn]", pos: "n.", meaning: "技术文档；说明资料"),
    ]
}
