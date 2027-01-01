#!/usr/bin/env python3
"""Normalize downloaded Holmes volumes into playable ADV scenes.

Dialogue, choices, and tooltips are copied from the source JSON. This script
does not rewrite the script text.
"""

from __future__ import annotations

import json
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SRC = Path("/tmp/fog-src")
MANIFEST = SRC / "download-manifest.json"
OUT_SCENES = ROOT / "content" / "scenes"
ASSET_BG = ROOT / "assets" / "backgrounds"
ASSET_CG = ROOT / "assets" / "cgs"
ASSET_PROP = ROOT / "assets" / "props"
ASSET_SPR = ROOT / "assets" / "sprites"

# Script background ids that do not share a filename with a delivered plate.
# The mapped file is a delivered picture of that place or the nearest delivered
# plate. The note is written into resolve.json.
BG_ALIASES = {
    "BG_whitechapel_opium_den": "BG_whitechapel_opium_den.jpg",
    "BG_221b_study_dim": "BG_221b_study_dim.jpg",
    "BG_baker_street_fog_night": "BG_baker_street_fog_night.jpg",
    "BG_rainy_alley_crime": "BG_rainy_alley_crime.jpg",
    "BG_scotland_yard_office": "BG_scotland_yard_office.jpg",
    "BG_royal_opera_backstage": "BG_royal_opera_backstage.jpg",
    "BG_lestrade_manor_study": "BG_lestrade_manor_study.jpg",
    "BG_dartmoor_bog_fog": "BG_dartmoor_bog_fog.jpg",
    "BG_diogenes_club_hall": "BG_diogenes_club_hall.jpg",
    "BG_moriarty_math_salon": "BG_moriarty_math_salon.jpg",
    "BG_reichenbach_falls_storm": "BG_reichenbach_falls_storm.jpg",
    "BG_crow_cellar_sanctum": "BG_crow_cellar_sanctum.jpg",
}

# Keyword fallbacks used only when a script id has no delivered plate.
BG_FALLBACKS = [
    (("whitechapel", "opium", "白教堂", "烟馆"), "BG_whitechapel_opium_den.jpg"),
    (("221b", "baker", "贝克"), "BG_221b_study_dim.jpg"),
    (("alley", "rain", "拱廊", "雨巷"), "BG_rainy_alley_crime.jpg"),
    (("yard", "scotland", "苏格兰"), "BG_scotland_yard_office.jpg"),
    (("opera", "歌剧"), "BG_royal_opera_backstage.jpg"),
    (("lestrade", "雷斯垂德"), "BG_lestrade_manor_study.jpg"),
    (("dartmoor", "达特", "沼泽"), "BG_dartmoor_bog_fog.jpg"),
    (("diogenes", "第欧根尼"), "BG_diogenes_club_hall.jpg"),
    (("moriarty", "莫里亚蒂", "salon", "沙龙"), "BG_moriarty_math_salon.jpg"),
    (("reichenbach", "莱辛巴赫", "falls", "瀑布"), "BG_reichenbach_falls_storm.jpg"),
    (("cellar", "暗室", "地下室"), "BG_crow_cellar_sanctum.jpg"),
    (("street", "fog", "雾", "night"), "BG_baker_street_fog_night.jpg"),
]


def load_json(path: Path):
    return json.loads(path.read_text(encoding="utf-8"))


def copy_assets() -> None:
    pairs = [
        (SRC / "backgrounds", ASSET_BG),
        (SRC / "cgs", ASSET_CG),
        (SRC / "props", ASSET_PROP),
        (SRC / "sprites", ASSET_SPR),
    ]
    for src, dest in pairs:
        dest.mkdir(parents=True, exist_ok=True)
        if not src.exists():
            continue
        for path in src.iterdir():
            if path.is_file():
                shutil.copy2(path, dest / path.name)


def delivered_backgrounds() -> dict[str, str]:
    table = {}
    if ASSET_BG.exists():
        for path in sorted(ASSET_BG.iterdir()):
            if path.suffix.lower() in {".jpg", ".jpeg", ".png", ".webp"}:
                table[path.stem] = f"res://assets/backgrounds/{path.name}"
                table[path.name] = f"res://assets/backgrounds/{path.name}"
    if ASSET_CG.exists():
        for path in sorted(ASSET_CG.iterdir()):
            if path.suffix.lower() in {".jpg", ".jpeg", ".png", ".webp"}:
                table[path.stem] = f"res://assets/cgs/{path.name}"
                table[path.name] = f"res://assets/cgs/{path.name}"
    return table


def delivered_sprites() -> dict[str, str]:
    table = {}
    if not ASSET_SPR.exists():
        return table
    for path in sorted(ASSET_SPR.iterdir()):
        if path.suffix.lower() == ".png":
            table[path.stem] = f"res://assets/sprites/{path.name}"
    return table


