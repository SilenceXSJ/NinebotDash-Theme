#!/usr/bin/env python3
"""Rebuild theme assets from the original PNG plates. Requires Pillow, numpy and scipy.

Run python3 scripts/build_dragonball_assets.py. Only the images referenced by
the manifest are shipped. Diagnostic composites go to dist/dragon_ball.
"""
from pathlib import Path
import json

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageOps
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "concepts/animation/art"
THEME = ROOT / "themes/dragon_ball"
ASSETS = THEME / "assets"
OUT = ROOT / "dist/dragon_ball"
LANCZOS = Image.Resampling.LANCZOS
EIGHT = np.ones((3, 3), bool)


def grid(name, cols, rows):
    im = Image.open(ART / (name + ".png")).convert("RGB")
    x = np.rint(np.linspace(0, im.width, cols + 1)).astype(int)
    y = np.rint(np.linspace(0, im.height, rows + 1)).astype(int)
    return [im.crop((x[j], y[i], x[j + 1], y[i + 1])) for i in range(rows) for j in range(cols)]


def saturate(v):
    return np.clip(v, 0, 1)


def smooth(v):
    v = saturate(v)
    return v * v * (3 - 2 * v)


def largest(mask):
    labels, n = nd.label(mask, EIGHT)
    if not n:
        raise ValueError("empty matte")
    return labels == 1 + np.bincount(labels.ravel())[1:].argmax()


def finish(im, mask, lit=False):
    """Antialias the contour and replace spill with pigment from 2px inside."""
    rgb = np.asarray(im, dtype=float)
    mask = largest(mask)
    core = nd.binary_erosion(mask, iterations=2, border_value=1)
    dist, ii = nd.distance_transform_edt(~core, return_indices=True)
    # Black hair, wrist bands and the ink on the contour must stay opaque.
    edge = saturate(dist / 2.4)[:, :, None]
    src = rgb[tuple(ii)]
    if lit:
        # Retain ink, suppress yellow and violet light leaking over the line.
        edge *= (0.32 + 0.62 * (rgb.max(2) > 120))[:, :, None]
        src = np.minimum(src, rgb * 0.73 + 9)
    else:
        edge *= 0.42
    rgb = rgb + (src - rgb) * edge
    # The dawn key catches the inside of the upper-left silhouette only.
    # Leave the dark keyline and the alpha outside the body untouched.
    matte = mask.astype(float)
    dy, dx = np.gradient(nd.gaussian_filter(matte, 1.9))
    rim = saturate(3.4*(dx + 0.7*dy)) * core
    rgb += (255-rgb) * rim[:,:,None] * [0.21, 0.145, 0.065]
    alpha = nd.gaussian_filter(matte, 0.63)
    alpha[alpha < 0.025] = 0
    fg = Image.fromarray(np.clip(rgb, 0, 255).astype("uint8"))
    fg = fg.filter(ImageFilter.UnsharpMask(radius=0.85, percent=38, threshold=5))
    fg.putalpha(Image.fromarray((alpha * 255).round().astype("uint8")))
    return fg.crop(fg.getbbox())


