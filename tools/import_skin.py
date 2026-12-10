"""Import the supplied 2172x724 panel concept as text-free WoW UI textures.

Run with Pillow installed: python tools/import_skin.py path/to/concept.png
Only the resulting power-of-two TGA assets are used by the game.
"""
import argparse
import math
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageOps


MEDIA = Path(__file__).resolve().parents[1] / "ForeverPetModes" / "Media"
FILTER = Image.Resampling.LANCZOS


def nine_slice(source, bounds, margins, target, fixed, horizontal, vertical, center=None):
    """Sample clean edge runs separately from corners and the fill material."""
    left, top, right, bottom = bounds
    mx, my = margins
    w, h = target
    x, y = fixed
    result = Image.new("RGBA", target)
    columns = [(left, left + mx), horizontal, (right - mx, right)]
    rows = [(top, top + my), vertical, (bottom - my, bottom)]
    xs, ys = (0, x, w - x, w), (0, y, h - y, h)
    for j, (t, b) in enumerate(rows):
        for i, (l, r) in enumerate(columns):
            area = (l, t, r, b)
            if i == j == 1:
                if center is None:
                    continue
                area = center
            patch = source.crop(area).resize((xs[i+1] - xs[i], ys[j+1] - ys[j]), FILTER)
            result.paste(patch, (xs[i], ys[j]))
    return result


def gold_cutout(source, bounds, green=False):
    img = source.crop(bounds).convert("RGBA")
    pixels = []
    for r, g, b, _ in img.get_flattened_data():
        chroma = g - b if green else r - b
        alpha = max(0, min(255, (chroma - 8) * 15, (max(r,g) - 42) * 7))
        pixels.append((r, g, b, alpha))
    img.putdata(pixels)
    return img


def chased_edge(size, corner, weight):
    """Draw the edge at HUD scale. The side facets each keep a lit pixel."""
    scale = 4
    w, h = size
    metal = Image.new("RGBA", (w * scale, h * scale))
    draw = ImageDraw.Draw(metal)

    def outline(inset):
        l, t, r, b = inset, inset, w - inset, h - inset
        c = max(1, corner - inset / 2)
        return [(l+c,t), (r-c,t), (r,t+c), (r,b-c), (r-c,b), (l+c,b), (l,b-c), (l,t+c)]

    layers = [(0, 0.55, "#422710", "#21150c"), (0.55, 1.42, "#ffe49a", "#c28b3c"),
              (1.42, 2.25, "#c5944e", "#71502d"), (2.25, 2.85, "#73502c", "#f4c276"),
              (2.85, 3.35, "#2e2015", "#46331e")]
    for start, end, light, shadow in layers:
        outer, inner = outline(start * weight), outline(end * weight)
        for i in range(8):
            j = (i + 1) % 8
            points = [outer[i], outer[j], inner[j], inner[i]]
            draw.polygon([(round(x*scale),round(y*scale)) for x,y in points],
                         fill=light if i in (0,1,6,7) else shadow)
    # A polished rail alternates bright and dark along its length. The
    # bevel geometry stays fixed while the highlights stretch between corners.
    pixels = metal.load()
    for y in range(metal.height):
        for x in range(metal.width):
            r, g, b, a = pixels[x,y]
            if not a:
                continue
            u = x / metal.width
            v = y / metal.height
            along = v if min(x,metal.width-1-x) < min(y,metal.height-1-y) else u
            glint = math.exp(-((along-0.24)/0.10)**2) + 0.75*math.exp(-((along-0.81)/0.07)**2)
            gain = 0.78 + 0.43*glint
            pixels[x,y] = (min(255,round(r*gain)), min(255,round(g*gain)), min(255,round(b*gain)), a)
    if corner > 6:
        # Small engraved leaves follow the mitres inside each outer corner.
        for right in (False, True):
            for bottom in (False, True):
                def points(vertices):
                    return [(round((w-x if right else x)*scale),
                             round((h-y if bottom else y)*scale)) for x,y in vertices]
                draw.polygon(points([(4,16),(7,11),(11,7),(20,5),(14,8),(9,10)]), fill="#8d6938")
                draw.line(points([(5,14),(10,9),(16,6)]), fill="#e6bf7c", width=2)
    return metal.resize(size, FILTER)


def build(path):
    source = Image.open(path).convert("RGBA")
    if source.size != (2172, 724):
        raise ValueError("Expected the original 2172 x 724 concept")
    MEDIA.mkdir(exist_ok=True)
    panel = source.copy()
    outline = Image.new("L", source.size)
    ImageDraw.Draw(outline).polygon([(165,129),(189,108),(212,79),(1957,79),
        (1978,104),(2003,126),(2004,593),(1974,614),(1952,645),(217,645),
        (198,621),(164,595)], fill=255)
    panel.putalpha(outline)
    panel = nine_slice(panel, (164,79,2005,646), (108,68), (256,128),
        (20,13), (430,680), (282,306), (465,544,739,614))
    leather = source.crop((465,544,739,614)).resize(panel.size, FILTER)
    blend = Image.new("L", panel.size)
    blend.putdata([min(255, max(0, (min(x,255-x,y,127-y) - 4) * 34),
                       max(0, (min(x,255-x) + min(y,127-y) - 20) * 15))
                   for y in range(128) for x in range(256)])
    panel = Image.composite(leather, panel, blend)
    panel.alpha_composite(chased_edge(panel.size, 11, 1.22))
    panel.save(MEDIA / "Panel.tga")
    edge = chased_edge((128,32), 5, 0.78)
    edge.save(MEDIA / "Edge.tga")

    # A clear strip of the reference's green enamel contains the original
    # vertical lighting but no lettering. Use luminance so any profile can tint it.
    face = source.crop((358,169,410,250)).resize((128,32), FILTER)
    face = ImageOps.autocontrast(ImageOps.grayscale(face), cutoff=2)
    ImageOps.colorize(face, "#424242", "#f5f5f5").convert("RGBA").save(MEDIA / "Face.tga")

    crest = gold_cutout(source, (779,12,1395,124))
    # Keep the dark enamel within the medallion and remove the scenery outside it.
    disc = Image.new("L", crest.size)
    ImageDraw.Draw(disc).ellipse((256,4,355,108), fill=255)
    crest.putalpha(ImageChops.lighter(crest.getchannel("A"), disc))
    crest.resize((256,64), FILTER).save(MEDIA / "Crest.tga")

    icons = Image.new("RGBA", (256,128))
    cells = [(1168,341,1243,411), (1453,342,1520,407), (1736,342,1811,413),
             (1249,482,1318,548), (1667,483,1741,550), (289,187,353,239)]
    for i, area in enumerate(cells):
        symbol = gold_cutout(source, area, green=i == 3)
        if i == 5:
            # Exclude the green selected-profile fill behind the gold check.
            symbol.putalpha(Image.frombytes("L", symbol.size, bytes(
                min(a, max(0, (r - g + 4) * 14)) for r,g,b,a in symbol.get_flattened_data())))
        symbol.thumbnail((60,60), FILTER)
        x, y = (i % 4)*64, (i // 4)*64
        icons.paste(symbol, (x + (64-symbol.width)//2, y + (64-symbol.height)//2))
    icons.save(MEDIA / "Symbols.tga")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("reference", type=Path)
    build(parser.parse_args().reference)
