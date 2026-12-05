"""Create detailed, seamless world tiles registered to the existing six biomes."""
import hashlib
import json
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
WORLD = 640
DENSITY = 2
SIZE = WORLD * DENSITY
SAMPLES = ((192, 288), (288, 352), (352, 448))
PALETTES = (
    ((115, 93, 73), (73, 53, 53), (191, 146, 96)),
    ((82, 106, 128), (35, 62, 81), (148, 193, 211)),
    ((50, 99, 104), (24, 54, 68), (108, 193, 183)),
    ((99, 132, 159), (47, 75, 107), (180, 216, 227)),
    ((115, 71, 68), (69, 33, 41), (217, 128, 82)),
    ((112, 94, 132), (50, 42, 74), (181, 155, 201)),
)


def registered(source, columns):
    # Crop one column around each authored road edge before mapping to world pixels.
    out = Image.new("RGB", (SIZE, SIZE))
    positions = (0, 192, 288, 352, 448, WORLD)
    for i, (left, right) in enumerate(zip(positions, positions[1:])):
        patch = source.crop((columns[i], 2, columns[i+1], source.height-2))
        patch = patch.resize(((right-left)*DENSITY, SIZE), Image.Resampling.NEAREST)
        out.paste(patch, (left*DENSITY, 0))
    # Pair equalized rows at the seam so movement has no visible flash at wrap.
    pixels = out.load()
    for y in range(40):
        weight = (40-y)/80
        for x in range(SIZE):
            a, b = pixels[x, y], pixels[x, SIZE-1-y]
            pixels[x, y] = tuple(round(i*(1-weight)+j*weight) for i, j in zip(a,b))
            pixels[x, SIZE-1-y] = tuple(round(j*(1-weight)+i*weight) for i, j in zip(a,b))
    return out


def surface(source, kind, columns):
    rng = random.Random(79041 + kind * 17)
    original = registered(source, columns)
    out = Image.blend(original.filter(ImageFilter.MedianFilter(3)), original, .78)
    draw = ImageDraw.Draw(out)
    base, shade, light = PALETTES[kind]

    # Small asphalt aggregate, elongated weathering and fine cracks. Lane markings
    # and curbs stay within their registered source strips, in every direction.
    for i in range(8800):
        x = rng.randrange(394, 886)
        y = rng.randrange(3, SIZE-4)
        if abs(x-576) < 7 or abs(x-704) < 7:
            continue
        r, g, b = original.getpixel((x,y))
        if max(r,g,b) > 114:
            continue
        strength = rng.choice((-12,-8,-5,4,7,12))
        color = tuple(max(0, min(255, channel+strength)) for channel in (r,g,b))
        draw.rectangle((x,y,x+rng.choice((0,1,2)),y+rng.randrange(1,4)), fill=color)
    for low, high in SAMPLES:
        for i in range(12):
            x = rng.randrange((low+15)*DENSITY, (high-15)*DENSITY)
            y = rng.randrange(16, SIZE-35)
            r,g,b = original.getpixel((x,y))
            if max(r,g,b) > 100:
                continue
            points = [(x,y),(x+6,y+3),(x+11,y+2),(x+17,y+7)]
            draw.line(points, fill=(max(0,r-8),max(0,g-8),max(0,b-6)), width=1)

    # High-frequency chips and mineral edges on the authored shoulders.
    for i in range(2100):
        side = rng.choice((0, 1))
        x = rng.randrange(4, 360) if side == 0 else rng.randrange(920, SIZE-7)
        y = rng.randrange(3, SIZE-7)
        color = original.getpixel((x,y))
        brightness = max(color)
        if brightness < 40 or brightness > 157:
            continue
        pigment = rng.choice((base, shade, light))
        color = tuple(round(a*.82 + b*.18) for a,b in zip(color,pigment))
        draw.polygon(((x,y),(x+2,y-1),(x+4,y+1),(x+1,y+2)), fill=color)
    return out


def scene_detail(source, seed, palette):
    """Pixel-sized ground grain and rough material edges for large scene plates."""
    rng = random.Random(seed)
    source = source.convert("RGB")
    detail = Image.new("RGBA", source.size)
    draw = ImageDraw.Draw(detail)
    width, height = source.size
    for _ in range(width * height // 145):
        x, y = rng.randrange(3, width-4), rng.randrange(3, height-4)
        r, g, b = source.getpixel((x,y))
        bright = max(r,g,b)
        if not 29 < bright < 171:
            continue
        altitude = y / height
        color = palette[rng.randrange(len(palette))]
        delta = rng.choice((-23,-14,9,16,23))
        texel = tuple(max(0, min(255, round(c * .87 + tone * .13 + delta)))
                      for c, tone in zip((r,g,b), color))
        alpha = rng.randrange(28, 104) if altitude > .48 else rng.randrange(16, 72)
        draw.rectangle((x, y, x + rng.choice((0, 1, 2)), y + rng.choice((0, 0, 1))), fill=(*texel, alpha))
    return detail


def main():
    art = json.loads((ROOT / "data/visual_art.json").read_text())
    records_path = ROOT / "assets/PROVENANCE.json"
    records = json.loads(records_path.read_text())
    sheet = Image.open(ROOT / "assets/art/terrain.png").convert("RGB")
    for i in range(6):
        x, y = i % 3 * 512, i // 3 * 512
        tile = surface(sheet.crop((x,y,x+512,y+512)), i, art["road_source_x"])
        record_image(records, tile, f"assets/road/surface_{i}.png", "assets/art/terrain.png",
                     "Seamless road, curb, aggregate and biome shoulder at two texels per world pixel")
    scenes = {
        "aftermath": ("assets/ui/road_aftermath.png", 2),
        "cliff": ("assets/art/cliff.png", 3),
        "garage": ("assets/art/garage.png", 4),
    }
    for label, (source, kind) in scenes.items():
        layer = scene_detail(Image.open(ROOT / source), 5751+kind, PALETTES[kind])
        record_image(records, layer, f"assets/art/detail_{label}.png", source,
                     "Registered transparent material detail layer for the scene backdrop")
    records_path.write_text(json.dumps(records, indent=2, ensure_ascii=False) + "\n")


def record_image(records, image, path, source, method):
    image.save(ROOT / path, optimize=True)
    records["files"][path] = {"method": method, "status": "GAME_ASSET",
                              "derived_from": source, "generated_by": "tools/art/author_road_surfaces.py",
                              "sha256": hashlib.sha256((ROOT / path).read_bytes()).hexdigest()}


if __name__ == "__main__":
    main()