def on_black(im, mode, i):
    rgb = np.asarray(im, dtype=float)
    r, g, b = rgb.transpose(2, 0, 1)
    y, x = np.indices(r.shape)
    # Start inside the pigment. Even enclosed patches of the original sky
    # are transparent. Mark the dark hair separately from the inked outlines.
    solid = (rgb.max(2) > 23)
    if mode == "cloud":
        # The dark halo on the tail, fingertips and cheek can resemble
        # the hair. Limit its matte to the largest dense hair mass.
        hair = (y < 225) & (x < 340) & (x > 90) & (b - r < 4) & (g - r < 4) & (r < 30)
        hair = largest(nd.binary_opening(hair, iterations=3))
        solid |= nd.binary_closing(hair, iterations=3)
        # Register the three black tufts by the temple. Their interiors
        # and the backing plate have almost identical RGB values.
        temple = [
            [283,134,313,125,289,149,325,153,292,175,311,177,280,197],
            [261,97,285,81,274,104,294,100,275,126,289,129,269,144],
            [250,87,283,75,262,101,286,96,261,124,279,121,255,141],
            [236,74,264,58,250,87,271,78,250,107,264,105,248,124],
            [245,69,267,56,255,83,269,76,255,104,267,101,252,120],
            [259,86,282,73,273,100,290,93,272,124,283,121,266,138],
            [291,130,316,119,299,150,316,142,295,171,309,170,287,186],
            [301,153,330,142,308,173,330,168,304,201,298,207],
        ][i]
        rim = Image.new("1", im.size)
        ImageDraw.Draw(rim).polygon(temple, 1)
        solid |= np.array(rim)
    elif mode == "sink":
        a = i / 7
        outline = np.array([
            [135,26],[158,29],[198,48],[217,69],[216,31],[205,6],[228,23],
            [242,49],[242,64],[256,70],[266,86],[301,79],[277,93],[269,103],
            [290,98],[317,100],[294,106],[267,123],[299,126],[262,139],
            [273,143],[245,145],[239,174],[195,174],[183,145],[162,143],
            [177,140],[151,129],[137,130],[161,120],[171,121],[156,108],
            [128,95],[110,98],[132,81],[155,74],[179,84],[172,62],[155,39]
        ], float)
        outline[:, 0] = 214 + (outline[:, 0] - 214) * (1 + 0.061 * a)
        outline[:, 1] += [0, 1, 3, 6, 9, 12, 15, 19][i]
        mask = Image.new("1", im.size)
        ImageDraw.Draw(mask).polygon(list(map(tuple, outline)), 1)
        solid |= np.array(mask)
    # Keep the continuous figure and its 1px key line. Only suppress pinholes
    # with no significant patch of plate colour inside them.
    solid = largest(nd.binary_closing(solid, iterations=2))
    labels, _ = nd.label(~solid)
    small = np.bincount(labels.ravel()) < 186
    small[0] = False
    solid |= small[labels]
    solid = nd.gaussian_filter(solid.astype(float), 0.93) > 0.23
    return finish(im, solid)


def line_matte(im, points, silver=False):
    """Fit a dense closed outline to the nearest ink stroke along its normal.

    Guides are measured on the unscaled plates. Restricting the search to
    the silhouette prevents the glow and stones from entering the matte.
    """
    xy = np.array(points, float).reshape(-1, 2)
    ring = np.vstack([xy, xy[:1]])
    arc = np.r_[0, np.cumsum(np.linalg.norm(np.diff(ring, axis=0), axis=1))]
    pos = np.arange(0, arc[-1], 0.65)
    p = np.array([np.interp(pos, arc, v) for v in ring.T])
    tangent = nd.gaussian_filter1d(p, 3, axis=1, order=1, mode="wrap")
    normal = np.vstack([-tangent[1], tangent[0]]) / np.maximum(np.linalg.norm(tangent, axis=0), 0.01)
    steps = np.arange(-5, 5.1, 0.5)
    coords = p[:, None] + steps[None, :, None] * normal[:, None]
    rgb = np.asarray(im, dtype=float)
    value = rgb.mean(2) if silver else rgb[:, :, 0] * 0.7 + rgb[:, :, 1] * 0.3
    samples = nd.map_coordinates(value, coords[::-1], order=1, mode="nearest")
    # A bright outer rim on silver hair often touches a darker purple halo.
    # Penalize displacements so the path stays on the actual line art.
    score = samples + (4.6 if silver else 3.5) * steps[:, None] ** 2
    offsets = nd.gaussian_filter1d(steps[score.argmin(0)], 1.8, mode="wrap")
    fitted = p + normal * (offsets + 0.1)
    mask = Image.new("1", im.size)
    ImageDraw.Draw(mask).polygon([tuple(v) for v in fitted.T.round().astype(int)], 1)
    return finish(im, np.array(mask), lit=True)


