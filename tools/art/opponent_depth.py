"""Registered horizontal sections for the road opponents.

Coordinates are percentages of the approved north-facing drawings. A part's
floor and crown describe physical height independently of the artwork's light.
The boss hull also receives a dedicated emitter geometry at its gameplay anchor.
"""

from dataclasses import dataclass

from PIL import Image, ImageChops, ImageDraw, ImageFilter


@dataclass(frozen=True)
class Part:
    name: str
    floor: int
    crown: int
    facing: tuple[int, int, int]
    vertices: tuple[tuple[int, int], ...]


RUBBER = (36, 42, 52)
STEEL = (73, 83, 92)
BRASS = (147, 104, 66)
COPPER = (141, 69, 54)
MARINE = (48, 71, 91)
ICE = (84, 138, 155)
DARK = (32, 35, 43)


def panel(name, floor, crown, color, x0, y0, x1, y1, corner=2):
    """A hand-registered plate with chamfered corners."""
    return Part(name, floor, crown, color, (
        (x0 + corner, y0), (x1 - corner, y0), (x1, y0 + corner),
        (x1, y1 - corner), (x1 - corner, y1), (x0 + corner, y1),
        (x0, y1 - corner), (x0, y0 + corner),
    ))


def wheels(axles, edges, height):
    left, left_inner, right_inner, right = edges
    return tuple(
        panel("treads", 0, height, RUBBER, x0, y0, x1, y1)
        for y0, y1 in axles
        for x0, x1 in ((left, left_inner), (right_inner, right))
    )


ENEMY_PARTS = (
    # Rammer: low splitter, stepped fenders, cabin and rear engine armor.
    (
        panel("chassis", 2, 8, COPPER, 31, 15, 76, 82, 5),
        *wheels(((18, 40), (64, 83)), (26, 37, 69, 82), 7),
        panel("ram splitter", 1, 5, STEEL, 25, 5, 81, 20, 4),
        panel("fender", 5, 13, COPPER, 32, 16, 42, 40),
        panel("fender", 5, 13, COPPER, 65, 16, 77, 40),
        panel("hood", 5, 12, COPPER, 41, 20, 66, 39),
        panel("windshield", 7, 16, MARINE, 37, 39, 69, 52, 4),
        panel("cab", 8, 20, COPPER, 41, 48, 66, 71, 4),
        panel("engine vents", 6, 13, STEEL, 43, 70, 65, 83, 3),
        panel("tail panel", 2, 7, BRASS, 34, 81, 73, 90, 3),
    ),
    # Pickup: front cab climbs higher than the separate rotating deck.
    (
        panel("chassis", 2, 9, STEEL, 27, 11, 73, 90, 4),
        *wheels(((10, 33), (58, 80)), (22, 33, 67, 78), 8),
        panel("bumper", 1, 6, STEEL, 30, 7, 70, 23, 4),
        panel("hood", 4, 12, MARINE, 32, 18, 68, 33, 4),
        panel("windshield", 6, 15, MARINE, 33, 31, 67, 52, 3),
        panel("cab", 9, 21, STEEL, 31, 42, 69, 58, 5),
        panel("bed", 3, 8, DARK, 29, 56, 71, 91, 3),
        panel("bed rail", 6, 13, BRASS, 27, 55, 35, 89),
        panel("bed rail", 6, 13, BRASS, 65, 55, 73, 89),
        panel("turret ring", 8, 15, BRASS, 36, 55, 64, 78, 7),
        panel("tail panel", 2, 7, STEEL, 33, 86, 67, 94),
    ),
    # Cargo truck: the roof sits above both the wheel arches and the rear doors.
    (
        panel("chassis", 2, 8, STEEL, 19, 10, 71, 94, 5),
        *wheels(((11, 28), (52, 69), (70, 86)), (15, 27, 65, 76), 8),
        panel("bumper", 1, 6, BRASS, 18, 4, 73, 21, 4),
        panel("windshield", 6, 14, MARINE, 23, 23, 70, 37, 5),
        panel("cab", 10, 19, STEEL, 23, 35, 69, 53, 5),
        panel("cargo wall", 4, 15, BRASS, 20, 49, 72, 90, 5),
        panel("cargo roof", 10, 21, BRASS, 25, 51, 66, 88, 5),
        panel("cargo rib", 15, 22, STEEL, 23, 58, 68, 62),
        panel("cargo rib", 15, 22, STEEL, 23, 69, 68, 73),
        panel("cargo rib", 15, 22, STEEL, 23, 80, 68, 84),
        panel("tail panel", 1, 9, STEEL, 19, 89, 71, 96, 4),
    ),
)

