#!/usr/bin/env python3
"""Normalize downloaded Izumo scripts and write runtime lookup tables.

Source text is copied from the downloaded RELEASE/json files. This script does
not invent dialogue.
"""

from __future__ import annotations

import json
import os
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
IMPORT = Path("/cursor/stores/self/internal/izumo-import")
SRC = Path(os.environ.get("IZUMO_SRC", "/tmp/izumo-src"))
OUT_SCENES = ROOT / "content" / "scenes"

# Nearby scenes named in the handoff. They are not the missing places.
STANDIN_FILES = {
    "L06": ["BG_L32_T01.png", "BG_L44_T01.png"],
    "L07": ["BG_L29_T01.png", "BG_L50_T01.png"],
    "L08": ["BG_L33_T01.png", "BG_L56_T01.png"],
}

# Place words that identify a real delivered picture of that place.
PLACE_HINTS = {
    "L06": ["ITSUKUSHIMA", "MIYAJIMA"],
    "L07": ["KOZUKI", "上月"],
    "L08": ["FUBEYAMA", "布部"],
    "KOZUKI": ["KOZUKI", "上月"],
    "MIKI": ["MIKI", "三木"],
    "AKO": ["AKO", "赤穂", "赤穗"],
    "TOTTORI": ["TOTTORI", "鸟取", "鳥取"],
    "TAKAMATSU": ["TAKAMATSU", "高松"],
    "HAKATA": ["HAKATA", "博多"],
    "OSAKA": ["OSAKA", "大坂", "大阪"],
    "ODAWARA": ["ODAWARA", "小田原"],
    "YAMAZAKI": ["YAMAZAKI", "山崎"],
    "SHIZUGATAKE": ["SHIZUGATAKE", "贱岳", "賤ヶ岳"],
    "KIZUGAWA": ["KIZUGAWA", "木津川"],
    "INABA": ["INABA", "因幡"],
    "ITSUKUSHIMA": ["ITSUKUSHIMA", "严岛", "嚴島"],
}


def load_json(path: Path):
    return json.loads(path.read_text(encoding="utf-8"))


def text_or_none(value):
    if value is None:
        return None
    text = str(value)
    if text in ("", "null", "<null>"):
        return None
    return text


def first_text(*values):
    for value in values:
        text = text_or_none(value)
        if text:
            return text
    return None


def node_next(node: dict):
    return first_text(node.get("next"), node.get("next_node_id"), node.get("next_node"))


def choice_list(node: dict):
    raw = node.get("choices")
    if not isinstance(raw, list):
        raw = node.get("options")
    if not isinstance(raw, list):
        return []
    out = []
    for item in raw:
        if not isinstance(item, dict):
            continue
        effects = item.get("effects")
        if not isinstance(effects, dict):
            effects = {}
            if item.get("set_flags") is not None:
                effects["set_flags"] = item.get("set_flags")
            elif item.get("flags") is not None:
                effects["set_flags"] = item.get("flags")
        elif "set_flags" not in effects and isinstance(item.get("set_flags"), dict):
            effects = dict(effects)
            effects["set_flags"] = item.get("set_flags")
        out.append(
            {
                "id": first_text(item.get("choice_id"), item.get("option_id")),
                "text": first_text(item.get("text"), item.get("label")) or "",
                "next": node_next(item),
                "effects": effects,
                "conditions": item.get("conditions"),
            }
        )
    return out