def gold(im, i):
    # Lift is a single registered take, with one continuous fist trajectory.
    # The other takes reset the elbows or introduce a different expression.
    left = [
        [108,250,108,262,101,271,95,308,84,317,77,330,71,358,63,372,54,374,43,398,45,406,63,422,82,425,91,415,92,398,103,375,123,352,128,342,128,320],
        [108,251,108,262,102,270,96,304,83,317,76,340,65,342,49,366,52,375,63,387,82,394,95,388,105,368,126,345,129,334,129,319],
        [108,251,108,261,101,270,96,301,87,307,81,322,71,320,57,345,60,352,73,366,94,372,112,351,124,347,131,339,130,316],
        [108,250,108,261,101,270,95,298,84,304,77,319,79,335,90,348,109,353,123,348,138,329,134,315],
        [108,246,109,255,101,263,94,288,82,297,77,317,82,331,94,342,112,344,126,336,138,319,133,306],
        [108,246,109,255,102,261,83,286,85,294,75,309,77,324,89,339,101,345,119,339,129,326,131,310],
        [108,244,99,246,86,259,86,278,76,295,74,310,80,325,95,337,113,332,126,323,130,309],
        [121,218,111,219,90,235,91,258,85,276,75,291,73,308,85,326,95,338,113,333,125,325,130,311],
    ][i]
    right = [
        [291,319,292,344,300,355,318,375,327,397,327,416,338,425,356,420,374,406,373,397,362,374,353,372,345,358,337,322,324,307,319,277,311,261,312,251],
        [291,317,292,338,315,362,322,379,331,388,344,391,365,380,371,368,360,348,347,340,342,341,338,320,324,304,320,278,312,261,312,251],
        [290,316,292,336,301,348,314,353,326,371,337,370,356,359,363,348,353,323,346,320,340,320,332,306,324,300,318,272,311,259,311,250],
        [288,315,283,331,295,347,313,353,329,349,342,336,344,319,337,305,326,297,319,271,312,260,312,249],
        [288,308,283,319,295,336,311,344,326,343,340,332,345,315,338,296,326,288,319,264,311,254,312,246],
        [289,307,292,325,299,337,317,344,332,340,345,325,344,309,337,296,338,285,326,266,318,265,312,255,312,245],
        [291,310,295,323,304,331,327,337,342,325,347,306,343,292,335,282,335,255,320,241,311,240],
        [292,312,304,325,324,334,337,330,347,309,345,292,334,275,331,260,328,233,314,217,303,216,298,210],
    ][i]
    head = [186,191,186,177,174,171,181,171,161,163,174,164,158,154,142,136,161,145,
            150,128,142,89,154,102,166,109,159,95,161,79,178,45,179,68,191,48,
            206,33,202,56,218,41,225,17,249,54,254,78,265,58,267,88,258,110,
            272,104,282,94,273,126,258,146,278,138,263,154,249,163,261,162,
            244,169,250,170,235,177,235,190]
    if i >= 4:
        head = [v + (-1 if j % 2 == 0 else -2) for j, v in enumerate(head)]
    body = [298,213,273,204,268,201,264,204,253,194,248,194] + list(np.array(head).reshape(-1,2)[::-1].ravel())
    body += [175,195,171,193,157,202,153,201,150,205,129,211,122,216]
    if i < 7:
        body += [104,237,104,244]
    body += left + [145,289,153,298,154,304,163,311,161,338,155,346,144,376,
                    137,381,136,390,104,435,84,469,198,469,215,441,232,469,
                    341,469,322,433,289,389,285,378,280,374,268,349,260,339,261,311,272,302,276,289] + right
    if i < 6:
        body += [315,238,298,218]
    return line_matte(im, body)


