"""Gera o logo, o ícone do aplicativo e as folhas de conferência com o Chrome sem janela.

Rodar depois de icons.py: python3 art/ui/render.py
"""

import base64
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
UI = ROOT / "assets/ui"
SHEETS = ROOT / "design/screenshots/interface"
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
# Cores do DESIGN.md §3.4.
INK, SKY, GOLD, RED, EDGE, FLOOR, PIN = (
    "#140F18", "#6CB7D4", "#FFD81A", "#C4123F", "#B5713C", "#E3C185", "#56626B",
)


def data(path, kind):
    return f"data:{kind};base64,{base64.b64encode(path.read_bytes()).decode()}"


def render(body, width, height, out):
    fonts = "".join(
        f"@font-face{{font-family:{name};font-weight:300 900;"
        f"src:url({data(ROOT / f'assets/fonts/{name}.ttf', 'font/ttf')})}}"
        for name in ("Fredoka", "Nunito")
    )
    with tempfile.TemporaryDirectory() as tmp:
        page = Path(tmp) / "page.html"
        page.write_text(
            f"<!doctype html><meta charset=utf-8><style>{fonts}html,body{{margin:0}}"
            f"svg{{display:block}}</style>{body}"
        )
        shot = Path(tmp) / "shot.png"
        subprocess.run(
            [
                CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars",
                f"--user-data-dir={tmp}/profile", "--force-device-scale-factor=1",
                "--default-background-color=00000000", "--virtual-time-budget=5000",
                f"--window-size={width},{height}", f"--screenshot={shot}", page.as_uri(),
            ],
            check=True, capture_output=True, timeout=90,
        )
        # Só troca o arquivo bom depois que o Chrome entregou outro.
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_bytes(shot.read_bytes())


def disc(rx, ry, thick, stroke):
    """Disco do templo com o centro do tampo na origem."""
    side = f"M{-rx} 0V{thick}A{rx} {ry} 0 0 0 {rx} {thick}V0Z"
    return (
        f'<g stroke="{INK}" stroke-width="{stroke}" stroke-linejoin="round">'
        f'<path d="{side}" fill="{EDGE}"/><ellipse rx="{rx}" ry="{ry}" fill="{FLOOR}"/></g>'
    )


def pin(x, top, bottom, narrow, wide, stroke):
    return (
        f'<path d="M{x - narrow} {top}H{x + narrow}L{x + wide} {bottom}H{x - wide}Z" fill="{PIN}" '
        f'stroke="{INK}" stroke-width="{stroke}" stroke-linejoin="round"/>'
    )


def mask(stroke):
    """Máscara de ouro com o queixo na origem (200 de largura).

    Sem a base escura do modelo: em 32 px ela se fundia com o disco.
    """
    return (
        f'<path d="M-90 -202Q0 -236 90 -202L100 -116L78 0H-78L-100 -116Z" fill="{GOLD}" '
        f'stroke="{INK}" stroke-width="{stroke}" stroke-linejoin="round"/>'
        f'<g fill="{INK}"><rect x="-66" y="-148" width="48" height="50" rx="8"/>'
        f'<rect x="18" y="-148" width="48" height="50" rx="8"/>'
        f'<rect x="-44" y="-66" width="88" height="34" rx="12"/></g>'
    )


def word(text, y, color, size):
    attrs = (
        f'x="0" text-anchor="middle" font-family="Fredoka" font-weight="700" font-size="{size}" '
        f'stroke="{INK}" stroke-width="34" stroke-linejoin="round" paint-order="stroke"'
    )
    # A cópia escura deslocada é a faixa sólida de elevação do DESIGN.md §4.3.
    return (
        f'<text {attrs} y="{y + 18}" fill="{INK}">{text}</text>'
        f'<text {attrs} y="{y}" fill="{color}">{text}</text>'
    )


def logo(top, bottom, out):
    body = (
        '<svg width="1600" height="1040" viewBox="0 0 1600 1040">'
        + pin(800, 790, 975, 55, 150, 14)
        + '<g transform="translate(800 750) rotate(7)">'
        + disc(755, 95, 55, 14)
        + word(top, -325, GOLD, 350)
        + word(bottom, -5, RED, 350)
        + "</g></svg>"
    )
    render(body, 1600, 1040, out)


