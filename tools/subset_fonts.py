#!/usr/bin/env python3
"""Subset Noto CJK faces to the characters this game actually draws."""

from __future__ import annotations

import json
from pathlib import Path

from fontTools.subset import Options, Subsetter
from fontTools.ttLib import TTCollection

ROOT = Path(__file__).resolve().parents[1]
SRC = Path("/tmp/fog-src/scripts")
OUT = ROOT / "fonts"

FACES = {
    "HolmesSans-Regular.ttf": ("/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc", 2),
    "HolmesSans-Bold.ttf": ("/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc", 2),
    "HolmesSerif-Regular.ttf": ("/usr/share/fonts/opentype/noto/NotoSerifCJK-Regular.ttc", 2),
}


def collect_chars() -> str:
    chars = set("　，。、；：？！「」『』【】《》（）—…·・ー～￥○●※→←↑↓")
    chars.update("开始说明自动跳过隐藏回看标题语速慢中快雾都暗蚀福尔摩斯的共犯一八八一年伦敦")
    chars.update("点击或按空格先显示全文再进入下一句标出的词可以点开或悬停查看词条开在对话框上方")
    chars.update("人物地点事件词条札记出处剧本账本关闭")
    for path in SRC.glob("*.json"):
        data = json.loads(path.read_text(encoding="utf-8"))
        for scene in data.get("scenes") or []:
            chars.update(str(scene.get("title") or ""))
            meta = scene.get("meta") or {}
            chars.update(str(meta.get("location") or ""))
            chars.update(str(meta.get("time") or ""))
            for node in scene.get("nodes") or []:
                if not isinstance(node, dict):
                    continue
                for key in ("text", "prompt", "speaker_name", "title"):
                    chars.update(str(node.get(key) or ""))
                for choice in node.get("choices") or node.get("options") or []:
                    if isinstance(choice, dict):
                        chars.update(str(choice.get("text") or choice.get("label") or ""))
            for tip in scene.get("tooltips") or []:
                if isinstance(tip, dict):
                    chars.update(str(tip.get("term") or ""))
                    chars.update(str(tip.get("historical_note") or ""))
                    chars.update(str(tip.get("protagonist_note") or ""))
    glossary = ROOT / "content" / "glossary.json"
    if glossary.exists():
        chars.update(glossary.read_text(encoding="utf-8"))
    # Keep ASCII and common punctuation even if a string missed them.
    chars.update(chr(c) for c in range(0x20, 0x7F))
    return "".join(sorted(chars))


def subset(src: str, index: int, dest: Path, text: str) -> None:
    collection = TTCollection(src)
    font = collection.fonts[index]
    options = Options()
    options.layout_features = ["*"]
    options.name_IDs = ["*"]
    options.notdef_outline = True
    options.recommended_glyphs = True
    subsetter = Subsetter(options=options)
    subsetter.populate(text=text)
    subsetter.subset(font)
    dest.parent.mkdir(parents=True, exist_ok=True)
    font.save(dest)
    print(f"{dest.name}: {dest.stat().st_size} bytes")


def main() -> None:
    text = collect_chars()
    print("characters", len(text))
    for name, (src, index) in FACES.items():
        subset(src, index, OUT / name, text)


if __name__ == "__main__":
    main()