def instinct(im, i):
    # Four descent cels, followed by the higher resolution gaze. The final
    # study has a different crop. Map the same guides into that camera.
    head = [
        [256,198,231,192,246,189,213,180,235,173,214,161,197,127,228,138,211,115,190,101,235,98,238,64,253,89,268,100,285,98,285,69,278,30,307,54,320,87,348,69,388,66,363,96,375,98,350,126,383,122,403,109,385,147,360,165,379,181,358,181,356,199,350,185,337,201,331,200,323,219,310,235],
        [256,192,232,189,245,186,213,181,234,173,213,162,192,133,228,141,211,116,188,101,209,96,230,98,233,64,244,87,258,101,280,93,282,73,278,28,307,52,317,83,341,66,355,63,385,64,363,88,371,91,350,119,374,117,398,102,378,143,358,157,377,174,354,174,351,189,346,176,335,191,328,187,324,202,310,222],
        [257,193,231,190,244,186,213,181,235,173,212,162,191,131,228,139,209,115,186,101,205,95,231,97,232,63,244,87,257,100,280,91,282,70,278,26,306,48,316,77,337,62,352,58,385,60,363,85,372,88,349,115,371,111,396,97,379,140,357,156,377,173,355,171,351,186,346,174,335,189,330,186,324,204,312,218],
    ][min(i, 2)]
    neck = [255,195,250,216,232,224,215,237,197,236,181,242,166,258,159,276,159,294,152,320,154,331,149,349,147,371]
    left = [141,390,138,421,139,444,145,472,141,479,145,489,146,510,151,516,156,552,180,566,191,566,205,554,211,539,203,518,190,506,188,485,187,471,184,466,187,443,191,425,189,388,202,374,210,351]
    right = [353,430,359,454,369,477,373,504,377,508,374,524,376,535,372,544,378,555,400,560,419,545,410,504,412,496,406,481,409,468,403,461,399,419,385,386,386,355,382,345,385,332,381,319]
    if i == 0:
        left = [143,366,135,384,129,423,133,461,128,467,133,481,128,500,134,504,135,552,140,572,155,586,158,581,149,568,164,581,175,575,161,558,175,558,173,552,158,545,162,524,184,537,190,534,181,518,171,500,171,478,175,463,172,456,184,421,183,385,202,366,209,348]
        right = [353,430,361,448,383,474,396,498,400,500,399,517,405,542,414,522,415,541,389,553,395,557,416,550,411,561,396,575,407,577,424,562,425,581,433,574,439,551,431,494,428,474,419,457,413,459,397,404,384,384,385,344,381,319]
    belt = [218,363,229,373,235,394,218,393,224,398,208,402,223,409,208,424,221,421,218,437,233,428,233,442,224,459,215,498,206,518,211,547,191,573,171,593,184,591,179,600,195,595,174,662,186,657,171,707,280,707,288,685,294,707,391,707,378,638,389,614,378,602,369,534,360,463,351,442,352,428]
    if i == 0:
        belt[30:36] = [206,516,198,562,191,573]
    shoulder = [384,302,382,288,375,271,364,260,350,252,338,250,324,238,312,228]
    points = np.concatenate([np.reshape(head, (-1, 2))] +
                            [np.reshape(part, (-1, 2))[::-1] for part in (shoulder, right, belt, left, neck)])
    if i == 4:
        # Register the high-resolution portrait against the last cel at
        # the collar. Keep the same moving waist and legs throughout.
        last = grid("silver-descent", 2, 2)[3]
        hi = im.resize((545, 613), LANCZOS)
        blend = np.array(last, float)
        weight = smooth((276 - np.arange(262)) / 30)[:, None, None]
        blend[:262] += (np.array(hi)[11:273, :543] - blend[:262]) * weight
        im = Image.fromarray(blend.astype("uint8"))
        points[:len(head)//2, 1] += np.rint(np.interp(points[:len(head)//2, 1],
                                                     [26, 92, 196, 220], [-4, -2, 3, 9])).astype(int)
    return line_matte(im, points, True)


def valley(plate):
    """Reconstruct sky from unobstructed blue samples and the left cloud bank."""
    rgb = np.array(plate, dtype=float)
    h, w = rgb.shape[:2]
    y, x = np.indices((h, w))
    sky = np.stack([np.interp(y, [0, 70, 150, 210, 290], channel)
                    for channel in ([1, 3, 7, 10, 18], [74, 85, 95, 103, 114],
                                    [176, 190, 200, 206, 217])], axis=2)
    # Preserve the foreground cliffs, vertical gradients and lower clouds.
    limit = np.interp(x, [0, 555, 580, 700, 815, 958, 1030, 1160, 1205, 1385, 1470, 1530, 1642],
                      [0, 0, 116, 102, 118, 146, 142, 135, 215, 246, 235, 221, 209])
    limit = np.where(x < 580, 115 + 19*np.sin(0.028*x), limit)
    blend = smooth((x - 347 + y*0.45) / 226) * smooth((limit + 35 - y) / 36)
    # A second, more distant ridge of backlit clouds, moved in from the right.
    xx = np.clip(567 - (x - 1115) * 0.84, 0, 569)
    yy = np.clip(y * 1.09 + 31, 0, 198)
    cloud = np.stack([nd.map_coordinates(channel, [yy, xx], order=1) for channel in rgb.transpose(2, 0, 1)], 2)
    fade = smooth((x - 1100) / 193) * smooth((153 - y) / 66) * 0.8
    sky += (cloud - sky) * fade[:, :, None]
    rgb += (sky - rgb) * blend[:, :, None]
    background = Image.fromarray(rgb.round().astype("uint8"))
    ImageOps.fit(background, (1024, 580), LANCZOS).save(ASSETS / "bg_valley.jpg", quality=94, subsampling=0, optimize=True)


