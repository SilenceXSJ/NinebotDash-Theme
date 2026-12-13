// @ninebot-theme
// id: dragon_ball
// name: 七龙珠 · 晨曦觉醒
// shortTag: 自在极意
// subtitle: 踏云穿过晨曦，向四星龙珠发出龟派气功
// author: SilenceXSJ
// authorUrl: https://github.com/SilenceXSJ
// appearance: dark
// brands: all
// screens: all
// tags: racing, navigation
// entry: drawDragonBallTheme
// nitroEntry: drawDragonBallNitro
// reactive: true
// navigation: true
// mapBackdrop: true
// continuousDynamic: true
// usesGear: false
// nitroOpaqueTakeover: false

private let dbInk = rgba(9.0, 12.0, 29.0)
private let dbWhite = rgba(255.0, 253.0, 245.0)
private let dbGold = rgba(255.0, 206.0, 33.0)
private let dbBlue = rgba(32.0, 220.0, 255.0)
private let dbSilver = rgba(183.0, 202.0, 255.0)
private let dbPurple = rgba(134.0, 88.0, 255.0)
private let dbGreen = rgba(73.0, 255.0, 184.0)
private let dbHoney = rgba(255.0, 202.0, 84.0)
private let dbPalette = DashThemePalette(
    isDark: true, bgPrimary: dbInk, surfaceFill: dbInk, surfaceStroke: dbSilver,
    trackFill: rgba(26.0, 42.0, 73.0), textPrimary: dbWhite, textSecondary: dbWhite,
    textMuted: dbSilver, accentPrimary: dbBlue, accentSecondary: dbHoney,
    accentWarn: rgba(255.0, 149.0, 46.0), accentDanger: rgba(255.0, 66.0, 64.0), accentRegen: dbGreen
)

// The two entry points share the same geometry without advancing the host clock twice.
// Only the illustrated stage mirrors. Text and the direction of the digits stay upright.
private struct DBLayout {
    let m: DashScaleMetrics
    let full: DashRect
    let left: Double
    let right: Double
    let top: Double
    let bottom: Double
    let unit: Double
    let direction: Double
    let orbX: Double
    let orbY: Double
    let radius: Double
    let actorX: Double
    let actorY: Double
    let navEdge: Double
    let navActorX: Double
    let footer: DashRect
    let tires: DashRect
}

private func dbLayout(_ sp: DashScreenProfile, _ m: DashScaleMetrics) -> DBLayout {
    // On the 6.2" profile the host fits a 848 x 432 riding viewport into the
    // physical surface, then invokes the nitro overlay on the full surface.
    let fitted = sp.id == "zeeho_6.2inch" && sp.width > 848.0
    let edge = fitted ? dMax(0.0, (sp.width - sp.height * 848.0 / 432.0) * 0.5) : 0.0
    let lo = sp.leftInset + edge
    let hi = sp.width - sp.rightInset - edge
    let top = sp.topInset
    var bottom = sp.height - sp.bottomInset
    let mirror = sp.floatingAnchor == KeepoutAnchor.topLeft
    let sign = mirror ? -1.0 : 1.0
    var safe = hi - lo
    var tireTop = top + (bottom - top) * 0.50
    var dock = false
    var navEdge = (hi - lo) * 0.273
    if let box = sp.floatingKeepout {
        if mirror || sp.floatingAnchor == KeepoutAnchor.topRight {
            safe = mirror ? hi - box.maxX : box.minX - lo
            tireTop = box.maxY
            navEdge = box.width + mWx(m, 4.0)
            dock = true
        } else {
            bottom = dMin(bottom, box.minY)
        }
    }
    let u = dMin((bottom - top) / 436.0, safe / 610.0)
    let r = dMin(137.0 * u, safe * 0.225)
    let narrow = safe < 630.0 * u
    let offset = dock ? safe * (narrow ? 0.75 : (mirror ? 0.733 : 0.72)) : safe * 0.68
    let ox = mirror ? hi - offset : lo + offset
    let ax = mirror ? hi - (offset - r) * 0.425 : lo + (offset - r) * 0.425
    let fy = bottom - 64.0 * u
    let footW = dock ? safe : hi - lo
    let tireW = dMin(196.0 * u, hi - lo - offset - r - 12.0 * u)
    let tx = mirror ? lo + mWx(m, 8.0) : hi - tireW - mWx(m, 8.0)
    return DBLayout(m: m, full: DashRect(x: 0.0, y: 0.0, width: sp.width, height: sp.height),
                    left: lo, right: hi, top: top, bottom: bottom, unit: u, direction: sign,
                    orbX: ox, orbY: top + 170.0 * u, radius: r,
                    actorX: ax, actorY: top + 187.0 * u, navEdge: navEdge,
                    navActorX: ox - sign * (r + 0.5 * (offset - r - navEdge)),
                    footer: DashRect(x: mirror ? hi - footW : lo, y: fy, width: footW, height: bottom - fy),
                    tires: DashRect(x: tx, y: tireTop + mHy(m, 6.0), width: tireW, height: 46.0 * u))
}

private func dbBand(_ x: Double, _ center: Double, _ half: Double) -> Double {
    return smoothstep(dClamp(0.5 + (x - center) / (2.0 * half), 0.0, 1.0))
}

// Fractional poses give the two adjacent forms the same transition in
// either direction without retaining state between FluxVM invocations.
private func dbForm(_ ctx: DashThemeContext) -> Double {
    let speed = ctx.fx.speedFrac
    let first = dMin(dbBand(ctx.s.speedKmh, 3.0, 0.50), dbBand(speed, 0.08, 0.018))
    let early = dbBand(speed, 0.66, 0.019) * dbBand(ctx.fx.loadOutFrac, 0.9, 0.046)
    let blue = dMax(dbBand(speed, 0.72, 0.021), early)
    return 1.0 + first + dbBand(speed, 0.32, 0.025) + blue + dbBand(speed, 0.92, 0.018)
}

private func dbTint(_ form: Int) -> DashColor {
    if form == 1 { return dbHoney }
    if form == 2 { return rgba(192.0, 218.0, 252.0) }
    if form == 3 { return dbGold }
    if form == 4 { return dbBlue }
    return dbSilver
}

