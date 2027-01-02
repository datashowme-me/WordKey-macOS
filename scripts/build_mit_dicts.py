#!/usr/bin/env python3
"""
Builds 100% copyright-clean, MIT-licensed offline dictionaries for Fountype
directly from the MIT-licensed ECDICT SQLite database (https://github.com/skywind3000/ECDICT).
"""
from __future__ import annotations
import json
import os
import re
import sqlite3
from pathlib import Path

DB_PATH = Path("/tmp/ecdict/stardict.db")
LICENSE_SRC = Path("/tmp/ecdict/LICENSE")
OUT_DIR = Path("/Users/me/.gemini/antigravity/scratch/WordKey-macOS/Resources/dicts")
PASSAGES_PATH = OUT_DIR / "passages.json"

VALID_WORD_RE = re.compile(r"^[a-zA-Z][a-zA-Z'-]{0,28}$")
DOMAIN_NOISE_RE = re.compile(r"^\[[^\]]+\]\s*")
VOWEL_GROUP_RE = re.compile(r"[aeiouy]+", re.I)

# Child-unsafe / violent / mature words to exclude from elementary & primary decks
CHILD_BLOCKLIST = {
    "kill", "murder", "dead", "death", "die", "blood", "gun", "shoot", "bomb",
    "war", "drug", "alcohol", "beer", "wine", "sex", "naked", "hell", "damn",
    "suicide", "weapon", "knife", "crime", "prison", "rape", "abuse", "terror",
    "drunk", "smoke", "cigarette", "tobacco", "gamble", "devil", "demon", "hate",
    "violent", "violence", "attack", "wound", "bleed", "corpse", "grave", "assault"
}

def clean_phonetic(raw: str | None) -> str:
    if not raw:
        return ""
    s = raw.strip().replace("ә", "ə").replace("ɡ", "g")
    s = s.split(",")[0].strip()
    return s

def clean_translation(raw: str | None, prefer_cs: bool = False) -> list[str]:
    if not raw:
        return []
    lines = [ln.strip() for ln in raw.replace("\\n", "\n").splitlines() if ln.strip()]
    cs_lines = [ln for ln in lines if "[计]" in ln or "[电]" in ln or "[机]" in ln]
    normal_lines = [ln for ln in lines if not ln.startswith("[")]
    chosen = []
    if prefer_cs and cs_lines:
        for ln in cs_lines[:2]:
            chosen.append(DOMAIN_NOISE_RE.sub("", ln).strip())
        for ln in normal_lines[:1]:
            if ln not in chosen:
                chosen.append(ln)
    else:
        chosen = normal_lines[:3] if normal_lines else [DOMAIN_NOISE_RE.sub("", ln).strip() for ln in lines[:2]]
    out = []
    for ln in chosen:
        ln = re.sub(r"\s+", " ", ln).strip()
        if ln and ln not in out:
            out.append(ln)
    return out[:3]

