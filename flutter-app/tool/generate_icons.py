# /// script
# requires-python = ">=3.11"
# dependencies = ["resvg-py==0.5.0", "pillow==13.0.0"]
# ///
"""Run with uv run tool/generate_icons.py from flutter-app."""

import io
import json
from pathlib import Path
from xml.etree import ElementTree as ET

import resvg_py
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "assets/icons/powder-meter.svg"
ANDROID = ROOT / "android/app/src/main/res"
IOS = ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset"
WEB = ROOT / "web"
SVG = SOURCE.read_text()


def render(target, size, coverage=1.0, *, opaque=False):
    """Rasterize directly from the master, averaging subpixels for small icons."""
    scale = 4 if size <= 512 else 2
    canvas = size * scale
    edge = round(canvas * coverage)
    offset = (canvas - edge) // 2
    png = resvg_py.svg_to_bytes(
        svg_string=SVG, width=edge, height=edge, skip_system_fonts=True
    )
    image = Image.new("RGBA", (canvas, canvas))
    image.paste(Image.open(io.BytesIO(png)), (offset, offset))
    if opaque:
        background = Image.new("RGB", image.size, "white")
        background.paste(image, mask=image.getchannel("A"))
        image = background
    image.resize((size, size), Image.Resampling.BOX).save(target)


def notification_icon():
    # Use the same geometry as a white alpha mask for Android to tint.
    root = ET.fromstring(SVG)
    paths = root.findall("{http://www.w3.org/2000/svg}path")
    if len(paths) != 1 or root.get("viewBox") != "0 0 48 48":
        raise ValueError("Expected one stroked path in a 48-unit square")
    path = paths[0].attrib
    return f'''<?xml version="1.0" encoding="utf-8"?>
<!-- Generated from assets/icons/powder-meter.svg by tool/generate_icons.py -->
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp"
    android:viewportWidth="56" android:viewportHeight="56">
    <group android:translateX="4" android:translateY="4">
        <path
            android:strokeColor="#FFFFFFFF"
            android:strokeWidth="{path["stroke-width"]}"
            android:strokeLineCap="{path["stroke-linecap"]}"
            android:strokeLineJoin="{path["stroke-linejoin"]}"
            android:pathData="{" ".join(path["d"].split())}" />
    </group>
</vector>
'''


def main():
    (ANDROID / "drawable/ic_notification_snowflake.xml").write_text(notification_icon())
    for density, scale in {
        "mdpi": 1,
        "hdpi": 1.5,
        "xhdpi": 2,
        "xxhdpi": 3,
        "xxxhdpi": 4,
    }.items():
        render(ANDROID / f"mipmap-{density}/ic_launcher.png", int(48 * scale), 0.9)
        # Android crops the 108 dp foreground. Stay within its central 66 dp.
        render(
            ANDROID / f"drawable-{density}/ic_launcher_foreground.png",
            int(108 * scale),
            62 / 108,
        )

    catalog = json.loads((IOS / "Contents.json").read_text())
    for entry in catalog["images"]:
        points = float(entry["size"].split("x")[0])
        pixels = round(points * int(entry["scale"].removesuffix("x")))
        render(IOS / entry["filename"], pixels, 0.78, opaque=True)

    render(WEB / "favicon.png", 48)
    render(WEB / "icons/apple-touch-icon.png", 180, 0.78, opaque=True)
    for size in (192, 512):
        render(WEB / f"icons/Icon-{size}.png", size)
        render(WEB / f"icons/Icon-maskable-{size}.png", size, 0.76, opaque=True)


if __name__ == "__main__":
    main()
