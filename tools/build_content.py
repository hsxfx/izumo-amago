#!/usr/bin/env python3
"""Import 《雾都暗蚀：绯烬共犯》 v2.2 RELEASE scenes into the ADV shell.

Dialogue, choice labels, and tooltip notes are copied from the source JSON.
This script does not rewrite the script text.
"""

from __future__ import annotations

import json
import re
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SRC = Path("/tmp/scarlet-src")
SCRIPT_DIR = SRC / "scripts"
CANDIDATE_DIR = SRC / "script-candidates"
ART_DIR = SRC / "art"
SPRITE_DIR = SRC / "sprites"
AUDIO_DIR = SRC / "audio"
OUT_SCENES = ROOT / "content" / "scenes"
ASSET_BG = ROOT / "assets" / "backgrounds"
ASSET_CG = ROOT / "assets" / "cgs"
ASSET_SPR = ROOT / "assets" / "sprites"
ASSET_AUDIO = ROOT / "assets" / "audio"

SOURCE_FOLDER = "《雾都暗蚀：绯烬共犯》（高自由度重构版 v2.2）"
SOURCE_FOLDER_ID = "1jk479e6iqeGYhyn9tqDqsv9C_np3EUft"
SOURCE_CREATED = "2026-12-22"

# Speaker ids used by the scarlet scripts, mapped to the transparent sprites.
SPEAKER_SPRITES = {
    "char_mc": "style_anchor_mc_hatted_v5_approved_sprite.png",
    "char_charlotte": "char_charlotte_hatted_v1_sprite.png",
    "char_joan": "char_joan_doctor_v1_sprite.png",
    "char_judith": "char_judith_salon_v1_sprite.png",
    "char_irene": "char_irene_opera_v1_sprite.png",
    "char_clara": "char_clara_parlor_v1_sprite.png",
    "char_mycroft": "char_mycroft_diogenes_v1_sprite.png",
    "char_moran": "char_moran_alley_v1_sprite.png",
    "char_lestrade": "char_lestrade_inspector_v1_sprite.png",
    "char_vance": "char_vance_salon_v1_sprite.png",
    "char_npc_harold": "char_harold_apothecary_v1_sprite.png",
    "char_harold": "char_harold_apothecary_v1_sprite.png",
}

SPEAKER_CODES = {
    "MEG": "char_mc",
    "MC": "char_mc",
    "CHAR_MC": "char_mc",
    "JUDITH": "char_judith",
    "CHARLOTTE": "char_charlotte",
    "HOLMES": "char_charlotte",
    "JOAN": "char_joan",
    "WATSON": "char_joan",
    "IRENE": "char_irene",
    "CLARA": "char_clara",
    "MYCROFT": "char_mycroft",
    "MORAN": "char_moran",
    "LESTRADE": "char_lestrade",
    "HAROLD": "char_npc_harold",
    "VANCE": "char_vance",
}

SPEAKER_NAMES = {
    "char_mc": "梅格·凯恩",
    "char_charlotte": "夏洛蒂·福尔摩斯",
    "char_joan": "琼",
    "char_judith": "朱迪丝·莫里亚蒂",
    "char_irene": "艾琳",
    "char_clara": "克拉拉",
    "char_mycroft": "迈克罗夫特",
    "char_moran": "莫兰",
    "char_lestrade": "雷斯垂德",
    "char_npc_harold": "老哈罗德",
    "char_harold": "老哈罗德",
    "char_vance": "万斯",
}

FORM_SPRITES = {
    "darkroom_hatless_petite": "calib_mc_hatless_v5_approved_sprite.png",
    "apothecary_hatted_petite": "style_anchor_mc_hatted_v5_approved_sprite.png",
    "apothecary_cap": "char_harold_apothecary_v1_sprite.png",
}

ROUTE_LABELS = {
    "R1": "夏洛蒂",
    "R2": "朱迪丝",
    "R3": "琼",
    "R4": "艾琳",
    "R5": "克拉拉",
    "R6": "迈克罗夫特",
}


def load_json(path: Path):
    return json.loads(path.read_text(encoding="utf-8"))


def scene_sort_key(scene_id: str) -> tuple:
    match = re.match(r"^([RV])(\d+)_S(\d+)$", scene_id)
    if not match:
        return (9, 0, 0, scene_id)
    kind = 0 if match.group(1) == "V" else 1
    return (kind, int(match.group(2)), int(match.group(3)), scene_id)


def clear_dir(path: Path) -> None:
    if path.exists():
        shutil.rmtree(path)
    path.mkdir(parents=True, exist_ok=True)