def normalize_scene(source: dict, index_row: dict) -> dict:
    scenes = source.get("scenes") if isinstance(source.get("scenes"), list) else []
    body = scenes[0] if scenes and isinstance(scenes[0], dict) else source
    nodes_in = body.get("nodes") if isinstance(body.get("nodes"), list) else []
    default_bg = first_text(
        body.get("bg"),
        body.get("bg_asset"),
        body.get("background"),
        source.get("bg"),
        source.get("bg_asset"),
        source.get("background"),
    )
    entry = first_text(body.get("entry_node"), source.get("entry_node"))
    if not entry and nodes_in:
        entry = first_text(nodes_in[0].get("node_id"))
    nodes = []
    for raw in nodes_in:
        if not isinstance(raw, dict):
            continue
        nid = first_text(raw.get("node_id"), raw.get("id"))
        if not nid:
            continue
        kind = first_text(raw.get("type")) or "narration"
        node = {
            "id": nid,
            "type": kind,
            "speaker": text_or_none(raw.get("speaker")),
            "speaker_name": text_or_none(raw.get("speaker_name")),
            "text": raw.get("text") if isinstance(raw.get("text"), str) else "",
            "next": node_next(raw),
            "background": first_text(raw.get("bg"), raw.get("background"), default_bg),
            "sprites": raw.get("sprites") if isinstance(raw.get("sprites"), list) else [],
            "location": first_text(raw.get("location"), body.get("location"), source.get("location")),
        }
        if kind == "choice":
            node["prompt"] = first_text(raw.get("prompt"), raw.get("text")) or ""
            node["text"] = node["prompt"]
            node["choice_group"] = first_text(raw.get("choice_group"), raw.get("gate_id"))
            node["choices"] = choice_list(raw)
        if kind == "branch":
            node["text"] = ""
            node["branch"] = {
                "flag": first_text(raw.get("condition_flag"), (raw.get("branch") or {}).get("flag")),
                "cases": raw.get("cases") if isinstance(raw.get("cases"), dict) else (raw.get("branch") or {}).get("cases") or {},
                "default": first_text(raw.get("default"), (raw.get("branch") or {}).get("default")),
            }
        nodes.append(node)
    return {
        "format": "izumo-adv-normalized-1",
        "work_id": source.get("work_id") or "izumo_akujin",
        "schema_version_source": str(source.get("schema_version") or "4.5"),
        "scene_id": index_row["scene_id"],
        "volume_id": index_row.get("volume_id"),
        "title": first_text(source.get("title"), body.get("title"), index_row.get("title")) or index_row["scene_id"],
        "source_file": index_row.get("file"),
        "source_drive_id": index_row.get("drive_id"),
        "source_folder_id": "1qPdTyNR7nokZ6Ka8GDy15cXlQNK4sG_Y",
        "entry": entry,
        "default_background": default_bg,
        "prev_scene": first_text(source.get("prev_scene_ref"), body.get("prev_scene_ref"), index_row.get("prev_scene")),
        "next_scene": first_text(source.get("next_scene_hook"), body.get("next_scene_hook"), index_row.get("next_scene")),
        "historical_date": first_text(source.get("historical_date"), body.get("historical_date")),
        "protagonist_apparent_age": source.get("protagonist_apparent_age", body.get("protagonist_apparent_age")),
        "nodes": nodes,
    }


def bg_files() -> list[dict]:
    folder = ROOT / "assets" / "backgrounds"
    registry = {row.get("file"): row for row in load_json(IMPORT / "background-map.json").get("registry", [])}
    rows = []
    for path in sorted(folder.iterdir()):
        if path.suffix.lower() not in {".png", ".jpg", ".jpeg", ".webp"}:
            continue
        meta = registry.get(path.name, {})
        rows.append(
            {
                "file": path.name,
                "path": f"res://assets/backgrounds/{path.name}",
                "stem": path.stem,
                "title": meta.get("title") or "",
                "asset_id": meta.get("asset_id") or path.stem,
            }
        )
    return rows


def tokens(text: str) -> set[str]:
    return {part for part in re.split(r"[^A-Za-z0-9\u4e00-\u9fff]+", text.upper()) if len(part) >= 2}


def location_code(script_id: str, location: str | None) -> str | None:
    for blob in (script_id or "", location or ""):
        match = re.search(r"(?:BG_)?L(\d{2})", blob.upper())
        if match:
            return f"L{match.group(1)}"
    return None


def score_file(script_id: str, location: str | None, row: dict) -> int:
    want = tokens(f"{script_id} {location or ''}")
    have = tokens(f"{row['stem']} {row['title']} {row['asset_id']}")
    return len(want & have)