public func drawDragonBallTheme(canvas: DashCanvas, powerFX: PowerFXState, reactiveFX: ReactiveThemeState, s: TelemetrySnapshot) {
    let ctx = beginReactiveThemeFrame(themeKey: "dragon_ball", canvas: canvas, state: reactiveFX, powerFX: powerFX, s: s)
    let stage = resolveResponsiveStage(ctx: ctx, policy: UpperLayoutPolicy.swapUpperLeftWidget)
    let f = dbLayout(ctx.screen, ctx.metrics)
    let pose = dbForm(ctx)
    let form = floorInt(pose)
    // Narrow the crossfade as the speed stabilises. Parking precisely at
    // a threshold should never leave two ghosted characters on screen.
    let raw = dClamp(s.speedKmh / dMax(25.0, s.maxScaleKmh), 0.0, 1.0)
    let moving = smoothstep(dClamp(dAbs(raw - ctx.fx.speedFrac) * 195.0, 0.0, 1.0))
    let fraction = pose - toDouble(form)
    let change = moving < 0.015 ? (fraction < 0.5 ? 0.0 : 1.0) : dbBand(fraction, 0.5, 0.39 * moving)
    let tint = mixColor(dbTint(form), dbTint(form + 1), change)
    let t = ctx.fx.didSnap ? 1.35 : dRem(ctx.now, 3600.0)
    canvas.drawImage(name: "bg_valley", cx: f.full.midX, cy: f.full.midY, width: f.full.width, height: f.full.height,
                     scaleX: f.direction)
    canvas.fillRect(rect: f.full, color: withAlpha(dbInk, 0.13))
    dbSparks(canvas, f, t, tint, form == 5 ? 58 : 27, 1.0)
    if !ctx.signals.isNitroActive {
        dbHero(canvas, f, form, t, ctx.fx.speedFrac, ctx.fx.loadOutFrac, stage.navMixEase, ctx.fx.didSnap, 1.0 - change)
        if change > 0.001 {
            dbHero(canvas, f, form + 1, t, ctx.fx.speedFrac, ctx.fx.loadOutFrac, stage.navMixEase, ctx.fx.didSnap, change)
            let burst = 4.0 * change * (1.0 - change) * moving
            dbGlow(canvas, dLerp(f.actorX, f.navActorX, stage.navMixEase),
                   f.actorY + stage.navMixEase * 70.0 * f.unit, 174.0 * f.unit, dbWhite, 0.74 * burst)
        }
    }
    dbShade(canvas, f)
    canvas.drawRadialGradient(cx: f.orbX, cy: f.orbY, radius: f.radius * 1.24,
                              colors: [withAlpha(dbGold, 0.0), rgba(255.0, 227.0, 139.0, 0.49), withAlpha(dbGold, 0.0)],
                              locations: [0.0, 0.79, 1.0])
    if s.tirePressure.hasSamples && hasPriorityTirePressure(ctx) {
        dbGlow(canvas, f.tires.midX, f.tires.midY, f.tires.width * 0.85, dbInk, 0.76)
    }
    canvas.save()
    canvas.clipOutKeepouts()
    if ctx.fx.navMix > 0.01 {
        drawNavViewportWidget(canvas: canvas, slot: stage.navSlot, slideOffsetX: stage.navSlideOffsetX,
                              ctx: ctx, pal: dbPalette, frameStyle: NavFrameStyle.seamlessVignette)
    }
    dbOrb(canvas, f, s, t, 0.0, 0.0)
    if !ctx.signals.isNitroActive { dbSky(canvas, f, stage.navMixEase, t) }
    if s.tirePressure.hasSamples && hasPriorityTirePressure(ctx) {
        dbTires(canvas, f, ctx)
    }
    dbStream(canvas, f, ctx, tint, t)
    dbFooter(canvas, f, ctx)
    canvas.restore()
}

private func dbShade(_ c: DashCanvas, _ f: DBLayout) {
    let y = f.footer.y
    let u = f.unit
    c.fillLinearGradient(rect: f.full, x1: 0.0, y1: y - 145.0 * u, x2: 0.0, y2: f.bottom,
                         colors: [withAlpha(dbInk, 0.0), rgba(4.0, 11.0, 32.0, 0.45),
                                  rgba(3.0, 8.0, 23.0, 0.94), rgba(1.0, 4.0, 15.0)],
                         locations: [0.0, 0.38, 0.70, 1.0])
}

private func dbGlow(_ c: DashCanvas, _ x: Double, _ y: Double, _ r: Double, _ color: DashColor, _ alpha: Double) {
    c.drawRadialGlow(cx: x, cy: y, radius: r, innerColor: withAlpha(color, alpha), outerColor: withAlpha(color, 0.0))
}

private func dbGlint(_ c: DashCanvas, _ x: Double, _ y: Double, _ r: Double, _ color: DashColor) {
    let p = DashPath()
    p.moveTo(x - r, y)
    p.quadTo(x, y, x + r * 0.18, y - r * 1.40)
    p.quadTo(x, y, x + r, y)
    p.quadTo(x, y, x - r * 0.18, y + r * 1.40)
    p.quadTo(x, y, x - r, y)
    p.close()
    c.fillPath(path: p, color: color)
}

private func dbSparks(_ c: DashCanvas, _ f: DBLayout, _ t: Double, _ tint: DashColor, _ count: Int,
                      _ alpha: Double) {
    for i in 0..<count {
        let v = dRem(hashUnit(i, 13) + t * (0.16 + 0.26 * hashUnit(i, 43)), 1.0)
        let light = dSin(v * DASH_PI) * alpha
        let x = hashUnit(i, 76) * f.full.width
        let y = (1.0 - v) * f.full.height
        let r = (0.9 + 1.65 * hashUnit(i, 14)) * f.unit
        let color = i % 3 == 0 ? dbWhite : tint
        if i % 5 == 0 {
            dbGlow(c, x, y, 6.0 * r, tint, light * 0.54)
            dbGlint(c, x, y, r * 3.8, withAlpha(dbWhite, light))
        } else {
            c.fillCircle(cx: x, cy: y, radius: r, color: withAlpha(color, light))
        }
    }
}

// Place the whole sky illustration inside the free span, including the whiskers.
// Coordinates run from the rider towards the dial, even on a mirrored dashboard.
private func dbSky(_ c: DashCanvas, _ f: DBLayout, _ nav: Double, _ t: Double) {
    let u = f.unit
    let d = f.direction
    let home = d > 0.0 ? f.left : f.right
    let width = f.footer.width
    let wide = width > u * 730.0
    let pad = wide ? 15.0 : 8.0
    let start = dMax(f.navEdge + 3.0 * u, 209.0 * u) + nav * 5.0 * u
    let w = width - start - pad * u
    let h = (width < 630.0 * u ? 95.0 : 110.0) * u
    let left = home + start * d
    let top = f.top + (4.8 + 1.8 * dSin(t * 1.91)) * u
    let ex = left + w * 0.223 * d
    let ey = top + h * 0.637
    dbGlow(c, ex, ey, h * 0.74, dbHoney, 0.23)
    c.drawImage(name: "db_shenron", cx: left + d * w * 0.5, cy: top + h * 0.5, width: w, height: h, scaleX: d)
    let eye = 0.42 + 0.58 * smoothstep(dClamp((dSin(t * 2.41) - 0.50) * 2.0, 0.0, 1.0))
    dbGlow(c, ex, ey, 12.0 * u, rgba(255.0, 28.0, 0.0), eye)
    dbShine(c, ex, ey, d * 4.8 * u, 2.3 * u, rgba(255.0, 67.0, 18.0, eye))
    dbGlint(c, ex, ey, 2.9 * eye * u, withAlpha(dbWhite, eye))
}

