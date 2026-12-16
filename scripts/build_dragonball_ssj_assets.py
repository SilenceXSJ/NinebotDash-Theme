#!/usr/bin/env python3
"""Bake SSJ v1 from the approved, local v5.5 rig. Requires Node and Pillow 13.

    python3 scripts/build_dragonball_ssj_assets.py
    python3 scripts/build_dragonball_ssj_assets.py --preview /tmp/ssj2-5inch.png

The source directory is an untracked production export, including its cels,
native modules and draw/node_modules. No writes (including rig caches) go there.
--preview only encodes an unmarked full-resolution NinebotDashCore render.
"""
from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
import tempfile
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageOps

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "concepts/out/ssj-living-rig-v5"
THEME = ROOT / "themes/dragon_ball_ssj"
LANCZOS = Image.Resampling.LANCZOS
MIB = 1024 * 1024
# Source exposures at 30 fps. Do not interpolate through a change of face.
POSES = {
    "base": [0, 10, 20, 30, 40, 50, 22, 23, 78, 85, 93, 101, 108, 154, 169, 184],
    "ssj1": [188, 190, 196, 211, 247, 262, 277, 292, 432, 440, 448, 454, 641, 681, 723, 755],
    "ssj2": [459, 461, 468, 481, 494, 498, 502, 506, 510, 514, 518, 522, 457, 458, 632, 636],
}
HALOS = {"ssj1": [247, 252, 257, 262, 267, 272], "ssj2": [494, 497, 500, 503, 506, 509]}

# Feed the real rig and optical shader the same parameters as movie.cjs.
# The native painter returns two buffers: a rim-lit cel and a separate halo.
SAMPLER = r"""
const fs = require('node:fs')
const rig = require('./actor.cjs')
const aura = require('./aura.node')
const { state } = require('./track.cjs')
const { direct } = require('./light.cjs')
const frames = JSON.parse(process.argv[1])
async function sample() {
  await rig.load()
  for (const n of frames) {
    const s = direct(state(n/30))
    rig.draw(s)
    if (s.flicker !== (n === 108 || n === 154)) throw Error('Unexpected v5.5 exposure '+n)
    const body = Buffer.alloc(812*816*4), glow = Buffer.alloc(body.length)
    for (let y=0; y<816; ++y)
      rig.pixels.copy(body,4*(812*y+150),4*512*y,4*512*(y+1))
    // Lightning is generated at runtime, so never bake its reflection.
    const args = [s.travel,s.amp,s.e,s.hit,s.compress,s.glimmer,0,s.motion.eyeY]
    aura.paint(body,glow,Buffer.from(new Float32Array(args).buffer))
    fs.writeFileSync(n+'.body',body)
    fs.writeFileSync(n+'.glow',glow)
  }
}
sample().catch(e => {console.error(e); process.exitCode = 1})
"""


def sample(src: Path, work: Path) -> None:
    for name in ("actor.cjs", "light.cjs", "sequence.cjs", "marks.cjs", "track.cjs",
                 "rig_mesh.cc", "rig_mesh.node", "aura.node", "cels", "draw"):
        (work / name).symlink_to(src / name)
    frames = sorted({n for group in (POSES, HALOS) for seq in group.values() for n in seq})
    subprocess.run(["node", "-e", SAMPLER, json.dumps(frames)], cwd=work, check=True,
                   env={**os.environ, "MAX_SCALE_KMH": "90"})


def raw(work: Path, n: int, suffix: str) -> Image.Image:
    return Image.frombytes("RGBA", (812, 816), (work / f"{n}.{suffix}").read_bytes())


def character(work: Path, n: int) -> Image.Image:
    # Source foot line y=810, x=406. 2.25 original pixels per texel.
    body = raw(work, n, "body")
    # Preserve a gutter on every edge even at peak hair extension.
    if not (172 < body.getbbox()[0] and body.getbbox()[2] < 640 and body.getbbox()[1] > 42):
        raise ValueError(f"Exposure {n} outside registered crop")
    return body.crop((172, 40, 640, 832)).resize((208, 352), LANCZOS)


