"""Vẽ master icon LearnFlutter: sách mở + tia sáng trên nền gradient.

Output (vào thư mục argv[1]):
  icon.png             1024, nền đầy đủ (iOS + Android legacy)
  foreground.png       1024, nền trong suốt, nội dung trong safe zone 66% (Android adaptive)
  background.png       1024, chỉ gradient (Android adaptive)
"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

S = 4096  # vẽ 4x rồi thu nhỏ để khử răng cưa
OUT = 1024
TOP = (30, 41, 120)      # indigo
BOTTOM = (14, 132, 210)  # xanh dương
SPARK = (94, 234, 212)   # teal


def gradient():
    img = Image.new("RGB", (S, S))
    d = ImageDraw.Draw(img)
    for y in range(S):
        t = y / (S - 1)
        d.line([(0, y), (S, y)], fill=tuple(round(a + (b - a) * t) for a, b in zip(TOP, BOTTOM)))
    return img


def artwork(scale):
    """Sách + tia sáng, căn giữa; scale = tỉ lệ kích thước so với canvas."""
    layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    c = S / 2
    u = S * scale / 10  # đơn vị lưới

    def p(x, y):  # toạ độ lưới (-5..5) -> pixel
        return (c + x * u, c + y * u)

    # Bóng mờ dưới sách
    shadow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).ellipse([*p(-4.2, 3.0), *p(4.2, 3.9)], fill=(0, 0, 0, 90))
    layer.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(S * 0.012)))

    # Tia sáng 4 cánh phía trên gáy sách
    cx, cy = p(0, -3.0)
    r, k = u * 1.55, u * 0.38
    glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse([cx - r * 1.1, cy - r * 1.1, cx + r * 1.1, cy + r * 1.1], fill=(*SPARK, 110))
    layer.alpha_composite(glow.filter(ImageFilter.GaussianBlur(u * 0.6)))

    # Hai trang sách (cong nhẹ về gáy)
    left = [p(-0.15, 3.3), p(-4.6, 2.5), p(-4.6, -1.6), p(-0.15, -0.7)]
    right = [p(0.15, 3.3), p(4.6, 2.5), p(4.6, -1.6), p(0.15, -0.7)]
    d.polygon(left, fill=(255, 255, 255, 255))
    d.polygon(right, fill=(226, 236, 250, 255))
    # Dòng chữ trên trang
    w = int(u * 0.28)
    for i, y in enumerate((0.15, 1.0, 1.85)):
        d.line([p(-3.9, y - 0.32 + i * 0.0), p(-1.0, y + 0.22)], fill=(170, 190, 225, 255), width=w)
        d.line([p(1.0, y + 0.22), p(3.9, y - 0.32)], fill=(150, 175, 215, 255), width=w)

    star = [(cx, cy - r), (cx + k, cy - k), (cx + r, cy), (cx + k, cy + k),
            (cx, cy + r), (cx - k, cy + k), (cx - r, cy), (cx - k, cy - k)]
    d.polygon(star, fill=(*SPARK, 255))
    # Tia nhỏ phụ
    sx, sy, sr, sk = *p(2.6, -3.9), u * 0.6, u * 0.16
    d.polygon([(sx, sy - sr), (sx + sk, sy - sk), (sx + sr, sy), (sx + sk, sy + sk),
               (sx, sy + sr), (sx - sk, sy + sk), (sx - sr, sy), (sx - sk, sy - sk)], fill=(255, 255, 255, 230))
    return layer


def save(img, path):
    img.resize((OUT, OUT), Image.LANCZOS).save(path)


out = Path(sys.argv[1])
out.mkdir(parents=True, exist_ok=True)
bg = gradient()
full = bg.convert("RGBA")
full.alpha_composite(artwork(0.82))
save(full.convert("RGB"), out / "icon.png")  # iOS cấm alpha
save(bg, out / "background.png")
save(artwork(0.74), out / "foreground.png")  # plugin tự inset 16% -> vừa safe zone
print("ok", out)