def resolve_background(bg_id: str, location: str, delivered: dict[str, str], notes: list) -> str:
    if not bg_id:
        bg_id = ""
    stem = bg_id[:-4] if bg_id.lower().endswith((".jpg", ".png")) else bg_id
    if stem in delivered:
        return delivered[stem]
    alias = BG_ALIASES.get(stem)
    if alias and Path(alias).stem in delivered:
        return delivered[Path(alias).stem]
    blob = f"{stem} {location}".lower()
    for keys, filename in BG_FALLBACKS:
        if any(key.lower() in blob for key in keys):
            plate = Path(filename).stem
            if plate in delivered:
                notes.append(
                    {
                        "requested": stem or location,
                        "used": filename,
                        "reason": "no delivered plate for this script background id",
                    }
                )
                return delivered[plate]
    # Last resort: a delivered fog street, recorded as not the requested place.
    fallback = "BG_baker_street_fog_night"
    if fallback in delivered:
        notes.append(
            {
                "requested": stem or location,
                "used": fallback + ".jpg",
                "reason": "no closer delivered plate",
            }
        )
        return delivered[fallback]
    return ""


def nearest_sprite(portrait_id: str, sprites: dict[str, str]) -> str:
    if not portrait_id:
        return ""
    if portrait_id in sprites:
        return portrait_id
    # Prefer the same character and form, then any expression of that character.
    parts = portrait_id.split("_")
    if len(parts) < 3:
        return ""
    prefix = "_".join(parts[:-1])
    for key in sprites:
        if key.startswith(prefix + "_"):
            return key
    char = "_".join(parts[:2])
    for key in sprites:
        if key.startswith(char + "_"):
            return key
    return ""


def volume_order(manifest: dict) -> list[dict]:
    return list(manifest["scripts"])


def normalize_scene(
    scene: dict,
    volume: dict,
    source_name: str,
    source_id: str,
    next_scene: str,
    delivered_bg: dict[str, str],
    sprites: dict[str, str],
    notes: list,
) -> dict:
    meta = scene.get("meta") or {}
    location = str(meta.get("location") or "")
    bg_id = str(meta.get("bg_asset_id") or "")
    bg_path = resolve_background(bg_id, location, delivered_bg, notes)
    raw_nodes = scene.get("nodes") or []
    nodes = []
    ids = [str(n.get("node_id") or "") for n in raw_nodes]
    for index, src in enumerate(raw_nodes):
        nid = str(src.get("node_id") or "")
        kind = str(src.get("type") or "narration")
        explicit_next = str(src.get("next_node_id") or "")
        if explicit_next:
            nxt = explicit_next
        elif index + 1 < len(ids):
            nxt = ids[index + 1]
        else:
            nxt = ""
        portrait = str(src.get("portrait_asset_id") or "")
        sprite = nearest_sprite(portrait, sprites)
        node_bg = bg_id
        node_bg_path = bg_path
        if kind == "cg_trigger":
            cg_id = str(src.get("cg_asset_id") or "")
            if cg_id and cg_id in delivered_bg:
                node_bg = cg_id
                node_bg_path = delivered_bg[cg_id]
            else:
                notes.append(
                    {
                        "requested": cg_id,
                        "used": bg_id,
                        "reason": "event CG missing; scene background kept",
                    }
                )
        speaker = str(src.get("speaker_id") or "")
        speaker_name = str(src.get("speaker_name") or "")
        text = str(src.get("text") or "")
        choices = []
        if kind == "choice":
            text = str(src.get("prompt") or text)
            speaker = ""
            speaker_name = ""
            for opt in src.get("options") or []:
                choices.append(
                    {
                        "text": str(opt.get("text") or ""),
                        "next": str(opt.get("next_node_id") or ""),
                        "effects": opt.get("effects") or [],
                        "conditions": opt.get("conditions") or [],
                    }
                )
            nxt = ""
        presentation_type = kind
        if kind in ("inner_thought",):
            presentation_type = "monologue"
        elif kind in ("action", "cg_trigger", "narration"):
            presentation_type = "narration"
            if kind == "action" and speaker_name:
                # Stage direction stays narration; the portrait still shows.
                speaker = ""
                speaker_name = ""
        elif kind == "dialogue":
            presentation_type = "dialogue"
        nodes.append(
            {
                "id": nid,
                "type": presentation_type,
                "speaker": speaker if presentation_type in ("dialogue", "monologue") else "",
                "speaker_name": speaker_name if presentation_type in ("dialogue", "monologue") else "",
                "text": text,
                "next": nxt,
                "background": node_bg,
                "background_path": node_bg_path,
                "location": location,
                "sprites": [sprite] if sprite else [],
                "choices": choices,
                "source_portrait": portrait,
            }
        )
    return {
        "format": "fog-holmes-normalized-1",
        "work_id": "fog_holmes",
        "schema_version_source": str(volume.get("schema_version") or "4.2"),
        "scene_id": str(scene.get("scene_id") or ""),
        "volume_id": str(volume.get("volume_id") or ""),
        "title": str(scene.get("title") or ""),
        "source_file": source_name,
        "source_drive_id": source_id,
        "source_folder_id": "1wcW4C62Sd5qhmkUmOo660ZCr1Vmh7B6Y",
        "entry": nodes[0]["id"] if nodes else "",
        "default_background": bg_path,
        "prev_scene": None,
        "next_scene": next_scene or None,
        "historical_date": str(meta.get("time") or ""),
        "location": location,
        "bgm_id": str(meta.get("bgm_id") or ""),
        "tooltips": scene.get("tooltips") or [],
        "nodes": _rejoin_open_branches(nodes, raw_nodes),
    }


