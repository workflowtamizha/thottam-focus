#!/usr/bin/env python3
"""Generate Thottam Focus icon PNGs (original artwork drawn in code)."""
import os, pathlib
from PIL import Image, ImageDraw

ROOT = pathlib.Path(__file__).resolve().parent.parent
os.chdir(ROOT)
S = 1024

def draw_icon(size=S):
    img = Image.new("RGB", (S, S))
    px = img.load()
    top, bot = (5, 60, 40), (16, 140, 90)
    for y in range(S):
        t = y / S
        c = tuple(int(top[i] + (bot[i] - top[i]) * t) for i in range(3))
        for x in range(0, S, 4):
            for dx in range(4):
                px[x + dx, y] = c
    d = ImageDraw.Draw(img, "RGBA")
    # sun
    d.ellipse([720, 110, 920, 310], fill=(255, 205, 60, 255))
    d.ellipse([755, 145, 885, 275], fill=(255, 225, 110, 255))
    # timer ring
    d.arc([112, 112, 912, 912], start=0, end=360, fill=(255, 255, 255, 70), width=46)
    d.arc([112, 112, 912, 912], start=-90, end=170, fill=(255, 220, 80, 255), width=46)
    # soil mound
    d.ellipse([300, 720, 724, 900], fill=(90, 55, 25, 255))
    d.ellipse([340, 735, 684, 875], fill=(120, 75, 35, 255))
    # stem
    d.line([(512, 760), (512, 470)], fill=(60, 220, 120, 255), width=42)
    # leaves
    d.ellipse([250, 330, 540, 540], fill=(70, 230, 130, 255))
    d.ellipse([484, 250, 774, 460], fill=(40, 200, 105, 255))
    d.ellipse([300, 370, 500, 510], fill=(140, 255, 175, 255))
    d.ellipse([540, 285, 720, 425], fill=(110, 245, 160, 255))
    # bud
    d.ellipse([452, 360, 572, 480], fill=(255, 140, 170, 255))
    d.ellipse([482, 385, 542, 445], fill=(255, 190, 210, 255))
    if size != S:
        img = img.resize((size, size), Image.LANCZOS)
    return img

def save(img, path):
    p = ROOT / path
    p.parent.mkdir(parents=True, exist_ok=True)
    img.save(p)
    print("wrote", path)

save(draw_icon(1024), "Assets.xcassets/AppIcon.appiconset/icon-1024.png")
save(draw_icon(512), "icon.png")
for folder, size in [("mipmap-mdpi", 48), ("mipmap-hdpi", 72),
                     ("mipmap-xhdpi", 96), ("mipmap-xxhdpi", 144),
                     ("mipmap-xxxhdpi", 192)]:
    save(draw_icon(size), f"android/app/src/main/res/{folder}/ic_launcher.png")
    save(draw_icon(size), f"android/app/src/main/res/{folder}/ic_launcher_round.png")