def app_icon(out):
    # Margem transparente da grade de ícones do macOS: 824 de 1024.
    body = (
        '<svg width="1024" height="1024">'
        f'<rect x="100" y="100" width="824" height="824" rx="185" fill="{SKY}"/>'
        + pin(512, 650, 885, 75, 190, 32)
        + '<g transform="translate(512 610) rotate(13)">'
        + disc(375, 90, 85, 32)
        + '<g transform="translate(40 15) scale(1.75)">' + mask(18) + "</g></g></svg>"
    )
    render(body, 1024, 1024, out)


def img(path, size, extra=""):
    return (
        f'<img src="{data(path, "image/png")}" width="{size}" '
        f'style="image-rendering:pixelated;{extra}">'
    )


def icon_sheet(out):
    icons = sorted((UI / "icons").glob("*.png"))
    big = "".join(
        f'<figure>{img(p, 96)}{img(p, 96, "filter:grayscale(1)")}'
        f"<figcaption>{p.stem}</figcaption></figure>"
        for p in icons
    )
    rows = "".join(
        f'<div style="background:{back};padding:8px;filter:{tone}">'
        + "".join(img(p, 16, "margin:3px") for p in icons) + "</div>"
        for back, tone in (("#FFF9EC", "none"), ("#FFF9EC", "grayscale(1)"), (SKY, "none"), (INK, "none"))
    )
    body = (
        "<style>body{background:#FFF9EC;font:600 14px Nunito;color:#140F18;width:1600px}"
        "main{display:grid;grid-template-columns:repeat(9,1fr);gap:12px;padding:16px}"
        "figure{margin:0;text-align:center}figure img{margin:0 6px}</style>"
        f"<main>{big}</main><p style='margin:16px'>Tamanho real (16 px): cor, cinza, céu e escuro</p>{rows}"
    )
    render(body, 1600, 1660, out)


def brand_sheet(out):
    logos = "".join(
        f'<div style="background:{back};filter:{tone}">{img(UI / name, 800, "image-rendering:auto;display:block")}</div>'
        for back, tone in ((SKY, "none"), ("#FBF1DC", "none"), (SKY, "grayscale(1)"))
        for name in ("logo_pt.png", "logo_en.png")
    )
    small = "".join(img(UI / "app_icon.png", n, "image-rendering:auto;margin:8px") for n in (256, 128, 64, 32, 16))
    zoom = (
        '<canvas id=s width=32 height=32 hidden></canvas>'
        '<canvas id=b width=256 height=256></canvas><script>const i=new Image();i.onload=()=>{'
        "const a=s.getContext('2d');a.imageSmoothingQuality='high';a.drawImage(i,0,0,32,32);"
        "const c=b.getContext('2d');c.imageSmoothingEnabled=false;c.drawImage(s,0,0,256,256)};"
        f'i.src="{data(UI / "app_icon.png", "image/png")}"</script>'
    )
    text = "Ação, órgão, você, três, pôr, avô, à, ü — ÁÀÂÃÇÉÊÍÓÔÕÚÜ “1º” 0123456789"
    body = (
        "<style>body{background:#FFF9EC;width:1600px;color:#140F18}"
        "main{display:grid;grid-template-columns:800px 800px}main div{padding:16px 0}p{margin:8px 16px;font-size:32px}</style>"
        f"<main>{logos}</main><div>{small}{zoom}</div>"
        f"<p style='font:600 32px Fredoka'>Fredoka 600: {text}</p>"
        f"<p style='font:600 32px Nunito'>Nunito 600: {text}</p>"
    )
    render(body, 1600, 2150, out)


if __name__ == "__main__":
    SHEETS.mkdir(parents=True, exist_ok=True)
    logo("TEMPLO", "TORTO", UI / "logo_pt.png")
    logo("TIPPY", "TEMPLE", UI / "logo_en.png")
    app_icon(UI / "app_icon.png")
    icon_sheet(SHEETS / "icones.png")
    brand_sheet(SHEETS / "marca.png")
    print("ok")
