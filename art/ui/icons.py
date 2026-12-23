"""Gera os ícones 16x16 em assets/ui/icons/. Rodar: python3 art/ui/icons.py

Cada ícone é desenhado só com o miolo; o contorno de 1 pixel entra no fim.
"""

import struct
import zlib
from pathlib import Path

OUT = Path(__file__).resolve().parents[2] / "assets/ui/icons"
SIZE = 16
# Cores do DESIGN.md §3.4 e §4.1.
COLORS = {
    "k": "140F18", "w": "FFFFFF", "a": "FBF7EE", "d": "DDD0B8", "y": "FFD81A",
    "t": "0E7C7B", "r": "C4123F", "g": "2C6A3A", "p": "2C1A44", "c": "7A2E22",
    "b": "1B5796", "s": "6CB7D4", "e": "56626B", "n": "8A5A3A", "f": "E3C185",
    "v": "8E3FA8",
}


def art(text):
    """Desenho em texto para uma grade 16x16, centralizado."""
    rows = text.split()
    width = max(map(len, rows))
    assert min(map(len, rows)) == width, text
    assert width <= SIZE and len(rows) <= SIZE, text
    grid = [["."] * SIZE for _ in range(SIZE)]
    stamp(grid, rows, (SIZE - width) // 2, (SIZE - len(rows)) // 2)
    return grid


def stamp(grid, rows, x, y, color=None):
    for dy, row in enumerate(rows):
        for dx, char in enumerate(row):
            if char != ".":
                grid[y + dy][x + dx] = color or char
    return grid


def disc(color, radius=7.0):
    return [
        [color if (x - 7.5) ** 2 + (y - 7.5) ** 2 <= radius ** 2 else "." for x in range(SIZE)]
        for y in range(SIZE)
    ]


def outlined(grid):
    def near(x, y):
        return any(
            0 <= i < SIZE and 0 <= j < SIZE and grid[j][i] != "."
            for i, j in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1))
        )

    return [
        ["k" if grid[y][x] == "." and near(x, y) else grid[y][x] for x in range(SIZE)]
        for y in range(SIZE)
    ]


# Letras de botão (6x8) e de tecla ou ombro (3x5).
BIG = {
    "A": "..##.. .####. ##..## ##..## ###### ###### ##..## ##..##",
    "B": "#####. ##..## ##..## #####. #####. ##..## ##..## #####.",
    "X": "##..## ##..## .####. ..##.. ..##.. .####. ##..## ##..##",
    "Y": "##..## ##..## ##..## .####. ..##.. ..##.. ..##.. ..##..",
}
SMALL = {
    "L": "#.. #.. #.. #.. ###",
    "R": "##. #.# ##. #.# #.#",
    "B": "##. #.# ##. #.# ##.",
    "1": ".#. ##. .#. .#. ###",
    "C": ".## #.. #.. #.. .##",
    "T": "### .#. .#. .#. .#.",
    "E": "### #.. ##. #.. ###",
    "S": ".## #.. .#. ..# ##.",
}


def word(grid, text, y, color):
    x = (SIZE + 1 - len(text) * 4) // 2
    for letter in text:
        stamp(grid, SMALL[letter].split(), x, y, color)
        x += 4
    return grid


# Xbox: disco cinza, letra branca. Switch: disco claro, letra escura.
# PlayStation: disco roxo escuro, forma colorida. A base separa as famílias.
XBOX, SWITCH, PS = ("e", "w"), ("a", "k"), ("p", "s")


def face(style, letter):
    return stamp(disc(style[0]), BIG[letter].split(), 5, 4, style[1])


