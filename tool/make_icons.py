"""Genera los íconos de BunkerAudio para Android a partir de tool/logo.

- tool/logo/perro.png   la cabeza del perro, recortada con transparencia
- tool/logo/fondo.png   textura del fondo

Crea los íconos de la app (adaptativo, temático y PNG para Android 7), la pantalla de inicio,
el ícono de la notificación y assets/logo/logo.png (el que usa Flutter).

Uso: python tool/make_icons.py   (desde cualquier carpeta; requiere Pillow)
"""
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageOps

ROOT = Path(__file__).resolve().parent.parent
RES = ROOT / "android" / "app" / "src" / "main" / "res"
SRC = ROOT / "tool" / "logo"
DOG = Image.open(SRC / "perro.png").convert("RGBA")
DOG = DOG.crop(DOG.getchannel("A").getbbox())


def save(img: Image.Image, *path: str) -> None:
    out = RES.joinpath(*path) if path[0] != "assets" and path[0] != "docs" else ROOT.joinpath(*path)
    out.parent.mkdir(parents=True, exist_ok=True)
    img.save(out)


def background(size: int) -> Image.Image:
    """La textura, un poco desenfocada y más oscura hacia los bordes."""
    tex = Image.open(SRC / "fondo.png").convert("RGB").resize((size, size), Image.LANCZOS)
    tex = tex.filter(ImageFilter.GaussianBlur(size / 400))
    light = Image.new("L", (size, size), 95)
    ImageDraw.Draw(light).ellipse((size * .05, size * .05, size * .95, size * .95), fill=255)
    light = light.filter(ImageFilter.GaussianBlur(size * .16))
    return ImageChops.multiply(tex, Image.merge("RGB", (light,) * 3))


def dog(size: int, scale: float, img: Image.Image = DOG) -> Image.Image:
    """El perro centrado en un cuadro transparente; [scale] = su alto respecto al cuadro."""
    h = round(size * scale)
    d = img.resize((round(img.width * h / img.height), h), Image.LANCZOS)
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    out.alpha_composite(d, ((size - d.width) // 2, (size - h) // 2))
    return out


def square(size: int, scale: float = .8) -> Image.Image:
    out = background(size).convert("RGBA")
    out.alpha_composite(dog(size, scale))
    return out


def masked(size: int, radius: float, scale: float) -> Image.Image:
    m = Image.new("L", (size * 4, size * 4), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, size * 4 - 1, size * 4 - 1), radius * size * 4, fill=255)
    out = square(size, scale)
    out.putalpha(m.resize((size, size), Image.LANCZOS))
    return out


def white_dog(blur: float) -> Image.Image:
    """Solo las zonas claras del perro, en blanco: Android pinta estos íconos de un color."""
    g = DOG.convert("L").filter(ImageFilter.GaussianBlur(blur))
    a = ImageOps.autocontrast(g).point(lambda v: max(0, min(255, (v - 105) * 5)))
    a = ImageChops.multiply(a, DOG.getchannel("A"))
    white = Image.new("RGBA", DOG.size, (255, 255, 255, 0))
    white.putalpha(a)
    return white


if __name__ == "__main__":
    # Adaptativo (108 dp; Android garantiza que se vea el círculo central de 66 dp).
    save(background(432), "drawable-xxxhdpi", "ic_launcher_background.png")
    save(dog(432, .56), "drawable-xxxhdpi", "ic_launcher_foreground.png")
    save(dog(432, .52, white_dog(3)), "drawable-xxxhdpi", "ic_launcher_monochrome.png")
    for name, k in {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}.items():
        save(masked(round(48 * k), .22, .8), f"mipmap-{name}", "ic_launcher.png")
        save(masked(round(48 * k), .5, .7), f"mipmap-{name}", "ic_launcher_round.png")
        save(dog(round(24 * k), .96, white_dog(8)), f"drawable-{name}", "ic_stat_music.png")
    # Pantalla de inicio: lienzo de 288 dp con el logo de 192 dp en el centro (ver lib/app/splash.dart).
    splash = Image.new("RGBA", (864, 864), (0, 0, 0, 0))
    splash.alpha_composite(masked(576, .22, .72), (144, 144))
    save(splash, "drawable-xxhdpi", "splash_icon.png")
    save(square(512, .72).convert("RGB"), "assets", "logo", "logo.png")
    save(masked(320, .22, .8), "docs", "img", "logo.png")