// Rotate the clip with the sprite about its cell centre. A rectangular clip
// around a rotated atlas would pick up triangular pieces of adjacent frames.
private func dbCell(_ c: DashCanvas, _ name: String, _ i: Int, _ cols: Int, _ rows: Int,
                    _ x: Double, _ y: Double, _ w: Double, _ h: Double, _ sign: Double,
                    _ alpha: Double, _ angle: Double, _ add: Bool) {
    if alpha < 0.005 { return }
    let ax = (toDouble(i % cols) + 0.5) / toDouble(cols)
    let ay = (toDouble(i / cols) + 0.5) / toDouble(rows)
    c.save()
    if dAbs(angle) < 0.001 {
        c.clipRect(rect: DashRect(x: x - w * 0.5, y: y - h * 0.5, width: w, height: h))
    } else {
        let a = angle * DASH_PI / 180.0
        let dx = dCos(a) * w * 0.5
        let dy = dSin(a) * w * 0.5
        let vx = -dSin(a) * h * 0.5
        let vy = dCos(a) * h * 0.5
        let p = DashPath()
        p.moveTo(x - dx - vx, y - dy - vy)
        p.lineTo(x + dx - vx, y + dy - vy)
        p.lineTo(x + dx + vx, y + dy + vy)
        p.lineTo(x - dx + vx, y - dy + vy)
        p.close()
        c.clipPath(path: p, evenOdd: false)
    }
    c.drawImage(name: name, cx: x, cy: y, width: w * toDouble(cols), height: h * toDouble(rows),
                anchorX: ax, anchorY: ay, rotationDeg: angle, scaleX: sign, alpha: alpha, additive: add)
    c.restore()
}

private func dbLoop(_ tick: Double, _ last: Double) -> Double {
    return last - dAbs(dRem(tick, 2.0 * last) - last)
}

private func dbPose(_ c: DashCanvas, _ f: DBLayout, _ form: Int, _ pos: Double, _ x: Double,
                    _ y: Double, _ h: Double, _ stretch: Double, _ alpha: Double, _ angle: Double) {
    var name = "db_rise"
    var cols = 4
    var rows = 4
    var ratio = 296.0 / 374.0
    if form == 1 {
        name = "db_cloud"
        rows = 2
        ratio = 296.0 / 406.0
    } else if form == 4 {
        name = "db_blue"
        rows = 3
        ratio = 352.0 / 366.0
    } else if form == 5 {
        name = "db_silver"
        cols = 5
        rows = 1
        ratio = 204.0 / 406.0
    }
    let k = floorInt(pos)
    let next = form == 1 && k == 7 ? 0 : k + 1
    let span = form == 1 || form == 4 ? 0.22 : 0.36
    let blend = dbBand(pos - toDouble(k), 0.562, span * 0.5)
    let w = h * ratio * (1.0 - stretch)
    let height = h * (1.0 + stretch)
    dbCell(c, name, k, cols, rows, x, y, w, height, f.direction, alpha * (1.0 - blend * blend), angle, false)
    if blend > 0.003 {
        dbCell(c, name, next, cols, rows, x, y, w, height, f.direction, alpha * blend, angle, false)
    }
}

private func dbTail(_ c: DashCanvas, _ f: DBLayout, _ x: Double, _ y: Double,
                    _ h: Double, _ t: Double, _ alpha: Double) {
    let d = h * f.direction
    for i in 0..<4 {
        let j = toDouble(i)
        let ay = y + (0.254 + j * 0.029) * h
        let ax = x - 0.21 * d
        let bx = x - 0.95 * d
        let mid = ay + h * 0.065 * dSin(t * 5.5 + j * 0.54)
        let tail = DashPath()
        tail.moveTo(ax, ay - 0.033 * h)
        tail.quadTo(ax - 0.33 * d, mid, bx, ay - h * 0.14)
        tail.quadTo(ax - 0.33 * d, mid + h * 0.021, ax, ay + 0.035 * h)
        tail.close()
        c.fillPath(path: tail, color: withAlpha(i == 1 ? dbWhite : dbHoney, (0.97 - j * 0.15) * alpha))
    }
    dbGlow(c, x - 0.24 * d, y + 0.316 * h, h * 0.3, dbHoney, alpha * 0.78)
}

// The RGB emission plate and both light ribbons live behind the ink. Only
// highlights, small arcs and motes pass in front of the actor.
private func dbAura(_ c: DashCanvas, _ form: Int, _ x: Double, _ y: Double, _ h: Double,
                    _ t: Double, _ load: Double, _ alpha: Double) {
    let color = dbTint(form)
    let high = form == 3
    let quiet = form == 5
    let radius = quiet ? 0.28 : (high ? 0.44 : 0.39)
    let beat = 0.5 + 0.5 * dSin(t * (high ? 17.0 : 5.0))
    let amount = (form == 2 ? 0.26 : 0.68) + 0.12 * beat + 0.16 * load
    let palette = high ? 0 : (quiet ? 2 : 1)
    dbGlow(c, x, y, 0.64 * h, quiet ? dbPurple : color, alpha * (0.62 + 0.17 * load))
    dbCell(c, "db_light", palette, 3, 1, x, y - h * 0.02, h * radius * (2.52 + 0.18 * beat),
           h * (1.33 + 0.14 * beat), 1.0, alpha * amount, 0.0, true)
    dbCell(c, "db_light", palette, 3, 1, x, y + h * 0.02, h * radius * (2.22 - 0.11 * beat),
           h * (1.30 - 0.08 * beat), -1.0, alpha * amount * 0.56, 0.0, true)
    let count = high ? 18 : 12
    for i in 0..<count {
        let a = toDouble(i) * 2.4
        let sign = i % 2 == 0 ? -1.0 : 1.0
        let phase = t * (high ? 10.1 : 5.7) + a
        let base = 0.34 - 0.64 * hashUnit(i, 9)
        let bend = dSin(phase + 1.7 * dCos(a))
        let length = 0.22 + 0.12 * dCos(phase) + 0.16 * hashUnit(i, 23)
        let r = radius * (0.86 - base * base * 1.98 + 0.1 * bend)
        let right = h * sign
        let sx = x + right * r
        let sy = y + h * base
        let tip = x + right * (r * 0.95 + 0.081 * bend)
        let top = dMax(y - h * 0.59, sy - h * length)
        let p = DashPath()
        p.moveTo(sx - 0.13 * right, sy + h * 0.08)
        p.quadTo(sx + 0.079 * right, sy - h * 0.03, sx + right * 0.029, sy - h * 0.12)
        p.quadTo(sx - right * 0.002, sy - h * 0.19, tip, top)
        p.quadTo(tip - 0.116 * right, top + 0.11 * h, sx - 0.106 * right, sy - h * 0.08)
        p.close()
        c.fillPath(path: p, color: withAlpha(i % 3 == 0 ? dbWhite : color, amount * alpha * (0.27 + 0.12 * bend)))
    }
}

