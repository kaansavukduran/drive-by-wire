"""Bake sixteen-direction, two-texel-per-unit pixel stacks for the story bosses."""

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


DIRECTIONS = 16
GOLD = ((68, 33, 38), (153, 73, 36), (243, 159, 61), (255, 236, 147))
ENAMEL = ((22, 26, 49), (32, 51, 88), (54, 96, 153), (142, 213, 238))
FROST = ((21, 35, 61), (41, 82, 124), (121, 193, 210), (221, 255, 255))
RUST = ((45, 23, 37), (104, 38, 40), (174, 61, 41), (255, 141, 69))
INK = (13, 14, 29)


def tracked_hull(rolling):
    parts = [plate(-44, -39, 44, 39, 11, 3, 13, DARK_STEEL)]
    for x in (-47, 47):
        parts.append(plate(x-13, -42, x+13, 44, 6, 0, 10, TIRE))
        for y in range(-38+rolling, 40, 7):
            parts.append(plate(x-12, y, x+12, y+5, 2, 10, 12, DARK_STEEL))
            parts.append(plate(x-9, y+1, x+9, y+3, 1, 12, 13, STEEL))
        # Two-part mudguards leave a visible strip of moving tread.
        for y in (-30, 8):
            parts.extend((
                plate(x-8, y, x+8, y+28, 4, 12, 18, COPPER),
                plate(x-6, y+2, x+6, y+25, 3, 18, 20, RUST),
                plate(x-4, y+3, x+4, y+7, 1, 20, 21, GOLD),
            ))
            for dy in (10, 15, 20):
                parts.append(plate(x-4, y+dy, x+4, y+dy+3, 1, 20, 21, TIRE))
    parts.extend((
        plate(-38, -41, 38, 43, 12, 10, 18, COPPER),
        plate(-36, -37, 36, 41, 12, 18, 20, BRASS),
        plate(-28, -38, 28, -11, 7, 20, 26, DARK_STEEL),
        plate(-19, -41, 19, -22, 5, 21, 27, COPPER),
        plate(-24, 26, 24, 44, 6, 20, 22, RUST),
        plate(-17, 38, 17, 46, 3, 9, 16, STEEL),
    ))
    for x in (-31, 31):
        parts.append(plate(x-6, -31, x+6, -10, 3, 20, 25, STEEL))
        for y in (-28, -23, -18):
            parts.append(plate(x-4, y, x+4, y+3, 1, 25, 26, TIRE))
    return parts


