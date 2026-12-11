"""Bake eight-direction, two-texel-per-unit pixel stacks for the story bosses."""

from dataclasses import dataclass
import hashlib
import json
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw

from author_world_stacks import pack


ROOT = Path(__file__).resolve().parents[2]
ORIGIN = (192, 176)
CELL = (384, 352)
POSES = ("idle", "rolling", "charge", "firing", "recover", "defeated")
STEEL = ((25, 31, 42), (53, 66, 79), (109, 130, 143), (161, 185, 190))
TIRE = ((17, 20, 30), (35, 42, 52), (63, 73, 82), (98, 112, 119))
BRASS = ((51, 33, 34), (98, 60, 41), (171, 109, 61), (231, 170, 97))
ICE = ((20, 39, 56), (31, 76, 101), (62, 130, 151), (128, 203, 210))
GLASS = ((17, 25, 40), (29, 43, 62), (49, 82, 110), (108, 152, 173))
DARK_STEEL = ((20, 24, 34), (36, 45, 57), (61, 76, 87), (109, 129, 135))
COPPER = ((47, 31, 32), (81, 48, 40), (125, 78, 58), (209, 140, 93))


@dataclass(frozen=True)
class Part:
    polygon: tuple
    bottom: int
    top: int
    colors: tuple


def plate(x1, y1, x2, y2, corner, bottom, top, colors):
    polygon = ((x1 + corner, y1), (x2 - corner, y1), (x2, y1 + corner),
               (x2, y2 - corner), (x2 - corner, y2), (x1 + corner, y2),
               (x1, y2 - corner), (x1, y1 + corner))
    return Part(polygon, bottom, top, colors)


def wheels(rolling):
    parts = []
    for x in (-45, 45):
        for y in (-36, 33):
            parts.append(plate(x - 11, y - 15, x + 11, y + 15, 5, 0, 11, TIRE))
            for dy in range(-10 + rolling, 12, 5):
                parts.append(plate(x - 9, y + dy, x + 9, y + dy + 1, 0, 11, 12, DARK_STEEL))
            parts.append(plate(x - 6, y - 6, x + 6, y + 6, 3, 11, 13, DARK_STEEL))
    return parts


def tracked_hull(rolling):
    parts = []
    for x in (-46, 46):
        parts.append(plate(x - 14, -42, x + 14, 43, 7, 0, 9, TIRE))
        for y in range(-34 + rolling, 38, 7):
            parts.append(plate(x - 10, y, x + 10, y + 3, 1, 9, 10, STEEL))
    parts.extend((
        plate(-43, -42, 43, 39, 8, 4, 12, STEEL),
        plate(-33, -37, 33, 40, 7, 12, 21, BRASS),
        plate(-29, -31, 29, -14, 4, 21, 25, STEEL),
        plate(-27, 28, 27, 38, 3, 21, 24, BRASS),
        plate(-21, 32, 21, 41, 3, 7, 12, STEEL),
    ))
    for x in (-39, 39):
        parts.append(plate(x - 12, -26, x + 12, 22, 4, 9, 16, BRASS))
        for y in (-18, -5, 8):
            parts.append(plate(x - 5, y, x + 5, y + 3, 1, 16, 17, TIRE))
    return parts


def pursuit_hull(rolling):
    parts = wheels(rolling)
    parts.extend((
        Part(((-32, -54), (30, -54), (41, -43), (39, 38), (32, 49),
              (20, 58), (-20, 58), (-32, 48), (-39, 38), (-42, -43)), 4, 13, STEEL),
        Part(((-30, -48), (27, -48), (35, -34), (31, 32), (25, 49),
              (15, 55), (-15, 55), (-25, 48), (-34, 30), (-36, -34)), 13, 19, ICE),
        plate(-24, 40, 24, 54, 4, 7, 12, STEEL),
        plate(-28, -51, 28, -35, 4, 19, 25, STEEL),
        plate(-26, -32, 26, -14, 6, 19, 26, GLASS),
        plate(-23, -28, 23, -22, 3, 26, 27, ICE),
        plate(-23, 25, 23, 42, 6, 19, 21, ICE),
    ))
    for x in (-32, 32):
        parts.append(plate(x - 5, -28, x + 5, 30, 3, 10, 16, ICE))
        parts.append(plate(x - 5, -20, x + 5, 17, 3, 16, 19, DARK_STEEL))
    for x in (-21, 21):
        parts.append(plate(x - 6, -55, x + 6, -49, 1, 9, 12, BRASS))
    return parts


