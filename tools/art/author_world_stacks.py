"""Bake registered world sprites from horizontal slices of the existing game art."""

import hashlib
import json
from functools import lru_cache
from pathlib import Path

from PIL import Image, ImageChops, ImageFilter
from author_forge_0170 import BOSS_STATES, make_boss_frame
from author_vehicle_stacks import AION_COCKPIT, DRIVER_ORIGINS, clear_driver, driver_slices
import opponent_depth

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / "data/visual_art.json"
MANIFEST = ROOT / "data/world_stacks.json"
ATLAS = "assets/art/world_stacks.png"
DENSITY = 2
NEAREST = Image.Resampling.NEAREST
PROFILES = {
    # Slice count, projected rise and lean in source texels, edge erosion limit.
    "vehicle": (15, 12, -4, 5),
    "wreck": (12, 7, -3, 4),
    "boss": (19, 18, -5, 7),
    "actor": (10, 3, -4, 4),
    "prop": (12, 8, -4, 5),
    "turret": (10, 5, 0, 3),
    "projectile": (6, 2, 0, 2),
}


def read_json(path):
    return json.loads(path.read_text())


@lru_cache(maxsize=None)
def image(path):
    return Image.open(ROOT / path).convert("RGBA")


def cell(sheet, index):
    width, height = sheet["size"]
    cols, rows = sheet["columns"], sheet["rows"]
    x, y = index % cols, index // cols
    return image(sheet["path"].removeprefix("res://")).crop(
        (x * width // cols, y * height // rows, (x + 1) * width // cols, (y + 1) * height // rows)
    )


def opponent_spec(group, index):
    if group == "wrecks":
        return ("enemy", index, "wreck", False)
    if group == "enemies":
        return ("enemy", index % 3, "charge" if index >= 3 else "idle", False)
    if group in ("boss", "boss_rear") and index < 14:
        return ("boss", index // 7, BOSS_STATES[index % 7], group == "boss_rear")
    if group == "weapons" and index == 0:
        return ("turret", 0, "idle", False)
    return None


def cross_sections(source, profile):
    """Yield occupied horizontal slices with their own material and side shading."""
    count, _, _, inset = PROFILES[profile]
    mask = source.getchannel("A").point(lambda alpha: 255 if alpha >= 240 else 0)
    source.putalpha(mask)
    edges = [mask]
    for _ in range(inset):
        edges.append(edges[-1].filter(ImageFilter.MinFilter(3)))

    heights = Image.new("L", source.size)
    pixels = source.load()
    height_pixels = heights.load()
    boundaries = [edge.load() for edge in edges]
    bounds = mask.getbbox()
    if not bounds:
        return
    x0, y0, x1, y1 = bounds
    for y in range(y0, y1):
        for x in range(x0, x1):
            r, g, b, alpha = pixels[x, y]
            if not alpha:
                continue
            edge = sum(layer[x, y] > 0 for layer in boundaries[1:]) / inset
            brightness = max(r, g, b)
            # Dark wheels and recessed details stay low, while broad panels and
            # illuminated details receive the taller cross-sections.
            height = .19 + .57 * edge + .24 * brightness / 255
            if profile == "actor":
                height = .40 + .36 * edge + .24 * (1 - (y-y0)/(y1-y0))
            height_pixels[x, y] = round(height * (count - 1))

    for z in range(count):
        occupied = ImageChops.multiply(mask, heights.point(lambda top: 255 if top >= z else 0))
        if not occupied.getbbox():
            break
        top = heights.point(lambda height: 255 if height == z else 0)
        shade = .42 + .38 * z / (count - 1)
        section = Image.composite(source, source.point([round(c * shade) for c in range(256)] * 4), top)
        section.putalpha(occupied)
        yield z, section


def bake(source, profile, *, preserve_outline=False, view=0, details=None):
    """Project depth toward the top of the current overhead camera."""
    count, rise, lean, _ = PROFILES[profile]
    # Express screen-up depth in lane space so the camera's turn shows
    # different sidewalls while preserving the ground rectangle.
    offset_x, offset_y = ((lean, -rise), (-rise, -lean), (-lean, rise), (rise, lean))[view]
    result = Image.new("RGBA", source.size)
    sections = dict(cross_sections(source, profile))
    details = details or {}
    for z in sorted(sections.keys() | details.keys()):
        offset = (round(offset_x*z/(count-1)), round(offset_y*z/(count-1)))
        if z in sections:
            result.alpha_composite(sections[z], offset)
        if z in details:
            result.alpha_composite(details[z], offset)
    if preserve_outline:
        mask = source.getchannel("A")
        result = Image.composite(result, Image.new("RGBA", source.size), mask)
    return result


def packed_frames():
    art = read_json(ART)
    sheets = art["sheets"]
    cast = read_json(ROOT / "data/story_cast_art.json")["actors"]
    roadside = read_json(ROOT / "assets/MANIFEST.json")["sheets"]["roadside_props"]

    def world(group, index, sheet, source_index, size, profile, reverse=False, fixed=False):
        yield group, index, cell(sheets[sheet], source_index), size, profile, reverse, fixed

    for i in range(4):
        yield from world("traffic", i, "players", i, (48, 74), "vehicle", fixed=True)
        yield from world("cliff_cars", i, "cliff_cars", i, (48, 74), "wreck", fixed=True)
    for i, size in enumerate(((48, 68), (48, 72), (56, 108)) * 2):
        if i == 5:  # The truck uses a fixed body and a real hinged door.
            continue
        yield from world("enemies", i, "enemies", i, size, "vehicle", reverse=True, fixed=i == 2)
    for i in range(3):
        yield from world("wrecks", i, "enemies", i, (48, 74), "wreck", reverse=True)
    for i in range(7):
        size = (24, 24) if i == 0 else (30, 30) if i <= 3 else (32, 32)
        yield from world("gadgets", i, "gadgets", i, size, "prop")
    yield from world("weapons", 0, "weapons", 0, (18, 20), "turret", fixed=True)
    yield from world("weapons", 1, "weapons", 1, (12, 22), "projectile", fixed=True)
    yield from world("weapons", 2, "weapons", 2, (14, 14), "projectile", fixed=True)

    # Re-render the phase pose from the original artwork. The old 160×120
    # recipe scales coordinates as well as the authored foreground details.
    robots = image("assets/art/robots.png")
    for stage in range(3):
        scale = (1.35, 1.45, 1.0)[stage] * 1.19
        for i, state in enumerate(BOSS_STATES):
            body = make_boss_frame(robots, stage, state, density=3)
            size = (round(100 * scale), round(76 * scale))
            yield "boss", stage*7+i, body, size, "boss", False, False
            yield "boss_rear", stage*7+i, body, size, "boss", True, False

    for i, who in enumerate(("aion", "kurt", "kuzu", "omer", "emre", "eren")):
        spec = art["cast"][who]
        yield from world("garage_cast", i, spec["sheet"], spec["index"], (64, 64), "actor", fixed=True)
    cast_paths = {"emre": "emre_aftermath_detail", "aion": "aion_story", "eren": "eren_story"}
    for who, spec in cast.items():
        path = f"assets/sprites/{cast_paths[who]}.png"
        width, height = spec["cell"]
        grid = {"path": path, "size": image(path).size, "columns": spec["columns"],
                "rows": image(path).height // height}
        for i in range(len(spec["anchors"])):
            yield who, i, cell(grid, i), (round(width*spec["scale"]), round(height*spec["scale"])), "actor", False, True

    for i in range(3):
        yield from world("aion_cliff", i, "aion_cliff", i, (60, 60), "actor", fixed=True)
    for i in range(4):
        yield from world("kurt_scene", i, "kurt_scene", i, (61, 60), "actor", fixed=True)
    for name, animation in roadside["animations"].items():
        if name == "toxic_puddle":
            continue
        for i in animation["frames"]:
            yield "roadside", i, cell(roadside, i), (64, 64), "prop", False, True


def bake_opponent(source, spec, view):
    profile, model, pose, rear = spec
    result = Image.new("RGBA", source.size)
    for z, section in opponent_depth.cross_sections(source, *spec):
        result.alpha_composite(section, opponent_depth.projection(profile, z, view))
    opponent_depth.finish_projection(result, profile, model, pose, rear, view, source)
    return result


def bake_frames(view):
    frames = []
    for group, index, source, size, profile, reverse, fixed in packed_frames():
        if view and group not in {"traffic", "cliff_cars", "enemies", "wrecks", "boss", "boss_rear"}:
            continue
        source = source.resize(tuple(value * DENSITY for value in size), NEAREST)
        if reverse:
            source = source.transpose(Image.Transpose.FLIP_TOP_BOTTOM)
        spec = opponent_spec(group, index)
        if spec:
            frame = bake_opponent(source, spec, view)
        elif group == "traffic" and index < len(DRIVER_ORIGINS):
            driver = driver_slices(image(AION_COCKPIT), index)
            frame = bake(clear_driver(source, index), profile,
                         preserve_outline=fixed, view=view, details=driver)
        else:
            frame = bake(source, profile, preserve_outline=fixed, view=view)
        frames.append((group, index, frame))
    return frames


def pack(frames):
    width = 2048
    padding = 2
    x = y = padding
    row_height = 0
    placed = []
    regions = {}
    # Taller frames go first, keeping the web atlas small without introducing
    # a packing dependency or letting filtered edges reach adjacent sprites.
    for group, index, frame in sorted(frames, key=lambda item: -item[2].height):
        if x + frame.width + padding > width:
            x = padding
            y += row_height + padding * 2
            row_height = 0
        placed.append((frame, (x, y)))
        regions.setdefault(group, {})[str(index)] = [x, y, frame.width, frame.height]
        x += frame.width + padding * 2
        row_height = max(row_height, frame.height)
    atlas = Image.new("RGBA", (width, y + row_height + padding))
    for frame, origin in placed:
        atlas.paste(frame, origin)
    return atlas, regions


def preview_opponents():
    """Authoring sheet of four lower-angle views using the gameplay slices."""
    width, height = 176, 112
    chosen = {("traffic", 3): 0, ("enemies", 0): 1, ("enemies", 1): 2,
              ("enemies", 2): 3, ("boss", 1): 4, ("boss", 8): 5, ("boss", 15): 6}
    sheet = Image.new("RGBA", (width*4, height*len(chosen)))
    for group, index, source, size, profile, reverse, _ in packed_frames():
        if (group,index) not in chosen:
            continue
        scale = min(1.5, 152/max(size))
        source = source.resize(tuple(round(value*scale) for value in size), NEAREST)
        if reverse:
            source = source.transpose(Image.Transpose.FLIP_TOP_BOTTOM)
        side = max(source.size)
        spec = opponent_spec(group, index)
        sections = opponent_depth.cross_sections(source, *spec) if spec else cross_sections(source, profile)
        for z, section in sections:
            plane = Image.new("RGBA", (side, side))
            plane.paste(section, ((side-section.width)//2, (side-section.height)//2))
            base_y = chosen[group,index]*height+44
            for view in range(4):
                rotated = plane.rotate((0 if reverse else 180)-view*90, NEAREST)
                profile_frame = rotated.resize((side, round(side*.38)), NEAREST)
                sheet.alpha_composite(profile_frame, (view*width+(width-side)//2, base_y-round(z*1.38)))
    return sheet


def main():
    atlas, regions = pack(bake_frames(0))
    atlas.save(ROOT / ATLAS, optimize=True)
    MANIFEST.write_text(json.dumps(regions, indent=2) + "\n")
    provenance = ROOT / "assets/PROVENANCE.json"
    data = read_json(provenance)
    driver_source = AION_COCKPIT.relative_to(ROOT).as_posix()
    data["files"][ATLAS] = {
        "method": "Offline composites from horizontal pixel slices with authored component depth for opponents",
        "status": "GAME_ASSET",
        "derived_from": [
            "assets/art/players.png", driver_source, "assets/art/cliff_cars.png", "assets/art/enemies.png",
            "assets/art/gadgets.png", "assets/art/weapons.png", "assets/art/robots.png",
            "assets/art/cast_a.png", "assets/art/cast_b.png", "assets/art/aion_cliff_0170.png",
            "assets/art/kurt_scene.png", "assets/sprites/aion_story.png",
            "assets/sprites/eren_story.png", "assets/sprites/emre_aftermath_detail.png",
            "assets/road/roadside_props.png",
        ],
        "generated_by": "tools/art/author_world_stacks.py",
        "geometry": "tools/art/opponent_depth.py",
        "sha256": hashlib.sha256((ROOT / ATLAS).read_bytes()).hexdigest(),
    }
    for view in range(1, 4):
        atlas, regions = pack(bake_frames(view))
        relative_path = f"assets/art/world_stacks_{view}.png"
        atlas.save(ROOT / relative_path, optimize=True)
        (ROOT / f"data/world_stacks_{view}.json").write_text(json.dumps(regions, indent=2) + "\n")
        data["files"][relative_path] = {
            "method": "Directional projections of hand-registered part depths and horizontal material slices",
            "status": "GAME_ASSET",
            "derived_from": ["assets/art/players.png", driver_source, "assets/art/cliff_cars.png",
                             "assets/art/enemies.png", "assets/art/robots.png"],
            "generated_by": "tools/art/author_world_stacks.py",
            "geometry": "tools/art/opponent_depth.py",
            "sha256": hashlib.sha256((ROOT / relative_path).read_bytes()).hexdigest(),
        }
    sheet = preview_opponents()
    path = "tools/art/opponent_turnarounds.png"
    sheet.save(ROOT / path, optimize=True)
    data["files"][path] = {
        "method": "Front, right, rear and left profile projections of the gameplay cross-sections",
        "status": "GAME_ASSET_PREVIEW",
        "derived_from": ["assets/art/players.png", "assets/art/enemies.png", "assets/art/robots.png"],
        "generated_by": "tools/art/author_world_stacks.py", "geometry": "tools/art/opponent_depth.py", "grid": [4,7],
        "sha256": hashlib.sha256((ROOT / path).read_bytes()).hexdigest(),
    }
    provenance.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main()