BOSS_PARTS = (
    # Mühür: broad chassis on feet, two heavy side housings and a high core.
    (
        panel("foot", 0, 7, STEEL, 23, 63, 41, 81, 4),
        panel("foot", 0, 7, STEEL, 59, 63, 77, 81, 4),
        panel("chassis", 3, 11, STEEL, 26, 25, 74, 77, 8),
        panel("piston", 4, 13, BRASS, 14, 32, 37, 65, 5),
        panel("piston", 4, 13, BRASS, 63, 32, 86, 65, 5),
        panel("barrel", 5, 18, BRASS, 9, 37, 30, 65, 6),
        panel("barrel", 5, 18, BRASS, 70, 37, 91, 65, 6),
        panel("barrel", 6, 21, STEEL, 28, 55, 39, 74, 3),
        panel("barrel", 6, 21, STEEL, 61, 55, 72, 74, 3),
        panel("armor", 9, 23, BRASS, 31, 25, 69, 61, 11),
        panel("core", 10, 16, DARK, 39, 42, 61, 61, 5),
        panel("vent", 4, 12, BRASS, 43, 62, 57, 78, 3),
        panel("sensor", 13, 26, BRASS, 46, 11, 54, 29, 3),
    ),
    # Yankı: lit wing ends stay lower than their mounts and the exposed reactor.
    (
        panel("foot", 0, 8, MARINE, 23, 62, 39, 80, 5),
        panel("foot", 0, 8, MARINE, 61, 62, 77, 80, 5),
        panel("chassis", 4, 13, STEEL, 24, 30, 76, 77, 7),
        Part("wing", 7, 13, ICE, ((5, 25), (27, 23), (42, 31), (36, 44), (12, 39), (3, 34))),
        Part("wing", 7, 13, ICE, ((95, 25), (73, 23), (58, 31), (64, 44), (88, 39), (97, 34))),
        panel("piston", 7, 18, BRASS, 24, 34, 42, 55, 5),
        panel("piston", 7, 18, BRASS, 58, 34, 76, 55, 5),
        panel("barrel", 4, 16, STEEL, 20, 50, 39, 69, 5),
        panel("barrel", 4, 16, STEEL, 61, 50, 80, 69, 5),
        panel("barrel", 7, 20, MARINE, 28, 56, 40, 75, 3),
        panel("barrel", 7, 20, MARINE, 60, 56, 72, 75, 3),
        panel("armor", 9, 22, STEEL, 34, 35, 66, 69, 8),
        panel("core", 10, 17, ICE, 40, 43, 60, 62, 5),
        panel("vent", 5, 12, ICE, 42, 63, 58, 81, 4),
        panel("sensor", 11, 25, ICE, 38, 19, 62, 36, 6),
    ),
)

TURRET_PARTS = (
    panel("turret mount", 0, 7, STEEL, 16, 47, 84, 99, 8),
    panel("turret barrel", 6, 16, BRASS, 20, 0, 80, 63, 7),
    panel("turret cap", 7, 19, STEEL, 31, 35, 69, 87, 5),
)

HEIGHTS = {"enemy": 24, "boss": 30, "turret": 21}

# Broad enamel and reflector faces still resolve when the road renders a
# vehicle at 80%. Coordinates belong to the approved north-facing texture.
ENEMY_READABILITY = (
    (
        ((44, 26, 55, 30), (213, 128, 85, 170)),
        ((32, 22, 38, 26), (255, 211, 148, 230)),
        ((67, 22, 73, 26), (255, 211, 148, 230)),
        ((40, 49, 63, 53), (252, 198, 161, 135)),
        ((34, 83, 42, 87), (249, 82, 56, 220)),
        ((65, 83, 73, 87), (249, 82, 56, 220)),
    ),
    (
        ((33, 20, 39, 24), (205, 229, 232, 220)),
        ((62, 20, 68, 24), (205, 229, 232, 220)),
        ((37, 48, 64, 53), (187, 217, 220, 170)),
        ((35, 58, 39, 75), (203, 164, 102, 177)),
        ((61, 58, 65, 75), (203, 164, 102, 177)),
        ((34, 89, 42, 93), (242, 82, 58, 215)),
        ((60, 89, 68, 93), (242, 82, 58, 215)),
    ),
    (
        ((22, 13, 30, 18), (248, 204, 135, 225)),
        ((61, 13, 69, 18), (248, 204, 135, 225)),
        ((27, 48, 65, 53), (216, 190, 139, 145)),
        ((29, 60, 63, 63), (228, 205, 154, 145)),
        ((29, 76, 63, 79), (228, 205, 154, 145)),
    ),
)


def _paint_vehicle_cues(source, alpha, model):
    w, h = source.size
    accents = Image.new("RGBA", source.size)
    draw = ImageDraw.Draw(accents)
    for (x0, y0, x1, y1), tint in ENEMY_READABILITY[model]:
        box = (round(x0 * w / 100), round(y0 * h / 100),
               round(x1 * w / 100), round(y1 * h / 100))
        draw.rectangle(box, fill=tint)
    source.alpha_composite(accents)
    source.putalpha(alpha)


