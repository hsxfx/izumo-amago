#!/usr/bin/env python3
"""Generate UI placeholders only: launcher icons. No character art."""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "placeholder"
FONT_CANDIDATES = [
    ROOT / "fonts" / "NotoSansSC-Regular.subset.ttf",
    Path("/tmp/fog-holmes-dl/NotoSansSC-Regular.ttf"),
    Path("/usr/share/fonts/truetype/wqy/wqy-microhei.ttc"),
]


def font(size: int) -> ImageFont.ImageFont:
    for path in FONT_CANDIDATES:
        if path.exists():
            try:
                return ImageFont.truetype(str(path), size=size)
            except OSError:
                continue
    return ImageFont.load_default()


def paint_icon(size: int) -> Image.Image:
    img = Image.new("RGBA", (size, size), (14, 16, 22, 255))
    draw = ImageDraw.Draw(img)
    m = int(size * 0.08)
    draw.rounded_rectangle(
        (m, m, size - m, size - m),
        radius=int(size * 0.12),
        fill=(28, 24, 22, 255),
        outline=(196, 68, 48, 255),
        width=max(4, size // 48),
    )
    f = font(int(size * 0.28))
    text = "雾"
    bbox = draw.textbbox((0, 0), text, font=f)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    draw.text(((size - tw) / 2, (size - th) / 2 - size * 0.04), text, font=f, fill=(236, 220, 186, 255))
    return img


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    paint_icon(256).save(OUT / "icon_256.png", "PNG")
    paint_icon(192).save(OUT / "icon_192.png", "PNG")
    paint_icon(432).save(OUT / "icon_432.png", "PNG")
    print("wrote icons to", OUT)


if __name__ == "__main__":
    main()