def copy_art() -> None:
    clear_dir(ASSET_BG)
    clear_dir(ASSET_CG)
    clear_dir(ASSET_SPR)
    if not ART_DIR.exists():
        raise SystemExit(f"missing art {ART_DIR}")
    for path in sorted(ART_DIR.iterdir()):
        if not path.is_file():
            continue
        name = path.name
        lower = name.lower()
        if "cg" in lower or lower.startswith("cg"):
            shutil.copy2(path, ASSET_CG / name)
        else:
            shutil.copy2(path, ASSET_BG / name)
    if not SPRITE_DIR.exists():
        raise SystemExit(f"missing sprites {SPRITE_DIR}")
    for path in sorted(SPRITE_DIR.glob("*.png")):
        shutil.copy2(path, ASSET_SPR / path.name)


def copy_audio() -> None:
    if ASSET_AUDIO.exists():
        shutil.rmtree(ASSET_AUDIO)
    for folder in ("bgm", "ui", "sfx", "amb"):
        dest = ASSET_AUDIO / folder
        dest.mkdir(parents=True, exist_ok=True)
        src = AUDIO_DIR / folder
        if not src.exists():
            continue
        for path in sorted(src.iterdir()):
            if path.is_file() and path.suffix.lower() in {".ogg", ".mp3", ".wav"}:
                shutil.copy2(path, dest / path.name)


def normalize_key(value: str) -> str:
    stem = Path(value).stem if value else ""
    stem = re.sub(r"^ART_\d+_", "", stem, flags=re.I)
    return re.sub(r"[^a-z0-9]+", "", stem.lower())


def background_table() -> dict[str, str]:
    table: dict[str, str] = {}
    for folder, prefix in ((ASSET_BG, "res://assets/backgrounds"), (ASSET_CG, "res://assets/cgs")):
        if not folder.exists():
            continue
        for path in sorted(folder.iterdir()):
            if path.suffix.lower() not in {".jpg", ".jpeg", ".png", ".webp"}:
                continue
            res = f"{prefix}/{path.name}"
            table[path.name] = res
            table[path.stem] = res
            table[normalize_key(path.name)] = res
    return table


PLACE_WORDS = (
    "whitechapel", "baker", "221b", "scotland", "yard", "thames", "dover",
    "dartmoor", "reichenbach", "opera", "diogenes", "moriarty", "salon",
    "mayfair", "paddington", "whitehall", "victoria", "greenwich", "rotherhithe",
    "southwark", "cellar", "apothecary", "wharf", "clinic", "church", "tavern",
    "warehouse", "station", "bridge", "meiringen", "vauxhall", "charing",
)


def place_tokens(value: str) -> set[str]:
    raw = re.sub(r"^ART_\d+_", "", Path(value).stem if value else "", flags=re.I)
    parts = re.split(r"[^A-Za-z0-9]+", raw.lower())
    return {part for part in parts if part in PLACE_WORDS or len(part) >= 5}


def resolve_background(bg_id: str, location: str, table: dict[str, str], notes: list) -> str:
    if bg_id:
        for key in (bg_id, Path(bg_id).stem, normalize_key(bg_id)):
            if key in table:
                return table[key]
    wanted = place_tokens(bg_id) | place_tokens(location)
    # Chinese place names in the location line.
    location_map = {
        "白教堂": "whitechapel",
        "贝克": "baker",
        "苏格兰": "scotland",
        "泰晤士": "thames",
        "多佛": "dover",
        "达特": "dartmoor",
        "莱辛": "reichenbach",
        "歌剧": "opera",
        "第欧根尼": "diogenes",
        "莫里亚蒂": "moriarty",
        "沙龙": "salon",
        "暗室": "cellar",
        "药房": "apothecary",
        "码头": "wharf",
        "格林威治": "greenwich",
        "罗瑟": "rotherhithe",
        "德特福德": "deptford",
        "查令": "charing",
        "白厅": "whitehall",
        "威斯敏斯特": "westminster",
        "南岸": "south",
        "船坞": "dock",
        "煤栈": "warehouse",
        "仓库": "warehouse",
        "电报": "telegraph",
        "月台": "platform",
        "车站": "station",
        "诊所": "clinic",
        "教堂": "church",
        "酒馆": "tavern",
        "桥": "bridge",
        "涵洞": "culvert",
        "闸": "lock",
        "地窖": "cellar",
        "书房": "study",
        "客厅": "parlor",
        "档案": "archive",
        "法庭": "court",
        "港口": "harbor",
        "船舱": "cabin",
        "头等舱": "cabin",
        "车厢": "carriage",
        "巷": "alley",
    }
    for word, token in location_map.items():
        if word in (location or "") or word in (bg_id or ""):
            wanted.add(token)
    best = ""
    best_score = 0
    seen_paths = set()
    for key, path in table.items():
        if path in seen_paths or "/backgrounds/" not in path:
            continue
        seen_paths.add(path)
        name = Path(path).name.lower()
        if name.startswith("char_") or "_char_" in name:
            continue
        score = len(wanted & place_tokens(Path(path).name))
        if score > best_score:
            best = path
            best_score = score
    if best and best_score > 0:
        notes.append(
            {
                "requested": bg_id or location,
                "used": Path(best).name,
                "reason": "matched a delivered plate by place name",
            }
        )
        return best
    notes.append(
        {
            "requested": bg_id or location,
            "used": "",
            "reason": "no delivered plate for this script background id",
        }
    )
    return ""


