#!/usr/bin/env python3
"""Build the in-game glossary from script tooltips, character cards, and the timeline.

Entries use only wording already present in those materials. This script does not
add historical claims of its own.
"""

from __future__ import annotations

import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SRC = Path("/tmp/izumo-src")
CARDS = Path("/tmp/izumo-cards")
OUT = ROOT / "content" / "glossary.json"

# Aliases that the cards and timeline already use for the core cast.
CARD_ALIASES = {
    "c01": ["阿雾", "小七", "弥助", "鸦屋宗次", "黑田源三郎", "月影左近"],
    "c02": ["阿绀"],
    "c03": ["雪音"],
    "c04": ["阿萤"],
    "c05": ["阿穗"],
    "c06": ["尼子经久", "经久"],
    "c07": ["尼子晴久", "晴久"],
    "c08": ["尼子义久", "义久"],
    "c09": ["尼子胜久", "胜久"],
    "c10": ["山中鹿介", "鹿介", "山中幸盛"],
    "c11": ["毛利元就", "元就"],
    "c12": ["陶晴贤"],
}

# Child-safe card lines. Relationship and body notes stay out of the popup.
CARD_LINES = {
    "c01": "主角。人物卡所记化名随年代更换：1486–1515 小七 / 弥助，1520–1545 鸦屋宗次，1546–1566 黑田源三郎，1569–1578 月影左近。",
    "c02": "绀屋御内室・阿绀。人物卡写作：出云美保关盐铁富商德兵卫之妻。",
    "c03": "雪音。人物卡写作：主角贴身女忍，原出云钵屋众叛逃细作。",
    "c04": "阿萤。人物卡写作：雪音之女，1548年生。1569年起以成年影卫身份随行。",
    "c05": "阿穗。人物卡写作：尼子复国军随军医女，原吉田郡山城殉职督粮官之孙女。",
    "c06": "尼子经久。人物卡写作：尼子伊予守经久，出云守护代，后称十一国太守。1486年元旦借钵屋众夜袭月山富田城。",
    "c07": "尼子晴久。人物卡写作：尼子修理大夫晴久，八国太守，尼子家全盛之主。",
    "c08": "尼子义久。人物卡写作：尼子右卫门督义久，尼子家末代城主。",
    "c09": "尼子胜久。人物卡写作：尼子孙四郎胜久，新宫党遗孤，尼子复国军名义主君。",
    "c10": "山中鹿介（幸盛）。人物卡写作：月山富田城青年猛将，后为尼子复国军中的人物。",
    "c11": "毛利元就。人物卡写作：毛利陆奥守元就，安艺小领主，后称中国地方十国霸主。",
    "c12": "陶晴贤。人物卡写作：陶尾张守隆房 / 入道全姜晴贤，大内家权臣。",
}

EVENT_WORDS = ("之战", "之变", "元旦", "笼城", "开城", "切腹", "肃清", "猝死", "病逝", "败死")


def load_json(path: Path):
    return json.loads(path.read_text(encoding="utf-8"))


def kind_for(term: str, glossary_id: str) -> str:
    if any(word in term for word in EVENT_WORDS):
        return "事件"
    if glossary_id.startswith("person_"):
        return "人物"
    if glossary_id.startswith("place_") or term.endswith(("城", "湖", "关", "山", "凑", "港", "峠")):
        return "地点"
    if glossary_id.startswith("event_"):
        return "事件"
    return "词条"


def script_text() -> str:
    chunks = []
    for path in sorted(SRC.glob("*.json")):
        data = load_json(path)
        scene = (data.get("scenes") or [{}])[0]
        if scene.get("title"):
            chunks.append(str(scene.get("title")))
        for node in scene.get("nodes") or []:
            if isinstance(node, dict):
                chunks.append(str(node.get("text") or ""))
                chunks.append(str(node.get("prompt") or ""))
                chunks.append(str(node.get("speaker_name") or ""))
    return "\n".join(chunks)