def _rejoin_open_branches(nodes: list, raw_nodes: list) -> list:
    """Keep one choice branch from falling through into the next option.

    Some volumes leave the last line of a branch without next_node_id. Those
    lines sit immediately before the next option in the file, so a sequential
    link would play every branch. Send that line to the rejoin instead.
    Dialogue text is left unchanged.
    """
    ids = [str(n.get("id") or "") for n in nodes]
    index = {nid: i for i, nid in enumerate(ids)}
    by_raw = {str(n.get("node_id") or ""): n for n in raw_nodes}
    for raw in raw_nodes:
        if str(raw.get("type") or "") != "choice":
            continue
        choice_id = str(raw.get("node_id") or "")
        starts = []
        for opt in raw.get("options") or []:
            sid = str(opt.get("next_node_id") or "")
            if sid in index:
                starts.append(index[sid])
        starts.sort()
        if len(starts) < 2:
            continue
        rejoin = _branch_rejoin(ids, choice_id, starts)
        if rejoin == "":
            continue
        for start_i, next_start in zip(starts, starts[1:]):
            terminal = nodes[next_start - 1]
            raw_terminal = by_raw.get(str(terminal.get("id") or ""), {})
            if str(raw_terminal.get("next_node_id") or ""):
                continue
            if str(terminal.get("next") or "") == ids[next_start]:
                terminal["next"] = rejoin
    return nodes


def _branch_rejoin(ids: list, choice_id: str, starts: list) -> str:
    last = starts[-1]
    cursor = last
    while cursor < len(ids) and choice_id and ids[cursor].startswith(choice_id):
        cursor += 1
    if cursor < len(ids) and cursor > last:
        return ids[cursor]
    if cursor >= len(ids) and cursor > last:
        return ""
    return ""


def main() -> None:
    manifest = load_json(MANIFEST)
    copy_assets()
    delivered_bg = delivered_backgrounds()
    sprites = delivered_sprites()
    OUT_SCENES.mkdir(parents=True, exist_ok=True)
    for old in OUT_SCENES.glob("*.json"):
        old.unlink()

    volumes = []
    for row in volume_order(manifest):
        path = SRC / "scripts" / row["name"]
        if not path.exists():
            raise SystemExit(f"missing script {path}")
        volumes.append((row, load_json(path)))

    flat = []
    for row, volume in volumes:
        for scene in volume.get("scenes") or []:
            flat.append((row, volume, scene))

    notes: list = []
    catalog_scenes = []
    glossary_tips = []
    for index, (row, volume, scene) in enumerate(flat):
        next_id = ""
        if index + 1 < len(flat):
            next_id = str(flat[index + 1][2].get("scene_id") or "")
        packed = normalize_scene(
            scene,
            volume,
            row["name"],
            row["id"],
            next_id,
            delivered_bg,
            sprites,
            notes,
        )
        if index > 0:
            packed["prev_scene"] = str(flat[index - 1][2].get("scene_id") or "")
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

    # Unique background substitutions.
    uniq = []
    seen = set()
    for note in notes:
        key = (note.get("requested"), note.get("used"), note.get("reason"))
        if key in seen:
            continue
        seen.add(key)
        uniq.append(note)

    bg_table = {}
    for key, path in delivered_bg.items():
        bg_table[key] = path
    for alias, filename in BG_ALIASES.items():
        stem = Path(filename).stem
        if stem in delivered_bg:
            bg_table[alias] = delivered_bg[stem]

    resolve = {
        "format": "fog-holmes-resolve-1",
        "source_folder": "《雾都暗蚀：福尔摩斯的共犯》",
        "source_folder_id": "1wcW4C62Sd5qhmkUmOo660ZCr1Vmh7B6Y",
        "backgrounds": bg_table,
        "sprites": {key: {"path": path} for key, path in sprites.items()},
        "speaker_aliases": {},
        "background_notes": uniq,
    }
    (ROOT / "content" / "resolve.json").write_text(
        json.dumps(resolve, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    catalog = {
        "format": "fog-holmes-catalog-1",
        "scene_count": len(catalog_scenes),
        "volume_count": len(volumes),
        "scenes": catalog_scenes,
    }
    (ROOT / "content" / "catalog.json").write_text(
        json.dumps(catalog, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    (ROOT / "content" / "tooltips.json").write_text(
        json.dumps(glossary_tips, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    print(f"scenes {len(catalog_scenes)} volumes {len(volumes)} sprites {len(sprites)} bg notes {len(uniq)}")


if __name__ == "__main__":
    main()
