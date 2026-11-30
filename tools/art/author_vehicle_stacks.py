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


def project(frames, bank, angle=0, view=0):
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
        offset = ((lean, -lift), (-lift, -lean), (-lean, lift), (lift, lean))[view]
        result.alpha_composite(layer, offset)
    return result


TURNAROUND = (176, 112)


def elevated(frames, direction):
    """Orthographic profile previews using the same 15 physical car slices."""
    result = Image.new("RGBA", TURNAROUND)
    side = max(BODY)
    for z, frame in enumerate(frames):
        plane = Image.new("RGBA", (side, side))
        plane.paste(frame, ((side-frame.width)//2, (side-frame.height)//2))
        face = plane.rotate(180 - 90 * direction, Image.Resampling.NEAREST)
        plane = face.resize((side, round(side * .40)), Image.Resampling.NEAREST)
        result.alpha_composite(plane, ((TURNAROUND[0]-plane.width)//2, 40 - round(1.45*z)))
    return result


def main():
    sheet = Image.open(ART / "players.png").convert("RGBA")
    layers = Image.new("RGBA", (BODY[0] * SECTION_COUNT, BODY[1] * len(COCKPITS)))
    poses = Image.new("RGBA", (POSE_CELL[0] * (len(BANK_PIXELS) + 1), POSE_CELL[1] * len(COCKPITS)))
    side_poses = [Image.new("RGBA", poses.size) for _ in range(3)]
    reference = Image.new("RGBA", (TURNAROUND[0]*4, TURNAROUND[1]*len(COCKPITS)))
    for index in range(len(COCKPITS)):
        source = car_source(sheet, index)
        stack = sections(source, index)
        for direction in range(4):
            reference.paste(elevated(stack, direction), (direction * TURNAROUND[0], index * TURNAROUND[1]))
        for z, frame in enumerate(stack):
            layers.paste(frame, (z * BODY[0], index * BODY[1]))
        for column, bank in enumerate(BANK_PIXELS):
            origin = (column * POSE_CELL[0], index * POSE_CELL[1])
            poses.paste(project(stack, bank), origin)
            for view, atlas in enumerate(side_poses, 1):
                atlas.paste(project(stack, bank, view=view), origin)
        preview = (len(BANK_PIXELS) * POSE_CELL[0], index * POSE_CELL[1])
        poses.paste(project(stack, 0, -32), preview)
        for view, atlas in enumerate(side_poses, 1):
            atlas.paste(project(stack, 0, -32, view=view), preview)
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
    for view, atlas in enumerate(side_poses, 1):
        output = ART / f"vehicle_stack_poses_{view}.png"
        atlas.save(output, optimize=True)
        records["files"][output.relative_to(ROOT).as_posix()] = {
            "method": "15 registered slices projected for the cardinal overhead camera",
            "status": "GAME_ASSET",
            "derived_from": "assets/art/players.png",
            "generated_by": "tools/art/author_vehicle_stacks.py",
            "grid": [14, 3],
            "sha256": hashlib.sha256(output.read_bytes()).hexdigest(),
        }
    output = ART / "vehicle_turnarounds.png"
    reference.save(output, optimize=True)
    records["files"][output.relative_to(ROOT).as_posix()] = {
        "method": "Front, right, rear and left orthographic projections of the 15 registered vehicle slices",
        "status": "GAME_ASSET",
        "derived_from": "assets/art/players.png",
        "generated_by": "tools/art/author_vehicle_stacks.py",
        "grid": [4, 3],
        "sha256": hashlib.sha256(output.read_bytes()).hexdigest(),
    }
    provenance.write_text(json.dumps(records, indent=2, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main()