def _height_for_pose(part, profile, pose):
    if profile == "enemy":
        return part.crown + (2 if pose == "charge" and part.name in ("ram splitter", "turret ring") else 0)
    if profile != "boss":
        return part.crown
    if part.name == "core":
        return {"charge": 20, "firing": 24, "recover": 25, "phase": 26, "defeated": 10}.get(pose, part.crown)
    if part.name == "armor":
        return {"charge": 25, "recover": 19, "phase": 26, "defeated": 15}.get(pose, part.crown)
    if part.name == "barrel":
        return part.crown + {"charge": 2, "firing": -3, "phase": 1, "defeated": -2}.get(pose, 0)
    if part.name in ("wing", "vent") and pose in ("recover", "phase"):
        return part.crown + 3
    return part.crown


def cross_sections(source, profile, model, pose, rear=False):
    """Yield material-colored sections with separately registered feet, plates, and crowns."""
    alpha = source.getchannel("A").point(lambda value: 255 if value >= 240 else 0)
    source.putalpha(alpha)
    if profile == "enemy" and pose != "wreck":
        _paint_vehicle_cues(source, alpha, model)
    w, h = source.size
    top = Image.new("L", source.size, 5)
    bottom = Image.new("L", source.size, 1)
    material = Image.new("RGBA", source.size, DARK)
    parts = {"enemy": ENEMY_PARTS, "boss": BOSS_PARTS, "turret": (TURRET_PARTS,)}[profile][model]
    for part in parts:
        mask = Image.new("L", source.size)
        vertices = [(round(x * w / 100), round((100-y if rear else y) * h / 100)) for x, y in part.vertices]
        ImageDraw.Draw(mask).polygon(vertices, fill=255)
        crown = _height_for_pose(part, profile, pose)
        top.paste(crown - 2, mask=mask)
        top.paste(crown, mask=mask.filter(ImageFilter.MinFilter(5)))
        bottom.paste(part.floor, mask=mask)
        material.paste((*part.facing, 255), mask=mask)
    walls = Image.blend(source, material, .30)
    count = HEIGHTS[profile]
    for z in range(count):
        occupied = ImageChops.multiply(top.point(lambda level: 255 if level >= z else 0),
                                       bottom.point(lambda level: 255 if level <= z else 0))
        occupied = ImageChops.multiply(occupied, alpha)
        if not occupied.getbbox():
            continue
        cap = top.point(lambda level: 255 if level == z else 0)
        # Narrow dark bands read as gaps between stacked armor and treads.
        shade = .52 + .31 * z / (count - 1) - (.13 if z % 5 == 2 else 0.0)
        side = walls.point([round(value * shade) for value in range(256)] * 4)
        section = Image.composite(source, side, cap)
        section.putalpha(occupied)
        yield z, section


def projection(profile, z, view):
    # One pixel lattice and a fixed light direction for all four road headings.
    rise, lean = {"enemy": (22, -8), "boss": (38, -10), "turret": (8, -3)}[profile]
    ratio = z / (HEIGHTS[profile] - 1)
    dx, dy = round(lean * ratio), -round(rise * ratio)
    return ((dx, dy), (dy, -dx), (-dx, -dy), (-dy, dx))[view]


def _boss_ports(result, model, pose, rear, view):
    """Paint armored emitters around the exact muzzle used by aim_origins."""
    hot, bloom = (((223, 128, 49), (255, 222, 151)), ((48, 167, 207), (174, 244, 255)))[model]
    w, h = result.size
    scale = (1.35, 1.45)[model] * 1.19
    # Boss art's native box is 100 x 76 world units at scale 1. The depth of
    # these mounted sockets is already included in boss_encounter.gd.
    anchor_y = .5 + ((-15.2 if rear else 15.2) - 6.5 / scale) / 76
    draw = ImageDraw.Draw(result)
    for anchor_x in (.325, .675):
        cx = round(anchor_x * w)
        cy = round(anchor_y * h)
        radius = round(w * .032)
        offset = projection("boss", 5 if pose != "firing" else 3, view)
        x, y = cx + offset[0], cy + offset[1]
        box = (x - radius, y - radius, x + radius, y + radius)
        draw.rounded_rectangle(box, radius=radius // 3, fill=(34, 29, 34), outline=(76, 66, 60), width=2)
        draw.line((x - radius + 3, y - radius + 2, x + radius - 3, y - radius + 2), fill=(207, 178, 147), width=2)
        inner = max(2, radius // 2)
        draw.ellipse((cx-inner, cy-inner, cx+inner, cy+inner), fill=(21, 24, 28), outline=hot, width=2)
        if pose in ("charge", "firing"):
            light = inner - 1 if pose == "firing" else inner // 2
            draw.rectangle((cx-light, cy-light, cx+light, cy+light), fill=bloom)


def finish_projection(result, profile, model, pose, rear, view, source):
    if profile == "boss":
        _boss_ports(result, model, pose, rear, view)
    if profile == "enemy" and model == 2:
        # Keep the hatch foot and hinge pillars in their authored plane.
        w, h = result.size
        seam = round(h * .88)
        strip = (0, seam, w, h)
        result.paste(Image.new("RGBA", (w, h-seam)), strip)
        result.alpha_composite(source.crop(strip), (0, seam))
