#!/usr/bin/env python3
"""Build the four RGBA atlases and the valley backdrop from concepts/, offline.

Requires FFmpeg with the libvpx-vp9 decoder (the native one discards alpha).
Tested with Pillow 13.0.0, numpy 2.5.5 and scipy 1.18.1.
Run from any directory with python3 scripts/build_dragonball_assets.py.
"""
from pathlib import Path
import subprocess

import numpy as np
from PIL import Image, ImageOps
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "concepts/animation/art"
CLIPS = ART.parent / "clips"
ASSETS = ROOT / "themes/dragon_ball/assets"
LANCZOS = Image.Resampling.LANCZOS


def alpha_frames(name, indices, size):
    """Read exact frame indices, retaining straight alpha from the VP9 side data."""
    select = "+".join(f"eq(n\\,{i})" for i in indices)
    raw = subprocess.check_output([
        "ffmpeg", "-v", "error", "-c:v", "libvpx-vp9", "-i", str(CLIPS / name),
        "-vf", "select=" + select, "-fps_mode", "passthrough",
        "-pix_fmt", "rgba", "-f", "rawvideo", "-",
    ])
    stride = size[0] * size[1] * 4
    if len(raw) != stride * len(indices):
        raise ValueError(f"Unexpected dimensions or missing frames in {name}")
    for i in range(0, len(raw), stride):
        image = Image.frombytes("RGBA", size, raw[i:i + stride])
        if image.getchannel("A").getextrema()[0] != 0:
            raise ValueError(f"{name}: alpha plane missing, check libvpx")
        yield image


def grid(name, cols, rows):
    image = Image.open(ART / name).convert("RGB")
    for row in range(rows):
        for col in range(cols):
            yield image.crop((round(col * image.width / cols), round(row * image.height / rows),
                              round((col + 1) * image.width / cols), round((row + 1) * image.height / rows)))


def unmatte(image, silver=False):
    """Keep enclosed dark ink/hair. Remove the navy matte from the outer flame."""
    rgb = np.asarray(image, dtype=np.float32)
    ink = np.array([3, 5, 13], np.float32)
    signal = (rgb - ink).max(axis=2)
    if silver:
        # The blue-violet fringe is emissive. Unpremultiply against the dark plate
        # outside the contiguous body, preserving translucent sparks.
        core = nd.binary_fill_holes(nd.binary_closing(signal > 115, iterations=4))
        core = nd.binary_opening(core, iterations=5)
        alpha = np.maximum(nd.gaussian_filter(core.astype(float), 2), np.clip((signal - 9) / 152, 0, 1))
    else:
        # Flood from outside so dark details surrounded by lit outline stay opaque.
        pigment = (signal > 17) | (rgb[:, :, 2] - rgb[:, :, 0] < 4)
        solid = nd.binary_fill_holes(nd.binary_closing(pigment, iterations=2))
        groups, _ = nd.label(solid)
        main = groups == (np.bincount(groups.ravel())[1:].argmax() + 1)
        alpha = nd.gaussian_filter(nd.binary_dilation(main).astype(float), 0.68)
    fg = (rgb - ink) / np.maximum(alpha[:, :, None], 0.04) + ink
    return Image.fromarray(np.clip(np.dstack((fg, alpha * 255)), 0, 255).astype("uint8"))


def edge_fade(image, bottom):
    """Fade trimmed poses into the energy ribbon. Leave a transparent gutter."""
    x, y = np.meshgrid(np.arange(image.width), np.arange(image.height))
    rim = np.minimum(np.minimum(x, image.width - x - 1), y)
    mask = np.clip((rim - 2) / 7, 0, 1) * np.clip((image.height - y - 3) / bottom, 0, 1)
    mask = mask * mask * (3 - 2 * mask)
    image.putalpha(Image.fromarray((np.asarray(image.getchannel("A")) * mask).astype("uint8")))
    return image


def atlas(name, cells, cols, size, feather):
    w, h = size
    if len(cells) % cols:
        raise ValueError("Incomplete sprite row")
    sheet = Image.new("RGBA", (cols * w, len(cells) // cols * h))
    for i, cell in enumerate(cells):
        # Pillow's RGBA resize filters in premultiplied space.
        tile = edge_fade(cell.resize(size, LANCZOS), feather)
        sheet.paste(tile, (i % cols * w, i // cols * h))
    path = ASSETS / (name + ".webp")
    sheet.save(path, lossless=True, method=5)
    if path.stat().st_size > 2 * 1024**2:
        raise ValueError(f"{path} exceeds image quota")
    print(path.name, sheet.size, path.stat().st_size)


def main():
    ASSETS.mkdir(parents=True, exist_ok=True)
    valley = Image.open(ROOT / "concepts/assets/shenron-valley-dawn.png").convert("RGB")
    ImageOps.fit(valley, (1024, 580), LANCZOS, centering=(0.5, 0)).save(
        ASSETS / "bg_dawn.jpg", quality=94, subsampling=0, optimize=True)

    # Keep cloud contact fixed throughout the wave.
    cloud = [unmatte(frame).crop((26, 1, 392, 455)) for frame in grid("nimbus.png", 4, 2)]
    atlas("db_cloud", cloud, 4, (256, 312), 3)

    # Rows 0..1 guard / focus, row 2 golden burst, row 3 lightning and salute.
    poses = [3, 12, 19, 27, 32, 37, 44, 51, 68, 76, 85, 101, 130, 143, 156, 165]
    rise = list(alpha_frames("02-rise-flow-alpha.webm", poses, (480, 512)))
    atlas("db_rise", rise, 4, (288, 308), 36)

    # Fixed camera across the winding-up, turn and release. The beam itself is
    # drawn behind the hands. Frame 276 preserves the inked, splayed fingers.
    charge = [55, 66, 82, 97, 110, 127, 149, 176, 208, 239, 264, 276]
    blue = [im.crop((0, 0, 492, 492)) for im in
            alpha_frames("04-blue-flow-alpha.webm", charge, (1024, 600))]
    # Blend the short source flare into the vector column beyond the fingertips.
    mask = np.clip((483 - np.arange(492)) / 62, 0.0, 1.0)
    alpha = np.asarray(blue[-1].getchannel("A")) * mask
    blue[-1].putalpha(Image.fromarray(alpha.astype("uint8")))
    atlas("db_blue", blue, 4, (312, 312), 21)

    instinct = [unmatte(im, silver=True).crop((58, 0, 486, 628))
                for im in grid("silver-fists.png", 2, 2)]
    atlas("db_silver", instinct, 2, (240, 352), 47)


if __name__ == "__main__":
    main()
