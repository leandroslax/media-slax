#!/usr/bin/env python3
"""Generate Media.Slax logo, favicon and PWA icons from the Slax mark."""
from __future__ import annotations
import base64
import json
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent
MARK = ROOT / "slax-mark.png"
PUBLIC = ROOT.parent / "postiz-source" / "apps" / "frontend" / "public"
OUT = PUBLIC / "media-slax"
FONT = "/System/Library/Fonts/Supplemental/Arial Bold.ttf"
BG = "#0B0B12"
ACCENT = "#A78BFA"
MARK_IMG = Image.open(MARK).convert("RGBA")


def fit_center(canvas: Image.Image, image: Image.Image, fraction: float) -> None:
    width, height = image.size
    max_w, max_h = canvas.width * fraction, canvas.height * fraction
    scale = min(max_w / width, max_h / height)
    resized = image.resize((round(width * scale), round(height * scale)), Image.Resampling.LANCZOS)
    canvas.alpha_composite(resized, ((canvas.width - resized.width) // 2, (canvas.height - resized.height) // 2))


def icon(size: int, fraction: float, background: str | None = None) -> Image.Image:
    im = Image.new("RGBA", (size, size), background or (0, 0, 0, 0))
    fit_center(im, MARK_IMG, fraction)
    return im


def wordmark_png(width: int = 920, height: int = 250, light: bool = False) -> Image.Image:
    im = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    mark_h = int(height * 0.82)
    mark_w = round(MARK_IMG.width * mark_h / MARK_IMG.height)
    mark = MARK_IMG.resize((mark_w, mark_h), Image.Resampling.LANCZOS)
    im.alpha_composite(mark, (max(0, 18), (height - mark_h) // 2))
    draw = ImageDraw.Draw(im)
    font = ImageFont.truetype(FONT, 104)
    media_color = "#111827" if light else "#FFFFFF"
    acc_color = "#6D28D9" if light else ACCENT
    x = mark_w + 50
    y = int(height * 0.20)
    draw.text((x, y), "Media", font=font, fill=media_color)
    media_w = draw.textlength("Media", font=font)
    draw.text((x + media_w, y), ".Slax", font=font, fill=acc_color)
    return im


def make_svg() -> str:
    # A compact SVG lockup that references the mark via an <image> and the wordmark as text.
    b64 = base64.b64encode(MARK.read_bytes()).decode()
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="920" height="250" viewBox="0 0 920 250" role="img" aria-label="Media.Slax">
  <image x="18" y="18" width="200" height="206" href="data:image/png;base64,{b64}" preserveAspectRatio="xMidYMid meet"/>
  <text x="245" y="158" font-family="'Plus Jakarta Sans', 'Helvetica Neue', Arial, sans-serif" font-size="104" font-weight="700" fill="#FFFFFF">Media<tspan fill="{ACCENT}">.Slax</tspan></text>
</svg>
'''


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    # The canonical mark
    MARK_IMG.save(OUT / "mark.png")

    # PWA / Apple icons. A dark tile keeps the white half of the brain legible
    # on light browser chrome and leaves safe space for maskable cropping.
    icon(512, 0.80, BG).save(OUT / "icon-512.png")
    icon(192, 0.80, BG).save(OUT / "icon-192.png")
    icon(180, 0.80, BG).save(OUT / "icon-180.png")
    icon(512, 0.64, BG).save(OUT / "icon-maskable-512.png")

    # Transparent favicon family (small sizes are easier to read without a box)
    transparent = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    fit_center(transparent, MARK_IMG, 0.90)
    favicons = {
        16: transparent.resize((16, 16), Image.Resampling.LANCZOS),
        32: transparent.resize((32, 32), Image.Resampling.LANCZOS),
        48: transparent.resize((48, 48), Image.Resampling.LANCZOS),
    }
    for size, image in favicons.items():
        image.save(OUT / f"favicon-{size}.png")
    transparent.save(OUT / "favicon.png")
    favicons[16].save(PUBLIC / "favicon.ico", format="ICO", sizes=[(16, 16), (32, 32), (48, 48)])
    favicons[32].save(PUBLIC / "favicon.png")

    # Wordmarks for dark and light surfaces
    wordmark_png(light=False).save(OUT / "logo.png")
    wordmark_png(light=True).save(OUT / "logo-light.png")
    (OUT / "logo.svg").write_text(make_svg(), encoding="utf-8")

    manifest = {
        "name": "Media.Slax",
        "short_name": "Media.Slax",
        "description": "Da primeira ideia ao próximo grande conteúdo",
        "start_url": "/",
        "display": "standalone",
        "background_color": BG,
        "theme_color": BG,
        "icons": [
            {"src": "/media-slax/icon-192.png", "sizes": "192x192", "type": "image/png", "purpose": "any"},
            {"src": "/media-slax/icon-512.png", "sizes": "512x512", "type": "image/png", "purpose": "any"},
            {"src": "/media-slax/icon-maskable-512.png", "sizes": "512x512", "type": "image/png", "purpose": "maskable"},
        ],
    }
    (PUBLIC / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    (OUT / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    print("Generated:", *sorted(p.name for p in OUT.iterdir() if p.is_file()))
    print("Also wrote:", PUBLIC / "favicon.ico", PUBLIC / "favicon.png", PUBLIC / "manifest.json")


if __name__ == "__main__":
    main()