private func dbMotes(_ c: DashCanvas, _ form: Int, _ x: Double, _ y: Double, _ h: Double,
                     _ t: Double, _ alpha: Double) {
    let count = form == 5 ? 32 : 16
    for i in 0..<count {
        let v = dRem(t * (0.43 + 0.56 * hashUnit(i, 7)) + hashUnit(i, 11), 1.0)
        let d = i % 2 == 0 ? 1.0 : -1.0
        let radius = (form == 5 ? 0.18 : 0.27) + 0.16 * hashUnit(i, 6) - 0.122 * v * v
        let px = x + h * d * (radius + 0.032 * dSin(v * 13.0 + toDouble(i)))
        let py = y + h * (0.43 - v * 0.95)
        let a = alpha * dSin(v * DASH_PI)
        let r = h * (0.002 + hashUnit(i, 9) * 0.005)
        let color = form == 5 && i % 2 == 0 ? dbPurple : dbTint(form)
        dbGlow(c, px, py, r * 6.1, color, a * 0.83)
        if i % 4 == 0 {
            dbGlint(c, px, py, r * 3.3, withAlpha(dbWhite, a))
        } else {
            c.drawLine(x1: px, y1: py, x2: px + r * d, y2: py - r * (form == 3 ? 5.1 : 1.6),
                       color: withAlpha(dbWhite, a), width: r)
        }
    }
}

private func dbHero(_ c: DashCanvas, _ f: DBLayout, _ form: Int, _ t: Double, _ speed: Double,
                    _ load: Double, _ nav: Double, _ snap: Bool, _ fade: Double) {
    if fade < 0.005 { return }
    let u = f.unit * (1.0 - nav * 0.56)
    let breath = dSin(t * (form == 3 ? 12.0 : 4.1))
    let force = (form == 3 || form == 4) ? load * u : 0.0
    let alpha = fade
    let x = dLerp(f.actorX, f.navActorX, nav) + dSin(t * 46.0) * force * f.direction
    let y = f.actorY + nav * 70.0 * f.unit + dCos(t * 38.0) * force + dSin(t * 2.78) * u * (form == 5 ? 6.0 : 2.0)
    let h = (form == 4 ? 295.0 : 307.0) * u
    if form == 1 {
        let lean = dClamp(speed / 0.08, 0.0, 1.0)
        let angle = (1.2 + 6.4 * lean + 1.8 * dSin(t * 4.4)) * f.direction
        let cx = x + 7.0 * dSin(t * 3.6) * u
        let cy = y + (8.5 * dSin(t * 4.3) - 9.0) * u
        dbTail(c, f, cx, cy, h, t, alpha)
        dbPose(c, f, form, snap ? 3.0 : dRem(t * 10.5 + 3.0, 8.0), cx, cy, h, 0.008 * breath, alpha, angle)
    } else {
        dbAura(c, form, x, y, h, t, load, alpha)
        if form == 2 {
            dbPose(c, f, form, snap ? 1.0 : dbLoop(t * 10.0, 7.0), x, y, h, 0.013 * breath, alpha, 0.0)
        } else if form == 3 {
            let pos = snap ? 5.0 : dbLoop(t * 12.0, 7.0)
            dbPose(c, f, form, 8.0 + pos, x, y, h, 0.007 * breath, alpha, 0.0)
            if load > 0.65 { dbLightning(c, f, x, y, u * 0.9, t, alpha) }
        } else if form == 4 {
            dbCharge(c, f, x, y, h, 0.29 + 0.54 * load + 0.06 * breath, alpha, t, snap)
        } else {
            let gaze = snap ? 4.0 : dbLoop(t * 10.0, 4.0)
            dbPose(c, f, form, gaze, x, y, h, 0.008 * breath, alpha, 0.0)
        }
        dbMotes(c, form, x, y, h, t, alpha)
    }
}

private func dbLightning(_ c: DashCanvas, _ f: DBLayout, _ x: Double, _ y: Double, _ u: Double,
                         _ t: Double, _ alpha: Double) {
    let tick = floorInt(t * 11.0)
    for side in 0..<2 {
        let sign = side == 0 ? -1.0 : 1.0
        let line = DashPath()
        line.moveTo(x + sign * 65.0 * u, y - 158.0 * u)
        for k in 0..<9 {
            let spread = 67.0 + 42.0 * dSin(toDouble(k) * 0.36) + 41.0 * hashUnit(k + side * 11, tick)
            let dx = spread - (k % 2 == 0 ? 26.0 : 0.0)
            let px = x + sign * dx * u
            let py = y + (toDouble(k) * 32.0 - 125.0) * u
            line.lineTo(px, py)
            if k == 2 || k == 5 {
                line.lineTo(px + sign * 26.0 * u, py + 9.0 * u)
                line.lineTo(px + sign * 15.0 * u, py + 14.0 * u)
                line.lineTo(px + sign * 34.0 * u, py + 28.0 * u)
                line.moveTo(px, py)
            }
        }
        c.strokePath(path: line, color: withAlpha(dbBlue, 0.59 * alpha), lineWidth: mLine(f.m, 5.0))
        c.strokePath(path: line, color: withAlpha(dbWhite, 0.92 * alpha), lineWidth: mLine(f.m, 1.7))
    }
}

private func dbCharge(_ c: DashCanvas, _ f: DBLayout, _ x: Double, _ y: Double, _ h: Double,
                      _ energy: Double, _ alpha: Double, _ t: Double, _ snap: Bool) {
    let pos = snap ? 2.0 : dbLoop(t * 10.0, 5.0)
    let stretch = 0.01 * dSin(t * 5.2) * energy
    dbPose(c, f, 4, pos, x, y, h, stretch, alpha, 0.0)
    let px = x - 0.237 * h * f.direction
    let py = y + 0.105 * h
    let r = h * (0.043 + 0.143 * energy + 0.008 * dSin(t * 13.0))
    dbGlow(c, px, py, r * 2.2, dbBlue, alpha * 0.91)
    c.drawRadialGradient(cx: px, cy: py, radius: r,
                         colors: [withAlpha(dbWhite, alpha), withAlpha(dbWhite, alpha),
                                  withAlpha(dbBlue, alpha * 0.87), withAlpha(dbBlue, 0.0)],
                         locations: [0.0, 0.57, 0.86, 1.0])
    for i in 0..<3 {
        let a = toDouble(i) * 2.094 + t * 4.8
        let arc = DashPath()
        let spiral = DashPath()
        for j in 0...9 {
            let k = toDouble(j)
            let b = a + k * 0.163
            let span = r * (1.04 + 0.17 * dSin(38.0 * t + 2.31 * k + a))
            let sx = px + dCos(b) * span
            let sy = py + dSin(b) * span
            let vx = px + dCos(a + k * 0.22) * k * r * 0.097
            let vy = py + dSin(a + k * 0.22) * k * r * 0.097
            if j == 0 {
                arc.moveTo(sx, sy)
                spiral.moveTo(vx, vy)
            } else {
                arc.lineTo(sx, sy)
                spiral.lineTo(vx, vy)
            }
        }
        c.strokePath(path: arc, color: withAlpha(dbWhite, 0.93 * alpha * energy), lineWidth: mLine(f.m, 1.4))
        c.strokePath(path: spiral, color: withAlpha(dbBlue, 0.59 * alpha), lineWidth: mLine(f.m, 1.45))
    }
    for i in 0..<16 {
        let angle = toDouble(i) * 2.4 - t * 0.73
        let v = 1.0 - dRem(t * 1.63 + hashUnit(i, 39), 1.0)
        let dist = r + h * 0.25 * v
        let dx = dCos(angle)
        let dy = dSin(angle)
        let thread = DashPath()
        thread.moveTo(px + dx * dist, py + dy * dist)
        thread.quadTo(px + dx * (dist + r * 0.22), py + dy * (dist + r * 0.22),
                      px + dCos(angle - 0.14) * (dist + r * 0.49), py + dSin(angle - 0.14) * (dist + r * 0.49))
        c.strokePath(path: thread, color: withAlpha(dbWhite, (1.0 - v) * alpha), lineWidth: mLine(f.m, 1.35))
    }
}

