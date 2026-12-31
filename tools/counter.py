"""Pack Blender renders. Each row is a rail angle and each column a counterspin pose."""
from pathlib import Path

from PIL import Image

root = Path(__file__).resolve().parents[1]
for team in range(2):
    atlas = Image.new("RGBA", (16*96, 32*96))
    for index in range(16*32):
        with Image.open(root/"build"/"renders"/f"counter{team}_{index:03}.png") as sprite:
            assert sprite.size == (96, 96)
            atlas.paste(sprite, (96*(index % 16), 96*(index // 16)))
    atlas.save(root/"art"/f"counter{team}.png")