def shenron(plate):
    """Recompose the original crest, whiskers and coils in a low sky band."""
    # The green and ochre linework is distinct from the cobalt sky. Reject
    # clouds above the whisker and the isolated rocks by geometry and area.
    head = np.array(plate.crop((1210, 0, 1642, 235)), dtype=float)
    y, x = np.indices(head.shape[:2])
    r, g, b = head.transpose(2, 0, 1)
    lower = np.interp(x, [0, 85, 110, 156, 185, 207, 225, 259, 280, 338, 352, 432],
                      [92, 91, 149, 115, 93, 78, 53, 0, 0, 0, 27, 0])
    color = ((b - g < 33) | (r > b - 36)) & (y >= lower)
    color &= y < np.interp(x, [0, 125, 173, 240, 325, 370, 432], [191, 201, 233, 218, 216, 209, 168])
    mask = largest(nd.binary_closing(np.pad(color, 2, mode="edge"), iterations=2))[2:-2,2:-2]
    # Remove remnant sky inside the beard, without erasing the ink.
    mask &= ~((b - g > 68) & (r < 60))
    a = nd.gaussian_filter(mask.astype(float), 0.6)
    a *= smooth((432 - x) / np.where(y > 130, 22, 81))
    a *= np.where((y < 86) & (x < 243), smooth((x - 239 + y * 0.72) / 23), 1.0)
    a *= smooth((y + 1) / np.where(x > 360, 18, 5))
    # Only the two antlers cross the crop at the top of the plate.
    a *= np.where((x < 300) & (y < 85), smooth((x - 263 + 0.73*y)/4), 1.0)
    a *= np.where(y < 132, smooth((132 - y - (x-305)*0.74) / 23), 1)
    # Recurve the trailing whisker upward before the speed dial.
    sx = x + np.maximum(x - 270, 0) * 1.65 * smooth((y - 135) / 27)
    sy = y + np.maximum(x-270, 0) * 0.28 * smooth((y - 138)/25)
    coords = [sy, sx]
    a = nd.map_coordinates(a, coords, order=1)
    head = np.stack([nd.map_coordinates(ch, coords, order=1) for ch in (r, g, b)], 2)
    head = Image.fromarray(np.dstack([head, a * 255]).astype("uint8"))
    result = Image.new("RGBA", (900, 258))
    # Complete the two antler tips that run off the top of the source.
    pen = ImageDraw.Draw(result)
    for x0 in [268, 334]:
        pen.polygon([(x0-10,28),(x0+12,1),(x0+6,23)], fill="#63351f")
        pen.line([(x0-8,27),(x0+10,3)], fill="#ffd17b", width=3)
    # Sample the first continuous arch along its spine. The top of the
    # source sheet cuts the back off elsewhere. Route that arch into a
    # tapering S through the thin strip above the four-star sphere.
    y, x = np.indices((258, 900))
    s = np.maximum(x - 316, 0)
    u = s / 584
    taper = 1 - 0.48 * u
    thick = (23 + 20 * np.exp(-s/75)) * taper
    mid = 27 + 96 * np.exp(-s/45) - 7 * np.cos(s / 36) + 61 * smooth((s - 400) / 120)
    v = (y - mid) / thick
    sx = 655 + np.abs(np.remainder(s * 0.88, 296) - 148)
    sy = 10 + 0.00182 * (sx - 729)**2 + (v + 1) * 26
    src = np.asarray(plate, dtype=float)
    body = np.stack([nd.map_coordinates(channel, [sy, sx], order=1, mode="nearest")
                     for channel in src.transpose(2, 0, 1)], 2)
    body *= [1.08, 1.24, 1.05]
    body += np.exp(-((v + 0.90)/0.05)**2)[:, :, None] * [38, 110, 88]
    body += np.exp(-((v - 0.96)/0.11)**2)[:, :, None] * [95, 85, 16]
    alpha = smooth((1 - abs(v)) * 15) * smooth((x - 316) / 53) * smooth((880 - x) / 120)
    result.alpha_composite(Image.fromarray(np.clip(np.dstack([body, alpha * 255]), 0, 255).astype("uint8")))
    result.alpha_composite(head, (2, 20))
    # Remove isolated dark fragments from the translucent whisker tips.
    pixels = np.array(result)
    a = pixels[:, :, 3]
    a[:] = (a * smooth((856 - x) / 74)).round().astype("uint8")
    a[(pixels[:, :, :3].max(2) <= 56) & ~nd.binary_dilation(a >= 170, iterations=3)] = 0
    a[~nd.binary_dilation(largest(a >= 32), iterations=1)] = 0
    return Image.fromarray(pixels)


