"""Pack the 32 rail poses, eight rolling poses and 32 cooler poses and 256 shove-it poses per team."""
from pathlib import Path
from PIL import Image

root = Path(__file__).resolve().parents[1]
for team in range(2):
    atlas = Image.new("RGBA", (16*128, 21*128))
    for index in range(328):
        name = f"cabin{team}_{index:02}" if index < 72 else f"shove{team}_{index-72:03}"
        with Image.open(root/"build"/"renders"/f"{name}.png") as sprite:
            assert sprite.size == (128, 128) and sprite.getbbox()
            atlas.paste(sprite, (128*(index % 16), 128*(index // 16)))
    atlas.save(root/"art"/f"cabin{team}.png")
