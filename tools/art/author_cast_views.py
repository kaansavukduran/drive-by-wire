"""Draw four registered profile poses for the existing named cast."""
import hashlib
import json
import math

from PIL import Image, ImageDraw, ImageFilter, ImageOps
from author_world_stacks import ROOT, ART, cell, read_json, bake, NEAREST

NAMES = ("aion", "kurt", "kuzu", "omer", "emre", "eren")
SIZE = 128
FOOT = (64, 120)
# Material colors sampled from existing outfits and fur. The registered back of
# the head stops short of the ears, gills, feathers and other silhouette cues.
MATERIALS = (
    ((222, 122, 171), (255, 183, 203), (217, 218, 221), (255, 231, 231)),
    ((117, 105, 131), (173, 154, 157), (119, 99, 141), (169, 149, 166)),
    ((184, 133, 107), (254, 218, 179), (217, 171, 130), (255, 230, 193)),
    ((109, 62, 48), (197, 129, 73), (141, 72, 46), (202, 130, 76)),
    ((176, 118, 88), (243, 193, 129), (99, 124, 170), (154, 185, 204)),
    ((135, 71, 48), (224, 137, 76), (38, 67, 87), (62, 105, 122)),
)
HEAD = ((.19,.48), (.16,.53), (.14,.51), (.12,.52), (.27,.57), (.27,.58))


def centered(source, foot):
    cropped = source.resize((113, 113), NEAREST)
    offset = (FOOT[0] - round(foot[0]*113/source.width),
              FOOT[1] - round(foot[1]*113/source.height))
    frame = Image.new("RGBA", (SIZE, SIZE))
    frame.alpha_composite(cropped, offset)
    return frame