def canonical_speaker(raw: str) -> str:
    text = (raw or "").strip()
    if text == "" or text == "null":
        return ""
    if text in SPEAKER_SPRITES or text in SPEAKER_NAMES:
        return text
    code = SPEAKER_CODES.get(text.upper())
    if code:
        return code
    if text.startswith("char_"):
        return text
    return text


def sprite_for(speaker_id: str, form_id: str) -> str:
    if form_id and form_id in FORM_SPRITES:
        return FORM_SPRITES[form_id]
    return SPEAKER_SPRITES.get(canonical_speaker(speaker_id), "")


def drive_created() -> dict[str, str]:
    inventory = SRC / "live-inventory.json"
    if not inventory.exists():
        return {}
    data = load_json(inventory)
    created = {}
    for rows in (data.get("groups") or {}).values():
        for row in rows:
            created[str(row.get("id") or "")] = str(row.get("created") or "")
    return created


def choose_script(scene_id: str) -> Path:
    primary = SCRIPT_DIR / f"{scene_id}.json"
    candidates = sorted(CANDIDATE_DIR.glob(f"{scene_id}__*.json"))
    if not candidates:
        if not primary.exists():
            raise SystemExit(f"missing script {scene_id}")
        return primary
    created = drive_created()
    loaded = []
    for path in candidates:
        file_id = path.stem.split("__", 1)[-1]
        loaded.append((path, load_json(path), created.get(file_id, "")))
    released = [row for row in loaded if str(row[1].get("status") or "") == "RELEASED"]
    pool = released or loaded
    # V02 duplicates are later revisions. Route S17/S18 pairs were left
    # unresolved by the source index, so keep the earlier upload unless only
    # one copy is RELEASED.
    if scene_id.startswith("V"):
        pool.sort(key=lambda row: row[2], reverse=True)
    else:
        pool.sort(key=lambda row: row[2])
    return pool[0][0]


def unwrap(volume: dict) -> dict:
    scenes = volume.get("scenes") or []
    if scenes and isinstance(scenes[0], dict) and scenes[0].get("nodes"):
        scene = dict(scenes[0])
        scene.setdefault("scene_id", volume.get("scene_id"))
        scene.setdefault("title", volume.get("title"))
        scene.setdefault("tooltips", volume.get("tooltips") or scene.get("tooltips") or [])
        if not scene.get("meta") and isinstance(volume.get("meta"), dict):
            scene["meta"] = volume["meta"]
        if not scene.get("location"):
            scene["location"] = volume.get("location") or ""
        return scene
    return volume


def choice_text(option: dict) -> str:
    text = option.get("text")
    if text:
        return str(text)
    return str(option.get("label") or "")


