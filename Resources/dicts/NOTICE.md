# Dictionary source and license

The dictionary datasets distributed in this directory were compared against
https://github.com/RealKai42/qwerty-learner/tree/master/public/dicts on 2026-10-12.
All seven are identical after JSON parsing and serialization:

- Oxford5000.json, CET4_T.json, CET6_T.json, KaoYan_2024.json, TOEFL_3_T.json,
  IELTS_3_T.json retain their upstream filenames.
- coder.json corresponds to upstream it-words.json (filename changed, data unchanged).
- pep_primary_3_6.json merges upstream PEPXiaoXue3_1_T.json through PEPXiaoXue6_2_T.json
  (8 volumes) enriched with bilingual example sentences from kajweb/dict, phonics syllables,
  and linked contextual passages.
- pep_junior_7_9.json merges upstream PEPChuZhong7_1 through PEPChuZhong9_1 (5 volumes)
  from kajweb/dict & Qwerty Learner with 100% bilingual example sentences, phonetics,
  syllables, and grade-level bilingual passages.
- pep_senior_1_11.json merges upstream PEPGaoZhong_1 through PEPGaoZhong_11 (11 volumes)
  from kajweb/dict & Qwerty Learner with 100% bilingual example sentences, phonetics,
  syllables, and volume-level bilingual passages.
- waiyan_primary_3_6.json merges upstream waiyan-xin-3-1.json through waiyan-xin-6-2.json
  (8 volumes) cleaned and enriched with phonetics, bilingual examples, and passages.
- raz_graded_aa_g.json merges upstream raz-AA.json through raz-G.json (8 levels) with
  cleaned child-friendly definitions, bilingual examples, and passages.
- us_sight_words.json compiles public educational Dolch (220 + 95 nouns), full Fry 1000 Instant Words,
  and child-safe US Elementary K–5 reading/core vocabulary (aligned with RAZ, Oxford 3000, KET, and
  4000 Essential English Words example sentences), enriched with phonetics, syllables, examples, and passages.
- word_power_roots.json organizes 1,727 classical Latin/Greek root-based words across 12 thematic units
  inspired by Word Power Made Easy, combining upstream GPL-3.0 lexical data (Merriam-Webster's Vocabulary
  Builder, word_roots1, Oxford 5000, GRE/SAT, kajweb/dict bilingual sentences, and 4000 Essential English
  Words sentences) with verified root annotations and original bilingual thematic passages.
- passages.json contains 62 original bilingual micro-stories shared across primary, middle/high school, kids, and etymology decks.

Copyright remains with the respective upstream authors and contributors.
Qwerty Learner distributes its repository under GNU GPL version 3; the license
is reproduced in COPYING.txt. This attribution does not imply endorsement by
Oxford, examination providers, or Qwerty Learner, or independently establish
rights to any third-party source material included upstream.

Machine-readable dictionary source files are served in this directory as JSON.

Pronunciation and online dictionary lookup use third-party Youdao services;
their availability and terms are independent of the bundled datasets.
