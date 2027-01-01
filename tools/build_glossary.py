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

# People, places, and landmark events from 00_核心设定与总纲 and the canon cases.
OUTLINE = [
    ("吉迪恩·克劳", "人物", "本作主角。伦敦底层出身的跑腿人，左手有旧伤，常年戴磨损的黑皮手套。主线以他的第一人称「我」展开。"),
    ("夏洛蒂·福尔摩斯", "人物", "贝克街221B的侦探。外出查案戴深灰猎鹿帽。公开案件的结论仍按柯南·道尔原著的对应篇章呈现。"),
    ("琼·H·华生", "人物", "医生，与夏洛蒂同住221B。公开版探案记录由她执笔。外出时戴朴素的维多利亚圆帽。"),
    ("朱迪丝·莫里亚蒂", "人物", "莫里亚蒂一方的核心人物。前期戴暗紫黑纱礼帽。莱辛巴赫对决按原著归还给福尔摩斯与莫里亚蒂。"),
    ("艾琳·艾德勒", "人物", "歌剧演员与情报掮客。公开场合戴黑羽酒红宽檐礼帽。"),
    ("克拉拉·雷斯垂德", "人物", "苏格兰场警长雷斯垂德之女，本作原创人物。家规要求她戴蕾丝束带软帽。"),
    ("迈克罗夫特·福尔摩斯", "人物", "夏洛蒂的兄长，第欧根尼俱乐部的掌权者。原著男性，本作保持男性。"),
    ("雷斯垂德", "人物", "苏格兰场警长。杀警案的调查者，也是克拉拉的父亲。"),
    ("莫兰上校", "人物", "塞巴斯蒂安·莫兰，莫里亚蒂组织的头号枪手。原著男性，本作保持男性。"),
    ("贝克街", "地点", "伦敦马里波恩的街道。221B是福尔摩斯故事里侦探的寓所。"),
    ("221B", "地点", "贝克街221B，夏洛蒂与华生的寓所。"),
    ("白教堂", "地点", "伦敦东区。1888年开膛手杰克案发生于此一带，本案开篇的烟馆也在这里。"),
    ("苏格兰场", "地点", "伦敦大都会警察总部的通称。"),
    ("第欧根尼俱乐部", "地点", "伦敦 Pall Mall 一带的俱乐部。柯南·道尔笔下迈克罗夫特·福尔摩斯常在此处。"),
    ("达特穆尔", "地点", "德文郡的高沼。柯南·道尔《巴斯克维尔的猎犬》的主要舞台。"),
    ("莱辛巴赫瀑布", "地点", "瑞士迈林根附近的瀑布。1891年《最后一案》中福尔摩斯与莫里亚蒂在此对决。"),
    ("皇家歌剧院", "地点", "伦敦的歌剧院。《波西米亚丑闻》里艾琳·艾德勒与舞台有关。"),
    ("血字的研究", "事件", "柯南·道尔1887年发表的第一部福尔摩斯长篇。劳里斯顿花园街命案是其中的公开案件。"),
    ("四签名", "事件", "柯南·道尔1890年发表的福尔摩斯长篇。"),
    ("波西米亚丑闻", "事件", "1891年《冒险史》首篇。艾琳·艾德勒在此登场。"),
    ("巴斯克维尔的猎犬", "事件", "柯南·道尔1901至1902年连载的福尔摩斯长篇，舞台在达特穆尔。"),
    ("恐怖谷", "事件", "柯南·道尔1914至1915年发表的福尔摩斯长篇。"),
    ("最后一案", "事件", "1893年发表的短篇。福尔摩斯与莫里亚蒂在莱辛巴赫瀑布对决，福尔摩斯一度被写成身亡。"),
    ("空屋", "事件", "1903年发表的短篇。福尔摩斯在《最后一案》之后返回伦敦。"),
    ("开膛手杰克", "事件", "1888年伦敦白教堂一带未破的连续杀人案。时间上紧挨本作开篇的1881年之后。"),
    ("1881年", "事件", "《血字的研究》故事开始的年份。华生与福尔摩斯在这一年于伦敦相遇。"),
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