def normalize_scene(volume: dict, source_path: Path, next_scene: str, bg_table: dict, notes: list) -> dict:
    scene = unwrap(volume)
    meta = scene.get("meta") or {}
    location = str(meta.get("location") or scene.get("location") or volume.get("location") or "")
    bg_id = str(meta.get("bg_asset_id") or scene.get("bg_asset_id") or volume.get("bg_asset_id") or "")
    if location == "":
        location = str(scene.get("title") or volume.get("title") or "")
    bg_path = resolve_background(bg_id, location, bg_table, notes)
    raw_nodes = scene.get("nodes") or []
    ids = [str(node.get("node_id") or node.get("id") or "") for node in raw_nodes]
    nodes = []
    for index, src in enumerate(raw_nodes):
        nid = str(src.get("node_id") or src.get("id") or "")
        kind = str(src.get("type") or "narration")
        explicit_next = src.get("next_node_id")
        if explicit_next:
            nxt = str(explicit_next)
        elif kind == "choice":
            nxt = ""
        elif index + 1 < len(ids):
            nxt = ids[index + 1]
        else:
            nxt = ""
        speaker_raw = str(src.get("speaker_id") or src.get("speaker") or src.get("actor_id") or "")
        speaker_id = canonical_speaker(speaker_raw)
        speaker_name = str(src.get("speaker_name") or "")
        if speaker_name == "null":
            speaker_name = ""
        if speaker_name == "" and speaker_raw and any("\u4e00" <= ch <= "\u9fff" for ch in speaker_raw):
            speaker_name = speaker_raw
        if speaker_name == "":
            speaker_name = SPEAKER_NAMES.get(speaker_id, "")
        form_id = str(src.get("form_id") or "")
        text = str(src.get("text") or "")
        choices = []
        raw_choices = src.get("options") or src.get("choices") or []
        if kind == "choice" or raw_choices:
            kind = "choice"
            text = str(src.get("prompt") or text)
            speaker_id = ""
            speaker_name = ""
            for opt in raw_choices:
                if not isinstance(opt, dict):
                    continue
                choices.append(
                    {
                        "text": choice_text(opt),
                        "next": str(opt.get("next_node_id") or opt.get("next") or ""),
                        "effects": opt.get("effects") or [],
                        "conditions": opt.get("conditions") or [],
                    }
                )
            nxt = ""
        presentation = kind
        if kind in ("inner_thought", "thought", "monologue"):
            presentation = "monologue"
        elif kind in ("action", "cg_trigger", "narration", "choice"):
            presentation = "narration" if kind != "choice" else "choice"
            if kind == "action":
                speaker_id = ""
                speaker_name = ""
        elif kind == "dialogue":
            presentation = "dialogue"
        sprite_file = sprite_for(speaker_id or str(src.get("actor_id") or ""), form_id)
        sprite = Path(sprite_file).stem if sprite_file else ""
        nodes.append(
            {
                "id": nid,
                "type": presentation,
                "speaker": speaker_id if presentation in ("dialogue", "monologue") else "",
                "speaker_name": speaker_name if presentation in ("dialogue", "monologue") else "",
                "text": text,
                "next": nxt,
                "background": bg_id if bg_id else "stage",
                "background_path": bg_path,
                "location": location,
                "sprites": [sprite] if sprite else [],
                "choices": choices,
                "source_form": form_id,
            }
        )
    entry = str(
        volume.get("entry_node_id")
        or scene.get("entry_node_id")
        or scene.get("start_node_id")
        or (nodes[0]["id"] if nodes else "")
    )
    return {
        "format": "fog-holmes-normalized-1",
        "work_id": "fog_scarlet_v22",
        "schema_version_source": str(volume.get("schema_version") or "4.4"),
        "scene_id": str(scene.get("scene_id") or volume.get("scene_id") or ""),
        "volume_id": str(volume.get("volume_id") or ""),
        "title": str(scene.get("title") or volume.get("title") or ""),
        "source_file": source_path.name,
        "source_folder_id": SOURCE_FOLDER_ID,
        "entry": entry,
        "default_background": bg_path,
        "prev_scene": None,
        "next_scene": next_scene or None,
        "historical_date": str(meta.get("time") or scene.get("time_window") or ""),
        "location": location,
        "bgm_id": str(meta.get("bgm_id") or scene.get("bgm_id") or ""),
        "tooltips": scene.get("tooltips") or [],
        "nodes": nodes,
    }


def play_order(scene_ids: list[str]) -> list[str]:
    volumes = sorted([sid for sid in scene_ids if sid.startswith("V")], key=scene_sort_key)
    routes = sorted([sid for sid in scene_ids if sid.startswith("R")], key=scene_sort_key)
    return volumes + routes


def next_links(ordered: list[str]) -> dict[str, str]:
    links = {}
    volumes = [sid for sid in ordered if sid.startswith("V")]
    for index, sid in enumerate(volumes):
        if index + 1 < len(volumes):
            links[sid] = volumes[index + 1]
        else:
            links[sid] = "ROUTE_SELECT"
    for route in ("R1", "R2", "R3", "R4", "R5", "R6"):
        rows = [sid for sid in ordered if sid.startswith(route + "_")]
        for index, sid in enumerate(rows):
            links[sid] = rows[index + 1] if index + 1 < len(rows) else ""
    return links