def pursuit_hull(rolling):
    parts = []
    # Wide staggered axles, exposed tires and split front fenders.
    for side in (-1, 1):
        for y, span in ((-35, 46), (32, 43)):
            x = side*span
            parts.append(plate(x-11, y-16, x+11, y+16, 5, 0, 12, TIRE))
            for dy in range(-13+rolling, 12, 5):
                for s in (-1, 1):
                    parts.append(Part(tuple((x+s*u, y+dy+v) for u,v in
                                      ((1,0),(10,2),(10,4),(1,3))), 12, 13, DARK_STEEL))
            x -= side*7
            parts.extend((
                plate(x-7, y-14, x+7, y+13, 4, 13, 18, ENAMEL),
                plate(x-4, y-11, x+4, y+9, 3, 18, 20, FROST),
            ))
        x = side*33
        parts.append(plate(x-8, -20, x+8, 22, 5, 6, 15, DARK_STEEL))
        for y in (-15, -8, -1, 6, 13):
            parts.append(plate(x-6, y, x+6, y+4, 2, 15, 17, STEEL))
    parts.extend((
        plate(-36, -52, 36, 51, 15, 5, 14, DARK_STEEL),
        Part(((-31,-50),(31,-50),(38,-37),(29,23),(33,38),(18,58),
              (-18,58),(-33,38),(-29,23),(-38,-37)), 14, 19, ENAMEL),
        plate(-23, 42, 23, 57, 6, 10, 15, STEEL),
        plate(-31, -41, 31, -12, 9, 19, 23, FROST),
        plate(-26, -36, 26, -14, 8, 23, 28, GLASS),
        plate(-31, -52, 31, -41, 4, 19, 25, DARK_STEEL),
        plate(-38, -52, 38, -45, 3, 25, 27, ENAMEL),
        plate(-21, 31, 21, 51, 6, 19, 21, ICE),
    ))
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
    angle = direction * math.tau / DIRECTIONS
    cosine, sine = math.cos(angle), math.sin(angle)
    image = Image.new("RGBA", CELL)
    draw = ImageDraw.Draw(image)
    accent = BRASS if stage == 0 else ENAMEL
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
        # Register the roof around the core. Depth always falls down-screen,
        # including the rear shot where the canopy must clear the hatch.
        z -= 19
        return (round(ORIGIN[0] + 2 * (x * cosine - y * sine - z / 8)),
                round(ORIGIN[1] + 2 * (x * sine + y * cosine - z * .58)))

    # Assemble thin horizontal material sections, from contact patch to roof.
    # Paint the exposed cap and its lit edges before the next height occludes it.
    for z in range(29):
        for part in parts:
            if not part.bottom <= z <= part.top:
                continue
            corners = [project(point, z) for point in part.polygon]
            side = part.colors[0 if z == part.bottom or z % 6 == 0 else 1]
            if z == part.top:
                draw.polygon(corners, fill=part.colors[2], outline=part.colors[0], width=2)
                for box, color in plate_wear(part):
                    draw.polygon([project(point, z) for point in box], fill=color)
                for a, b in zip(corners, corners[1:] + corners[:1]):
                    dx, dy = b[0]-a[0], b[1]-a[1]
                    if dx > dy:
                        draw.line((a, b), fill=part.colors[3], width=2)
                    elif dx < dy:
                        draw.line((a, b), fill=part.colors[0], width=3)
            else:
                draw.polygon(corners, fill=side)
                # Screen-space key light catches left-facing bevels.
                for a, b in zip(corners, corners[1:] + corners[:1]):
                    if a[1] > b[1] and z % 6:
                        draw.line((a, b), fill=part.colors[2], width=2)

    def decal(points, z, color):
        draw.polygon([project(point, z) for point in points], fill=color)

    # Facets are authored in local hull coordinates. Paired slashes on the
    # interceptor and the split sun on the crawler remain legible at phone size.
    def line(points, z, color, width=2):
        draw.line([project(p, z) for p in points], fill=color, width=width)

    def ring(x, y, z, radius, color, n=12):
        decal([(x+radius*math.cos(i*math.tau/n), y+radius*math.sin(i*math.tau/n))
               for i in range(n)], z, color)

    hot = pose in ("charge", "firing")
    trim = GOLD if stage == 0 else FROST
    lamp = (255, 99, 46) if stage == 0 else (51, 210, 255)
    glare = (255, 250, 207) if stage == 0 else (211, 255, 255)
    for sign in (-1, 1):
        def poly(points, z, color):
            decal([(sign*x, y) for x, y in points], z, color)

        def stripe(points, z, color, width=2):
            line([(sign*x, y) for x, y in points], z, color, width)

        if stage == 0:
            # Engine fin bank, deep vents and paired hazard blades.
            for y in (-38, -34, -30, -26):
                stripe([(3,y),(15,y)],27,INK,5)
                stripe([(3,y+1),(14,y+1)],27,STEEL[2])
            poly([(0,27),(21,27),(16,38),(0,43)],22,COPPER[1])
            stripe([(0,40),(17,34),(20,29)],22,GOLD[2],5)
            stripe([(0,39),(15,33)],22,GOLD[3])
            for x in (4,9,14):
                stripe([(x,28),(x-1,33)],22,INK,5)
            for y in (-31,5):
                stripe([(42,y+4),(42,y+24)],21,BRASS[3])
                stripe([(44,y+23),(49,y+23)],21,INK,3)
        else:
            # Black wraparound glass, reflection and running lights.
            poly([(1,-33),(18,-33),(24,-27),(20,-17),(1,-17)],28,INK)
            poly([(3,-32),(17,-32),(23,-27),(20,-21),(4,-25)],28,ENAMEL[1])
            poly([(3,-32),(17,-32),(22,-28),(6,-29)],28,ICE[2])
            stripe([(8,-32),(15,-32),(20,-29)],28,FROST[3])
            stripe([(3,-20),(19,-18),(24,-23)],28,ICE[2])
            stripe([(8,-46),(31,-46)],27,INK,6)
            stripe([(14,-46),(29,-46)],27,(255,70,61),4)
            stripe([(19,-46),(27,-46)],27,(255,207,132))
            for y, x in ((-35,39),(32,36)):
                stripe([(x-3,y-7),(x-3,y+6)],20,FROST[3])
                stripe([(x+2,y-6),(x+2,y+5)],20,ENAMEL[1],4)
            poly([(0,32),(19,30),(25,42),(15,54),(0,56)],21,ENAMEL[1])
            poly([(1,33),(14,34),(5,51),(1,53)],21,ICE[2])
            stripe([(1,53),(6,49),(14,34)],21,FROST[3],3)
            stripe([(11,51),(22,40),(24,34)],21,INK,8)
            stripe([(12,50),(22,40),(24,34)],21,lamp,5)
            stripe([(15,46),(22,40)],21,glare,3)
            for y in (36,40,44):
                stripe([(2,y),(9-(y-36)*.5,y)],21,ENAMEL[1],3)
        # Recessed independent shoulder housings with four light cells.
        x = 29 if stage == 0 else 31
        r = recoil
        poly([(x-5,-6-r),(x+5,-6-r),(x+6,15-r),(x-6,15-r)],24,INK)
        stripe([(x-6,-3-r),(x-6,14-r)],24,trim[3])
        stripe([(x+6,-3-r),(x+6,14-r)],24,trim[2],3)
        for y in (-3,1,5,9):
            stripe([(x-3,y-r),(x+3,y-r)],24,lamp if hot else STEEL[2],4)
            stripe([(x-2,y-r),(x+2,y-r)],24,glare if hot else DARK_STEEL[3])
        stripe([(x-5,21-r),(x+5,21-r)],24,trim[3],3)

    # Keep the recessed reactor centered on the same gameplay pivot in
    # every view. The retaining bolts and split doors carry the stage trim.
    opened = pose == "recover"
    ring(0,0,19,23,INK)
    ring(0,0,19,21,trim[2])
    ring(0,0,19,19,DARK_STEEL[1])
    ring(0,0,19,17,INK)
    for i in range(12):
        a = i*math.tau/12
        x, y = 20*math.cos(a), 20*math.sin(a)
        ring(x,y,19,1.6,INK,6)
        ring(x-.3,y-.3,19,.9,trim[3],6)
    if opened:
        for radius, color in ((14,(19,70,78)),(12,(31,142,146)),(10,INK),
                              (8,(43,215,191)),(5,(192,255,222)),(3,(255,255,240))):
            ring(0,0,19,radius,color,8)
        for side in (-1,1):
            line([(side*8,-8),(side*12,-4),(side*12,4),(side*8,8)],19,glare,3)
    else:
        for s in (-1,1):
            def cover(points, color):
                decal([(s*x,y) for x,y in points],19,color)
            cover([(1,-17),(11,-13),(16,-6),(16,8),(9,15),(1,17)],accent[1])
            cover([(1,-16),(10,-12),(14,-7),(6,7),(1,10)],accent[2])
            cover([(1,-15),(10,-12),(12,-9),(1,-6)],trim[2])
            line([(s,-16),(10*s,-12),(14*s,-7)],19,trim[3],3)
            if stage == 0:
                cover([(1,-10),(11,0),(1,10)],INK)
                cover([(2,-6),(8,0),(2,6)],lamp if hot else GOLD[2])
                cover([(2,-3),(5,0),(2,3)],glare)
            else:
                for y in (-4,3):
                    line([(2*s,y+5),(10*s,y-1)],19,INK,7)
                    line([(2*s,y+4),(10*s,y-2)],19,lamp if hot else FROST[2],4)
            for y in (-4,1,6):
                line([(12*s,y),(15*s,y-2)],19,INK,3)

    if pose == "defeated":
        wreck = Image.new("RGBA", CELL)
        wreck.paste((83, 71, 66), (0, 0, *CELL))
        wreck.putalpha(image.getchannel("A"))
        image = Image.blend(image, wreck, .45)
    return image


def main():
    manifest = {"density": 2, "directions": DIRECTIONS, "poses": list(POSES), "stages": []}
    provenance = ROOT / "assets/PROVENANCE.json"
    data = json.loads(provenance.read_text())
    preview = Image.new("RGBA", (DIRECTIONS * 160, 4 * 154), "#131a24")
    for stage in range(2):
        frames = []
        offsets = []
        for pose in POSES:
            for direction in range(DIRECTIONS):
                image = raster(stage, pose, direction)
                bounds = image.getbbox()
                assert bounds[0] > 0 and bounds[1] > 0 and bounds[2] < CELL[0] and bounds[3] < CELL[1]
                offsets.append((bounds[0] - ORIGIN[0], bounds[1] - ORIGIN[1]))
                frames.append(("boss", len(frames), image.crop(bounds)))
                if pose in ("idle", "recover"):
                    thumb = image.resize((160, 147), Image.Resampling.NEAREST)
                    row = 2 * stage + int(pose == "recover")
                    preview.alpha_composite(thumb, (direction * 160, row * 154))
        texture, regions = pack(frames, width=3072)
        assert texture.height <= 4096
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
