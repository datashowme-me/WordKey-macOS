import Foundation

enum OfficialCatalog {
    static let dictionaries: [DictionaryMeta] = [
        DictionaryMeta(
            id: "elementary_core",
            title: "少儿启蒙高频词汇 (1,000 词 · 音节与短文)",
            shortTitle: "少儿启蒙高频",
            category: "少儿启蒙",
            filename: "elementary_core.json",
            wordCountApprox: 1000,
            sizeLabel: "160 KB",
            description: "精选现代英语最高频启蒙日常词汇，已过滤少儿不宜词条，配备音标、自然拼读音节拆分与原创双语短文。"
        ),
        DictionaryMeta(
            id: "primary_foundation",
            title: "小学核心基础词库 (1,500 词 · 音节与短文)",
            shortTitle: "小学核心基础",
            category: "小学基础",
            filename: "primary_foundation.json",
            wordCountApprox: 1500,
            sizeLabel: "231 KB",
            description: "涵盖小学全阶段常见基础英语词汇，含自然拼读音节、国际音标、精简释义与主题双语短文。"
        ),
        DictionaryMeta(
            id: "junior_core",
            title: "初中核心高频词库 (1,546 词 · 音节与短文)",
            shortTitle: "初中核心词库",
            category: "初高中阶段",
            filename: "junior_core.json",
            wordCountApprox: 1546,
            sizeLabel: "238 KB",
            description: "覆盖初中阶段高频核心词汇，按现代语料词频排序，配备音标、音节与语境阅读短文。"
        ),
        DictionaryMeta(
            id: "senior_core",
            title: "高中核心进阶词库 (3,550 词 · 音节与短文)",
            shortTitle: "高中核心进阶",
            category: "初高中阶段",
            filename: "senior_core.json",
            wordCountApprox: 3550,
            sizeLabel: "524 KB",
            description: "覆盖高中阶段阅读与写作核心词汇，配备国际音标、音节拆分与主题双语短文。"
        ),
        DictionaryMeta(
            id: "general_3000",
            title: "现代英语高频核心 3000 词",
            shortTitle: "高频核心 3000",
            category: "分级词库",
            filename: "general_3000.json",
            wordCountApprox: 3000,
            sizeLabel: "406 KB",
            description: "按真实英语语料库（BNC）词频严格排序的最常用 3,000 词，覆盖日常阅读 85% 以上词汇量。"
        ),
        DictionaryMeta(
            id: "general_5000",
            title: "通用英语进阶核心 5000 词",
            shortTitle: "进阶核心 5000",
            category: "分级词库",
            filename: "general_5000.json",
            wordCountApprox: 5000,
            sizeLabel: "621 KB",
            description: "覆盖 B1–C1 日常与专业阅读的 5,000 个高频核心词汇，按语料使用频率由高到低编排。"
        ),
        DictionaryMeta(
            id: "university_basic",
            title: "大学英语基础高频词库 (3,804 词)",
            shortTitle: "大学基础高频",
            category: "高校进阶",
            filename: "university_basic.json",
            wordCountApprox: 3804,
            sizeLabel: "476 KB",
            description: "面向大学英语基础阶段的高频核心词表，按任务分组高效推进盲打与默写。"
        ),
        DictionaryMeta(
            id: "university_advanced",
            title: "大学英语进阶高频词库 (5,345 词)",
            shortTitle: "大学进阶高频",
            category: "高校进阶",
            filename: "university_advanced.json",
            wordCountApprox: 5345,
            sizeLabel: "658 KB",
            description: "面向大学英语进阶阅读与写作的高频词汇全集，适合每日碎片化听写强化。"
        ),
        DictionaryMeta(
            id: "postgrad_core",
            title: "研究生英语阅读高频词库 (4,780 词)",
            shortTitle: "研考核心词库",
            category: "高校进阶",
            filename: "postgrad_core.json",
            wordCountApprox: 4780,
            sizeLabel: "594 KB",
            description: "面向研究生入学英语阅读与长难句精读的高频核心词表。"
        ),
        DictionaryMeta(
            id: "academic_a",
            title: "学术阅读与听力高频词库 A (4,730 词)",
            shortTitle: "学术高频词库 A",
            category: "学术备考",
            filename: "academic_a.json",
            wordCountApprox: 4730,
            sizeLabel: "591 KB",
            description: "适合海外学术阅读与听力训练的高频核心词汇，覆盖自然科学、教育与社会议题。"
        ),
        DictionaryMeta(
            id: "academic_b",
            title: "学术讲座与论文高频词库 B (6,500 词)",
            shortTitle: "学术进阶词库 B",
            category: "学术备考",
            filename: "academic_b.json",
            wordCountApprox: 6500,
            sizeLabel: "785 KB",
            description: "适合英文原版论文、学术讲座与专业阅读的高阶学术词汇全集。"
        ),
        DictionaryMeta(
            id: "coder",
            title: "程序员与计算机工程专业英语 (1,800 词)",
            shortTitle: "程序员词库",
            category: "开发与技术",
            filename: "coder_mit.json",
            wordCountApprox: 1800,
            sizeLabel: "222 KB",
            description: "涵盖计算机科学、系统架构、网络协议、算法与日常工程协作的高频专业术语。"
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
            domain: "fountype.app",
            url: "https://fountype.app/samples/typing-memory-consolidation",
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
            domain: "fountype.app",
            url: "https://fountype.app/samples/local-first-search-engines",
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
            domain: "fountype.app",
            url: "https://fountype.app/samples/native-swiftui-craft",
            category: "Native Engineering",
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
