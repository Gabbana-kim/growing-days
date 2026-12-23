from PIL import Image, ImageDraw, ImageFont
T = 24
W, H = 64, 36
img = Image.new("RGB", (W * T, H * T), (150, 196, 110))
d = ImageDraw.Draw(img)
try:
    f = ImageFont.truetype("C:/Windows/Fonts/malgunbd.ttf", 15)
    fs = ImageFont.truetype("C:/Windows/Fonts/malgun.ttf", 11)
except Exception as e:
    print("font", e)
    f = fs = ImageFont.load_default()


def R(x, y, w, h):
    return (x * T, y * T, (x + w) * T - 1, (y + h) * T - 1)


d.polygon([(0, 0), (3 * T, 0), (4 * T, 12 * T), (2 * T, 22 * T), (5 * T, 36 * T), (0, 36 * T)], fill=(90, 160, 210))
d.text((4, 15 * T), "개울", fill=(20, 40, 80), font=fs)
for r, c, t in [((43, 9, 10, 7), (90, 160, 210), "연못(장식)"),
                ((52, 1, 11, 5), (170, 150, 130), "기차역(장식)"),
                ((37, 1, 3, 5), (120, 170, 90), "벚나무"),
                ((54, 9, 8, 7), (120, 170, 90), "정자·숲(장식)")]:
    d.rectangle(R(*r), fill=c)
    d.text((r[0] * T + 4, r[1] * T + 4), t, fill=(30, 30, 30), font=fs)

roads = [(4, 7, 37, 2), (1, 22, 62, 2), (21, 7, 2, 16), (12, 7, 2, 29), (33, 17, 2, 19),
         (44, 22, 2, 14), (23, 17, 9, 5), (40, 7, 2, 16)]
for r in roads:
    d.rectangle(R(*r), fill=(222, 196, 140))
d.text((25 * T, 18 * T + 6), "광장", fill=(90, 60, 30), font=f)

plots = [("v_house_b", "주택B", 5, 2, 4, 4, "v"), ("v_cafe", "카페", 15, 2, 6, 5, "v"),
         ("v_flower_shop", "꽃집", 24, 2, 5, 4, "v"), ("v_general_store", "잡화점", 30, 2, 6, 4, "v"),
         ("v_bakery", "빵집 ★시작", 24, 12, 6, 5, "v"), ("v_house_a", "주택A", 32, 12, 4, 4, "v"),
         ("p_mill", "제분소", 3, 12, 8, 8, "p"), ("p_wheat", "밀밭", 2, 25, 9, 8, "p"),
         ("p_warehouse", "창고", 14, 26, 7, 5, "p"), ("p_flower_farm", "꽃밭", 23, 26, 9, 5, "p"),
         ("p_coffee_farm", "커피농장", 35, 25, 9, 7, "p"), ("p_roastery", "로스터리", 46, 25, 7, 5, "p"),
         ("p_ranch", "목장", 54, 25, 8, 5, "p")]
for pid, name, x, y, w, h, z in plots:
    col = (250, 236, 200) if z == "v" else (236, 222, 170)
    d.rectangle(R(x, y, w, h), fill=col, outline=(120, 80, 40), width=3)
    d.text((x * T + 6, y * T + 4), name, fill=(70, 40, 20), font=f)
    d.text((x * T + 6, y * T + 26), f"{pid}\n[{x},{y}] {w}x{h}", fill=(110, 80, 50), font=fs)

for i in range(W + 1):
    d.line([(i * T, 0), (i * T, H * T)], fill=(40, 60, 30) if i % 8 == 0 else (135, 180, 100), width=1)
for j in range(H + 1):
    d.line([(0, j * T), (W * T, j * T)], fill=(40, 60, 30) if j % 8 == 0 else (135, 180, 100), width=1)

d.rectangle(R(16, 0, 20, 36), outline=(220, 40, 40), width=4)
d.text((16 * T + 6, 33 * T + 6), "세로 폰 한 화면 범위(예시)", fill=(220, 40, 40), font=f)
img.save("D:/growing-days/배치도_가이드.png")
print("ok")
