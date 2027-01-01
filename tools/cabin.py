"""Pack the 32 rail poses, eight rolling poses and 32 cooler poses per team."""
from pathlib import Path
from PIL import Image

root = Path(__file__).resolve().parents[1]
for team in range(2):
    atlas = Image.new("RGBA", (8*128, 9*128))
    for index in range(72):
        with Image.open(root/"build"/"renders"/f"cabin{team}_{index:02}.png") as sprite:
            assert sprite.size == (128, 128) and sprite.getbbox()
            atlas.paste(sprite, (128*(index % 8), 128*(index // 8)))
    atlas.save(root/"art"/f"cabin{team}.png")