// Four-star glass. The rim and the recessed centre stay fixed through an impact.
private func dbStar(_ c: DashCanvas, _ x: Double, _ y: Double, _ r: Double, _ angle: Double, _ color: DashColor) {
    let p = DashPath()
    for i in 0..<10 {
        let a = angle + toDouble(i) * 0.62831853
        let d = i % 2 == 0 ? r : r * 0.46
        let px = x + d * dSin(a)
        let py = y - d * dCos(a)
        if i == 0 { p.moveTo(px, py) } else { p.lineTo(px, py) }
    }
    p.close()
    c.fillPath(path: p, color: color)
}

private func dbShine(_ c: DashCanvas, _ x: Double, _ y: Double, _ dx: Double, _ dy: Double, _ color: DashColor) {
    let p = DashPath()
    p.moveTo(x - dx, y + dy)
    p.quadTo(x - 0.67 * dx, y - dy, x + dx, y - dy)
    p.quadTo(x + 0.67 * dx, y + dy, x - dx, y + dy)
    p.close()
    c.fillPath(path: p, color: color)
}

private func dbOrb(_ c: DashCanvas, _ f: DBLayout, _ s: TelemetrySnapshot, _ t: Double, _ heat: Double, _ hit: Double) {
    let x = f.orbX
    let y = f.orbY
    let r = f.radius
    let u = r / 146.0
    let red = rgba(198.0, 10.0, 4.0)
    let rim = mixColor(rgba(255.0, 227.0, 139.0), dbBlue, heat)
    c.fillCircle(cx: x, cy: y, radius: r + 1.6 * u, color: mixColor(rgba(73.0, 22.0, 6.0), dbBlue, hit))
    c.drawRadialGradient(cx: x, cy: y, radius: r,
                         colors: [rgba(139.0, 40.0, 6.0), rgba(168.0, 49.0, 3.0), rgba(227.0, 74.0, 4.0),
                                  rgba(170.0, 48.0, 2.0), rgba(255.0, 119.0, 18.0), rim],
                         locations: [0.0, 0.48, 0.79, 0.915, 0.968, 1.0])
    // Upper hemisphere reflection follows the curvature of the sphere.
    c.save()
    c.translate(dx: x, dy: y)
    c.scale(sx: u, sy: u)
    let lens = DashPath()
    lens.moveTo(-139.0, 0.0)
    lens.quadTo(-134.0, -134.0, 0.0, -139.0)
    lens.quadTo(134.0, -134.0, 139.0, 0.0)
    lens.quadTo(104.0, 54.0, 0.0, 52.0)
    lens.quadTo(-104.0, 54.0, -139.0, 0.0)
    lens.close()
    c.save()
    c.clipPath(path: lens, evenOdd: false)
    c.drawRadialGradient(cx: -28.0, cy: -102.0, radius: 150.0,
                         colors: [rgba(255.0, 242.0, 137.0), rgba(255.0, 176.0, 27.0, 0.96),
                                  rgba(255.0, 130.0, 0.0, 0.47), rgba(248.0, 102.0, 0.0, 0.0)],
                         locations: [0.0, 0.38, 0.72, 1.0])
    c.restore()
    let lip = DashPath()
    lip.moveTo(-137.0, -22.0)
    lip.quadTo(-112.0, -159.0, 57.0, -121.0)
    lip.quadTo(-48.0, -137.0, -137.0, -22.0)
    lip.close()
    c.fillPath(path: lip, color: rgba(255.0, 253.0, 211.0, 0.48))
    dbShine(c, -84.0, -97.0, 32.0, 21.0, dbWhite)
    dbShine(c, -117.0, -60.0, 6.0, 10.0, dbWhite)
    dbShine(c, 76.0, 101.0, 21.0, 14.0, rgba(255.0, 230.0, 138.0, 0.9))
    dbShine(c, 110.0, 69.0, 5.0, 6.0, dbWhite)
    for i in 0..<28 {
        let a = toDouble(i) * 2.39996 + t * 0.08
        let d = 111.0 + 19.0 * dSin(toDouble(i) * 4.15)
        c.fillCircle(cx: dCos(a) * d, cy: dSin(a) * d, radius: i % 5 == 0 ? 1.5 : 0.84,
                     color: rgba(255.0, 236.0, 153.0, 0.62))
    }
    c.restore()
    c.drawArc(cx: x, cy: y, radius: r * 0.904, startDeg: 20.0, endDeg: 129.0,
              color: rgba(255.0, 200.0, 58.0, 0.52), lineWidth: mLine(f.m, 3.7), cap: DashLineCap.round)
    c.drawArc(cx: x, cy: y, radius: r * 0.947, startDeg: 292.0, endDeg: 345.0,
              color: rgba(255.0, 244.0, 191.0, 0.69), lineWidth: mLine(f.m, 2.1), cap: DashLineCap.round)
    if hit > 0.001 {
        c.drawRadialGradient(cx: x, cy: y, radius: r,
                             colors: [rgba(11.0, 33.0, 105.0, hit), rgba(4.0, 74.0, 184.0, hit),
                                      rgba(8.0, 164.0, 238.0, hit), rgba(53.0, 240.0, 255.0, hit),
                                      rgba(218.0, 255.0, 255.0, hit), withAlpha(dbWhite, hit)],
                             locations: [0.0, 0.53, 0.78, 0.88, 0.97, 1.0])
        dbGlow(c, x - r * 0.87 * f.direction, y, r * 0.56, dbWhite, hit * 0.95)
        dbShine(c, x - 84.0 * u, y - 95.0 * u, 29.0 * u, 19.0 * u, withAlpha(dbWhite, hit))
    }
    for i in 0..<4 {
        let a = (toDouble(i) - 1.5) * 0.349
        let sx = x + 106.0 * u * dSin(a)
        let sy = y - 101.0 * u * dCos(a)
        let level = smoothstep(dClamp(heat * 2.0 - toDouble(i) * 0.32, 0.0, 1.0))
        if level > 0.0 { dbGlow(c, sx, sy, 36.0 * u, dbWhite, level) }
        dbStar(c, sx, sy + 0.9 * u, 16.7 * u, a * 0.42, rgba(137.0, 22.0, 0.0))
        dbStar(c, sx, sy, 15.4 * u, a * 0.42, mixColor(red, dbWhite, level))
    }
    let speed = dashboardSpeedText(s)
    let digits = strLen(speed)
    let pt = digits >= 3 ? 108.0 : (digits == 2 ? 121.0 : 124.0)
    dbSpeed(c, speed, x, y + u, dMin(mSp(f.m, pt), pt * u * 1.04), dbWhite)
    dbText(c, "km/h", x, y + 83.0 * u, 23.0 * u, dbWhite, DashTextAlign.center)
}