def emission():
    # Three palettes in one additive atlas. The base is a
    # tapered turbulent sheet, independent of all actor alpha masks.
    y, x = np.mgrid[0:240, 0:180]
    v = y / 239.0
    q = (x - 89.5) / 89.5
    reach = 0.75 + 0.07 * np.sin(10*v + 1.4) + 0.04 * np.cos(22*v + q*10)
    z = q + 0.055 * np.sin(10*v + 6*q) + 0.07 * np.cos(19*v + 5*q) * (1-v)
    streak = 0.45 + 0.24 * np.cos(28*z + 5*v) + 0.19 * np.sin(49*z) + 0.12 * np.cos(94*z - 7*v)
    fire = smooth((reach + 0.16*streak - abs(z)) / 0.26) * smooth((v + 0.31*streak - 0.3) / 0.31)
    fire *= smooth((1-v) / 0.28) * smooth(v / 0.11) * smooth((1-abs(q)) / 0.17)
    power = fire * (0.25 + 0.94*streak) + nd.gaussian_filter(fire, 6) * 0.19
    power *= smooth(np.minimum(np.minimum(x, 179-x), np.minimum(y, 239-y))/11)
    tiles = []
    for low, high in [([255, 91, 0],[255, 239, 91]), ([0, 80, 248],[113, 255, 255]), ([74, 12, 252],[196, 218, 255])]:
        tint = low + (np.array(high)-low)*smooth((power[:,:,None]-0.37)/0.74)
        tiles.append(tint * power[:,:,None])
    im = Image.fromarray(np.clip(np.hstack(tiles), 0, 255).astype("uint8"))
    im.save(ASSETS / "db_light.webp", lossless=True, method=5)


def inspect(cell, label, actor=True):
    rgba = np.asarray(cell)
    alpha = rgba[:, :, 3]
    visible = alpha >= 32
    labels, n = nd.label(visible, EIGHT)
    areas = sorted(np.bincount(labels.ravel())[1:], reverse=True)
    stray = int(sum(areas[1:]))
    outer = np.r_[alpha[[0,-1]].ravel(), alpha[:, [0,-1]].ravel()]
    # Dark low-alpha material away from the opaque body would be a baked
    # smoke halo. Solid key lines at the silhouette are intentionally dark.
    ghost = (alpha >= 12) & (rgba[:,:,:3].max(2) <= 56) & ~nd.binary_dilation(alpha >= 170, iterations=3)
    # Intentional bottom fade on the truncated half-body plates.
    if actor and not label.startswith("cloud"):
        ghost[-49:] = False
    box = cell.getbbox()
    height = box[3]-box[1]
    print(f"{label:15} height={height} components={n} stray={stray} rim={outer.max()} dark-haze={ghost.sum()}")
    assert n == 1 and not outer.any() and not ghost.any(), label
    if actor:
        assert 340 <= height <= 420, label


