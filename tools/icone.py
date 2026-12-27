# Gera os ícones do app (rode na raiz do projeto)
from PIL import Image, ImageDraw
S = 4096

def fundo():
    g = Image.new("RGB", (2, 2))
    g.putdata([(255, 140, 66), (240, 68, 110), (170, 50, 170), (64, 40, 150)])
    return g.resize((S, S), Image.BILINEAR).convert("RGBA")

def desenho():
    img = Image.new("RGBA", (S, S))
    def circulo(x, y, r, cor, largura=0):
        c = Image.new("RGBA", (S, S))
        d = ImageDraw.Draw(c)
        caixa = [x - r, y - r, x + r, y + r]
        if largura: d.ellipse(caixa, outline=cor, width=largura)
        else: d.ellipse(caixa, fill=cor)
        img.alpha_composite(c)
    cx, cy = 2230, 2048
    circulo(cx - 620, cy, 900, (255, 255, 255, 55), 150)
    circulo(cx - 310, cy, 960, (255, 255, 255, 115), 170)
    circulo(cx, cy, 1050, (255, 255, 255, 255))
    circulo(cx, cy, 830, (24, 18, 48, 255))
    circulo(cx, cy, 470, (58, 44, 110, 255))
    circulo(cx, cy, 250, (24, 18, 48, 255))
    circulo(cx - 250, cy - 270, 130, (255, 255, 255, 235))
    circulo(3020, 1100, 250, (255, 255, 255, 255))
    circulo(3020, 1100, 170, (255, 59, 48, 255))
    return img

cheio = fundo(); cheio.alpha_composite(desenho())
cheio.resize((512, 512), Image.LANCZOS).save("icones/app.png")
cheio.resize((192, 192), Image.LANCZOS).save("icones/principal.png")
# ícone adaptativo: desenho menor, para o corte redondo não pegar
frente = Image.new("RGBA", (432, 432))
frente.alpha_composite(desenho().resize((336, 336), Image.LANCZOS), (48, 48))
frente.save("icones/frente.png")
fundo().resize((432, 432), Image.LANCZOS).save("icones/fundo.png")