def contacts(cell: Image.Image) -> tuple:
    alpha = cell.getchannel("A").point(lambda x: 255 if x >= 128 else 0)
    left, top, right, bottom = alpha.getbbox()
    if min(left, top, 208-right, 352-bottom) < 3:
        raise ValueError("Missing sprite gutter")
    result = []
    for x in (0, 104):
        l, _, r, b = alpha.crop((x, 323, x+104, 352)).getbbox()
        result.append((x + (l+r)/2, 323+b))
    return tuple(result)


def halo(work: Path, n: int) -> Image.Image:
    glow = raw(work, n, "glow")
    # aura.node omits fully occluded pixels. Continue its incandescent core
    # behind the cel so an independently animated sleeve cannot leave a hole.
    mask = raw(work, n, "body").getchannel("A").point(lambda a: 255 if a > 249 else 0)
    glow.paste((255, 250, 191, 244), mask=mask)
    # Feather the top of the original film gate. The shader feathers its sides.
    fade = Image.new("L", (1, 816), 255)
    for y in range(88):
        fade.putpixel((0, y), round(255*(y/88)**2*(3-2*y/88)))
        fade.putpixel((0, 815-y), min(255, max(0, (y-5)*23)))
    glow.putalpha(ImageChops.multiply(glow.getchannel("A"), fade.resize(glow.size)))
    # At draw time restore the original 406:408 aspect and y=405 anchor.
    return glow.resize((256, 512), LANCZOS)