def atlas(name, frames, cols, size):
    w, h = size
    sheet = Image.new("RGBA", (cols*w, len(frames)//cols*h))
    for i, frame in enumerate(frames):
        scale = min((w-8)/frame.width, (h-8)/frame.height)
        if name == "cloud":
            # Register at the bottom of the cloud. Keep its diameter fixed
            # during the hand wave and dive.
            scale = 0.94
        tile = frame.resize((round(scale*frame.width),round(scale*frame.height)), LANCZOS)
        a = np.array(tile.getchannel("A"), float)
        a[~nd.binary_dilation(a >= 170, iterations=3)] = 0
        a[~nd.binary_dilation(largest(a >= 32), iterations=1)] = 0
        if name != "cloud":
            a *= smooth((tile.height - np.arange(tile.height)[:,None] - 1)/43)
        a[a < 6] = 0
        a[(a >= 32) & ~largest(a >= 32)] = 0
        tile.putalpha(Image.fromarray(np.rint(a).astype("uint8")))
        sheet.paste(tile, (i % cols*w+(w-tile.width)//2, i//cols*h+h-4-tile.height))
    path = ASSETS / f"db_{name}.webp"
    sheet.save(path, lossless=True, method=5)
    if path.stat().st_size > 2*1024**2:
        sheet.save(path, quality=98, method=6, exact=True)
    decoded = Image.open(path).convert("RGBA")
    cells = []
    for i in range(len(frames)):
        x, y = i % cols*w, i//cols*h
        tile = decoded.crop((x, y, x+w, y+h))
        inspect(tile, f"{name}[{i+1}]")
        cells.append(tile)
    return cells


def matte_check(groups, dragon):
    w, h = 410, 494
    rows = sum((len(g)+3)//4 for g in groups) + 1
    page = Image.new("RGB", (8*w, rows*h), "white")
    for side, fill in enumerate(["#62bdf8", "white"]):
        x0 = 4*w*side
        page.paste(fill, (x0, 0, x0+4*w, rows*h))
        y = 0
        for photos in groups + [[dragon]]:
            width = 4*w if photos[0] is dragon else w
            for j, im in enumerate(photos):
                view = ImageOps.contain(im, (width-10,h-10), LANCZOS)
                page.paste(view, (x0+j%4*w+(width-view.width)//2, y+j//4*h+(h-view.height)//2),view)
            y += h*((len(photos)+3)//4)
    OUT.mkdir(parents=True, exist_ok=True)
    page.save(OUT/"matte_check.jpg", quality=96, subsampling=0, optimize=True)


def audit():
    decoded = 0
    manifest = json.loads((THEME/"theme.json").read_text())
    for name in manifest["assets"] + [manifest["preview"]]:
        path = THEME/name
        im = Image.open(path)
        amount = im.width*im.height*4
        decoded += amount
        print(f"{name:24} {im.size} {path.stat().st_size:,} bytes, RGBA {amount:,}")
        assert max(im.size) <= 2048 and path.stat().st_size <= 2 * 1024**2
    print(f"Total RGBA including preview {decoded:,} bytes ({decoded/1024**2:.3f} MiB)")
    assert decoded <= 24*1024**2


def main():
    ASSETS.mkdir(parents=True, exist_ok=True)
    plate = Image.open(ROOT/"concepts/assets/shenron-valley-dawn.png").convert("RGB")
    valley(plate)
    shenron(plate).save(ASSETS/"db_shenron.webp", lossless=True, method=5)
    dragon = Image.open(ASSETS/"db_shenron.webp").convert("RGBA")
    inspect(dragon, "shenron", False)
    emission()
    cloud = [on_black(im,"cloud",i) for i,im in enumerate(grid("nimbus",4,2))]
    black = [on_black(im,"sink",i) for i,im in enumerate(grid("rise-flow/sink",4,2))]
    yellow = [gold(im,i) for i,im in enumerate(grid("rise-flow/lift",4,2))]
    hold = grid("blue-flow/hold",3,2)
    poses = grid("blue-flow/charge",3,2) + grid("drive",3,2)[2:] + [hold[5],hold[0]]
    blue = [on_black(im,"blue",i) for i,im in enumerate(poses)]
    silver = [instinct(im,i) for i,im in enumerate(grid("silver-descent",2,2) +
                                                   grid("../../assets/goku-stages-original",4,2)[7:])]
    groups = [atlas("cloud",cloud,4,(296,406)), atlas("rise",black+yellow,4,(296,374)),
              atlas("blue",blue,4,(352,366)), atlas("silver",silver,5,(204,406))]
    matte_check(groups,dragon)
    audit()


if __name__ == "__main__":
    main()
