# /// script
# requires-python = ">=3.12"
# dependencies = ["pyoxipng", "pillow"]
# ///
"""Shrinks every PNG of a folder in place: reduces it to a palette and recompresses it.

Meant for flat opaque art, such as the iOS launch screens: transparency is dropped.

Usage: uv run tool/optimize_pngs.py web/splash
"""

import sys
from pathlib import Path

import oxipng
from PIL import Image

# Enough for flat art with antialiased edges: the difference is not visible.
PALETTE_COLORS = 256


def main(folder: Path) -> None:
    for png in sorted(folder.glob("*.png")):
        palette = Image.open(png).convert("RGB").quantize(
            PALETTE_COLORS, method=Image.Quantize.MAXCOVERAGE, dither=Image.Dither.NONE
        )
        palette.save(png)
        oxipng.optimize(png, level=4, strip=oxipng.StripChunks.safe())


if __name__ == "__main__":
    main(Path(sys.argv[1]))
