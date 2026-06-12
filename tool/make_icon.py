#!/usr/bin/env python3
"""のみわすれゼロ アプリアイコン生成。
緑背景に白いカプセル＋チェックマーク（＝飲み忘れゼロ＝飲んだ）。"""
import math
from PIL import Image, ImageDraw

S = 1024
SS = 4  # supersample
W = S * SS

img = Image.new("RGB", (W, W), (0, 0, 0))
d = ImageDraw.Draw(img)

# 背景グラデーション（ティールグリーン）
top = (38, 158, 128)     # #269E80
bottom = (24, 122, 99)   # #187A63
for y in range(W):
    t = y / W
    r = int(top[0] + (bottom[0] - top[0]) * t)
    g = int(top[1] + (bottom[1] - top[1]) * t)
    b = int(top[2] + (bottom[2] - top[2]) * t)
    d.line([(0, y), (W, y)], fill=(r, g, b))

cx, cy = W // 2, W // 2

# ---- カプセル（白） 斜め45度 ----
cap_layer = Image.new("RGBA", (W, W), (0, 0, 0, 0))
cd = ImageDraw.Draw(cap_layer)
cap_w = int(W * 0.50)   # 長さ
cap_h = int(W * 0.235)  # 太さ
# 水平のカプセルを描いてから回転
cap = Image.new("RGBA", (cap_w, cap_h), (0, 0, 0, 0))
cdc = ImageDraw.Draw(cap)
r = cap_h // 2
cdc.rounded_rectangle([0, 0, cap_w - 1, cap_h - 1], radius=r, fill=(255, 255, 255, 255))
# カプセルの右半分を淡いミントに（薬らしさ）
cdc.rounded_rectangle([cap_w // 2, 0, cap_w - 1, cap_h - 1], radius=0,
                      fill=(208, 240, 230, 255))
cdc.rounded_rectangle([cap_w // 2, 0, cap_w - 1, cap_h - 1], radius=r,
                      fill=None)
# 右端だけ丸める処理が崩れないよう、右半分を一旦塗り、左半分を白で上書き
cap2 = Image.new("RGBA", (cap_w, cap_h), (0, 0, 0, 0))
c2 = ImageDraw.Draw(cap2)
c2.rounded_rectangle([0, 0, cap_w - 1, cap_h - 1], radius=r, fill=(255, 255, 255, 255))
mask_right = Image.new("L", (cap_w, cap_h), 0)
mr = ImageDraw.Draw(mask_right)
mr.rectangle([cap_w // 2, 0, cap_w - 1, cap_h - 1], fill=255)
# カプセルの丸い輪郭からはみ出さないよう、本体のアルファと積をとる
from PIL import ImageChops
cap_alpha = cap2.split()[3]
mask_right = ImageChops.multiply(mask_right, cap_alpha)
mint = Image.new("RGBA", (cap_w, cap_h), (200, 236, 224, 255))
cap2.paste(mint, (0, 0), mask_right)
# 中央の分割線
c2 = ImageDraw.Draw(cap2)
c2.line([(cap_w // 2, int(cap_h * 0.06)), (cap_w // 2, int(cap_h * 0.94))],
        fill=(150, 190, 178, 255), width=max(2, SS * 2))

cap_rot = cap2.rotate(-32, expand=True, resample=Image.BICUBIC)
# シャドウ
shadow = Image.new("RGBA", (W, W), (0, 0, 0, 0))
sx = cx - cap_rot.width // 2
sy = cy - cap_rot.height // 2
cap_layer.paste(cap_rot, (sx, sy), cap_rot)
img.paste(cap_layer, (0, 0), cap_layer)

# ---- チェックマーク・バッジ（右下） ----
badge_r = int(W * 0.155)
bx, by = int(W * 0.70), int(W * 0.70)
d.ellipse([bx - badge_r, by - badge_r, bx + badge_r, by + badge_r],
          fill=(255, 255, 255, 255))
d.ellipse([bx - badge_r, by - badge_r, bx + badge_r, by + badge_r],
          outline=(24, 122, 99), width=0)
# チェック
lw = int(badge_r * 0.26)
p1 = (bx - badge_r * 0.45, by + badge_r * 0.02)
p2 = (bx - badge_r * 0.08, by + badge_r * 0.40)
p3 = (bx + badge_r * 0.52, by - badge_r * 0.42)
green = (31, 138, 112)
d.line([p1, p2], fill=green, width=lw)
d.line([p2, p3], fill=green, width=lw)
for p in (p1, p2, p3):
    d.ellipse([p[0] - lw / 2, p[1] - lw / 2, p[0] + lw / 2, p[1] + lw / 2], fill=green)

# 角丸マスク（iOSは自動で角丸になるが、ベース画像は四角でOK。ここでは正方形のまま）
out = img.resize((S, S), Image.LANCZOS)

import os
os.makedirs(os.path.join(os.path.dirname(__file__), "..", "assets", "icon"), exist_ok=True)
path = os.path.join(os.path.dirname(__file__), "..", "assets", "icon", "icon.png")
out.save(path)
print("wrote", os.path.abspath(path))