def closer_place_files(script_id: str, location: str | None, files: list[dict]) -> list[dict]:
    blob = f"{script_id} {location or ''}".upper()
    hints = []
    loc = location_code(script_id, location)
    if loc in PLACE_HINTS:
        hints.extend(PLACE_HINTS[loc])
    for key, words in PLACE_HINTS.items():
        if key in blob or any(word.upper() in blob for word in words):
            hints.extend(words)
    if not hints:
        return []
    found = []
    for row in files:
        hay = f"{row['stem']} {row['title']} {row['asset_id']}".upper()
        if any(hint.upper() in hay for hint in hints):
            # Ledger titles for L32/L44/L29/L50/L33/L56 mention nearby scenes.
            # Those files are stand-ins, not closer depictions of the missing place.
            if row["file"] in {name for names in STANDIN_FILES.values() for name in names}:
                continue
            found.append(row)
    return found


def resolve_background(script_id: str, location: str | None, volume: str | None, files: list[dict], mapped: dict) -> dict:
    if not script_id:
        return {"file": None, "path": "", "kind": "none", "note": ""}
    by_name = {row["file"]: row for row in files}
    by_stem = {row["stem"]: row for row in files}
    by_asset = {row["asset_id"]: row for row in files}
    if script_id in by_stem:
        row = by_stem[script_id]
        return {"file": row["file"], "path": row["path"], "kind": "exact", "note": ""}
    if script_id in by_asset:
        row = by_asset[script_id]
        return {"file": row["file"], "path": row["path"], "kind": "asset", "note": ""}
    mapped_row = mapped.get(script_id) or {}
    mapped_file = mapped_row.get("file")
    if mapped_file and mapped_file in by_name and mapped_row.get("status") != "unresolved":
        row = by_name[mapped_file]
        return {"file": row["file"], "path": row["path"], "kind": mapped_row.get("status") or "mapped", "note": ""}

    loc = location_code(script_id, location)
    same_location = []
    if loc:
        prefix = f"BG_{loc}"
        same_location = [row for row in files if row["stem"] == prefix or row["stem"].startswith(prefix + "_") or row["file"].startswith(prefix + "_") or row["file"].startswith(prefix + ".")]
        # BG_L10_kozuki... startswith BG_L10
        same_location = [row for row in files if row["file"].startswith(f"BG_{loc}_") or row["stem"] == f"BG_{loc}"]

    closer = closer_place_files(script_id, location, files)
    pool = closer or same_location
    note = ""
    kind = "location"
    if loc in STANDIN_FILES and not closer and not same_location:
        pool = [by_name[name] for name in STANDIN_FILES[loc] if name in by_name]
        kind = "standin"
        note = (
            f"{loc} has no delivered background. "
            "Used a nearby scene only because nothing closer exists. "
            "This picture is not the missing place."
        )
    elif closer and not same_location:
        kind = "place"
        note = f"No {loc or 'location'} file. Used the closest delivered picture of the same place."
        if any(score_file(script_id, location, row) >= 2 for row in closer):
            note = f"{script_id} has no exact file. Used the closest delivered picture whose name matches this place."
    elif not pool and volume:
        pool = [row for row in files if row["file"].startswith(f"BG_{volume}_")]
        kind = "volume"
        note = f"No same-location file for {script_id}. Used the closest picture from {volume}."
    if not pool:
        # Last resort: any file sharing a place token, otherwise the opening castle plate.
        scored = sorted(files, key=lambda row: score_file(script_id, location, row), reverse=True)
        if scored and score_file(script_id, location, scored[0]) > 0:
            pool = [scored[0]]
            kind = "token"
            note = f"No same-location file for {script_id}. Used the closest filename match."
        else:
            fallback = by_name.get("BG_L01_gassantoda_snowy_night_r01.jpg") or files[0]
            return {
                "file": fallback["file"],
                "path": fallback["path"],
                "kind": "default",
                "note": f"No closer background for {script_id}. Held the opening castle plate.",
            }
    pool = sorted(pool, key=lambda row: (score_file(script_id, location, row), row["file"]), reverse=True)
    chosen = pool[0]
    if not note and kind == "location":
        note = f"{script_id} has no file. Used the same-location background {chosen['file']}."
    return {"file": chosen["file"], "path": chosen["path"], "kind": kind, "note": note}