def atlas(cells: list[Image.Image], columns: int) -> Image.Image:
    w, h = cells[0].size
    sheet = Image.new("RGBA", (columns*w, len(cells)//columns*h))
    for i, cell in enumerate(cells):
        sheet.paste(cell, (i % columns*w, i // columns*h))
    return sheet


def basalt(src: Path) -> Image.Image:
    plate = Image.open(src / "art/0-basalt.png").convert("RGB")
    # Extend the ridges without scaling the mountains. Replace the fixed,
    # fully lit pressure dial in the plate with stone from its own floor.
    w, h = plate.size
    margin = round(w * .046)
    extended = Image.new("RGB", (w + 2*margin, h))
    extended.paste(plate, (margin, 0))
    extended.paste(ImageOps.mirror(plate.crop((0, 0, margin, h))))
    extended.paste(ImageOps.mirror(plate.crop((w-margin, 0, w, h))), (w+margin, 0))
    scene = Image.new("RGB", (1024, 576), (6, 10, 23))
    scene.paste(extended.resize((1024, round(1024*h/extended.width)), LANCZOS))
    floor = plate.crop((499, 763, 1260, 817)).resize((1024, 73), LANCZOS)
    tile = Image.new("RGB", (1024, 158))
    tile.paste(floor)
    tile.paste(ImageOps.flip(floor), (0, 73))
    tile.paste(floor, (0, 146))
    mask = Image.new("L", tile.size)
    brush = ImageDraw.Draw(mask)
    for x in range(1024):
        start = round(2 + 26*max(0, 1 - ((x-541)/367)**2))
        brush.line((x, start+14, x, 157), 255)
        for j in range(14):
            mask.putpixel((x, start+j), j*18)
    scene.paste(tile, (0, 418), mask)
    edge = Image.new("L", (1024, 1))
    for x in range(100):
        for col in (x, 1023-x):
            edge.putpixel((col, 0), round(174*(1-x/100)**2))
    scene.paste((5, 9, 21), mask=edge.resize(scene.size))
    dim = Image.new("L", (1, 576))
    for y in range(411, 576):
        v = min(1, (y-411)/124)
        dim.putpixel((0, y), round(250*v*v*(3-2*v)))
    scene.paste((5, 9, 21), mask=dim.resize(scene.size))
    return scene


def rocks(src: Path) -> Image.Image:
    sheet = Image.open(src / "art/5-dust.png").convert("RGBA")
    cells = []
    # Isolate single angular fragments, dropping the detached dust trails.
    for box in ((22, 70, 210, 301), (944, 842, 1119, 1026),
                (60, 483, 155, 604), (63, 778, 137, 881)):
        chip = sheet.crop(box)
        # Flood from the opaque centre, rejecting detached streaks and neighbouring chips.
        alpha = chip.getchannel("A").point(lambda a: 255 if a > 86 else 0)
        ImageDraw.floodfill(alpha, (chip.width//2, chip.height//2), 127)
        mask = alpha.point(lambda a: 255 if a == 127 else 0)
        chip.putalpha(ImageChops.multiply(chip.getchannel("A"), mask))
        chip = chip.crop(chip.getbbox())
        chip = ImageOps.contain(chip, (110, 110), LANCZOS)
        cell = Image.new("RGBA", (128, 128))
        cell.paste(chip, ((128-chip.width)//2, (128-chip.height)//2))
        cells.append(cell)
    return atlas(cells, 2)


def bake(src: Path, dest: Path) -> None:
    with tempfile.TemporaryDirectory(prefix="ssj-bake-") as tmp:
        work = Path(tmp)
        sample(src.resolve(), work)
        out = work / "assets"
        out.mkdir()
        basalt(src).save(out / "bg_basalt.jpg", quality=95, subsampling=0, optimize=True)
        rocks(src).save(out / "db_rocks.webp", lossless=True, method=6)
        neutral = character(work, 0)
        # The 2x rig allows subpixel contact differences between drawings.
        # Register both boots with the same sole strip, easing into the shins.
        lock = Image.new("L", (1, 352))
        for y in range(309, 352):
            lock.putpixel((0, y), min(255, (y-309)*19))
        lock = lock.resize(neutral.size)
        anchors = set()
        for name, frames in POSES.items():
            cells = [Image.composite(neutral, character(work, n), lock) for n in frames]
            path = out / f"goku_{name}.webp"
            atlas(cells, 8).save(path, quality=96, method=6, alpha_quality=100)
            with Image.open(path) as decoded:
                for i in range(16):
                    x, y = i % 8*208, i // 8*352
                    anchors.add(contacts(decoded.crop((x, y, x+208, y+352))))
        if len(anchors) != 1 or any(y != 342 for _, y in next(iter(anchors))):
            raise ValueError(f"Boot registration failed: {anchors}")
        print("48 decoded cells, L/R sole contacts:", next(iter(anchors)))
        for name, frames in HALOS.items():
            cells = [halo(work, n) for n in frames]
            atlas(cells, 6).save(out / f"aura_{name}.webp", quality=94, method=6)
        declared = json.loads((THEME / "theme.json").read_text())["assets"]
        if set(declared) != {"assets/" + p.name for p in out.iterdir()}:
            raise ValueError("Manifest does not match the baked set")
        total = 0
        for path in sorted(out.iterdir()):
            with Image.open(path) as img:
                img.load()
                size = path.stat().st_size
                if size > 2*MIB or max(img.size) > 2048:
                    raise ValueError(f"{path.name} exceeds host quota")
                total += img.width * img.height * 4
                print(f"{path.name:18} {img.width:4}x{img.height:<4} {size:7} bytes")
        if total > 22.5*MIB:
            raise ValueError(f"Decoded size exceeds budget: {total}")
        print(f"Declared RGBA: {total} bytes ({total/MIB:.5f} MiB)")
        dest.mkdir(exist_ok=True, parents=True)
        for path in out.iterdir():
            shutil.copyfile(path, dest / path.name)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, default=SOURCE)
    parser.add_argument("--output", type=Path, default=THEME / "assets")
    parser.add_argument("--preview", type=Path, help="Only encode a real 848x480 clean PNG")
    opts = parser.parse_args()
    if opts.preview:
        with Image.open(opts.preview) as render:
            if render.size != (848, 480) or render.format != "PNG":
                parser.error("Expected a 5-inch PNG")
            target = THEME / "preview.jpg"
            for quality in range(96, 79, -2):
                render.convert("RGB").save(target, quality=quality, optimize=True, subsampling=0)
                if target.stat().st_size <= 200_000:
                    break
            else:
                raise ValueError("Preview exceeds 200 KB")
    else:
        bake(opts.source, opts.output)
