#!/usr/bin/env python3
"""Build the in-text glossary from script tooltips and the locked outline.

Tooltip wording is copied from the downloaded scripts. Outline entries are
short identifications of people, places, and landmark events named there.
"""

from __future__ import annotations

import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TIPS = ROOT / "content" / "tooltips.json"
OUT = ROOT / "content" / "glossary.json"

# Short identifications for names that recur in the scarlet script.
# Tooltip notes from the scenes stay the primary glossary source.
OUTLINE = [
    ("梅格·凯恩", "人物", "本作主角。白教堂一带的跑腿人，故事以她的第一人称「我」展开。"),
    ("夏洛蒂·福尔摩斯", "人物", "贝克街221B的侦探。绯烬共犯六条路线之一通向她的终局。"),
    ("琼", "人物", "医生。六条路线之一通向她的终局。"),
    ("朱迪丝·莫里亚蒂", "人物", "莫里亚蒂一方的核心人物。六条路线之一通向她的终局。"),
    ("艾琳", "人物", "六条路线之一通向她的终局。"),
    ("克拉拉", "人物", "六条路线之一通向她的终局。"),
    ("迈克罗夫特", "人物", "六条路线之一通向他的终局。"),
    ("老哈罗德", "人物", "白教堂后巷药房的店主。开篇在他的药房后间。"),
    ("贝克街", "地点", "伦敦马里波恩的街道。221B是福尔摩斯故事里侦探的寓所。"),
    ("221B", "地点", "贝克街221B。"),
    ("白教堂", "地点", "伦敦东区。开篇的药房后巷在这里。"),
]


def slug(term: str) -> str:
    raw = re.sub(r"\s+", "_", term.strip())
    raw = re.sub(r"[^\w\u4e00-\u9fff]+", "", raw)
    return raw or "term"


def main() -> None:
    tips = json.loads(TIPS.read_text(encoding="utf-8")) if TIPS.exists() else []
    entries = {}
    terms = []
    seen = set()

    def add(term: str, kind: str, body: str, voice: str, source: str) -> None:
        term = term.strip()
        if len(term) < 2 or term in seen:
            return
        seen.add(term)
        entry_id = "G_%s" % slug(term)
        # Keep ids unique if slug collides.
        base = entry_id
        n = 2
        while entry_id in entries:
            entry_id = f"{base}_{n}"
            n += 1
        entries[entry_id] = {
            "id": entry_id,
            "term": term,
            "kind": kind,
            "body": body,
            "voice": voice,
            "source": source,
        }
        terms.append({"term": term, "id": entry_id})

    for tip in tips:
        term = str(tip.get("term") or "").strip()
        note = str(tip.get("protagonist_note") or "").strip()
        category = str(tip.get("category") or "词条")
        scene_id = str(tip.get("scene_id") or "")
        if not term or not note:
            continue
        add(term, category, note, note, f"script:{scene_id}")

    for term, kind, body in OUTLINE:
        add(term, kind, body, "", "outline:00_核心设定与总纲")

    # Longer terms first so 夏洛蒂·福尔摩斯 wins over a shorter overlap.
    terms.sort(key=lambda row: len(row["term"]), reverse=True)
    payload = {
        "format": "fog-holmes-glossary-1",
        "entries": entries,
        "terms": terms,
    }
    OUT.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"glossary entries {len(entries)}")


if __name__ == "__main__":
    main()