private func dbSpeed(_ c: DashCanvas, _ value: String, _ x: Double, _ y: Double, _ size: Double, _ color: DashColor) {
    let left = x - size * 0.058
    c.drawText(text: value, x: left, y: y + size * 0.033, size: size, weight: DashFontWeight.heavy,
               color: dbInk, align: DashTextAlign.center, monoDigits: true,
               skew: 0.16, kern: -size * 0.038, strokeColor: dbInk, strokeWidthPercent: -8.2)
    c.drawText(text: value, x: left, y: y, size: size, weight: DashFontWeight.heavy,
               color: color, align: DashTextAlign.center, monoDigits: true,
               skew: 0.16, kern: -size * 0.038, strokeColor: dbInk, strokeWidthPercent: -5.4)
    c.drawText(text: value, x: left, y: y, size: size, weight: DashFontWeight.heavy,
               color: color, align: DashTextAlign.center, monoDigits: true, skew: 0.16, kern: -size * 0.038)
}

private func dbText(_ c: DashCanvas, _ text: String, _ x: Double, _ y: Double, _ size: Double,
                    _ color: DashColor, _ align: DashTextAlign) {
    c.drawText(text: text, x: x, y: y, size: size, weight: DashFontWeight.heavy, color: color,
               align: align, monoDigits: true, glowColor: withAlpha(dbInk, 0.78), skew: 0.08)
}

private func dbTires(_ c: DashCanvas, _ f: DBLayout, _ ctx: DashThemeContext) {
    let rect = f.tires
    c.setShadow(blur: mPx(f.m, 3.0), color: dbInk)
    drawTirePressureWidget(canvas: c, rect: rect, ctx: ctx, pal: dbPalette, showFrame: false)
    c.clearShadow()
}

// A single signed scale. The host already eases both load channels toward G when W is lost.
private func dbCurve(_ f: DBLayout, _ v: Double) -> DashPoint {
    let w = f.right - f.left
    let x = (f.direction > 0.0 ? f.left : f.right) + f.direction * w * 0.746 * v
    let lift = f.footer.width > 730.0 * f.unit ? 17.0 : 34.0
    let y = f.footer.y - f.unit * (44.0 - 11.0 * dSin(v * 9.15) + lift * v * v * v * v * v * v)
    return DashPoint(x: x, y: y)
}

private func dbStream(_ c: DashCanvas, _ f: DBLayout, _ ctx: DashThemeContext, _ tint: DashColor, _ t: Double) {
    let u = f.unit
    let flow = ctx.fx.loadOutFrac - ctx.fx.loadRegenFrac
    let power = ctx.s.vehiclePowerWatts ?? ctx.fx.lastValidPowerWatts
    let reverse = ctx.fx.powerMix > 0.5 ? power < 0.0 : ctx.s.longitudinalG < 0.0
    let color = reverse ? dbGreen : tint
    let path = DashPath()
    let start = dbCurve(f, 0.0)
    path.moveTo(start.x, start.y)
    for i in 1...48 {
        let p = dbCurve(f, toDouble(i) / 48.0)
        path.lineTo(p.x, p.y)
    }
    c.strokePath(path: path, color: withAlpha(dbInk, 0.69), lineWidth: mLine(f.m, 7.0))
    c.setShadow(blur: mPx(f.m, 9.0), color: color)
    c.strokePath(path: path, color: color, lineWidth: mLine(f.m, 3.4))
    c.strokePath(path: path, color: dbWhite, lineWidth: mLine(f.m, 1.4))
    c.clearShadow()
    let count = 24
    let amount = dClamp(dAbs(flow), 0.0, 1.0)
    let fill = amount * toDouble(count)
    for i in 0..<count {
        let a = 0.33 + (toDouble(i) + 0.04) * 0.67 / toDouble(count)
        let b = a + 0.0228
        let p = dbCurve(f, a)
        let q = dbCurve(f, b)
        let h = (7.2 + 12.0 * a) * u
        let dx = h * 0.40 * f.direction
        let tile = DashPath()
        tile.moveTo(p.x, p.y + 4.0 * u)
        tile.lineTo(q.x, q.y + 4.0 * u)
        tile.lineTo(q.x - dx, q.y + h)
        tile.lineTo(p.x - dx, p.y + h)
        tile.close()
        let index = reverse ? count - 1 - i : i
        let lit = dClamp(fill - toDouble(index), 0.0, 1.0)
        c.strokePath(path: tile, color: dbInk, lineWidth: mLine(f.m, 2.4))
        c.fillPath(path: tile, color: mixColor(rgba(41.0, 56.0, 83.0), color, lit))
    }
    if amount > 0.01 {
        let tip = dbCurve(f, 0.33 + (reverse ? 1.0 - amount : amount) * 0.67)
        dbGlow(c, tip.x, tip.y, u * 32.0, color, 1.0)
        dbGlint(c, tip.x, tip.y, u * (12.0 + 2.2 * dSin(t * 7.0)), dbWhite)
    }
    let x = f.direction > 0.0 ? f.right - 26.0 * u : f.left + (f.right - f.left) * 0.22
    let y = f.footer.y - 50.0 * u
    let blend = smoothstep(dClamp(ctx.fx.powerMix, 0.0, 1.0))
    if blend > 0.002 {
        dbReading(c, f, x, y - (1.0 - blend) * 39.0 * u, fmt0(power), "W", color, blend)
    }
    if blend < 0.998 {
        dbReading(c, f, x, y + blend * 39.0 * u, fmtSigned2(ctx.s.longitudinalG), "G", color, 1.0 - blend)
    }
}

