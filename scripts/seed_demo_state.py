#!/usr/bin/env python3
"""生成 Fountype 演示用 state.json（用于 App Store 截图 / 本地验收）。

用法：
  python3 scripts/seed_demo_state.py --out /tmp/state.json \
      --profile focus --section practice --theme light --mode copy

输出结构与 Engines/PersistenceStore.swift 的 PersistedState 严格对齐。
"""
import argparse
import json
import random
import re
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DICTS = ROOT / "Resources" / "dicts"

TAGS = ["高频", "易错", "词根", "考试重点", "写作", "口语", "科技", "学术"]


def load_passages():
    return json.loads((DICTS / "passages.json").read_text(encoding="utf-8"))


def split_sentences(text: str):
    return [s.strip() for s in re.split(r"(?<=[.!?])\s+", text) if s.strip()]


def pick_words(count: int, dict_file: str):
    rows = json.loads((DICTS / dict_file).read_text(encoding="utf-8"))
    passages = load_passages()
    picked = []
    seen = set()
    for row in rows:
        word = (row.get("name") or row.get("word") or "").strip()
        if word in seen or not word.isalpha() or not (6 <= len(word) <= 14):
            continue
        trans = row.get("trans") or ""
        if isinstance(trans, list):
            trans = " ".join(trans)
        # 跳过虚词，只要实义词（名词/动词/形容词/副词）
        if re.match(r"^\s*(art|prep|conj|pron|aux|int|num|det)\.", trans):
            continue
        pid = row.get("passageId")
        sentence = ""
        if pid and pid in passages:
            for s in split_sentences(passages[pid]["text"]):
                if re.search(rf"\b{re.escape(word)}\b", s, re.I):
                    sentence = s
                    break
        if not sentence:
            continue
        seen.add(word)
        picked.append((row, sentence))
        if len(picked) >= count * 2:
            break
    # 按原词库顺序均匀抽取，避免全部堆在最前面的几个词
    if len(picked) > count:
        step = len(picked) / count
        picked = [picked[int(i * step)] for i in range(count)]
    return picked


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", required=True)
    ap.add_argument("--profile", default="focus", choices=["focus", "guided"])
    ap.add_argument("--section", default="practice",
                    choices=["practice", "library", "extractor", "report"])
    ap.add_argument("--theme", default="light", choices=["light", "dark"])
    ap.add_argument("--mode", default="copy",
                    choices=["copy", "recall", "dictation", "context", "exam"])
    ap.add_argument("--dict", default="general_3000", help="用于填充生词本的词库文件")
    ap.add_argument("--deck", default="", help="activeDictId（默认同 --dict；可用 starter 等内置精选词表）")
    ap.add_argument("--index", type=int, default=0)
    ap.add_argument("--words", type=int, default=18)
    ap.add_argument("--seed", type=int, default=7)
    args = ap.parse_args()

    rng = random.Random(args.seed)
    now = time.time()
    picked = pick_words(args.words, f"{args.dict}.json")

    student = "小语" if args.profile == "guided" else ""
    profile_id = student or "default"

    notebook = []
    for i, (row, sentence) in enumerate(picked[: args.words]):
        word = (row.get("name") or row.get("word")).strip()
        trans = row.get("trans") or ""
        if isinstance(trans, list):
            trans = "；".join(trans)
        stage = i % 6
        added = now - (args.words - i) * 86400 * 0.6
        last_reviewed = now - (i % 7) * 86400 - 3600 * rng.randint(1, 20)
        streak = rng.randint(0, 6)
        mistakes = max(0, 3 - stage // 2)
        notebook.append({
            "id": f"seed-{i}",
            "word": word,
            "syllables": None,
            "phoneticAmE": f"[{row.get('usphone', '')}]",
            "phoneticBrE": f"[{row.get('ukphone', '')}]",
            "pos": "",
            "meaning": trans,
            "sentence": sentence,
            "sentenceTranslation": None,
            "passageTitle": None,
            "passage": None,
            "passageTranslation": None,
            "aiContextNote": None,
            "sourceTitle": None,
            "sourceUrl": None,
            "difficulty": rng.choice(["core", "basic", "advanced"]),
            "frequency": rng.randint(1200, 6800),
            "lemma": word.lower(),
            "surfaceForms": [],
            "contexts": [],
            "tags": rng.sample(TAGS, rng.randint(1, 2)),
            "mistakeCount": mistakes,
            "correctStreak": streak,
            "isFavorite": i in (1, 4, 9),
            "addedAt": added,
            "lastPracticedAt": last_reviewed,
            "isMastered": stage >= 5,
            "verifiedMastered": stage >= 5 and streak >= 3,
            "firstIndependentPassAt": last_reviewed if stage >= 2 else None,
            "lastIndependentPassAt": last_reviewed if stage >= 2 else None,
            "reviewStage": stage,
            "nextReviewAt": last_reviewed + [0, 1, 2, 4, 7, 15][stage] * 86400,
            "lastReviewedAt": last_reviewed,
        })

    # 14 天复习事件（供掌握度战报双线趋势使用）
    review_events = []
    modes = ["copy", "recall", "dictation", "context", "exam"]
    for d in range(13, -1, -1):
        day = now - d * 86400
        per_day = 6 + int(4 * abs(rng.gauss(0, 1)))
        for k in range(per_day):
            item = rng.choice(notebook)
            correct = rng.random() < (0.72 + (13 - d) * 0.012)
            ts = day - rng.randint(0, 3600 * 8)
            review_events.append({
                "id": f"evt-{d}-{k}",
                "wordId": item["id"],
                "word": item["word"],
                "lemma": item["lemma"],
                "profileId": profile_id,
                "sourceTitle": None,
                "mode": modes[(d + k) % len(modes)],
                "firstAttemptCorrect": correct,
                "hintCount": 0 if correct else rng.randint(0, 2),
                "errorCount": 0 if correct else rng.randint(1, 3),
                "durationMs": rng.randint(2600, 7200),
                "previousExposureAt": ts - 86400 * rng.randint(1, 4),
                "reviewedAt": ts,
            })

    # 最近 21 天打卡记录（近 14 天无缺口，正确率平滑上升，供战报趋势图使用）
    check_ins = {}
    for d in range(0, 21):
        if d in (17, 19):
            continue
        day = time.strftime("%Y-%m-%d", time.localtime(now - d * 86400))
        weekday = time.localtime(now - d * 86400).tm_wday
        base = 20 if weekday < 5 else 13
        words = max(8, base + rng.randint(-3, 4))
        accuracy = 0.80 + (20 - d) * 0.008 + rng.uniform(-0.012, 0.012)
        accuracy = min(0.985, max(0.72, accuracy))
        total = words * rng.randint(33, 38)
        correct = int(round(total * accuracy))
        check_ins[day] = {
            "date": day,
            "wordsPracticed": words,
            "reviewCleared": rng.randint(2, 9),
            "correctKeystrokes": correct,
            "totalKeystrokes": total,
            "elapsedSeconds": words * rng.randint(9, 16),
            "maxStreak": rng.randint(8, 34),
            "mistakeWords": {w: rng.randint(1, 3) for w in rng.sample([n["word"] for n in notebook], 3)},
        }

    # 本组练习进度（供战报 / 练习页进度条使用）
    history = []
    for i, item in enumerate(notebook[args.index: args.index + 12]):
        acc = min(100, int(72 + i * 2.4 + rng.randint(0, 6)))
        history.append({
            "index": i,
            "word": item["word"],
            "cumulativeAccuracy": acc,
            "wordAccuracy": min(100, acc + rng.randint(-8, 10)),
            "wpm": 26 + i + rng.randint(0, 7),
            "mistakes": rng.randint(0, 2),
        })

    badges = [
        ("first_word", True), ("combo_10", True), ("speed_45", False),
        ("web_extract", True), ("notebook_clear", True), ("task_done", True),
        ("vocab_50", True), ("independent_master", False),
    ]
    badge_catalog = {
        "first_word": ("首次拼写", "在 Fountype 思涌完成第一个英文单词的准确拼写", "sparkles"),
        "combo_10": ("十连节奏", "单次练习达成 10 连击无错拼写", "flame.fill"),
        "speed_45": ("极速敲击", "实时打字速度突破 45 WPM", "bolt.fill"),
        "web_extract": ("文章捕手", "通过文章提词器提取并练习英文生词", "doc.text.magnifyingglass"),
        "notebook_clear": ("错词克星", "在生词本或艾宾浩斯复习中攻克生词", "checkmark.seal.fill"),
        "task_done": ("任务达成", "完整通过一整组单词默写任务", "flag.checkered"),
        "vocab_50": ("词汇积累", "累计正确拼写超过 50 个英文单词", "books.vertical.fill"),
        "independent_master": ("真掌握认证", "在无提示独立模式下零失误通过词汇检验", "shield.checkered"),
    }
    badges_out = [
        {"id": bid, "name": badge_catalog[bid][0], "desc": badge_catalog[bid][1],
         "symbol": badge_catalog[bid][2], "unlocked": unlocked}
        for bid, unlocked in badges
    ]

    state = {
        "settings": {
            "workspaceProfile": args.profile,
            "hasCompletedOnboarding": True,
            "accent": "us",
            "dictationMode": False,
            "autoPlayAudio": True,
            "audioRate": 1.0,
            "audioRepeat": 1,
            "keySound": True,
            "keySoundProfile": "tactile-brown",
            "fingerHints": True,
            "showMeaning": True,
            "showPhonetic": True,
            "theme": args.theme,
            "taskSize": 12,
            "wordOrder": "default",
            "wordFont": "serif",
            "useOnDeviceAI": True,
            "allowExternalAIInGuidedMode": False,
            "byokAi": {
                "enabled": False,
                "provider": "deepseek",
                "baseUrl": "https://api.deepseek.com/v1/chat/completions",
                "model": "deepseek-chat",
                "apiKey": "",
            },
        },
        "notebook": notebook,
        "reviewEvents": review_events,
        "checkIns": check_ins,
        "badges": badges_out,
        "history": history,
        "totalPracticed": 486,
        "learnerProfile": {
            "studentName": student,
            "gradeLabel": "初二 · 英语提升" if args.profile == "guided" else "",
            "parentNote": "坚持每天 10 分钟，稳稳进步！" if args.profile == "guided" else "",
            "reportTheme": "light",
        },
        "dailyPlanDismissedDate": time.strftime("%Y-%m-%d", time.localtime(now)),
        "activeDictId": args.deck or args.dict,
        "activeSection": args.section,
        "practiceMode": args.mode,
        "globalIndex": args.index,
    }

    out = Path(args.out)
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(state, ensure_ascii=False), encoding="utf-8")
    print(f"wrote {out} ({out.stat().st_size} bytes) "
          f"notebook={len(notebook)} events={len(review_events)} "
          f"profile={args.profile} section={args.section} theme={args.theme}")


if __name__ == "__main__":
    main()