def main() -> None:
    copy_art()
    copy_audio()
    bg_table = background_table()
    sprite_paths = {
        path.stem: f"res://assets/sprites/{path.name}"
        for path in sorted(ASSET_SPR.glob("*.png"))
    }
    for speaker, filename in SPEAKER_SPRITES.items():
        stem = Path(filename).stem
        if stem in sprite_paths:
            sprite_paths[speaker] = sprite_paths[stem]
            sprite_paths[filename] = sprite_paths[stem]
    for form, filename in FORM_SPRITES.items():
        stem = Path(filename).stem
        if stem in sprite_paths:
            sprite_paths[form] = sprite_paths[stem]

    scene_ids = sorted(
        {path.stem for path in SCRIPT_DIR.glob("*.json")}
        | {path.name.split("__", 1)[0] for path in CANDIDATE_DIR.glob("*.json")},
        key=scene_sort_key,
    )
    if not scene_ids:
        raise SystemExit("no scarlet scripts downloaded")

    chosen = {}
    for scene_id in scene_ids:
        chosen[scene_id] = choose_script(scene_id)

    ordered = play_order(scene_ids)
    links = next_links(ordered)
    OUT_SCENES.mkdir(parents=True, exist_ok=True)
    for old in OUT_SCENES.glob("*.json"):
        old.unlink()

    notes: list = []
    catalog_scenes = []
    glossary_tips = []
    missing_bg = 0
    last_bg = ""
    last_group = ""
    for index, scene_id in enumerate(ordered):
        path = chosen[scene_id]
        volume = load_json(path)
        packed = normalize_scene(volume, path, links.get(scene_id, ""), bg_table, notes)
        group = scene_id.split("_", 1)[0]
        if not packed["default_background"] and last_bg and group == last_group:
            packed["default_background"] = last_bg
            for node in packed["nodes"]:
                if not node.get("background_path"):
                    node["background_path"] = last_bg
            notes.append(
                {
                    "requested": packed["scene_id"],
                    "used": Path(last_bg).name,
                    "reason": "scene has no plate of its own; kept the previous scene plate",
                }
            )
        if packed["default_background"]:
            last_bg = packed["default_background"]
            last_group = group
        if index > 0 and packed["scene_id"].startswith(ordered[index - 1][:2]):
            packed["prev_scene"] = ordered[index - 1]
        if not packed["default_background"]:
            missing_bg += 1
        out = OUT_SCENES / f"{packed['scene_id']}.json"
        out.write_text(json.dumps(packed, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        catalog_scenes.append(
            {
                "scene_id": packed["scene_id"],
                "title": packed["title"],
                "volume_id": packed["volume_id"],
                "path": f"res://content/scenes/{packed['scene_id']}.json",
                "next_scene": packed["next_scene"],
            }
        )
        for tip in packed["tooltips"]:
            if isinstance(tip, dict) and tip.get("term"):
                glossary_tips.append({**tip, "scene_id": packed["scene_id"]})

    uniq = []
    seen = set()
    for note in notes:
        key = (note.get("requested"), note.get("used"), note.get("reason"))
        if key in seen:
            continue
        seen.add(key)
        uniq.append(note)

    routes = []
    for route, label in ROUTE_LABELS.items():
        start = next((sid for sid in ordered if sid.startswith(route + "_")), "")
        if start:
            routes.append({"id": route, "label": label, "start_scene": start})

    resolve = {
        "format": "fog-holmes-resolve-1",
        "source_folder": SOURCE_FOLDER,
        "source_folder_id": SOURCE_FOLDER_ID,
        "source_created": SOURCE_CREATED,
        "backgrounds": bg_table,
        "sprites": {key: {"path": path} for key, path in sprite_paths.items()},
        "speaker_aliases": {},
        "background_notes": uniq,
        "missing_background_scenes": missing_bg,
    }
    (ROOT / "content" / "resolve.json").write_text(
        json.dumps(resolve, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    catalog = {
        "format": "fog-holmes-catalog-1",
        "source_folder": SOURCE_FOLDER,
        "scene_count": len(catalog_scenes),
        "start_scene": "V01_S01",
        "routes": routes,
        "scenes": catalog_scenes,
    }
    (ROOT / "content" / "catalog.json").write_text(
        json.dumps(catalog, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    (ROOT / "content" / "tooltips.json").write_text(
        json.dumps(glossary_tips, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    print(
        f"scenes {len(catalog_scenes)} sprites {len(list(ASSET_SPR.glob('*.png')))} "
        f"bg notes {len(uniq)} missing bg {missing_bg}"
    )


if __name__ == "__main__":
    main()
