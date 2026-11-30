"""Derive registered sprite-stack sections and bank poses from Drive-By Wire's cars."""

import hashlib
import json
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / "assets/art"
SOURCE_CELL = 627
DENSITY = 2
BODY = (48 * DENSITY, 74 * DENSITY)
SECTION_COUNT = 15
POSE_CELL = (64 * DENSITY, 96 * DENSITY)
BANK_PIXELS = tuple(range(-6, 7))

# Longitudinal centers of Aion's open cockpit differ with each hood and trunk.
COCKPITS = ((23, 36, 11, 17), (23, 37, 11, 17), (24, 37, 10, 17))


def car_source(sheet, index):
    x, y = index % 2 * SOURCE_CELL, index // 2 * SOURCE_CELL
    source = sheet.crop((x, y, x + SOURCE_CELL, y + SOURCE_CELL))
    source = source.resize(BODY, Image.Resampling.NEAREST)
    source.putalpha(source.getchannel("A").point(lambda a: 255 if a >= 240 else 0))
    return source


def relief(source, index):
    """Get the top occupied slice at each pixel of the authored top-view footprint."""
    width, length = BODY
    cx, cy, rx, ry = (value * DENSITY for value in COCKPITS[index])
    mask = source.getchannel("A")
    pixels = source.load()
    relief_map = {}
    for y in range(length):
        for x in range(width):
            r, g, b, a = pixels[x, y]
            if not a:
                continue
            edge = 4
            for radius in range(1, 5):
                neighborhood = [(x - radius*DENSITY, y), (x + radius*DENSITY, y),
                                (x, y - radius*DENSITY), (x, y + radius*DENSITY)]
                if any(not 0 <= nx < width or not 0 <= ny < length or not mask.getpixel((nx, ny))
                       for nx, ny in neighborhood):
                    edge = radius - 1
                    break
            top = 5 + min(edge, 3)
            # Low dark tread and raised bodywork have separate profiles.
            if abs(x - cx) >= 12 * DENSITY and max(r, g, b) < 113:
                top = 3 + min(edge, 2)
            else:
                cockpit = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
                if cockpit <= 1.0:
                    top = 9 + round((1.0 - cockpit) * 3)
                    if r > g + 25 and b > g + 6 and r >= 135 and cockpit <= .82:
                        top = 13 + int(cockpit < .46)
                elif edge >= 3 and y > cy + 8 * DENSITY:
                    top += (0, 1, 0)[index]
            relief_map[x, y] = top
    return relief_map


def sections(source, index):
    heights = relief(source, index)
    frames = [Image.new("RGBA", BODY) for _ in range(SECTION_COUNT)]
    for (x, y), top in heights.items():
        r, g, b, a = source.getpixel((x, y))
        for z in range(top + 1):
            shade = 1.0 if z == top else .45 + .30 * z / top
            frames[z].putpixel((x, y), (round(r * shade), round(g * shade), round(b * shade), a))
    return frames


def project(frames, bank, angle=0):
    result = Image.new("RGBA", POSE_CELL)
    offset_x = (POSE_CELL[0] - BODY[0]) // 2
    offset_y = (POSE_CELL[1] - BODY[1]) // 2 + 3 * DENSITY
    for z, frame in enumerate(frames):
        lift = round(z * .78 * DENSITY)
        lean = round((bank - 2) * z * DENSITY / (SECTION_COUNT - 1))
        layer = Image.new("RGBA", POSE_CELL)
        layer.alpha_composite(frame, (offset_x, offset_y))
        if angle:
            layer = layer.rotate(angle, Image.Resampling.NEAREST)
        result.alpha_composite(layer, (lean, -lift))
    return result


def main():
    sheet = Image.open(ART / "players.png").convert("RGBA")
    layers = Image.new("RGBA", (BODY[0] * SECTION_COUNT, BODY[1] * len(COCKPITS)))
    poses = Image.new("RGBA", (POSE_CELL[0] * (len(BANK_PIXELS) + 1), POSE_CELL[1] * len(COCKPITS)))
    for index in range(len(COCKPITS)):
        source = car_source(sheet, index)
        stack = sections(source, index)
        for z, frame in enumerate(stack):
            layers.paste(frame, (z * BODY[0], index * BODY[1]))
        for column, bank in enumerate(BANK_PIXELS):
            poses.paste(project(stack, bank), (column * POSE_CELL[0], index * POSE_CELL[1]))
        poses.paste(project(stack, 0, -32), (len(BANK_PIXELS) * POSE_CELL[0], index * POSE_CELL[1]))
    layers.save(Path(__file__).with_name("vehicle_stack_sections.png"), optimize=True)
    poses_path = ART / "vehicle_stack_poses.png"
    poses.save(poses_path, optimize=True)
    art_path = ROOT / "data/visual_art.json"
    art = json.loads(art_path.read_text())
    art["sheets"]["vehicle_stack"].update(size=list(poses.size),
        sha256=hashlib.sha256(poses_path.read_bytes()).hexdigest())
    art_path.write_text(json.dumps(art, indent=2, ensure_ascii=False) + "\n")
    provenance = ROOT / "assets/PROVENANCE.json"
    records = json.loads(provenance.read_text())
    for path in [poses_path, Path(__file__).with_name("vehicle_stack_sections.png")]:
        records["files"][path.relative_to(ROOT).as_posix()]["sha256"] = hashlib.sha256(path.read_bytes()).hexdigest()
    provenance.write_text(json.dumps(records, indent=2, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main()