def add_entry(entries: dict, entry_id: str, term: str, kind: str, body: str, voice: str, source: str) -> None:
    term = term.strip()
    body = body.strip()
    if term == "" or body == "":
        return
    current = entries.get(entry_id)
    if current and len(current.get("body", "")) >= len(body):
        if voice and not current.get("voice"):
            current["voice"] = voice
        return
    entries[entry_id] = {
        "id": entry_id,
        "term": term,
        "kind": kind,
        "body": body,
        "voice": voice.strip(),
        "source": source,
    }


def collect_tooltips(entries: dict) -> None:
    for path in sorted(SRC.glob("*.json")):
        data = load_json(path)
        scene = (data.get("scenes") or [{}])[0]
        for tip in scene.get("tooltips") or []:
            if not isinstance(tip, dict):
                continue
            gid = str(tip.get("glossary_id") or tip.get("id") or "").strip()
            term = str(tip.get("term") or "").strip()
            if gid == "" or term == "":
                continue
            historical = str(tip.get("historical_note") or tip.get("explanation") or tip.get("summary") or "").strip()
            voice = str(tip.get("protagonist_note") or "").strip()
            body = historical or voice
            if historical:
                kept_voice = voice
            else:
                kept_voice = ""
            add_entry(
                entries,
                gid,
                term,
                kind_for(term, gid),
                body,
                kept_voice,
                f"script:{path.stem}",
            )


def collect_cards(entries: dict) -> None:
    for key, line in CARD_LINES.items():
        card_path = CARDS / f"{key}.json"
        if not card_path.exists():
            continue
        card = load_json(card_path)
        name = str(card.get("name") or CARD_ALIASES[key][0])
        add_entry(entries, f"person_{key}", name, "人物", line, "", f"character_card:{card.get('character_id')}")


def collect_timeline(entries: dict, corpus: str) -> None:
    timeline = load_json(CARDS / "timeline.json")
    index = 1
    for act in timeline.get("acts") or []:
        for node in act.get("key_historical_nodes") or []:
            sentence = str(node).strip()
            if sentence == "":
                continue
            # Use a name already written in the timeline sentence, and only if the script uses it.
            candidates = re.findall(r"[\u4e00-\u9fff]{2,12}(?:之战|之变|城|湖|关)", sentence)
            term = ""
            for cand in candidates:
                if cand in corpus and len(cand) >= 2:
                    term = cand
                    break
            if term == "":
                continue
            entry_id = f"event_{index:02d}"
            index += 1
            add_entry(entries, entry_id, term, "事件", sentence, "", "world_timeline")


def build_terms(entries: dict, corpus: str) -> list[dict]:
    seen = {}
    for entry in entries.values():
        terms = [entry["term"]]
        if entry["id"].startswith("person_"):
            key = entry["id"].removeprefix("person_")
            terms.extend(CARD_ALIASES.get(key, []))
        # Parenthetical card names: 山中鹿介（幸盛）
        bare = re.sub(r"（.*?）", "", entry["term"]).strip()
        if bare:
            terms.append(bare)
        for term in terms:
            term = term.strip()
            if len(term) < 2 or term not in corpus:
                continue
            prev = seen.get(term)
            if prev is None or len(term) > len(prev):
                seen[term] = entry["id"]
    rows = [{"term": term, "id": entry_id} for term, entry_id in seen.items()]
    rows.sort(key=lambda row: (-len(row["term"]), row["term"]))
    return rows


def main() -> None:
    if not SRC.is_dir():
        raise SystemExit("missing /tmp/izumo-src")
    entries: dict = {}
    collect_tooltips(entries)
    collect_cards(entries)
    corpus = script_text()
    collect_timeline(entries, corpus)
    terms = build_terms(entries, corpus)
    OUT.write_text(
        json.dumps({"format": "izumo-glossary-1", "entries": entries, "terms": terms}, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )
    print(f"glossary entries {len(entries)}, markable terms {len(terms)}")


if __name__ == "__main__":
    main()