def inside(points, x, y):
    """Convex part polygons share a clockwise winding in the source grid."""
    return all(
        (b[0] - a[0]) * (y - a[1]) - (b[1] - a[1]) * (x - a[0]) > 5
        for a, b in zip(points, points[1:] + points[:1])
    )


def plate_wear(part):
    if part.colors in (TIRE, GLASS, DARK_STEEL):
        return
    xlo, xhi = min(x for x, _ in part.polygon), max(x for x, _ in part.polygon)
    ylo, yhi = min(y for _, y in part.polygon), max(y for _, y in part.polygon)
    # Hull-space marks rotate together with the plating and survive roll frames.
    rng = random.Random(xlo * 65537 + ylo * 257 + part.top)
    for _ in range((xhi - xlo) * (yhi - ylo) // 94):
        x, y = rng.randrange(xlo, xhi), rng.randrange(ylo, yhi)
        reach = rng.choice((1, 1, 2, 3))
        box = ((x, y), (x + reach, y), (x + reach, y + 1), (x, y + 1))
        if all(inside(part.polygon, px, py) for px, py in box):
            shade = rng.choice((-26, -15, 15, 26))
            color = tuple(max(0, min(channel + shade, 255)) for channel in part.colors[2])
            yield box, color


def raster(stage, pose, direction):
    angle = direction * math.tau / 8
    cosine, sine = math.cos(angle), math.sin(angle)
    image = Image.new("RGBA", CELL)
    draw = ImageDraw.Draw(image)
    accent = BRASS if stage == 0 else ICE
    rolling = 2 if pose == "rolling" else 0
    parts = tracked_hull(rolling) if stage == 0 else pursuit_hull(rolling)

    # Separate armor plates physically part to expose a recessed hatch.
    hatch_top = 24 if stage == 0 else 22
    gap = 13 if pose == "recover" else 2
    parts.extend((
        plate(-25, -9, 25, 23, 6, 13, hatch_top - 2, TIRE),
        plate(-28, -8, -gap, 24, 3, hatch_top - 2, hatch_top, accent),
        plate(gap, -8, 28, 24, 3, hatch_top - 2, hatch_top, accent),
    ))
    recoil = 5 if pose == "firing" else 0
    for side in (-1, 1):
        x = side * (30 if stage == 0 else 31)
        parts.append(plate(x - 8, -7, x + 8, 21, 3, 14, 21, DARK_STEEL))
        parts.append(plate(x - 5, -5 - recoil, x + 5, 24 - recoil, 2, 21, 24, accent))
        parts.append(plate(x - 6, 12 - recoil, x + 6, 16 - recoil, 1, 24, 25,
                           COPPER if pose in ("charge", "firing") else STEEL))

    def project(point, z):
        x, y = point
        return (round(ORIGIN[0] + 2 * (x * cosine - y * sine - z / 8)),
                round(ORIGIN[1] + 2 * (x * sine + y * cosine - z * .58)))

    # Assemble thin horizontal material sections, from contact patch to roof.
    # Paint the exposed cap and its lit edges before the next height occludes it.
    for z in range(28):
        for part in parts:
            if not part.bottom <= z <= part.top:
                continue
            corners = [project(point, z) for point in part.polygon]
            side = part.colors[0 if z % 5 == 0 else 1]
            if z == part.top:
                draw.polygon(corners, fill=part.colors[2], outline=part.colors[0], width=2)
                for box, color in plate_wear(part):
                    draw.polygon([project(point, z) for point in box], fill=color)
                for a, b in zip(corners, corners[1:] + corners[:1]):
                    if b[0] > a[0]:
                        draw.line((a, b), fill=part.colors[3], width=2)
            else:
                draw.polygon(corners, fill=side)

    def decal(points, z, color):
        draw.polygon([project(point, z) for point in points], fill=color)

    # Material facets and scuffed edges are grouped, with a few deliberate
    # accents on each panel. The nose and tail read differently in silhouette.
    for side in (-1, 1):
        def marking(points, z, color):
            decal([(x * side, y) for x, y in points], z, color)

        marking(((16, 2), (24, 2), (24, 15), (20, 20), (16, 20)), hatch_top, accent[1])
        marking(((16, 2), (23, 2), (23, 5), (16, 5)), hatch_top, accent[3])
        marking(((20, 8), (24, 8), (24, 10), (20, 10)), hatch_top, STEEL[2])
        for y in (1, 17):
            marking(((25, y), (27, y), (27, y + 2), (25, y + 2)), hatch_top, STEEL[3])
        if stage == 0:
            for y in (-18, -9, 0, 9):
                marking(((34, y), (43, y), (43, y + 2), (32, y + 2)), 17, BRASS[3])
            marking(((13, 29), (24, 29), (23, 33), (12, 33)), 24, BRASS[3])
            marking(((14, -27), (26, -27), (26, -23), (14, -23)), 25, COPPER[2])
        else:
            marking(((12, 27), (24, 30), (22, 36), (15, 34)), 21, STEEL[2])
            marking(((14, 35), (22, 37), (21, 40), (12, 38)), 21, (185, 220, 221))
            marking(((15, -45), (25, -45), (25, -41), (15, -41)), 25, (192, 104, 75))
            marking(((17, -43), (23, -43), (23, -41), (17, -41)), 25, (236, 150, 103))
            marking(((15, -25), (23, -25), (20, -21), (12, -22)), 27, GLASS[3])

    if pose == "recover":
        decal(((-13, -10), (13, -10), (17, 0), (13, 10), (-13, 10), (-17, 0)), 0, (19, 31, 40))
        decal(((-9, -6), (9, -6), (12, 0), (9, 6), (-9, 6), (-12, 0)), 0, accent[1])
        decal(((-5, -4), (5, -4), (7, 0), (5, 4), (-5, 4), (-7, 0)), 0, accent[3])

    if pose == "defeated":
        wreck = Image.new("RGBA", CELL)
        wreck.paste((83, 71, 66), (0, 0, *CELL))
        wreck.putalpha(image.getchannel("A"))
        image = Image.blend(image, wreck, .45)
    return image


def main():
    manifest = {"density": 2, "directions": 8, "poses": list(POSES), "stages": []}
    provenance = ROOT / "assets/PROVENANCE.json"
    data = json.loads(provenance.read_text())
    preview = Image.new("RGBA", (8 * 114, 4 * 107), "#131a24")
    for stage in range(2):
        frames = []
        offsets = []
        for pose in POSES:
            for direction in range(8):
                image = raster(stage, pose, direction)
                bounds = image.getbbox()
                offsets.append((bounds[0] - ORIGIN[0], bounds[1] - ORIGIN[1]))
                frames.append(("boss", len(frames), image.crop(bounds)))
                if pose in ("idle", "recover"):
                    thumb = image.resize((114, 105), Image.Resampling.NEAREST)
                    row = 2 * stage + int(pose == "recover")
                    preview.alpha_composite(thumb, (direction * 114, row * 107))
        texture, regions = pack(frames)
        asset = f"assets/art/boss_stacks_{stage}.png"
        texture.save(ROOT / asset, optimize=True)
        manifest["stages"].append([regions["boss"][str(i)] + list(offset) for i, offset in enumerate(offsets)])
        data["files"][asset] = {
            "method": "Original horizontal pixel slices with hull-space material wear and fixed pivots",
            "status": "GAME_ASSET",
            "generated_by": "tools/art/author_boss_stacks.py",
            "sha256": hashlib.sha256((ROOT / asset).read_bytes()).hexdigest(),
        }
    (ROOT / "data/boss_stacks.json").write_text(json.dumps(manifest, separators=(",", ":")) + "\n")
    provenance.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n")
    preview.save(ROOT / "tools/art/boss_turnarounds.png", optimize=True)


if __name__ == "__main__":
    main()