def symbol(style, text):
    rows = text.split()
    return stamp(disc(style[0]), rows, (SIZE - len(rows[0])) // 2, (SIZE - len(rows)) // 2, style[1])


def shoulder(style, text, left):
    grid = art("""
        ....##########
        ..############
        .#############
        ##############
        ##############
        ##############
        ##############
        ##############
        ##############
        ##############
    """)
    if not left:
        grid = [row[::-1] for row in grid]
    grid = [[style[0] if char == "#" else char for char in row] for row in grid]
    return word(grid, text, 6, style[1])


def keycap(glyph="", x=0, y=0, color="k"):
    grid = art("""
        .aaaaaaaaaaaa.
        aaaaaaaaaaaaaa
        aaaaaaaaaaaaaa
        aaaaaaaaaaaaaa
        aaaaaaaaaaaaaa
        aaaaaaaaaaaaaa
        aaaaaaaaaaaaaa
        aaaaaaaaaaaaaa
        aaaaaaaaaaaaaa
        aaaaaaaaaaaaaa
        aaaaaaaaaaaaaa
        aaaaaaaaaaaaaa
        dddddddddddddd
        .dddddddddddd.
    """)
    return stamp(grid, glyph.split(), x, y, color) if glyph else grid


def key_text(text):
    return word(keycap(), text, 5, "k")


def key_arrow(text):
    rows = text.split()
    return keycap(text, (SIZE - len(rows[0])) // 2, (SIZE - 2 - len(rows)) // 2 + 1)


def dpad(arm):
    grid = art("""
        ....eeeeee....
        ....eeeeee....
        ....eeeeee....
        ....eeeeee....
        eeeeeeeeeeeeee
        eeeeeeeeeeeeee
        eeeeeeeeeeeeee
        eeeeeeeeeeeeee
        eeeeeeeeeeeeee
        eeeeeeeeeeeeee
        ....eeeeee....
        ....eeeeee....
        ....eeeeee....
        ....eeeeee....
    """)
    x0, y0, x1, y1 = {
        "up": (5, 1, 11, 6), "down": (5, 10, 11, 15), "left": (1, 5, 6, 11), "right": (10, 5, 15, 11),
    }[arm]
    for y in range(y0, y1):
        for x in range(x0, x1):
            grid[y][x] = "y"
    return grid


ICONS = {
    # Exploradores (GDD §6), na cor de cada um.
    "compass": stamp(stamp(disc("g"), [
        "..aaaaaa..",
        ".aaaaaaaa.",
        "aaaaaaaaaa",
        "aaaaaaaaaa",
        "aaaaaaaaaa",
        "aaaaaaaaaa",
        "aaaaaaaaaa",
        "aaaaaaaaaa",
        ".aaaaaaaa.",
        "..aaaaaa..",
    ], 3, 3), [
        ".......rr",
        ".....rrrr",
        "...rrrrr.",
        "...rrrr..",
        "...gkr...",
        "..gggg...",
        ".ggggg...",
        "gggg.....",
        "gg.......",
    ], 3, 4),
    "bubble": art("""
        ....pppppp....
        ..pppsssssppp.
        ..pssssssssp..
        .pssww.....sp.
        ppsww.......pp
        psw..........p
        ps...........p
        ps...........p
        ps..........sp
        pps........spp
        .pss......ssp.
        ..pssssssssp..
        ..ppppsssppp..
        .....pppp.....
    """),
    "pot": art("""
        ......cc......
        ....cccccc....
        ..cccccccccc..
        ..............
        cccccccccccccc
        cccccccccccccc
        ..cwcccccccc..
        ..cwcccccccc..
        ..cwcccccccc..
        ..cwcccccccc..
        ..cccccccccc..
        ...cccccccc...
    """),
    "envelope": art("""
        bbbbbbbbbbbbbb
        wbbbbbbbbbbbbw
        bwwbbbbbbbbwwb
        bbbwwbbbbwwbbb
        bbbbbwwwwbbbbb
        bbbbbbwwbbbbbb
        bbbbbbbbbbbbbb
        bbbbbbbbbbbbbb
        bbbbbbbbbbbbbb
        bbbbbbbbbbbbbb
    """),
    # Relíquias.
    "vase": art("""
        ...tttttt...
        ....tttt....
        ....tttt....
        .tttttttttt.
        tt.tttttt.tt
        t.twtttttt.t
        ttwttttttttt
        .twtttttttt.
        ..wttttttt..
        ..tttttttt..
        ...tttttt...
        ....tttt....
        ...tttttt...
    """),
    "mask": art("""
        ..yyyyyyyy..
        .yywyyyyyyy.
        yywyyyyyyyyy
        yyyyyyyyyyyy
        yykkyyyykkyy
        yykkyyyykkyy
        yyyyyyyyyyyy
        yyyyyyyyyyyy
        .yykkkkkkyy.
        ..yyyyyyyy..
        ............
        .eeeeeeeeee.
        eeeeeeeeeeee
    """),
    "crown": art("""
        v.....vv.....v
        vv....vv....vv
        vvv..vvvv..vvv
        vvvvvvvvvvvvvv
        vvvvvvvvvvvvvv
        vvwwvvwwvvwwvv
        vvwwvvwwvvwwvv
        vvvvvvvvvvvvvv
        ..............
        vvvvvvvvvvvvvv
    """),
    # Avisos: cada um com silhueta própria, para ler em cinza.
    "warning": art("""
        ......yy......
        ......yy......
        .....yyyy.....
        .....ykky.....
        ....yykkyy....
        ....yykkyy....
        ...yyykkyyy...
        ...yyykkyyy...
        ..yyyyyyyyyy..
        ..yyyykkyyyy..
        .yyyyykkyyyyy.
        yyyyyyyyyyyyyy
        yyyyyyyyyyyyyy
    """),
    "error": art("""
        ....rrrrrr....
        ...rrrrrrrr...
        ..rrrrrrrrrr..
        .rwwrrrrrrwwr.
        rrwwwrrrrwwwrr
        rrrwwwrrwwwrrr
        rrrrwwwwwwrrrr
        rrrrrwwwwrrrrr
        rrrrwwwwwwrrrr
        rrrwwwrrwwwrrr
        .rwwwrrrrwwwr.
        ..wwrrrrrrww..
        ...rrrrrrrr...
        ....rrrrrr....
    """),
    "info": stamp(disc("b"), """
        ..ww..
        ..ww..
        ......
        .www..
        ..ww..
        ..ww..
        ..ww..
        ..ww..
        .wwww.
    """.split(), 5, 3),
    "crack": art("""
        ffffffffffffff
        ffffffffffffff
        ..............
        ....eeekee....
        ....eekeee....
        ...eeekeeee...
        ...eeeekeee...
        ...eeekeeee...
        ..eeekeeeeee..
        ..eekeeeeeee..
        ..eekeeeeeee..
        .eeekeeeeeeee.
        .eekeeeeeeeee.
    """),
    "clock": stamp(disc("a"), [
        ".....kk.....",
        "............",
        ".....kk.....",
        ".....kk.....",
        ".....kk.....",
        "k....kkkk..k",
        "k....kkkk..k",
        "............",
        "............",
        "............",
        "............",
        ".....kk.....",
    ], 2, 2),
    "sound": art("""
        .....e........
        ....ee...bb...
        ...eee....bb..
        eeeeee.....bb.
        eeeeee.....bb.
        eeeeee.....bb.
        eeeeee.....bb.
        ...eee....bb..
        ....ee...bb...
        .....e........
    """),
    "ping": art("""
        ...rrrrrr...
        .rrrrrrrrrr.
        .rrrwwwwrrr.
        rrrwwwwwwrrr
        rrrwwwwwwrrr
        rrrrwwwwrrrr
        .rrrrrrrrrr.
        ..rrrrrrrr..
        ...rrrrrr...
        ....rrrr....
        .....rr.....
        ............
        ..rrrrrrrr..
    """),
    # Teclas.
    "key_blank": keycap(),
    "key_space": keycap("k........k k........k kkkkkkkkkk", 3, 7),
    "key_ctrl": key_text("CTL"),
    "key_esc": key_text("ESC"),
    "key_enter": keycap("""
        ........kk
        ........kk
        ..k.....kk
        .kk.....kk
        kkkkkkkkkk
        kkkkkkkkkk
        .kk.......
        ..k.......
    """, 3, 3),
    "key_shift": keycap("""
        ....kk....
        ...k..k...
        ..k....k..
        .k......k.
        kkk....kkk
        ..k....k..
        ..k....k..
        ..kkkkkk..
    """, 3, 3),
    "mouse_middle": art("""
        ...aaaaaa...
        .aaaakkaaaa.
        aaaakyykaaaa
        aaaakyykaaaa
        kkkakyykakkk
        aaaakyykaaaa
        aaaaakkaaaaa
        aaaaaaaaaaaa
        aaaaaaaaaaaa
        aaaaaaaaaaaa
        aaaaaaaaaaaa
        .aaaaaaaaaa.
        ...aaaaaa...
    """),
    "key_up": key_arrow("...kk... ..kkkk.. .kkkkkk. kkkkkkkk"),
    "key_down": key_arrow("kkkkkkkk .kkkkkk. ..kkkk.. ...kk..."),
    "key_left": key_arrow("...k ..kk .kkk kkkk kkkk .kkk ..kk ...k"),
    "key_right": key_arrow("k... kk.. kkk. kkkk kkkk kkk. kk.. k..."),
    # Xbox.
    "xbox_a": face(XBOX, "A"),
    "xbox_b": face(XBOX, "B"),
    "xbox_x": face(XBOX, "X"),
    "xbox_y": face(XBOX, "Y"),
    "xbox_lb": shoulder(XBOX, "LB", True),
    "xbox_rb": shoulder(XBOX, "RB", False),
    "xbox_start": symbol(XBOX, "######## ######## ........ ######## ######## ........ ######## ########"),
    "xbox_back": symbol(XBOX, """
        ######..
        #....#..
        #.######
        #.#....#
        ###....#
        ..#....#
        ..######
    """),
    # PlayStation.
    "ps_cross": symbol(PS, """
        ##....##
        ###..###
        .######.
        ..####..
        ..####..
        .######.
        ###..###
        ##....##
    """),
    "ps_circle": symbol(("p", "a"), """
        ..####..
        .######.
        ##....##
        ##....##
        ##....##
        ##....##
        .######.
        ..####..
    """),
    "ps_square": symbol(("p", "f"), """
        ########
        ########
        ##....##
        ##....##
        ##....##
        ##....##
        ########
        ########
    """),
    "ps_triangle": symbol(("p", "y"), """
        ....##....
        ...####...
        ...#..#...
        ..##..##..
        ..#....#..
        .##....##.
        ##########
        ##########
    """),
    "ps_l1": shoulder(PS, "L1", True),
    "ps_r1": shoulder(PS, "R1", False),
    "ps_options": stamp(art("""
        ..pppppp..
        .pppppppp.
        pppppppppp
        pppppppppp
        pppppppppp
        pppppppppp
        pppppppppp
        pppppppppp
        pppppppppp
        pppppppppp
        pppppppppp
        pppppppppp
        .pppppppp.
        ..pppppp..
    """), "ssssss ...... ssssss ...... ssssss".split(), 5, 5),
    "ps_share": stamp(art("""
        ..pppppp..
        .pppppppp.
        pppppppppp
        pppppppppp
        pppppppppp
        pppppppppp
        pppppppppp
        pppppppppp
        pppppppppp
        pppppppppp
        pppppppppp
        pppppppppp
        .pppppppp.
        ..pppppp..
    """), "...ss... ..ssss.. .ssssss. ...ss... ...ss... s......s ssssssss".split(), 4, 4),
    # Switch.
    "switch_a": face(SWITCH, "A"),
    "switch_b": face(SWITCH, "B"),
    "switch_x": face(SWITCH, "X"),
    "switch_y": face(SWITCH, "Y"),
    "switch_l": shoulder(SWITCH, "L", True),
    "switch_r": shoulder(SWITCH, "R", False),
    "switch_plus": symbol(SWITCH, "...##... ...##... ...##... ######## ######## ...##... ...##... ...##..."),
    "switch_minus": symbol(SWITCH, "######## ########"),
    # Selo de pronto e vaga livre do lobby.
    "ok": stamp(disc("g"), "........## .......### ......###. ##...###.. ###.###... .#####.... ..###..... ...#......".split(), 3, 4, "w"),
    "free": art("""
        ....nn..nn....
        ..n........n..
        ..............
        .n..........n.
        n............n
        n............n
        ..............
        ..............
        n............n
        n............n
        .n..........n.
        ..............
        ..n........n..
        ....nn..nn....
    """),
    # Genéricos.
    "pad_dpad_up": dpad("up"),
    "pad_dpad_down": dpad("down"),
    "pad_dpad_left": dpad("left"),
    "pad_dpad_right": dpad("right"),
    "pad_stick": art("""
        ......ee......
        .....eeee.....
        ..............
        ....aaaaaa....
        ...aaaaaaaa...
        .e.aaeeeeaa.e.
        ee.aaeeeeaa.ee
        ee.aaeeeeaa.ee
        .e.aaeeeeaa.e.
        ...aaaaaaaa...
        ....aaaaaa....
        ..............
        .....eeee.....
        ......ee......
    """),
}


# Nomes que o resto do jogo usa; a lista é separada dos desenhos para pegar erro de digitação.
NAMES = """
    compass bubble pot envelope vase mask crown warning crack clock info error sound ping ok free
    key_blank key_space key_ctrl key_esc key_enter key_shift mouse_middle key_up key_down key_left key_right
    xbox_a xbox_b xbox_x xbox_y xbox_lb xbox_rb xbox_start xbox_back
    ps_cross ps_circle ps_square ps_triangle ps_l1 ps_r1 ps_options ps_share
    switch_a switch_b switch_x switch_y switch_l switch_r switch_plus switch_minus
    pad_dpad_up pad_dpad_down pad_dpad_left pad_dpad_right pad_stick
"""


def png(path, grid):
    raw = b"".join(
        b"\0" + b"".join(
            bytes(4) if char == "." else bytes.fromhex(COLORS[char] + "FF") for char in row
        )
        for row in grid
    )

    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))

    path.write_bytes(
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 6, 0, 0, 0))
        + chunk(b"IDAT", zlib.compress(raw, 9))
        + chunk(b"IEND", b"")
    )


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    # A vaga livre fica sem contorno: nele os traços viram um aro escuro e grosso.
    done = {name: grid if name == "free" else outlined(grid) for name, grid in ICONS.items()}
    assert set(done) == set(NAMES.split()), set(done) ^ set(NAMES.split())
    assert len({str(grid) for grid in done.values()}) == len(done), "ícones repetidos"
    for name, grid in done.items():
        corners = [grid[0][0], grid[0][-1], grid[-1][0], grid[-1][-1]]
        assert corners == ["."] * 4, f"{name}: canto pintado"
        png(OUT / f"{name}.png", grid)
    print(len(done), "ícones em", OUT)


if __name__ == "__main__":
    main()
