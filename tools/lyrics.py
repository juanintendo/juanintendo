"""Typeset the short calls from the supplied recording into a shader atlas."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

calls = [
    "¿ALÓ?", "¿DÓNDE ESTÁS?", "AH, BUENO", "ESPÉRAME", "AVENIDA", "LA CAVA",
    "MANÍ", "MANGO", "PARCHITA", "¡QUÉ CALOR!", "SE DERRITE", "DAME", "LA COLA",
    "VOY PA’ ALLÁ", "¿PA’ DÓNDE?", "ACELERA", "¡DALE!", "UNA RUEDA", "SUBE", "BAJA",
    "DOS SABORES", "OTRA VUELTA", "¿DE QUÉ?", "¡DE COCO!", "¡DE FRESA!", "¡LO QUE SEA!",
    "¡APÚRATE!", "LA NEVERA", "LOS CHIGÜIRES", "COMESTIBLES", "DON’T JUMP!", "¡FUNK!"
]
w,h = 640,108
atlas = Image.new("L", (w,h*len(calls)))
for i, call in enumerate(calls):
    font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSansCondensed-BoldOblique.ttf",128)
    x,y,r,b = font.getbbox(call,stroke_width=3)
    line = Image.new("L",(r-x,b-y))
    ImageDraw.Draw(line).text((-x,-y),call,font=font,fill=255,stroke_width=3)
    atlas.paste(line.resize((w-10,h-10),Image.Resampling.LANCZOS),(5,i*h+5))
atlas.save(Path(__file__).resolve().parents[1]/"art"/"voces.png")

# Coarse, upright letters for the studded wall and gameplay signage.
signs = ["YEAH!", "RED BRICK", "WALL", "COOL", "HEART", "TRAIN", "STATIC", "MY MIND",
         "TONIGHT", "WRONG", "RIGHT", "RUN", "DON’T LOOK", "BACK", "OFF THE", "RAILS",
         "TRACK", "BLACK", "WHITE", "NEON", "NO TIME", "TEN", "YOUNG", "SOLO",
         "¡BRINCA!", "¡RESORTE!", "¡NO SALTES!", "¡LÚCETE, PANA!", "DOS VÍAS", "¡NO SUELTES!", "¡DALE CHOLA!", "¡PA’ LA META!",
         "¡HUECO!", "¡PÚAS!", "¡JARABE!", "¡FINO!", "¡PÚYALO!", "¡DALE CANDELA!", "¡PISA ESA CHOLA!",
         "¡VA EN BAJADA!", "¡A VOLAR!", "¡PÉGATE!"]
blocks = Image.new("L", (w,h*len(signs)))
for i, call in enumerate(signs):
    font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",138)
    x,y,r,b = font.getbbox(call,stroke_width=3)
    line = Image.new("L",(r-x,b-y))
    ImageDraw.Draw(line).text((-x,-y),call,font=font,fill=255,stroke_width=3)
    blocks.paste(line.resize((w-10,h-10),Image.Resampling.LANCZOS),(5,i*h+5))
blocks.save(Path(__file__).resolve().parents[1]/"art"/"rotulos.png")
