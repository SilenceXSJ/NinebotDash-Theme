#!/usr/bin/env python3
"""Rebuild theme assets from the original PNG plates. Requires Pillow, numpy and scipy.

Run uv run --with pillow --with numpy --with scipy python3 scripts/build_dragonball_assets.py.
Only images referenced by the manifest are shipped.
Diagnostic composites go to dist/dragon_ball.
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
    r, _, b = rgb.transpose(2, 0, 1)
    y, x = np.indices(r.shape)
    # Start inside the pigment. Even enclosed patches of the original sky
    # are transparent. Mark the dark hair separately from the inked outlines.
    solid = (rgb.max(2) > 23)
    if mode == "cloud":
        # The plate is blue-black (R near 0); even the darkest hair is
        # neutral black. Work on that difference, not a luminance key,
        # and restrict the low threshold to the connected hair mass.
        neutral = nd.gaussian_filter(r - 0.45*b, 0.70)
        hair = (neutral > 0.35) & (y < 161) & (x > 68) & (x < 273)
        # Stop the key at the left temple. The staff, waving fingers
        # and narrow gaps under the arm need just the bright pigment.
        temple = [143, 129, 109, 105, 104, 101, 113, 134][i]
        hair &= (y < temple) | (x > 120)
        solid |= largest(nd.binary_closing(hair, iterations=1))
    if mode == "sink":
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
    fine = mode != "sink"
    solid = largest(nd.binary_closing(solid, iterations=1 if fine else 2))
    labels, _ = nd.label(~solid)
    small = np.bincount(labels.ravel()) < (18 if fine else 186)
    small[0] = False
    solid |= small[labels]
    solid = nd.gaussian_filter(solid.astype(float), 0.78 if fine else 0.93) > 0.23
    return finish(im, solid)


def line_matte(im, points):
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
    value = rgb[:, :, 0] * 0.7 + rgb[:, :, 1] * 0.3
    samples = nd.map_coordinates(value, coords[::-1], order=1, mode="nearest")
    # Penalize displacements so the path stays on the actual line art.
    score = samples + 3.5 * steps[:, None] ** 2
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


def inspect(cell, label):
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
    if not label.startswith("cloud"):
        ghost[-49:] = False
    box = cell.getbbox()
    height = box[3]-box[1]
    print(f"{label:15} height={height} components={n} stray={stray} rim={outer.max()} dark-haze={ghost.sum()}")
    assert n == 1 and not outer.any() and not ghost.any(), label
    assert 340 <= height <= 398, label


def atlas(name, frames, cols, size):
    w, h = size
    sheet = Image.new("RGBA", (cols*w, len(frames)//cols*h))
    for i, frame in enumerate(frames):
        # Reserve the same headroom on every cel. The navigation banner
        # ends 145 design pixels above the fixed centre, even during Nitro.
        bottom = 4
        top = 16 if name == "silver" else 12
        scale = min((w-8)/frame.width, (h-top-bottom)/frame.height)
        if name == "cloud":
            # Pin the cloud at a fixed scale and clear the energy arc.
            scale = 1.09
            bottom = 22
        assert round(frame.width*scale) <= w-8 and round(frame.height*scale) <= h-top-bottom
        tile = frame.resize((round(scale*frame.width),round(scale*frame.height)), LANCZOS)
        a = np.array(tile.getchannel("A"), float)
        a[~nd.binary_dilation(a >= 170, iterations=3)] = 0
        a[~nd.binary_dilation(largest(a >= 32), iterations=1)] = 0
        if name != "cloud":
            a *= smooth((tile.height - np.arange(tile.height)[:,None] - 1)/43)
        a[a < 6] = 0
        a[(a >= 32) & ~largest(a >= 32)] = 0
        tile.putalpha(Image.fromarray(np.rint(a).astype("uint8")))
        sheet.paste(tile, (i % cols*w+(w-tile.width)//2, i//cols*h+h-bottom-tile.height))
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


def matte_check(groups):
    assert [len(group) for group in groups] == [8, 16, 8, 4]
    w, h = 410, 494
    rows = sum((len(g)+3)//4 for g in groups)
    page = Image.new("RGB", (8*w, rows*h), "white")
    for side, fill in enumerate(["#62bdf8", "white"]):
        x0 = 4*w*side
        page.paste(fill, (x0, 0, x0+4*w, rows*h))
        y = 0
        for photos in groups:
            for j, im in enumerate(photos):
                view = ImageOps.contain(im, (w-10,h-10), LANCZOS)
                page.paste(view, (x0+j%4*w+(w-view.width)//2, y+j//4*h+(h-view.height)//2),view)
            y += h*((len(photos)+3)//4)
    OUT.mkdir(parents=True, exist_ok=True)
    page.save(OUT/"matte_check.jpg", quality=96, subsampling=0, optimize=True)


# Closed exclusion guides in the reference plate's 680 x 765 cell coordinates.
# Include detached locks of hair, fingers, the blue palm flare and its rays.
AURA_CUTS = {
    1: [
        (117,764),(141,735),(145,709),(208,639),(212,621),(226,613),(247,560),
        (260,549),(256,524),(244,512),(243,478),(199,510),(168,526),(132,499),
        (115,447),(87,434),(86,410),(89,371),(101,362),(101,342),(118,330),
        (134,350),(134,318),(151,309),(174,382),(195,379),(198,362),(216,334),
        (263,324),(315,305),(253,286),(284,267),(198,236),(240,198),(275,198),
        (203,175),(264,183),(213,126),(295,109),(334,146),(316,61),(378,98),
        (389,132),(385,77),(404,113),(398,161),(428,194),(480,175),(471,192),
        (501,192),(466,219),(520,231),(458,265),(491,278),(444,294),(458,301),
        (411,307),(463,324),(486,381),(467,421),(466,459),(497,479),(516,453),
        (545,462),(564,493),(554,521),(537,541),(478,540),(427,522),(416,531),
        (418,550),(439,591),(456,605),(537,644),(552,649),(586,687),(600,764),
    ],
    2: [
        (209,764),(221,682),(243,596),(255,571),(257,531),(241,522),(209,558),
        (192,560),(150,544),(124,504),(96,425),(94,397),(125,373),(164,383),
        (164,451),(176,470),(188,475),(212,438),(202,400),(235,359),(317,333),
        (291,280),(283,299),(269,264),(242,282),(251,234),(259,224),(240,195),
        (237,139),(266,170),(269,138),(308,72),(309,109),(371,61),(359,94),
        (387,76),(408,41),(437,103),(437,139),(460,111),(449,194),(483,176),
        (454,239),(467,244),(430,276),(443,281),(402,300),(405,313),(439,321),
        (516,354),(520,382),(534,401),(524,430),(541,511),(547,551),(541,594),
        (508,722),(467,735),(478,764),
    ],
    6: [
        (118,764),(124,709),(171,651),(263,607),(274,592),(287,590),(294,571),
        (243,543),(176,553),(149,527),(121,458),(122,398),(151,346),(152,312),
        (174,295),(262,280),(251,254),(277,261),(256,232),(247,169),(276,193),
        (274,158),(310,87),(317,131),(366,71),(362,101),(382,82),(400,39),
        (436,116),(437,147),(461,113),(464,168),(454,205),(485,184),(463,252),
        (441,266),(478,257),(439,301),(451,304),(437,311),(471,338),(514,414),
        (496,486),(475,526),(462,561),(491,627),(503,644),(572,764),
    ],
    7: [
        (196,764),(237,716),(188,708),(163,531),(168,491),(192,386),(192,344),
        (218,311),(257,307),(304,279),(312,261),(275,257),(285,248),(254,241),
        (283,229),(251,212),(229,166),(279,184),(224,136),(263,128),(287,128),
        (296,82),(329,129),(345,121),(331,68),(352,92),(345,36),(392,69),
        (398,96),(435,73),(487,79),(451,112),(469,119),(439,149),(469,143),
        (500,122),(477,192),(445,213),(475,234),(441,239),(434,258),(425,247),
        (409,254),(390,300),(417,321),(446,323),(473,362),(475,410),(485,489),
        (501,524),(521,684),(491,707),(461,688),(478,764),
    ],
}


def wave_light(cell, index):
    """Extend the clean, painted rim through the hidden area, never the body."""
    mask = Image.new("1", cell.size)
    ImageDraw.Draw(mask).polygon(AURA_CUTS[index], 1)
    # The long arm and side locks in the source are not in the riding poses.
    # Diffuse their contours as well as the near-black ink and antialiasing.
    distance = nd.distance_transform_edt(~np.asarray(mask))
    protected = distance <= 8
    depth, nearest = nd.distance_transform_edt(protected, return_indices=True)
    light = np.maximum(np.asarray(cell, float) - [7, 11, 18], 0)
    light *= smooth((light.max(2) - 3) / 9)[:, :, None]
    rim = light[tuple(nearest)]
    soft = nd.gaussian_filter(rim, (13, 13, 0))
    broad = nd.gaussian_filter(rim, (39, 39, 0))
    inside = soft + (broad - soft) * smooth(depth / 83)[:, :, None]
    inside *= (1 - 0.30 * smooth(depth / 124))[:, :, None]
    # Mix from the outside in. No original sample within the exclusion zone
    # is used, even for the feathered transition.
    light = inside + (light - inside) * smooth((distance - 8) / 13)[:, :, None]
    tile = Image.fromarray(np.rint(light).astype("uint8")).resize((240, 320), LANCZOS)
    y, x = np.indices((320, 240))
    falloff = smooth(np.minimum.reduce([x, 239-x, y, 319-y]) / 18)
    falloff *= smooth((319-y) / 42)
    if index == 6:
        # The flame runs off the upper crop. Feather separate tongues.
        falloff *= smooth((y - 9 - 8*np.sin(x*0.28) - 5*np.cos(x*0.51))/21)
    rgb = np.rint(np.asarray(tile) * falloff[:, :, None])
    # Store straight alpha for the warm fire. With sky-blue already in
    # the framebuffer, pure addition alone turns amber highlights white.
    # Premultiplication in the renderer recovers the original emission.
    a = rgb.max(2)
    if index == 2:
        rgb = rgb * 255 / np.maximum(a[:, :, None], 1)
    else:
        a = (a > 0) * 255
    return Image.fromarray(np.dstack([np.rint(rgb), a]).astype("uint8"))


def aura(groups):
    source = Image.open(ROOT/"concepts/assets/goku-stages-original.png").convert("RGB")
    assert source.size == (2720, 1530)
    sheet = Image.new("RGBA", (960, 320))
    for col, index in enumerate((1, 2, 6, 7)):
        x, y = index % 4 * 680, index // 4 * 765
        tile = wave_light(source.crop((x, y, x+680, y+765)), index)
        sheet.paste(tile, (col*240, 0))
    path = ASSETS/"db_aura.webp"
    sheet.save(path, lossless=True, method=5, exact=True)
    decoded = Image.open(path).convert("RGBA")
    assert np.array_equal(sheet, decoded)
    # Three inspection rows: raw RGB, additive over cobalt, and behind the
    # actual riding cels. Keep the diagnostic sheet out of the theme bundle.
    actors = [groups[1][0], groups[1][13], groups[2][1], groups[3][3]]
    check = Image.new("RGB", (4*352, 3*360))
    for i, actor in enumerate(actors):
        tile = decoded.crop((240*i, 0, 240*(i+1), 320))
        pixels = np.asarray(tile)
        rim = max(pixels[[0, -1]].max(), pixels[:, [0, -1]].max())
        tile = Image.alpha_composite(Image.new("RGBA", tile.size, "black"), tile).convert("RGB")
        pixels = np.asarray(tile)
        assert rim == 0 and pixels.max() > 64
        print(f"aura[{i}]         rim={rim} peak={pixels.max()} lossless")
        width = round(298 * actor.width / actor.height)
        w, h = round(width*1.15), 334
        sample = tile.resize((w, h), LANCZOS)
        sky = Image.fromarray(np.minimum(np.asarray(sample, float) + [8, 48, 101], 255).astype("uint8"))
        x = i*352
        check.paste(sample, (x+(352-w)//2, 13))
        for row in (1, 2):
            check.paste((8, 48, 101), (x, row*360, x+352, row*360+360))
            check.paste(sky, (x+(352-w)//2, row*360+13))
        cel = actor.resize((width, 298), LANCZOS)
        check.paste(cel, (x+(352-width)//2, 720+31), cel)
    check.save(OUT/"aura_check.jpg", quality=97, subsampling=0, optimize=True)


def audit():
    decoded = 0
    manifest = json.loads((THEME/"theme.json").read_text())
    files = {str(path.relative_to(THEME)) for path in THEME.rglob("*") if path.is_file()}
    expected = {"theme.json", manifest["entryFile"], manifest["preview"], *manifest["assets"]}
    assert len(expected) == 9 and files == expected, files ^ expected
    for name in manifest["assets"] + [manifest["preview"]]:
        path = THEME/name
        im = Image.open(path)
        if name == manifest["preview"]:
            assert im.size == (848, 480)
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
    cloud = [on_black(im,"cloud",i) for i,im in enumerate(grid("nimbus-front",4,2))]
    black = [on_black(im,"sink",i) for i,im in enumerate(grid("rise-flow/sink",4,2))]
    yellow = [gold(im,i) for i,im in enumerate(grid("rise-flow/lift",4,2))]
    blue = [on_black(im,"blue",i) for i,im in enumerate(grid("blue-front",4,2))]
    silver = [on_black(im,"silver",i) for i,im in enumerate(grid("silver-front",2,2))]
    groups = [atlas("cloud",cloud,4,(296,406)), atlas("rise",black+yellow,4,(296,374)),
              atlas("blue",blue,4,(352,366)), atlas("silver",silver,4,(296,406))]
    matte_check(groups)
    aura(groups)
    audit()


if __name__ == "__main__":
    main()