def approximate_syllables(word: str) -> str | None:
    w = word.lower()
    if len(w) < 4 or not w.isalpha():
        return None
    # Simple readable hyphenation by vowel nuclei for phonics hints
    matches = list(VOWEL_GROUP_RE.finditer(w))
    if len(matches) <= 1:
        return None
    # Ignore silent trailing 'e'
    if w.endswith("e") and len(matches) >= 2 and matches[-1].end() == len(w) and matches[-1].group() == "e":
        matches = matches[:-1]
    if len(matches) <= 1:
        return None
    cuts = []
    for i in range(len(matches) - 1):
        end1 = matches[i].end()
        start2 = matches[i + 1].start()
        gap = start2 - end1
        if gap <= 1:
            cuts.append(end1)
        else:
            cuts.append(end1 + gap // 2)
    parts = []
    prev = 0
    for c in cuts:
        if c > prev:
            parts.append(w[prev:c])
            prev = c
    if prev < len(w):
        parts.append(w[prev:])
    return "·".join(parts) if len(parts) > 1 else None

def load_passage_index() -> dict[str, str]:
    """Map lowercase words appearing in Fountype's 62 original passages -> passageId."""
    if not PASSAGES_PATH.exists():
        return {}
    passages = json.loads(PASSAGES_PATH.read_text(encoding="utf-8"))
    word_to_pid: dict[str, str] = {}
    for pid, entry in passages.items():
        text = entry.get("text", "")
        for tok in re.findall(r"[a-zA-Z]{3,}", text):
            lw = tok.lower()
            if lw not in word_to_pid:
                word_to_pid[lw] = pid
    return word_to_pid

def query_entries(cur, sql: str, params=(), limit: int = 5000, prefer_cs: bool = False,
                  child_safe: bool = False, with_syllables: bool = False,
                  passage_map: dict[str, str] | None = None) -> list[dict]:
    rows = cur.execute(sql, params).fetchall()
    seen = set()
    result = []
    for word, phonetic, translation, bnc, frq in rows:
        if not word or not VALID_WORD_RE.match(word):
            continue
        lw = word.lower()
        if lw in seen:
            continue
        if child_safe and (lw in CHILD_BLOCKLIST or len(lw) > 12):
            continue
        trans = clean_translation(translation, prefer_cs=prefer_cs)
        if not trans:
            continue
        seen.add(lw)
        ph = clean_phonetic(phonetic)
        item = {
            "name": word,
            "trans": trans,
            "usphone": ph,
            "ukphone": ph,
        }
        if with_syllables:
            syl = approximate_syllables(word)
            if syl:
                item["syllables"] = syl
        if passage_map and lw in passage_map:
            item["passageId"] = passage_map[lw]
        result.append(item)
        if len(result) >= limit:
            break
    return result

def main():
    assert DB_PATH.exists(), f"Missing {DB_PATH}"
    conn = sqlite3.connect(str(DB_PATH))
    cur = conn.cursor()
    passage_map = load_passage_index()

    # Base SQL helper: prefer frequent, lowercase real English words with Chinese translation & phonetics
    base_filter = """
        word GLOB '[a-z]*'
        AND length(word) BETWEEN 2 AND 24
        AND translation IS NOT NULL AND translation != ''
        AND phonetic IS NOT NULL AND phonetic != ''
    """

    decks = [
        (
            "elementary_core.json",
            f"""SELECT word, phonetic, translation, bnc, frq FROM stardict
                WHERE {base_filter}
                  AND ((frq > 0 AND frq <= 1600) OR (bnc > 0 AND bnc <= 1500))
                  AND (collins >= 3 OR (' ' || COALESCE(tag,'') || ' ') LIKE '% zk %')
                ORDER BY COALESCE(NULLIF(frq, 0), 99999) ASC, COALESCE(NULLIF(bnc, 0), 99999) ASC""",
            1000, False, True, True, True
        ),
        (
            "primary_foundation.json",
            f"""SELECT word, phonetic, translation, bnc, frq FROM stardict
                WHERE {base_filter}
                  AND ((' ' || COALESCE(tag,'') || ' ') LIKE '% zk %' OR (frq > 0 AND frq <= 2200))
                  AND length(word) <= 11
                ORDER BY CASE WHEN (' ' || COALESCE(tag,'') || ' ') LIKE '% zk %' THEN 0 ELSE 1 END,
                         COALESCE(NULLIF(frq, 0), 99999) ASC""",
            1500, False, True, True, True
        ),
        (
            "junior_core.json",
            f"""SELECT word, phonetic, translation, bnc, frq FROM stardict
                WHERE {base_filter}
                  AND (' ' || COALESCE(tag,'') || ' ') LIKE '% zk %'
                ORDER BY COALESCE(NULLIF(frq, 0), 99999) ASC, word ASC""",
            2000, False, False, True, True
        ),
        (
            "senior_core.json",
            f"""SELECT word, phonetic, translation, bnc, frq FROM stardict
                WHERE {base_filter}
                  AND (' ' || COALESCE(tag,'') || ' ') LIKE '% gk %'
                ORDER BY COALESCE(NULLIF(frq, 0), 99999) ASC, word ASC""",
            3800, False, False, True, True
        ),
        (
            "general_3000.json",
            f"""SELECT word, phonetic, translation, bnc, frq FROM stardict
                WHERE {base_filter}
                  AND bnc > 0 AND bnc <= 4200
                ORDER BY bnc ASC""",
            3000, False, False, False, True
        ),
        (
            "general_5000.json",
            f"""SELECT word, phonetic, translation, bnc, frq FROM stardict
                WHERE {base_filter}
                  AND bnc > 0 AND bnc <= 6800
                ORDER BY bnc ASC""",
            5000, False, False, False, False
        ),
        (
            "university_basic.json",
            f"""SELECT word, phonetic, translation, bnc, frq FROM stardict
                WHERE {base_filter}
                  AND (' ' || COALESCE(tag,'') || ' ') LIKE '% cet4 %'
                ORDER BY COALESCE(NULLIF(frq, 0), 99999) ASC, word ASC""",
            4000, False, False, False, False
        ),
        (
            "university_advanced.json",
            f"""SELECT word, phonetic, translation, bnc, frq FROM stardict
                WHERE {base_filter}
                  AND (' ' || COALESCE(tag,'') || ' ') LIKE '% cet6 %'
                ORDER BY COALESCE(NULLIF(frq, 0), 99999) ASC, word ASC""",
            5500, False, False, False, False
        ),
        (
            "postgrad_core.json",
            f"""SELECT word, phonetic, translation, bnc, frq FROM stardict
                WHERE {base_filter}
                  AND (' ' || COALESCE(tag,'') || ' ') LIKE '% ky %'
                ORDER BY COALESCE(NULLIF(frq, 0), 99999) ASC, word ASC""",
            5000, False, False, False, False
        ),
        (
            "academic_a.json",
            f"""SELECT word, phonetic, translation, bnc, frq FROM stardict
                WHERE {base_filter}
                  AND (' ' || COALESCE(tag,'') || ' ') LIKE '% ielts %'
                ORDER BY COALESCE(NULLIF(frq, 0), 99999) ASC, word ASC""",
            5200, False, False, False, False
        ),
        (
            "academic_b.json",
            f"""SELECT word, phonetic, translation, bnc, frq FROM stardict
                WHERE {base_filter}
                  AND (' ' || COALESCE(tag,'') || ' ') LIKE '% toefl %'
                ORDER BY COALESCE(NULLIF(frq, 0), 99999) ASC, word ASC""",
            6500, False, False, False, False
        ),
        (
            "coder_mit.json",
            f"""SELECT word, phonetic, translation, bnc, frq FROM stardict
                WHERE {base_filter}
                  AND (translation LIKE '%[计]%' OR translation LIKE '%计算机%' OR translation LIKE '%算法%' OR translation LIKE '%编程%' OR translation LIKE '%网络%')
                  AND length(word) >= 3
                ORDER BY COALESCE(NULLIF(bnc, 0), 99999) ASC, word ASC""",
            1800, True, False, False, False
        ),
    ]

    # Remove legacy GPL-3.0 dictionary files & GPL license notice
    legacy_files = [
        "COPYING.txt", "NOTICE.md",
        "CET4_T.json", "CET6_T.json", "IELTS_3_T.json", "KaoYan_2024.json",
        "Oxford5000.json", "TOEFL_3_T.json", "coder.json",
        "pep_junior_7_9.json", "pep_primary_3_6.json", "pep_senior_1_11.json",
        "raz_graded_aa_g.json", "shenzhen_primary_1_6.json",
        "us_sight_words.json", "waiyan_primary_3_6.json", "word_power_roots.json"
    ]
    for lf in legacy_files:
        p = OUT_DIR / lf
        if p.exists():
            p.unlink()

    summary = []
    for filename, sql, limit, prefer_cs, child_safe, with_syl, link_passages in decks:
        items = query_entries(
            cur, sql, limit=limit, prefer_cs=prefer_cs,
            child_safe=child_safe, with_syllables=with_syl,
            passage_map=passage_map if link_passages else None
        )
        out_path = OUT_DIR / filename
        out_path.write_text(json.dumps(items, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
        kb = out_path.stat().st_size / 1024.0
        summary.append((filename, len(items), kb))
        print(f"Generated {filename:26s} -> {len(items):5d} words ({kb:6.1f} KB)")

    # Write clean MIT attribution & license file
    mit_text = LICENSE_SRC.read_text(encoding="utf-8") if LICENSE_SRC.exists() else ""
    attribution = f"""# Fountype Dictionary Data Licenses & Attributions

All bundled offline dictionary JSON files in this directory are generated cleanly
from the MIT-licensed **ECDICT** lexical database (https://github.com/skywind3000/ECDICT),
combined with Fountype's original contextual micro-stories (`passages.json`).

Zero GPL-3.0 datasets, zero third-party textbook assets, and zero third-party audio
recordings are distributed in this application bundle.

---

## ECDICT License (MIT)

{mit_text}
"""
    (OUT_DIR / "LICENSE_ATTRIBUTIONS.md").write_text(attribution, encoding="utf-8")
    print(f"\nTotal decks: {len(summary)} | Total words: {sum(x[1] for x in summary)} | Total size: {sum(x[2] for x in summary)/1024.0:.2f} MB")

if __name__ == "__main__":
    main()