def side_pose(front, direction):
    """Shift the visible contour around a fixed planted foot."""
    result = Image.new("RGBA", front.size)
    for y in range(SIZE):
        row = front.crop((0, y, SIZE, y+1))
        above_feet = min(1, max(0, (FOOT[1] - y) / 46))
        squash = 1.0 - .15*above_feet
        width = round(SIZE*squash)
        bias = round(6*above_feet)
        result.paste(row.resize((width, 1), NEAREST), ((SIZE-width)//2 + bias, y))
    if direction < 0:
        result = ImageOps.mirror(result)
        # Keep the planted marker fixed on the same pixel when mirroring.
        result = _move(result, 1, 0)
    return result


def _move(source, x, y):
    result = Image.new("RGBA", source.size)
    result.alpha_composite(source, (x, y))
    return result


def rear_pose(front, who):
    result = front.copy()
    source = front.load()
    dest = result.load()
    min_x, min_y, max_x, max_y = front.getbbox()
    width, height = max_x-min_x, max_y-min_y
    fur_shadow, fur_light, cloth_shadow, cloth_light = MATERIALS[who]
    head_start, head_end = HEAD[who]
    softened = front.convert("L").filter(ImageFilter.GaussianBlur(3.1)).load()
    relief = front.getchannel("A").filter(ImageFilter.MinFilter(5)).load()
    for y in range(min_y, max_y):
        v = (y-min_y) / height
        for x in range(min_x, max_x):
            u = (x-min_x) / width
            r,g,b,a = source[x,y]
            if a < 240:
                continue
            head = head_start <= v <= head_end
            body = head_end < v < .89
            if not (head or body):
                continue
            left_edge = .27 if who in (0, 1) and body else .17
            if u < left_edge or u > .91 or not relief[x,y]:
                continue
            low, high = (fur_shadow, fur_light) if head else (cloth_shadow, cloth_light)
            if head:
                middle = (head_start + head_end) / 2
                mass = 1 - (((u-.54)/.51)**2 + ((v-middle)/(.84*(head_end-head_start)))**2)
                grain = .045*math.sin(x*.79+y*1.5) + .055*math.cos(x*.41-y*.74)
            else:
                mass = math.sin((u-.11)*math.pi)*.88 - .28*(v-head_end)
                grain = .07*math.cos((u-.5)*30+(v-head_end)*21)
            shading = min(1, max(0, .15 + max(0,mass)*.65 + (softened[x,y]-126)*.002 + grain))
            blend = min(1.0, (u-left_edge)*25, (.91-u)*24)
            fibers = ((x*97+y*41+(x*y)%11)%13-6)*.62
            pigment = [c+(d-c)*shading for c,d in zip(low,high)]
            surface = tuple(max(0,min(255,round(c*(1-blend)+d*blend+fibers)))
                            for c,d in zip((r,g,b),pigment))
            dest[x,y] = (*surface,a)
    seam_x = FOOT[0] + 4
    draw = ImageDraw.Draw(result)
    if who == 3:
        # Ömer's folded feathers overlap down both sides.
        for row in range(4):
            for wing in (-1, 1):
                x = seam_x + wing*(6+row//2)
                y = int(min_y + height*(.58+row*.065))
                points = [(x-4,y), (x,y+4), (x+5,y)]
                if all(relief[px,py] for px,py in points):
                    draw.line(points,fill=(122,69,51,255))
                    draw.line([(px,py-1) for px,py in points],fill=(182,111,66,255))
    elif who == 2:
        # Fleece tufts keep light upper edges and shaded undersides.
        for x,y in ((53,60),(64,62),(56,73),(68,78),(55,86),(68,94),(78,85)):
            if relief[x-3,y] and relief[x+4,y+4]:
                draw.arc((x-3,y,x+4,y+5),10,154,fill=(178,126,92,255))
                draw.arc((x-3,y-1,x+4,y+4),187,323,fill=(246,208,165,255))
    else:
        for y in range(round(min_y+height*(head_end+.025)),round(min_y+height*.86)):
            x = seam_x + (y%17)//7
            if relief[x-1,y] and relief[x+1,y]:
                for offset, strength in ((-1,-25),(0,-9),(1,15)):
                    r,g,b,a = dest[x+offset,y]
                    dest[x+offset,y] = tuple(max(0,min(255,c+strength)) for c in (r,g,b))+(a,)
    return result


def main():
    art = read_json(ART)
    output = ROOT / "assets/art/cast_views.png"
    atlas = Image.new("RGBA", (SIZE*4, SIZE*len(NAMES)))
    for row, name in enumerate(NAMES):
        spec = art["cast"][name]
        source = cell(art["sheets"][spec["sheet"]], spec["index"])
        front = centered(source, spec["foot"])
        views = [front, side_pose(front, 1), rear_pose(front, row), side_pose(front, -1)]
        for direction, view in enumerate(views):
            stack = bake(view, "actor", preserve_outline=True)
            atlas.paste(stack, (direction*SIZE, row*SIZE))
    atlas.save(output, optimize=True)
    inventory = ROOT / "assets/PROVENANCE.json"
    metadata = read_json(inventory)
    metadata["files"][str(output.relative_to(ROOT))] = {
        "method": "Registered front, left and right angled profiles and a repainted rear view with 10 depth slices",
        "status": "OYUN_TASLAK",
        "derived_from": ["assets/art/cast_a.png", "assets/art/cast_b.png"],
        "generated_by": "tools/art/author_cast_views.py",
        "grid": [4, len(NAMES)],
        "sha256": hashlib.sha256(output.read_bytes()).hexdigest(),
    }
    inventory.write_text(json.dumps(metadata, indent=2, ensure_ascii=False)+"\n")
    art["sheets"]["cast_views"] = {"path": "res://assets/art/cast_views.png", "size": list(atlas.size),
                                   "columns": 4, "rows": len(NAMES), "cells": 4*len(NAMES),
                                   "sha256": metadata["files"]["assets/art/cast_views.png"]["sha256"]}
    ART.write_text(json.dumps(art, indent=2, ensure_ascii=False)+"\n")


if __name__ == "__main__":
    main()
