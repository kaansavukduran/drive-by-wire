"""Derive registered sprite-stack sections and bank poses from Drive-By Wire's cars."""

import hashlib
import json
from pathlib import Path

from PIL import Image, ImageEnhance, ImageFilter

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
AION_COCKPIT = Path(__file__).with_name("aion_cockpit.png")
DRIVER_ORIGINS = ((32, 50), (31, 50), (32, 52))
HEAD_ROWS = 22


def car_source(sheet, index):
    x, y = index % 2 * SOURCE_CELL, index // 2 * SOURCE_CELL
    source = sheet.crop((x, y, x + SOURCE_CELL, y + SOURCE_CELL))
    source = source.resize(BODY, Image.Resampling.NEAREST)
    source.putalpha(source.getchannel("A").point(lambda a: 255 if a >= 240 else 0))
    return source


def clear_driver(source, index):
    """Replace the old painted driver with recessed seat tones inside the cabin."""
    source = source.copy()
    ox, oy = DRIVER_ORIGINS[index]
    for y in range(oy - 1, oy + 34):
        for x in range(ox, ox + 32):
            r, g, b, a = source.getpixel((x, y))
            pink = y < oy + 27 and r >= 100 and r - g >= 19 and b - g >= 5
            blue = y < oy + 25 and b >= 68 and b - r >= 8 and b - g >= 4
            cloth = y >= oy + 20 and 37 <= x <= 57 and r >= 75 and r - g <= 36 and b >= g - 12
            if a and (pink or blue or cloth):
                light = max(0, 9 - abs(x - ox - 16)) + ((x * 3 + y * 5) % 5)
                source.putpixel((x, y), (48 + light * 2, 24 + light, 21 + light // 2, a))
    return source


def driver_slices(sprite, index):
    """Seat and head share the car's registration through every projection."""
    x, y = DRIVER_ORIGINS[index]
    head = sprite.crop((0, 0, sprite.width, HEAD_ROWS))
    coat = sprite.crop((0, HEAD_ROWS, sprite.width, sprite.height))
    layers = {}
    for z, part, origin, shade, inset in (
            (12, coat, (x, y + HEAD_ROWS - 1), .73, 1),
            (13, coat, (x, y + HEAD_ROWS - 1), 1.0, 0),
            (12, head, (x, y + 1), .69, 2),
            (13, head, (x, y + 1), .86, 1),
            (14, head, (x, y), 1.0, 0)):
        pixels = ImageEnhance.Brightness(part).enhance(shade)
        if inset:
            pixels.putalpha(part.getchannel("A").filter(ImageFilter.MinFilter(inset * 2 + 1)))
        if z not in layers:
            layers[z] = Image.new("RGBA", BODY)
        layers[z].alpha_composite(pixels, origin)
    return layers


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


def keep_outline(painted, original):
    """The gallery and driving retain the approved exterior silhouette."""
    painted = Image.composite(painted, original, painted.getchannel("A"))
    painted.putalpha(original.getchannel("A"))
    return painted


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
    driver = Image.open(AION_COCKPIT).convert("RGBA")
    layers = Image.new("RGBA", (BODY[0] * SECTION_COUNT, BODY[1] * len(COCKPITS)))
    poses = Image.new("RGBA", (POSE_CELL[0] * (len(BANK_PIXELS) + 1), POSE_CELL[1] * len(COCKPITS)))
    side_poses = [Image.new("RGBA", poses.size) for _ in range(3)]
    reference = Image.new("RGBA", (TURNAROUND[0]*4, TURNAROUND[1]*len(COCKPITS)))
    for index in range(len(COCKPITS)):
        source = car_source(sheet, index)
        original = sections(source, index)
        stack = sections(clear_driver(source, index), index)
        for z, layer in driver_slices(driver, index).items():
            stack[z].alpha_composite(layer)
        for direction in range(4):
            frame = keep_outline(elevated(stack, direction), elevated(original, direction))
            reference.paste(frame, (direction * TURNAROUND[0], index * TURNAROUND[1]))
        for z, frame in enumerate(stack):
            layers.paste(frame, (z * BODY[0], index * BODY[1]))
        frames = [(bank, 0) for bank in BANK_PIXELS] + [(0, -32)]
        for view, atlas in enumerate([poses, *side_poses]):
            for column, (bank, angle) in enumerate(frames):
                frame = keep_outline(project(stack, bank, angle, view), project(original, bank, angle, view))
                atlas.paste(frame, (column * POSE_CELL[0], index * POSE_CELL[1]))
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
    driver_source = AION_COCKPIT.relative_to(ROOT).as_posix()
    sources = ["assets/art/players.png", driver_source]
    for path in [poses_path, Path(__file__).with_name("vehicle_stack_sections.png")]:
        record = records["files"][path.relative_to(ROOT).as_posix()]
        record.update(derived_from=sources, sha256=hashlib.sha256(path.read_bytes()).hexdigest())
    records["files"][driver_source] = {
        "method": "Approved A cockpit concept isolated into a registered pixel-art head and lab coat",
        "status": "GAME_ASSET_SOURCE",
        "concept_sha256": "caaa2bac2f51fe4dd3f8ecc48bee2e6f13634b27bb6fe06ba69a44fdb0cb44a5",
        "size": list(driver.size),
        "sha256": hashlib.sha256(AION_COCKPIT.read_bytes()).hexdigest(),
    }
    for view, atlas in enumerate(side_poses, 1):
        output = ART / f"vehicle_stack_poses_{view}.png"
        atlas.save(output, optimize=True)
        records["files"][output.relative_to(ROOT).as_posix()] = {
            "method": "15 registered slices projected for the cardinal overhead camera",
            "status": "GAME_ASSET",
            "derived_from": sources,
            "generated_by": "tools/art/author_vehicle_stacks.py",
            "grid": [14, 3],
            "sha256": hashlib.sha256(output.read_bytes()).hexdigest(),
        }
    output = ART / "vehicle_turnarounds.png"
    reference.save(output, optimize=True)
    records["files"][output.relative_to(ROOT).as_posix()] = {
        "method": "Front, right, rear and left orthographic projections of the 15 registered vehicle slices",
        "status": "GAME_ASSET",
        "derived_from": sources,
        "generated_by": "tools/art/author_vehicle_stacks.py",
        "grid": [4, 3],
        "sha256": hashlib.sha256(output.read_bytes()).hexdigest(),
    }
    provenance.write_text(json.dumps(records, indent=2, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main()