def sprite_table() -> dict:
    sprite_map = load_json(IMPORT / "sprite-map.json")
    clean = IMPORT / "sprites-clean"
    table = {}
    for row in sprite_map.get("script_sprite_ids", []):
        sid = row.get("script_sprite_id")
        filename = row.get("file")
        if not sid:
            continue
        if row.get("status") == "no_sprite" or not filename:
            table[sid] = {"path": "", "status": row.get("status") or "no_sprite", "character_id": row.get("character_id")}
            continue
        # C01 F01 still shows a green hair-tie fringe in both the original and
        # the current clean pass. Keep the C01 sheets already in the game until
        # the replacement lands, and do not ship that fringe.
        if filename.startswith("C01_protagonist__F01"):
            table[sid] = {
                "path": "res://assets/sprites/C01_protagonist__F04__P01__E01__r02.png",
                "status": "held_for_clean_replacement",
                "character_id": row.get("character_id"),
                "cleaned": False,
                "note": "F01 still has a green hair-tie fringe. Using the current C01 sheet until the replacement lands.",
            }
            continue
        use_clean = clean.is_dir() and (clean / filename).is_file() and not filename.startswith("C01_")
        table[sid] = {
            "path": f"res://assets/sprites/{filename}",
            "status": row.get("status"),
            "character_id": row.get("character_id"),
            "cleaned": use_clean,
            "note": row.get("note") or "",
        }
    aliases = {}
    for row in sprite_map.get("speaker_aliases", []):
        aliases[row.get("script_speaker")] = row.get("canonical_id")
    return {"sprites": table, "aliases": aliases}


def main() -> int:
    index = load_json(IMPORT / "scene-index.json")
    bg_map = load_json(IMPORT / "background-map.json")
    mapped = {row["script_id"]: row for row in bg_map.get("script_ids", [])}
    files = bg_files()
    if len(files) < 90:
        print(f"expected 90 backgrounds, found {len(files)}", file=sys.stderr)
        return 1
    OUT_SCENES.mkdir(parents=True, exist_ok=True)
    catalog = []
    missing = []
    bg_notes = {}
    resolved_bg = {}
    for row in index["scenes"]:
        sid = row["scene_id"]
        src_path = SRC / f"{sid}.json"
        if not src_path.is_file():
            missing.append(sid)
            continue
        source = load_json(src_path)
        scene = normalize_scene(source, row)
        # Confirm downloaded text survived normalization.
        src_nodes = ((source.get("scenes") or [{}])[0]).get("nodes") or []
        src_text = {n.get("node_id"): n.get("text") for n in src_nodes if isinstance(n, dict)}
        for node in scene["nodes"]:
            original = src_text.get(node["id"])
            if isinstance(original, str) and node["type"] != "choice" and node["text"] != original:
                raise SystemExit(f"text changed in {sid} {node['id']}")
            bg_id = node.get("background") or ""
            if bg_id and bg_id not in resolved_bg:
                resolved_bg[bg_id] = resolve_background(bg_id, node.get("location"), scene.get("volume_id"), files, mapped)
                if resolved_bg[bg_id]["kind"] not in {"exact", "asset", "mapped", "filename_stem", "registry_asset", "exact_file"}:
                    bg_notes[bg_id] = resolved_bg[bg_id]
            node["background_path"] = resolved_bg.get(bg_id, {}).get("path", "")
        (OUT_SCENES / f"{sid}.json").write_text(json.dumps(scene, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
        catalog.append(
            {
                "scene_id": sid,
                "volume_id": scene.get("volume_id"),
                "title": scene.get("title"),
                "path": f"res://content/scenes/{sid}.json",
                "next_scene": scene.get("next_scene"),
                "node_count": len(scene["nodes"]),
            }
        )
    sprites = sprite_table()
    (ROOT / "content" / "catalog.json").write_text(
        json.dumps({"format": "izumo-catalog-1", "scene_count": len(catalog), "scenes": catalog}, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )
    (ROOT / "content" / "resolve.json").write_text(
        json.dumps(
            {
                "backgrounds": {key: value["path"] for key, value in resolved_bg.items()},
                "background_notes": bg_notes,
                "sprites": sprites["sprites"],
                "speaker_aliases": sprites["aliases"],
            },
            ensure_ascii=False,
            indent=2,
        ),
        encoding="utf-8",
    )
    print(f"normalized {len(catalog)} scenes, missing {len(missing)}, background notes {len(bg_notes)}")
    if missing:
        print("missing:", ",".join(missing[:20]), ("..." if len(missing) > 20 else ""))
        return 2
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