private func dbReading(_ c: DashCanvas, _ f: DBLayout, _ x: Double, _ y: Double,
                       _ value: String, _ unit: String, _ color: DashColor, _ alpha: Double) {
    let pt = dMin(43.0 * f.unit, (f.right - f.left) * 0.187 / (0.69 * toDouble(strLen(value))))
    dbText(c, value, x - 35.0 * f.unit, y, pt, withAlpha(dbWhite, alpha), DashTextAlign.right)
    dbText(c, unit, x, y + 5.0 * f.unit, 26.0 * f.unit, withAlpha(color, alpha), DashTextAlign.right)
}

private func dbPearl(_ c: DashCanvas, _ x: Double, _ y: Double, _ r: Double, _ n: Int, _ lit: Bool) {
    if lit {
        dbGlow(c, x, y, r * 1.65, dbHoney, 0.41)
        c.drawRadialGradient(cx: x, cy: y, radius: r, colors: [rgba(255.0, 238.0, 123.0), dbHoney,
                             rgba(255.0, 129.0, 7.0), rgba(182.0, 53.0, 0.0)], locations: [0.0, 0.54, 0.84, 1.0])
        dbShine(c, x - r * 0.42, y - r * 0.64, r * 0.26, r * 0.16, dbWhite)
    } else {
        c.fillCircle(cx: x, cy: y, radius: r, color: rgba(60.0, 70.0, 96.0))
    }
    let ink = lit ? rgba(177.0, 14.0, 0.0) : dbInk
    let ringCount = n == 7 ? 6 : n
    let size = n <= 2 ? r * 0.32 : r * 0.195
    for i in 0..<n {
        let a = toDouble(i) * DASH_PI * 2.0 / toDouble(ringCount) + (n == 4 ? 0.785 : 0.0)
        let d = n == 1 || i == 6 ? 0.0 : r * 0.46
        dbStar(c, x + d * dSin(a), y - d * dCos(a), size, 0.0, ink)
    }
}

private func dbFooter(_ c: DashCanvas, _ f: DBLayout, _ ctx: DashThemeContext) {
    let rect = f.footer
    let w = rect.width
    let y = rect.midY
    let u = dMin(f.unit, w / 628.0)
    let pct = ctx.battery.percent
    let level = pct ?? 0
    for i in 0..<7 {
        dbPearl(c, rect.x + (0.035 + toDouble(i) * 0.046) * w, y, 12.8 * u, i + 1, i * 100 < level * 7)
    }
    let charge = pct == nil ? "--%" : fmt0(toDouble(level)) + "%"
    let batteryTint = pct == nil ? dbSilver : (level <= 15 ? dbPalette.accentDanger : dbHoney)
    dbText(c, charge, rect.x + 0.405 * w, y, 28.0 * u, batteryTint, DashTextAlign.center)
    if let volts = ctx.battery.voltageVolts {
        dbText(c, fmt1(volts) + "V", rect.x + 0.551 * w, y, 21.0 * u, dbWhite, DashTextAlign.center)
    }
    let range = ctx.s.vehicleRangeKm
    let distance = range ?? ctx.s.displayedTripDistanceKm
    let km = distance < 100.0 ? fmt1(distance) : fmt0(distance)
    let label = range == nil ? "里程" : "续航"
    let end = rect.x + 0.806 * w
    let start = rect.x + (ctx.battery.voltageVolts == nil ? 0.56 : 0.635) * w
    let numberSize = dMin(23.5 * u, (end - start - 53.0 * u) / (0.65 * toDouble(strLen(km))))
    let labelX = dMax(start, end - 60.0 * u - numberSize * toDouble(strLen(km)) * 0.64)
    dbText(c, label, labelX, y + u, dMin(mSp(f.m, 13.0), 14.0 * u), dbSilver, DashTextAlign.left)
    dbText(c, km, end - 24.0 * u, y, numberSize, dbWhite, DashTextAlign.right)
    dbText(c, "km", end, y + 3.0 * u, 14.0 * u, dbSilver, DashTextAlign.right)
    dbText(c, snapshotClockText(ctx.s), rect.maxX - 13.0 * u, y, 27.0 * u, dbWhite, DashTextAlign.right)
}

// Keep the valley, navigation and instruments on screen throughout the attack.
// The host's takeover channel times the silver form, never a replacement dashboard.
public func drawDragonBallNitro(canvas: DashCanvas, ctx: NitroEffectContext) {
    let fx = ctx.fx
    let f = dbLayout(ctx.screen, ctx.metrics)
    let snap = fx.didSnap && fx.takeoverMix >= 0.999 && fx.strobeMix < 0.001
    let t = snap ? 1.58 : fx.effectTime
    let nav = smoothstep(ctx.reactiveFX.navMix)
    let x = dLerp(f.actorX, f.navActorX, nav)
    let y = f.actorY + (70.0 * nav - 5.0) * f.unit
    let h = f.unit * 295.0 * (1.0 - 0.56 * nav)
    let opacity = 1.0 - 0.05 * nav
    let active = ctx.s.nitro.isEnabled && ctx.s.nitro.isActive
    if !active && !snap {
        dbImpact(c: canvas, f: f, time: t, alpha: fx.activeMix * 0.46)
        return
    }
    let hold = dClamp(ctx.s.nitro.strobeDelaySec, 0.0, 3.0)
    let build = smoothstep(dClamp(fx.entryElapsed / dMax(hold, 0.01), 0.0, 1.0))
    let pulse = 0.5 - 0.5 * dCos(fx.strobePhase * DASH_PI * 2.0)
    let elapsed = fx.entryElapsed - hold
    let silver = snap ? 1.0 : dbBand(fx.takeoverMix, 0.90, 0.10)
    let turn = fx.shuttleMix > 0.0 ? dClamp(elapsed * 14.0, 0.0, 5.0) : 0.0
    let flight = dbBand(elapsed, 0.37, 0.075) * fx.shuttleMix
    let hit = flight * (1.0 - silver)
    let heat = dMax(build * fx.strobeMix, fx.shuttleMix * (1.0 - silver))
    canvas.save()
    canvas.clipOutKeepouts()
    if ctx.reactiveFX.navMix > 0.01 {
        let probe = beginReactiveThemeFrame(themeKey: "dragon_ball", canvas: canvas, state: ReactiveThemeState(),
                                           powerFX: PowerFXState(), s: ctx.s)
        let stage = resolveResponsiveStage(ctx: probe, policy: UpperLayoutPolicy.swapUpperLeftWidget)
        let outside = DashPath()
        outside.addRect(f.full)
        if f.left > ctx.screen.leftInset {
            let fitWidth = f.right - f.left
            let navBox = DashRect(x: f.left + fitWidth * 4.0 / 848.0, y: f.top, width: fitWidth * 0.268,
                                  height: (f.bottom - f.top) * 0.509)
            outside.addRoundedRect(navBox, mPx(f.m, 10.0))
        } else {
            outside.addRoundedRect(stage.navSlot.rect, mPx(f.m, 10.0))
        }
        canvas.clipPath(path: outside, evenOdd: true)
    }
    if silver < 0.999 {
        let a = opacity * (1.0 - silver)
        let launch = x - h * 0.075 * f.direction * (1.0 - nav) * dClamp(turn * 0.33, 0.0, 1.0)
        dbAura(canvas, 4, launch, y, h, t, build, a)
        if turn < 0.01 {
            dbCharge(canvas, f, x + build * 0.048 * h * f.direction, y, h,
                     0.19 + 0.78 * build + 0.03 * pulse, a, t, false)
        } else {
            // In the registered release cel the palms are at (0.88,0.42).
            // Put the beam behind the outstretched fingers.
            if flight > 0.001 {
                dbBeam(canvas, f, launch + h * 0.362 * f.direction, y - h * 0.079, flight, a, t)
            }
            dbPose(canvas, f, 4, 6.0 + turn, launch, y, h, 0.0, a, 0.0)
            if turn < 4.0 {
                let palmX = launch + h * (0.03 + 0.083 * turn) * f.direction
                dbGlow(canvas, palmX, y + h * (0.15 - 0.05 * turn), h * 0.21, dbBlue, a)
                dbGlow(canvas, palmX, y + h * (0.15 - 0.05 * turn), h * 0.12, dbWhite, a)
            }
        }
    }
    if silver > 0.001 {
        if silver < 0.999 {
            dbGlow(canvas, x, y - h * 0.13, h * 0.56, dbWhite, 3.6 * silver * (1.0 - silver))
        }
        let a = silver * opacity
        let cy = y + h * 0.017 * dSin(t * 3.3)
        let gaze = snap ? 4.0 : dClamp((elapsed - 0.54) * 11.0, 0.0, 4.0)
        dbAura(canvas, 5, x, cy, h, t, 0.42, a)
        dbPose(canvas, f, 5, gaze, x, cy, h, 0.009 * dSin(t * 4.8), a, 0.0)
        dbMotes(canvas, 5, x, cy, h, t, a)
    }
    if hit > 0.001 { dbImpact(c: canvas, f: f, time: t, alpha: hit) }
    dbOrb(canvas, f, ctx.s, t, heat, hit)
    dbSky(canvas, f, nav, snap ? 1.35 : dRem(ctx.now, 3600.0))
    canvas.restore()
}

// A rounded heel flares into an opaque white column. Ripples move down that axis only.
private func dbBeam(_ c: DashCanvas, _ f: DBLayout, _ x: Double, _ y: Double,
                    _ flight: Double, _ alpha: Double, _ time: Double) {
    let dx = (f.orbX - x) * (0.31 + 0.69 * flight)
    let dy = (f.orbY - y) * (0.31 + 0.69 * flight)
    let radius = f.radius * (0.21 + 0.31 * flight + 0.014 * dSin(time * 32.0))
    let heel = 30.0 * f.unit
    let ice = rgba(156.0, 255.0, 255.0)
    let edge = rgba(0.0, 123.0, 255.0)
    dbGlow(c, x + dx * 0.42, y, radius * 1.31, dbBlue, 0.57 * alpha)
    let colors = [withAlpha(edge, alpha * 0.45), withAlpha(edge, alpha), withAlpha(dbBlue, alpha),
                  withAlpha(ice, alpha), withAlpha(dbWhite, alpha)]
    for layer in 0..<5 {
        let scale = 1.08 - toDouble(layer) * 0.084
        let h = radius * scale
        let root = heel * scale
        let wave = DashPath()
        wave.moveTo(x, y - root)
        wave.quadTo(x + dx * 0.45, y + dy * 0.45 - h, x + dx, y + dy - h)
        wave.quadTo(x + dx + h * f.direction, y + dy, x + dx, y + dy + h)
        wave.quadTo(x + dx * 0.45, y + dy * 0.45 + h, x, y + root)
        wave.quadTo(x - root * 0.19 * f.direction, y, x, y - root)
        wave.close()
        c.fillPath(path: wave, color: colors[layer])
    }
    for i in 0..<3 {
        let v = dRem(time * 2.05 + toDouble(i) / 3.0, 1.0)
        let cx = x + dx * 0.51 * v
        let cy = y + dy * 0.51 * v
        let ry = heel * 1.46 + radius * 0.54 * v
        let rx = ry * 0.24 * f.direction
        let ring = DashPath()
        ring.moveTo(cx + rx, cy - ry)
        ring.quadTo(cx - rx, cy - ry, cx - rx, cy)
        ring.quadTo(cx - rx, cy + ry, cx + rx, cy + ry)
        c.strokePath(path: ring, color: withAlpha(ice, alpha * dSin(v * DASH_PI)), lineWidth: mLine(f.m, 2.5))
    }
    for i in 0..<18 {
        let v = dRem(time * 2.45 + hashUnit(i, 5), 1.0)
        let sign = i % 2 == 0 ? 1.0 : -1.0
        let h = heel + (radius - heel) * (v - v * v * 0.25)
        let px = x + dx * 0.50 * v
        let py = y + dy * 0.50 * v + sign * h * (0.91 + 0.32 * hashUnit(i, 8))
        let streak = DashPath()
        streak.moveTo(px, py)
        streak.quadTo(px + dx * 0.07, py + sign * 4.0 * f.unit, px + dx * 0.19, py + sign * h * 0.32)
        streak.quadTo(px + dx * 0.07, py + sign * 13.0 * f.unit, px, py)
        streak.close()
        c.fillPath(path: streak, color: withAlpha(i % 2 == 0 ? dbWhite : ice, alpha * dSin(v * DASH_PI)))
    }
}

private func dbImpact(c: DashCanvas, f: DBLayout, time: Double, alpha: Double) {
    let r = f.radius
    let x = f.orbX
    let y = f.orbY
    c.drawRadialGradient(cx: x, cy: y, radius: r * 1.20,
                         colors: [withAlpha(dbBlue, 0.0), withAlpha(dbWhite, alpha), withAlpha(dbBlue, alpha * 0.57),
                                  withAlpha(dbBlue, 0.0)], locations: [0.76, 0.84, 0.89, 1.0])
    for i in 0..<28 {
        let a = toDouble(i) * 2.39996
        let v = dRem(time * 1.86 + hashUnit(i, 23), 1.0)
        let dx = dCos(a) * f.direction
        let dy = dSin(a)
        let d = r * (1.01 + v * 0.14)
        let px = x + dx * d
        let py = y + dy * d
        let length = r * (0.03 + 0.085 * hashUnit(i, 32))
        let light = dSin(v * DASH_PI) * alpha
        if py < f.footer.y - 84.0 * f.unit {
            c.drawLine(x1: px, y1: py, x2: px + dx * length, y2: py + dy * length,
                       color: withAlpha(i % 3 == 0 ? dbBlue : dbWhite, light), width: mLine(f.m, 1.8))
            if i % 4 == 0 { dbGlint(c, px, py, 6.0 * f.unit, withAlpha(dbWhite, light)) }
        }
    }
}
