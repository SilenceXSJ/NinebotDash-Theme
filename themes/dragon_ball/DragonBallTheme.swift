// @ninebot-theme
// id: dragon_ball
// name: 七龙珠 · 晨曦觉醒
// shortTag: 自在极意
// subtitle: 踏云迎着晨曦，龟派气功破空而来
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
private let dbGreen = rgba(73.0, 255.0, 184.0)
private let dbHoney = rgba(255.0, 202.0, 84.0)
private let dbPalette = DashThemePalette(
    isDark: true, bgPrimary: dbInk, surfaceFill: dbInk, surfaceStroke: dbSilver,
    trackFill: rgba(26.0, 42.0, 73.0), textPrimary: dbWhite, textSecondary: dbWhite,
    textMuted: dbSilver, accentPrimary: dbBlue, accentSecondary: dbHoney,
    accentWarn: rgba(255.0, 149.0, 46.0), accentDanger: rgba(255.0, 66.0, 64.0), accentRegen: dbGreen
)

// The two entry points share the same geometry without advancing the host clock twice.
// Only the instrument slots mirror. The actors and all lettering stay upright.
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
    let nav: DashRect
    let footer: DashRect
    let tires: DashRect
}

private func dbLayout(_ sp: DashScreenProfile, _ m: DashScaleMetrics) -> DBLayout {
    // The 6.2" host maps a cropped 848 x 432 stage onto the physical
    // display, then invokes Nitro in physical coordinates.
    let fitted = sp.id == "zeeho_6.2inch" && sp.width > 848.0
    let edge = fitted ? dMax(0.0, (sp.width - sp.height * 848.0 / 432.0) * 0.5) : 0.0
    let lo = sp.leftInset + edge
    let hi = sp.width - sp.rightInset - edge
    let top = sp.topInset
    var bottom = sp.height - sp.bottomInset
    let mirror = sp.floatingAnchor == KeepoutAnchor.topLeft
    let sign = mirror ? -1.0 : 1.0
    let home = mirror ? hi : lo
    var safe = hi - lo
    var tireTop = top + (bottom - top) * 0.50
    var dock = false
    if let box = sp.floatingKeepout {
        if mirror || sp.floatingAnchor == KeepoutAnchor.topRight {
            safe = mirror ? hi - box.maxX : box.minX - lo
            tireTop = box.maxY
            dock = true
        } else {
            bottom = dMin(bottom, box.minY)
            tireTop = top + (bottom - top) * 0.50
        }
    }
    let u = dMin((bottom - top) / 436.0, safe / 610.0)
    // Five-inch firmware places its 202 px box at x=642 with a 4 px
    // outer inset. On open screens reserve a similar lane for W and TPMS.
    let span = dock ? safe : dMax(610.0 * u, safe - 206.0 * u)
    let pad = (span - 642.0 * u) * 0.5
    let ox = home + sign * (180.0 * u + pad)
    let actorOffset = dMin(490.0 * u + pad, span - 146.0 * u)
    let ax = home + sign * actorOffset
    let halfNav = dMin(148.0 * u, span - actorOffset - 4.0 * u)
    let footW = dock ? safe : hi - lo
    let tireW = dMin(196.0 * u, hi - lo - actorOffset - 140.0 * u)
    let tx = mirror ? lo + 8.0 * u : hi - tireW - 8.0 * u
    return DBLayout(m: m, full: DashRect(x: 0.0, y: 0.0, width: sp.width, height: sp.height),
                    left: lo, right: hi, top: top, bottom: bottom, unit: u, direction: sign,
                    orbX: ox, orbY: top + 170.0 * u, radius: 108.0 * u,
                    actorX: ax, actorY: top + 187.0 * u,
                    nav: DashRect(x: ax - halfNav, y: top + 6.0 * u, width: 2.0 * halfNav, height: 36.0 * u),
                    footer: DashRect(x: mirror ? hi - footW : lo, y: bottom - 64.0 * u, width: footW, height: 64.0 * u),
                    tires: DashRect(x: tx, y: tireTop + 6.0 * u, width: tireW, height: 46.0 * u))
}

// Use the renderer's tier latch for the 25/50 km/h boundaries. Slow
// scooters have their own broad bands on the smoothed speed channel.
private func dbStableForm(_ ctx: DashThemeContext) -> Int {
    let speed = ctx.fx.speedFrac
    if ctx.s.maxScaleKmh <= 35.0 {
        if ctx.s.speedKmh < 2.0 { return 1 }
        if speed < 0.34 { return 2 }
        if speed < 0.78 { return 3 }
        return speed < 0.95 ? 4 : 5
    }
    if ctx.s.speedKmh < 2.2 && speed < 0.045 { return 1 }
    if ctx.fx.rheoActiveTier >= 3 { return speed >= 0.93 ? 5 : 4 }
    return ctx.fx.rheoActiveTier == 2 ? 3 : 2
}

private func dbOutput(_ ctx: DashThemeContext) -> Double {
    let watts = ctx.fx.powerDialWattsSmooth / dMax(500.0, ctx.power.outputScale)
    let accel = (ctx.fx.powerDialGSmooth - 0.03) / 0.55
    return dClamp(dLerp(accel, watts, ctx.fx.powerMix), 0.0, 1.0)
}

private func dbTint(_ form: Int) -> DashColor {
    if form == 1 { return dbHoney }
    if form == 2 { return rgba(192.0, 218.0, 252.0) }
    if form == 3 { return dbGold }
    if form == 4 { return dbBlue }
    return dbSilver
}

public func drawDragonBallTheme(canvas: DashCanvas, powerFX: PowerFXState, reactiveFX: ReactiveThemeState, s: TelemetrySnapshot) {
    let f = dbLayout(canvas.screen, computeScaleMetrics(screen: canvas.screen))
    canvas.drawImage(name: "bg_valley", cx: f.full.midX, cy: f.full.midY, width: f.full.width, height: f.full.height,
                     scaleX: f.direction)
    canvas.fillRect(rect: f.full, color: withAlpha(dbInk, 0.13))
    dbShade(canvas, f)
    // During the attack the overlay owns the foreground. Advance telemetry
    // just once, in whichever entry will paint the instruments last.
    if s.nitro.isEnabled && s.nitro.isActive { return }
    let ctx = beginReactiveThemeFrame(themeKey: "dragon_ball", canvas: canvas, state: reactiveFX, powerFX: powerFX, s: s)
    if ctx.fx.nitroMix > 0.006 {
        canvas.fillRect(rect: f.full, color: rgba(6.0, 8.0, 35.0, 0.80 * ctx.fx.nitroMix))
    }
    let form = dbStableForm(ctx)
    let t = ctx.fx.didSnap ? 1.35 : dRem(ctx.now, 86400.0)
    canvas.save()
    canvas.clipOutKeepouts()
    let power = dbOutput(ctx)
    let surge = ctx.fx.virtualPowerGear >= 2 || power >= 0.45
    dbHero(canvas, f, form, t, ctx.fx.speedFrac, power, surge, ctx.fx.didSnap)
    if ctx.s.maxScaleKmh > 35.0 {
        let tier = ctx.fx.rheoActiveTier
        let w = tier == 1 ? ctx.fx.rheoW1 : (tier == 2 ? ctx.fx.rheoW2 : ctx.fx.rheoW3)
        dbFlash(canvas, f, 4.0 * w * (1.0 - w), t)
    }
    dbHUD(canvas, f, ctx, t, dbTint(form), 0.0, 0.0)
    canvas.restore()
}

private func dbHUD(_ canvas: DashCanvas, _ f: DBLayout, _ ctx: DashThemeContext, _ t: Double,
                   _ tint: DashColor, _ heat: Double, _ impact: Double) {
    dbOrb(canvas, f, ctx.s, t, tint, heat, impact)
    if ctx.fx.navMix > 0.01 { dbNav(canvas, f, ctx) }
    if ctx.s.tirePressure.hasSamples && hasPriorityTirePressure(ctx) {
        dbTires(canvas, f, ctx, ctx.fx.loadRegenFrac > 0.0 ? dbGreen : tint)
    }
    dbStream(canvas, f, ctx, tint, t)
    dbFooter(canvas, f, ctx)
}

private func dbNav(_ c: DashCanvas, _ f: DBLayout, _ ctx: DashThemeContext) {
    let mix = smoothstep(dClamp(ctx.fx.navMix, 0.0, 1.0))
    // Keep the previous turn legible during the host's fade-out.
    let live = ctx.s.navigation ?? ctx.effectiveNav
    let nav = ctx.signals.isNavActive ? live : ctx.effectiveNav
    let rect = f.nav
    let u = rect.width / 296.0
    let x = rect.x
    let y = rect.y - (1.0 - mix) * 5.0 * f.unit
    let cy = y + rect.height * 0.5
    let tag = DashPath()
    tag.moveTo(x + 15.0 * u, y)
    tag.lineTo(rect.maxX, y)
    tag.lineTo(rect.maxX - 12.0 * u, y + rect.height)
    tag.lineTo(x, y + rect.height)
    tag.close()
    c.save()
    c.clipPath(path: tag, evenOdd: false)
    c.fillLinearGradient(rect: DashRect(x: x, y: y, width: rect.width, height: rect.height),
                         x1: x, y1: y, x2: rect.maxX, y2: y,
                         colors: [rgba(4.0, 13.0, 27.0, 0.95 * mix), rgba(7.0, 18.0, 36.0, 0.85 * mix),
                                  rgba(7.0, 18.0, 36.0, 0.0)], locations: [0.0, 0.82, 1.0])
    c.restore()
    var distance = navFormatLargeTurnDist(nav.nextTurnDistanceMeters)
    var road = nav.nextRoadName
    if strLen(road) == 0 { road = navManeuverActionLabel(nav.maneuver) }
    if nav.status == NavigationStatus.planning {
        distance = "规划中"
        road = nav.destinationName
    } else if nav.status == NavigationStatus.rerouting {
        distance = "重算中"
        road = nav.destinationName
    } else if nav.status == NavigationStatus.arrived {
        distance = "已到达"
        road = nav.destinationName
    }
    let ink = withAlpha(dbWhite, mix)
    let pt = dMin(23.0, 103.0 / toDouble(strLen(distance))) * u
    drawNavTurnGlyph(canvas: c, cx: x + 31.0 * u, cy: cy, scale: 0.94 * u, maneuver: nav.maneuver,
                     color: withAlpha(dbBlue, mix))
    dbText(c, distance, x + 88.0 * u, cy, pt, ink, DashTextAlign.center)
    c.drawLine(x1: x + 135.0 * u, y1: cy - 9.0 * u, x2: x + 135.0 * u, y2: cy + 9.0 * u,
               color: withAlpha(dbSilver, mix * 0.46), width: 1.2 * u)
    dbText(c, truncateLabel(road, 7), x + 146.0 * u, cy, 18.0 * u, ink, DashTextAlign.left)
}

private func dbShade(_ c: DashCanvas, _ f: DBLayout) {
    let y = f.footer.y
    let u = f.unit
    c.fillLinearGradient(rect: f.full, x1: 0.0, y1: y - 145.0 * u, x2: 0.0, y2: f.bottom,
                         colors: [withAlpha(dbInk, 0.0), rgba(4.0, 11.0, 32.0, 0.45),
                                  rgba(3.0, 8.0, 23.0, 0.94), rgba(1.0, 4.0, 15.0)],
                         locations: [0.0, 0.38, 0.70, 1.0])
    c.fillLinearGradient(rect: f.full, x1: 0.0, y1: f.top, x2: 0.0, y2: f.top + 80.0 * u,
                         colors: [rgba(2.0, 12.0, 40.0, 0.43), withAlpha(dbInk, 0.0)])
    let side = f.direction > 0.0 ? f.right : f.left
    c.fillLinearGradient(rect: f.full, x1: side - f.direction * 245.0 * u, y1: 0.0, x2: side, y2: 0.0,
                         colors: [withAlpha(dbInk, 0.0), withAlpha(dbInk, 0.62)])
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

// Rotate the clip with the sprite about its cell centre. A rectangular clip
// around a rotated atlas would pick up triangular pieces of adjacent frames.
private func dbCell(_ c: DashCanvas, _ name: String, _ i: Int, _ cols: Int, _ rows: Int,
                    _ x: Double, _ y: Double, _ w: Double, _ h: Double, _ alpha: Double, _ angle: Double) {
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
                anchorX: ax, anchorY: ay, rotationDeg: angle, scaleX: 1.0, alpha: alpha)
    c.restore()
}

// A single cell is sampled at full opacity, even at the instant of a tier change.
private func dbPose(_ c: DashCanvas, _ f: DBLayout, _ form: Int, _ cel: Int, _ y: Double,
                    _ h: Double, _ angle: Double) {
    var name = "db_rise"
    var rows = 4
    var ratio = 296.0 / 374.0
    if form == 1 {
        name = "db_cloud"
        rows = 2
        ratio = 296.0 / 406.0
    } else if form == 5 {
        name = "db_silver"
        rows = 1
        ratio = 296.0 / 406.0
    }
    dbCell(c, name, cel, 4, rows, f.actorX, y, h * ratio, h, 1.0, angle)
}

private func dbCel(_ form: Int, _ t: Double) -> Int {
    if form == 1 {
        let wave = [1, 2, 3, 4, 5, 4, 6]
        let v = dRem(t, 4.8)
        if v < 1.5 { return 0 }
        if v < 3.6 { return wave[iClamp(floorInt((v - 1.5) / 0.3), 0, 6)] }
        return v < 4.2 ? 7 : 0
    }
    if form == 2 {
        let v = dRem(t, 4.4)
        if v < 1.8 { return 0 }
        if v < 2.8 { return 1 + floorInt((v - 1.8) * 6.0) }
        if v < 3.4 { return v < 3.0 ? 6 : 7 }
        return iMax(0, 6 - floorInt((v - 3.4) * 7.0))
    }
    if form == 3 {
        // Local cels 5, 6 and 7 follow the eight base-form cels.
        let v = dRem(t, 4.2)
        if v < 1.8 { return 13 }
        if v < 2.2 { return 14 }
        if v < 3.2 { return 15 }
        return v < 3.7 ? 14 : 13
    }
    if form == 4 {
        let v = dRem(t, 5.0)
        if v < 1.8 { return 1 }
        if v < 2.35 { return 2 }
        if v < 3.7 { return 3 }
        return v < 4.35 ? 2 : 1
    }
    let v = dRem(t, 6.0)
    return v > 4.4 && v < 5.0 ? 2 : 3
}

// Only the cloud and the silver hover translate. All motion is independent of navigation.
private func dbHero(_ c: DashCanvas, _ f: DBLayout, _ form: Int, _ t: Double, _ speed: Double,
                    _ power: Double, _ surge: Bool, _ snap: Bool) {
    let cel = form == 1 && snap ? 4 : dbCel(form, t)
    let u = f.unit
    let h = (298.0 + 1.45 * dSin(1.35 * t)) * u
    if form == 1 {
        let lean = dClamp(speed / 0.08, 0.0, 1.0)
        let y = f.actorY + 3.5 * u * dSin(1.2 * t)
        dbCloudWind(c, f, y, t, lean)
        dbTail(c, f, y, t)
        dbPose(c, f, form, cel, y, h, (0.55 * dSin(1.2 * t) + 2.2 * lean) * f.direction)
    } else if form == 2 {
        dbWaveLight(c, f, 0, f.actorY, h, t, 0.10 + 0.68 * power)
        dbPose(c, f, form, cel, f.actorY, h, 0.0)
    } else if form == 3 {
        dbWaveLight(c, f, 1, f.actorY, h, t, 0.76 + 0.28 * power)
        dbPose(c, f, form, cel, f.actorY, h, 0.0)
        dbBioLightning(c, f, t, power, surge)
    } else if form == 4 {
        dbCharge(c, f, cel, t, power, false)
    } else {
        dbInstinct(c, f, cel, t)
    }
}

private func dbFlash(_ c: DashCanvas, _ f: DBLayout, _ pulse: Double, _ t: Double) {
    if pulse < 0.12 { return }
    let u = f.unit
    let a = pulse * pulse * pulse
    for i in 0..<13 {
        let x = f.actorX + (toDouble(i) - 6.0) * 17.0 * u
        let y = f.actorY + (110.0 + 20.0 * dSin(t * 5.0 + toDouble(i))) * u
        let width = i % 3 == 0 ? 3.0 : 1.2
        c.drawLine(x1: x, y1: y, x2: x, y2: f.nav.maxY + 4.0 * u,
                   color: withAlpha(dbHoney, 0.44 * a), width: width * 2.0 * u)
        c.drawLine(x1: x, y1: y, x2: x, y2: f.nav.maxY + 4.0 * u,
                   color: withAlpha(dbWhite, 0.86 * a), width: width * u)
    }
}

private func dbCloudWind(_ c: DashCanvas, _ f: DBLayout, _ y: Double, _ t: Double, _ speed: Double) {
    let u = f.unit
    for i in 0..<6 {
        let v = dRem(hashUnit(i, 12) + 0.42 * t, 1.0)
        let side = i % 2 == 0 ? 1.0 : -1.0
        let dx = u * side * f.direction
        let x = f.actorX + dx * (84.0 + 17.0 * v)
        let py = y + u * (toDouble(i) * 32.0 - 107.0 + v * 24.0)
        let path = DashPath()
        path.moveTo(x, py)
        path.quadTo(x + dx * 18.0, py - 3.0 * u, x + dx * (29.0 + 16.0 * speed), py - 14.0 * u)
        c.strokePath(path: path, color: withAlpha(dbWhite, (0.18 + 0.24 * speed) * dSin(DASH_PI * v)),
                     lineWidth: (1.0 + 0.6 * v) * u)
    }
}

private func dbTail(_ c: DashCanvas, _ f: DBLayout, _ y: Double, _ t: Double) {
    let u = f.unit
    let dx = u * f.direction
    for i in 0..<3 {
        let k = toDouble(i)
        let x = f.actorX + (70.0 + 12.0 * k) * dx
        let py = y + (104.0 - 6.0 * k + 2.0 * dSin(t * 1.8 + k)) * u
        let r = (13.0 - 2.4 * k) * u
        c.fillCircle(cx: x, cy: py, radius: r + u, color: rgba(152.0, 82.0, 24.0))
        c.fillCircle(cx: x, cy: py, radius: r, color: dbHoney)
        c.fillCircle(cx: x, cy: py - r * 0.19, radius: r * 0.81, color: rgba(255.0, 231.0, 109.0))
        c.drawArc(cx: x, cy: py, radius: r * 0.60, startDeg: 202.0, endDeg: 327.0,
                  color: rgba(255.0, 251.0, 192.0), lineWidth: 2.1 * u, cap: DashLineCap.round)
    }
    for i in 0..<4 {
        let v = dRem(t * 0.42 + toDouble(i) * 0.25, 1.0)
        let x = f.actorX + dx * (101.0 + 40.0 * v)
        let py = y + u * (94.0 - v * 23.0 + 7.0 * dSin(v * 4.0 + toDouble(i)))
        let r = (6.0 - v * 4.0) * u
        c.fillCircle(cx: x, cy: py, radius: r, color: withAlpha(dbHoney, 1.0 - v))
        c.fillCircle(cx: x, cy: py - 0.26 * r, radius: r * 0.72, color: withAlpha(dbWhite, 1.0 - v))
    }
}

// Two independently breathing passes over a black, additive plate. Both
// track the current cel's dimensions, including the forward thrust.
private func dbWaveLight(_ c: DashCanvas, _ f: DBLayout, _ index: Int, _ y: Double,
                         _ h: Double, _ t: Double, _ light: Double) {
    let ratio = index == 2 ? 352.0 / 366.0 : (index == 3 ? 296.0 / 406.0 : 296.0 / 374.0)
    for i in 0..<2 {
        let shift = toDouble(i) * 2.35
        let phase = t * 1.78 + shift
        let w = h * ratio * (1.145 + 0.032 * dSin(phase))
        let height = h * (1.121 + 0.026 * dCos(phase))
        let cy = y + h * (0.008 * dSin(phase) - 0.010)
        let alpha = light * (i == 0 ? 0.80 : 0.23) * (index == 1 ? 0.37 : 1.0)
        c.save()
        c.clipRect(rect: DashRect(x: f.actorX - w * 0.5, y: cy - height * 0.5, width: w, height: height))
        if index == 1 && i == 0 {
            // The amber pigment under the emission absorbs the sky's blue.
            c.drawImage(name: "db_aura", cx: f.actorX, cy: cy, width: 4.0 * w, height: height,
                        anchorX: 0.375, anchorY: 0.5, alpha: 0.91)
        }
        c.drawImage(name: "db_aura", cx: f.actorX, cy: cy, width: 4.0 * w, height: height,
                    anchorX: (toDouble(index) + 0.5) * 0.25, anchorY: 0.5, alpha: alpha, additive: true)
        c.restore()
    }
}

// A needle of light. Direction is a unit vector, width is the half-width
// at the root. Reversing the direction also reverses the taper.
private func dbNeedle(_ c: DashCanvas, _ x: Double, _ y: Double, _ dx: Double, _ dy: Double,
                      _ length: Double, _ width: Double, _ color: DashColor) {
    let p = DashPath()
    p.moveTo(x - dy * width, y + dx * width)
    p.lineTo(x + dx * length, y + dy * length)
    p.lineTo(x + dy * width, y - dx * width)
    p.close()
    c.fillPath(path: p, color: color)
}

// A wandering spine sampled at irregular intervals. Forks share a joint
// and its normal, so tapered outlines never disconnect from the trunk.
private func dbTaperedBolt(_ c: DashCanvas, _ x: Double, _ y: Double, _ endX: Double,
                           _ endY: Double, _ width: Double, _ seed: Int, _ alpha: Double) {
    let dx = endX - x
    let dy = endY - y
    let length = dMax(1.0, dMax(dAbs(dx), dAbs(dy)) + 0.39 * dMin(dAbs(dx), dAbs(dy)))
    let nx = -dy / length
    let ny = dx / length
    let long = length > 19.0 * width
    let swing = long ? 0.073 : 0.133
    let bend = (hashUnit(seed, 81) > 0.5 ? 1.0 : -1.0) * length * swing
    let steps = [0.0, 0.092, 0.169, 0.24, 0.301, 0.389, 0.462, 0.49, 0.61, 0.708, 0.76, 0.88, 0.925, 1.0]
    let shifts = [0.0, -0.4, 0.48, 0.32, 0.98, 0.15, 0.21, -0.28, -0.65, -0.57, -0.01, 0.42, 0.08, 0.0]
    let widths = [0.50, 0.58, 0.42, 0.36, 0.55, 0.26, 0.38, 0.16, 0.33, 0.19, 0.28, 0.13, 0.16, 0.0]
    let count = long ? 13 : 7
    let scale = 0.46 + hashUnit(seed, 3) * 0.77
    let noise = hashUnit(seed, 9) * 3.5 + 0.88
    for layer in 0..<2 {
        let size = width * (layer == 0 ? 1.0 : 0.62)
        let path = DashPath()
        let last = 2 * count + 1
        for j in 0...last {
            let k = j <= count ? j : last - j
            let slot = long ? k : iMin(k * 2, 13)
            let side = j <= count ? 1.0 : -1.0
            let jitter = k == 0 || k == count ? 0.0 : 0.29 * dSin(toDouble(slot) * noise)
            let offset = (shifts[slot] * scale + jitter) * bend + side * widths[slot] * size
            let px = x + dx * steps[slot] + nx * offset
            let py = y + dy * steps[slot] + ny * offset
            if j == 0 { path.moveTo(px, py) } else { path.lineTo(px, py) }
            if j <= count && (slot == 4 || slot == 8) {
                let flip = slot == 4 ? 1.0 : -1.0
                let reach = flip * bend
                let fork = DashPath()
                fork.moveTo(px, py)
                fork.lineTo(px + dx * 0.068 + nx * reach, py + dy * 0.068 + ny * reach)
                fork.lineTo(px + dx * 0.114 + nx * reach * 0.88, py + dy * 0.114 + ny * reach * 0.88)
                fork.lineTo(px + dx * 0.25 + nx * reach * 2.17, py + dy * 0.25 + ny * reach * 2.17)
                fork.lineTo(px + dx * 0.114 + nx * (reach * 0.88 - size * 0.14),
                            py + dy * 0.114 + ny * (reach * 0.88 - size * 0.14))
                fork.lineTo(px + dx * 0.068 + nx * (reach - size * 0.22),
                            py + dy * 0.068 + ny * (reach - size * 0.22))
                fork.lineTo(px - nx * size * 0.42, py - ny * size * 0.42)
                fork.close()
                c.fillPath(path: fork, color: withAlpha(layer == 0 ? dbBlue : dbWhite, alpha))
            }
        }
        path.close()
        if layer == 0 {
            c.setShadow(blur: width * 1.7, color: rgba(0.0, 168.0, 255.0, alpha))
            c.fillPath(path: path, color: rgba(83.0, 215.0, 255.0, alpha))
            c.clearShadow()
        } else {
            c.fillPath(path: path, color: rgba(255.0, 255.0, 255.0, alpha))
        }
    }
}

private func dbBioLightning(_ c: DashCanvas, _ f: DBLayout, _ t: Double, _ power: Double, _ surge: Bool) {
    let xs = [-98.0, 83.0, -104.0, 82.0, -65.0, 96.0]
    let ys = [-37.0, 38.0, 56.0, -54.0, -91.0, 81.0]
    let ex = [-45.0, 18.0, -32.0, 36.0, -32.0, 30.0]
    let ey = [5.0, -5.0, 72.0, -3.0, -58.0, 48.0]
    let u = f.unit
    for i in 0..<6 {
        let tick = floorInt(t * 7.8 + toDouble(i) * 0.45)
        let seed = tick * 7 + i
        let flash = hashUnit(seed, 17)
        if (surge && (i < 3 || flash > 0.39)) || (!surge && i < 2 && flash < power * 0.44) {
            let x = f.actorX + (xs[i] + 15.0 * hashUnit(seed, 6) - 7.5) * u
            let y = f.actorY + (ys[i] + 36.0 * hashUnit(seed, 15) - 18.0) * u
            let width = (6.7 + 3.2 * flash) * u
            dbTaperedBolt(c, x, y, f.actorX + ex[i] * u, f.actorY + ey[i] * u,
                          width, seed, 0.8 + 0.2 * flash)
            if flash > 0.78 { dbGlow(c, x, y, width * 1.6, dbBlue, 0.46) }
        }
    }
}

private func dbInstinct(_ c: DashCanvas, _ f: DBLayout, _ cel: Int, _ t: Double) {
    let y = f.actorY + 2.5 * f.unit * dSin(t * 1.1)
    let h = (298.0 + 1.25 * dSin(t * 1.1)) * f.unit
    dbWaveLight(c, f, 3, y, h, t, 0.93)
    dbPose(c, f, 5, cel, y, h, 0.0)
    dbUIStarlight(c, f, y, t)
}

private func dbUIStarlight(_ c: DashCanvas, _ f: DBLayout, _ y: Double, _ t: Double) {
    let u = f.unit
    for i in 0..<28 {
        let v = dRem(hashUnit(i, 8) + t * (0.12 + 0.08 * hashUnit(i, 7)), 1.0)
        let side = i % 2 == 0 ? 1.0 : -1.0
        let x = f.actorX + side * u * (57.0 + 71.0 * hashUnit(i, 41) - 18.0 * v)
        let py = y + (128.0 - 267.0 * v) * u
        let a = dSin(v * DASH_PI)
        let tint = i % 5 == 1 ? rgba(208.0, 186.0, 255.0) : (i % 3 == 0 ? dbSilver : dbWhite)
        if i % 4 == 0 {
            dbGlint(c, x, py, u * (3.8 + 2.0 * hashUnit(i, 19)), withAlpha(dbWhite, a))
        } else {
            c.fillCircle(cx: x, cy: py, radius: u * (0.95 + hashUnit(i, 37)), color: withAlpha(tint, a))
        }
    }
}

// Anchor the forward lunge above the chest so the hair clears navigation.
private func dbBlueY(_ f: DBLayout, _ h: Double) -> Double {
    return f.actorY + 0.38 * dMax(0.0, h - 299.5 * f.unit)
}

// Pixel coordinates in a 352 x 366 cell. Row one uses the empty gap
// between the fingers, row two the midpoint of the two foreshortened palms.
private func dbPalm(_ f: DBLayout, _ cel: Int, _ h: Double) -> DashPoint {
    let px = [94.0, 89.0, 86.0, 92.0, 174.0, 175.0, 176.0, 176.0]
    let py = [231.0, 224.0, 215.0, 208.0, 209.0, 209.0, 212.0, 214.0]
    return DashPoint(x: f.actorX + (px[cel] - 176.0) * h / 366.0,
                     y: dbBlueY(f, h) + (py[cel] - 183.0) * h / 366.0)
}

private func dbBluePose(_ c: DashCanvas, _ f: DBLayout, _ cel: Int, _ h: Double, _ alpha: Double) {
    dbCell(c, "db_blue", cel, 4, 2, f.actorX, dbBlueY(f, h), h * 352.0 / 366.0, h, alpha, 0.0)
}

private func dbGodKiSparks(_ c: DashCanvas, _ f: DBLayout, _ t: Double, _ power: Double) {
    let u = f.unit
    for i in 0..<18 {
        let v = dRem(hashUnit(i, 51) + t * (0.21 + 0.12 * power + 0.2 * hashUnit(i, 3)), 1.0)
        let side = i % 2 == 0 ? 1.0 : -1.0
        let x = f.actorX + u * side * (66.0 + 71.0 * hashUnit(i, 18) - 16.0 * v)
        let y = f.actorY + u * (123.0 - v * 259.0)
        let ink = i % 3 == 0 ? dbHoney : rgba(179.0, 249.0, 255.0)
        let color = withAlpha(ink, dSin(v * DASH_PI))
        if i % 4 == 0 {
            dbGlint(c, x, y, 4.3 * u, color)
        } else {
            c.drawLine(x1: x, y1: y, x2: x, y2: y - 3.6 * u, color: color, width: 2.1 * u)
        }
    }
}

private func dbCharge(_ c: DashCanvas, _ f: DBLayout, _ cel: Int, _ t: Double,
                      _ power: Double, _ storm: Bool) {
    let u = f.unit
    let h = (298.0 + 1.3 * dSin(1.2 * t)) * u
    dbWaveLight(c, f, 2, f.actorY, h, t, 0.48 + 0.32 * power)
    dbGodKiSparks(c, f, t, power)
    let palm = dbPalm(f, cel, h)
    let x = palm.x
    let y = palm.y
    if storm {
        let starts = [0.20, 0.94, 0.52, 0.07]
        let tick = floorInt(t * 8.0)
        for i in 0..<4 {
            if i < 2 || toDouble(i - 1) <= power * 2.2 {
                let a = starts[i] + 0.052 * hashUnit(i, tick)
                let sx = dLerp(f.left, f.right, a)
                let sy = i == 3 ? f.bottom : -8.0 * u
                dbTaperedBolt(c, sx, sy, x, y, u * (10.0 - 1.5 * toDouble(i)), tick + i * 17, 0.55 + 0.45 * power)
            }
        }
    }
    dbBluePose(c, f, cel, h, 1.0)
    let r = u * (10.5 + (storm ? 15.0 : 10.5) * power + 0.55 * dSin(t * 4.2))
    let halo = storm ? 2.8 : 2.05
    c.drawRadialGradient(cx: x, cy: y, radius: r * halo,
                         colors: [dbWhite, rgba(129.0, 246.0, 255.0, 0.86), rgba(0.0, 168.0, 255.0, 0.0)],
                         locations: [0.0, 0.24, 1.0])
    for i in 0..<18 {
        let a = toDouble(i) * 2.4 - t * 0.68
        let v = 1.0 - dRem(t * 1.47 + hashUnit(i, 39), 1.0)
        let tail = r + (17.0 + 43.0 * power) * u * v
        dbNeedle(c, x + tail * dCos(a), y + tail * dSin(a), -dCos(a), -dSin(a),
                 u * (7.0 + 21.0 * v), 1.0 * u, withAlpha(dbWhite, dSin(v * DASH_PI)))
    }
    for i in 0..<3 {
        let a = toDouble(i) * 2.094 + t * 4.9
        let k = a + 1.35
        dbTaperedBolt(c, x + r * dCos(a), y + r * dSin(a), x + r * dCos(k), y + r * dSin(k),
                      3.4 * u, i + floorInt(6.0 * t), 0.93)
    }
    c.drawRadialGradient(cx: x, cy: y, radius: r,
                         colors: [dbWhite, dbWhite, rgba(186.0, 255.0, 255.0), rgba(78.0, 225.0, 255.0, 0.0)],
                         locations: [0.0, 0.56, 0.75, 1.0])
    dbGlint(c, x, y, 1.21 * r, withAlpha(dbWhite, 0.73))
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

private func dbOrb(_ c: DashCanvas, _ f: DBLayout, _ s: TelemetrySnapshot, _ t: Double,
                   _ tint: DashColor, _ heat: Double, _ hit: Double) {
    // CoreText and the radial shaders must receive the same local units
    // in the host's fitted dashboard and its native-size Nitro overlay.
    c.save()
    c.translate(dx: f.orbX, dy: f.orbY)
    c.scale(sx: f.unit, sy: f.unit)
    let x = 0.0
    let y = 0.0
    let r = 108.0
    let u = r / 146.0
    let red = rgba(198.0, 10.0, 4.0)
    let rim = mixColor(rgba(255.0, 227.0, 139.0), dbBlue, hit)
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
        let a = toDouble(i) * 2.39996
        let d = 111.0 + 19.0 * dSin(toDouble(i) * 4.15)
        c.fillCircle(cx: dCos(a) * d, cy: dSin(a) * d, radius: i % 5 == 0 ? 1.5 : 0.84,
                     color: rgba(255.0, 236.0, 153.0, 0.62))
    }
    c.restore()
    c.drawArc(cx: x, cy: y, radius: r * 0.904, startDeg: 20.0, endDeg: 129.0,
              color: rgba(255.0, 200.0, 58.0, 0.52), lineWidth: 3.7, cap: DashLineCap.round)
    c.drawArc(cx: x, cy: y, radius: r * 0.947, startDeg: 292.0, endDeg: 345.0,
              color: rgba(255.0, 244.0, 191.0, 0.69), lineWidth: 2.1, cap: DashLineCap.round)
    if s.nitro.isEnabled && s.nitro.isActive {
        let ring = mixColor(tint, dbWhite, hit * 0.75)
        c.drawArc(cx: x, cy: y, radius: r + 1.6, startDeg: 0.0, endDeg: 360.0,
                  color: ring, lineWidth: 2.1, cap: DashLineCap.round)
        if hit > 0.01 {
            for i in 0..<4 {
                let a = toDouble(i) * 90.0 + dRem(t * 85.0, 360.0)
                c.drawArc(cx: x, cy: y, radius: r + 5.0, startDeg: a, endDeg: a + 63.0,
                          color: withAlpha(dbBlue, hit), lineWidth: 2.2, cap: DashLineCap.round)
            }
        }
    }
    for i in 0..<4 {
        let a = (toDouble(i) - 1.5) * 0.349
        let sx = x + 106.0 * u * dSin(a)
        let sy = y - 101.0 * u * dCos(a)
        let level = smoothstep(dClamp(heat * 2.0 - toDouble(i) * 0.32, 0.0, 1.0))
        if level > 0.0 { dbGlow(c, sx, sy, 19.0 * u, dbWhite, level) }
        dbStar(c, sx, sy + 0.9 * u, 16.7 * u, a * 0.42, rgba(137.0, 22.0, 0.0))
        dbStar(c, sx, sy, 15.4 * u, a * 0.42, mixColor(red, dbWhite, level))
    }
    let speed = dashboardSpeedText(s)
    let pt = strLen(speed) >= 3 ? r * 0.831 : r * 0.975
    dbSpeed(c, speed, x, y + 1.0, pt, dbWhite)
    dbText(c, "km/h", x, y + 85.0 * u, 24.0 * u, dbWhite, DashTextAlign.center)
    c.restore()
}

private func dbSpeed(_ c: DashCanvas, _ value: String, _ x: Double, _ y: Double, _ size: Double, _ color: DashColor) {
    let left = x - size * 0.065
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

private func dbTires(_ c: DashCanvas, _ f: DBLayout, _ ctx: DashThemeContext, _ accent: DashColor) {
    let rect = f.tires
    c.setShadow(blur: mPx(f.m, 3.0), color: dbInk)
    drawTirePressureWidget(canvas: c, rect: rect, ctx: ctx, pal: dbPalette, showFrame: false)
    c.clearShadow()
    let lineY = rect.maxY + 2.0 * f.unit
    let start = rect.x + 12.0 * f.unit
    let alpha = ctx.fx.tireMix
    c.drawLine(x1: start, y1: lineY, x2: rect.maxX - 12.0 * f.unit, y2: lineY,
               color: withAlpha(dbSilver, 0.29 * alpha), width: f.unit)
    c.drawLine(x1: start, y1: lineY, x2: start + 24.0 * f.unit, y2: lineY,
               color: withAlpha(accent, alpha), width: 2.0 * f.unit)
}

// A single signed scale. The host already eases both load channels toward G when W is lost.
private func dbCurve(_ f: DBLayout, _ v: Double) -> DashPoint {
    let start = f.direction > 0.0 ? f.left : f.right
    let stop = f.direction > 0.0 ? f.tires.x - 12.0 * f.unit : f.tires.maxX + 12.0 * f.unit
    let x = dLerp(start, stop, v)
    let lift = 34.0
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
    let x = f.tires.maxX - 18.0 * u
    let y = f.footer.y - 50.0 * u
    let blend = smoothstep(dClamp(ctx.fx.powerMix, 0.0, 1.0))
    // Keep one legible value on screen during the W/G handoff.
    let opacity = 0.68 + 0.32 * dAbs(2.0 * blend - 1.0)
    if blend > 0.5 {
        dbReading(c, f, x, y - (1.0 - blend) * 8.0 * u, fmt0(power), "W", color, opacity)
    } else {
        dbReading(c, f, x, y + blend * 8.0 * u, fmtSigned2(ctx.s.longitudinalG), "G", color, opacity)
    }
}

private func dbReading(_ c: DashCanvas, _ f: DBLayout, _ x: Double, _ y: Double,
                       _ value: String, _ unit: String, _ color: DashColor, _ alpha: Double) {
    let pt = dMin(43.0 * f.unit, (f.tires.width - 52.0 * f.unit) / (0.69 * toDouble(strLen(value))))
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
    let lineY = rect.y - 5.0 * u
    c.drawLine(x1: rect.x + 20.0 * u, y1: lineY, x2: rect.maxX - 14.0 * u, y2: lineY,
               color: withAlpha(dbSilver, 0.20), width: u)
    let dividers = [0.478, 0.618, 0.830]
    for i in 0..<3 {
        if i != 1 || ctx.battery.voltageVolts != nil {
            let x = rect.x + dividers[i] * w
            c.drawLine(x1: x + 2.0 * u, y1: y - 11.0 * u, x2: x - 2.0 * u, y2: y + 11.0 * u,
                       color: withAlpha(dbSilver, 0.34), width: 1.25 * u)
        }
    }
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

// Use effectTime in zero-delay mode: the host pre-advances entryElapsed.
// A still preview goes straight to the final open-eyed cel.
public func drawDragonBallNitro(canvas: DashCanvas, ctx: NitroEffectContext) {
    let fx = ctx.fx
    let f = dbLayout(ctx.screen, ctx.metrics)
    let hold = dClamp(ctx.s.nitro.strobeDelaySec, 0.0, 3.0)
    let t = fx.effectTime
    let active = ctx.s.nitro.isEnabled && ctx.s.nitro.isActive
    let charging = !fx.didSnap && hold > 0.05 && fx.entryElapsed < hold
    let build = charging ? smoothstep(dClamp(fx.entryElapsed / hold, 0.0, 1.0)) : 1.0
    let clock = hold > 0.05 ? dMax(0.0, fx.entryElapsed - hold) : t
    let tWave = fx.didSnap ? 2.0 : clock
    let night = smoothstep(dClamp((tWave - 1.38) / 0.17, 0.0, 1.0))
    if active {
        // Continuous background under the firmware slots and weather strip.
        let sky = DashRect(x: f.left, y: 0.0, width: f.right - f.left, height: f.full.height)
        let ash = dClamp((tWave - 0.96) / 0.60, 0.0, 1.0)
        var shade = charging ? build * 0.56 : 0.64
        if tWave >= 0.22 { shade = tWave < 0.28 ? 0.76 : 0.61 }
        if tWave >= 0.96 { shade = 0.60 - 0.24 * ash }
        let storm = rgba(3.0, 10.0, 26.0, shade)
        canvas.fillRect(rect: sky, color: mixColor(storm, rgba(6.0, 8.0, 35.0, 0.80), night))
        // Cool horizon light through the storm, leaving the upper sky dark.
        let lit = (1.0 - night) * build
        canvas.fillLinearGradient(rect: sky, x1: 0.0, y1: 0.0, x2: 0.0, y2: f.footer.y,
                                  colors: [rgba(28.0, 44.0, 71.0, 0.08 * lit),
                                           rgba(80.0, 151.0, 181.0, 0.29 * lit),
                                           rgba(3.0, 9.0, 28.0, 0.0)], locations: [0.0, 0.62, 1.0])
        if tWave >= 0.96 {
            let smoke = smoothstep(dClamp((tWave - 0.96) / 0.21, 0.0, 1.0))
            canvas.fillLinearGradient(rect: sky, x1: 0.0, y1: f.top, x2: 0.0, y2: f.footer.y,
                                      colors: [rgba(10.0, 22.0, 41.0, 0.77 * smoke * (1.0 - night)),
                                               rgba(87.0, 116.0, 133.0, 0.45 * smoke * (1.0 - night)),
                                               rgba(12.0, 19.0, 32.0, 0.0)], locations: [0.0, 0.60, 1.0])
        }
    }
    canvas.save()
    if active {
        canvas.clipRect(rect: DashRect(x: f.left, y: 0.0, width: f.right - f.left, height: f.full.height))
        let hud = beginReactiveThemeFrame(themeKey: "dragon_ball", canvas: canvas, state: ctx.reactiveFX,
                                          powerFX: ctx.powerFX, s: ctx.s)
        let wave = 1.0 - smoothstep(dClamp((tWave - 0.96) / 0.22, 0.0, 1.0))
        let tint = mixColor(dbBlue, dbSilver, night)
        if charging {
            dbCharge(canvas, f, iMin(3, floorInt(4.0 * build)), t, build, true)
        } else {
            if tWave < 1.56 { dbWaveScene(canvas, f, tWave, wave) }
            if tWave >= 1.38 {
                dbCosmicNight(canvas, f, t, night)
                if tWave >= 1.42 {
                    let gaze = iClamp(floorInt((tWave - 1.42) / 0.16), 0, 3)
                    dbInstinct(canvas, f, gaze, t)
                }
                if tWave < 1.58 {
                    dbSilverCut(canvas, f, dSin((tWave - 1.38) * 5.0 * DASH_PI))
                }
            }
        }
        // The glass can move by four pixels. All riding instruments stay fixed.
        // The sky and lens span the viewport, under the physical overlays.
        // Shade the glass behind the text, then cut out all firmware slots.
        if tWave < 1.56 {
            canvas.fillLinearGradient(rect: f.full, x1: 0.0, y1: f.footer.y - 96.0 * f.unit, x2: 0.0, y2: f.bottom,
                                      colors: [rgba(2.0, 8.0, 22.0, 0.0), rgba(2.0, 8.0, 22.0, 0.90),
                                               rgba(1.0, 5.0, 15.0)], locations: [0.0, 0.64, 1.0])
            let lane = f.direction > 0.0 ? f.tires.x : f.tires.maxX
            canvas.fillLinearGradient(rect: f.full, x1: lane - f.direction * 58.0 * f.unit, y1: f.tires.y,
                                      x2: lane + f.direction * 24.0 * f.unit, y2: f.tires.y + 33.0 * f.unit,
                                      colors: [rgba(2.0, 12.0, 28.0, 0.0), rgba(2.0, 12.0, 28.0, 0.62 * wave)])
        }
        canvas.clipOutKeepouts()
        let pressure = wave * smoothstep(dClamp(tWave / 0.22, 0.0, 1.0))
        dbHUD(canvas, f, hud, t, tint, wave * build, pressure)
    } else if fx.activeMix > 0.006 && t > hold + 1.38 {
        // On release the normal form is already present. Dissolve just the
        // sky, excluding the speed glass and the other readouts.
        canvas.clipOutKeepouts()
        dbGlassViewport(canvas, f, ctx.reactiveFX.navMix)
        let mask = DashPath()
        mask.addRect(f.full)
        let r = f.radius + 2.0 * f.unit
        mask.addRoundedRect(DashRect(x: f.orbX - r, y: f.orbY - r, width: r * 2.0, height: r * 2.0), r)
        canvas.clipPath(path: mask, evenOdd: true)
        dbCosmicNight(canvas, f, t, fx.activeMix)
    }
    canvas.restore()
}

private func dbWaveScene(_ c: DashCanvas, _ f: DBLayout, _ t: Double, _ wave: Double) {
    let u = f.unit
    let push = smoothstep(dClamp(t / 0.22, 0.0, 1.0))
    let cel = t < 0.22 ? 4 + floorInt(t * 13.5) : (t < 0.51 || t >= 0.83 ? 6 : 7)
    let h = (298.0 + 29.8 * push) * u
    let palm = dbPalm(f, cel, h)
    let alpha = 1.0 - smoothstep(dClamp((t - 1.10) / 0.14, 0.0, 1.0))
    if t < 0.22 { dbMangaFocusLines(c, f, palm, t) }
    if t >= 0.96 { dbScorchedSmoke(c, f, t) }
    if t >= 0.22 { dbShatterLens(c, f, palm, t) }
    if t >= 0.22 && t < 1.18 {
        // Backlight the hair and shoulders while preserving his expression.
        dbGlow(c, palm.x, palm.y, 232.0 * u, dbBlue, 0.61 * wave)
    }
    if t < 1.24 {
        dbWaveLight(c, f, 2, dbBlueY(f, h), h, t, 0.24 * alpha)
        dbBluePose(c, f, cel, h, alpha)
    }
    c.save()
    if t >= 0.22 && t < 0.36 {
        let shock = (t - 0.22) / 0.14
        let jolt = u * 4.0 * (1.0 - shock)
        c.translate(dx: jolt * dCos(shock * 10.0), dy: jolt * dSin(shock * 10.0))
    }
    if t < 1.18 { dbFrontBlast(c, f, palm, t, wave) }
    c.restore()
}

// Keep high-contrast rays off the readouts even through transparent
// regions of the banner and frameless pressure widget.
private func dbGlassViewport(_ c: DashCanvas, _ f: DBLayout, _ nav: Double) {
    let u = f.unit
    let cut = DashPath()
    cut.addRect(f.full)
    if nav > 0.01 {
        cut.addRect(DashRect(x: f.nav.x, y: f.top, width: f.nav.width, height: 44.0 * u))
    }
    cut.addRect(DashRect(x: f.tires.x - 2.0 * u, y: f.tires.y - 3.0 * u,
                         width: f.tires.width + 4.0 * u, height: f.footer.y - f.tires.y + 3.0 * u))
    c.clipPath(path: cut, evenOdd: true)
    c.clipRect(rect: DashRect(x: f.footer.x, y: f.top, width: f.footer.width, height: f.footer.y - f.top - 14.0 * u))
}

// Concentration strokes start around the perimeter, so the diagonals in
// a wide cockpit and the short strokes above the hair converge identically.
private func dbMangaFocusLines(_ c: DashCanvas, _ f: DBLayout, _ p: DashPoint, _ t: Double) {
    let u = f.unit
    for i in 0..<52 {
        let across = i < 32
        let pos = toDouble(across ? i / 2 : (i - 32) / 2)
        let along = (pos + hashUnit(i, 3)) / (across ? 16.0 : 10.0)
        let x = across ? dLerp(f.left, f.right, along) : (i % 2 == 0 ? f.left : f.right)
        let y = across ? (i % 2 == 0 ? 0.0 : f.bottom) : dLerp(0.0, f.bottom, along)
        let travel = 0.46 + 0.37 * dRem(t * 2.9 + hashUnit(i, 16), 1.0)
        let width = u * (1.5 + 7.0 * hashUnit(i, 65))
        let line = DashPath()
        line.moveTo(x, y)
        line.lineTo(dLerp(x, p.x, travel), dLerp(y, p.y, travel))
        line.lineTo(x + (across ? width : 0.0), y + (across ? 0.0 : width))
        line.close()
        let ink = i % 3 == 0 ? dbWhite : (i % 3 == 1 ? dbBlue : rgba(0.0, 2.0, 11.0))
        c.fillPath(path: line, color: withAlpha(ink, i % 3 == 2 ? 0.94 : 0.34))
    }
}

// Broad ionized rays have a soft blue penumbra and a much narrower
// white spine. Each opens toward the screen corners from the same muzzle.
private func dbPlasmaRay(_ c: DashCanvas, _ p: DashPoint, _ angle: Double, _ length: Double,
                         _ width: Double, _ alpha: Double) {
    let dx = dCos(angle)
    let dy = dSin(angle)
    let x = p.x + dx * length
    let y = p.y + dy * length
    dbNeedle(c, x, y, -dx, -dy, length, width * 1.91, rgba(0.0, 168.0, 255.0, 0.20 * alpha))
    dbNeedle(c, x, y, -dx, -dy, length, width, rgba(30.0, 213.0, 255.0, 0.82 * alpha))
    dbNeedle(c, x, y, -dx, -dy, length, width * 0.65, rgba(170.0, 248.0, 255.0, alpha))
    dbNeedle(c, x, y, -dx, -dy, length, width * 0.28, rgba(255.0, 255.0, 255.0, alpha))
}

private func dbFrontBlast(_ c: DashCanvas, _ f: DBLayout, _ p: DashPoint,
                          _ t: Double, _ wave: Double) {
    let u = f.unit
    let strike = t >= 0.22 && t < 0.28
    let sustain = t >= 0.36
    let push = dClamp(t / 0.22, 0.0, 1.0)
    let steering = [-0.20, 0.54, 1.27, 2.49, 2.97, 3.74, 4.09, 5.61]
    let hit = dClamp((t - 0.22) / 0.14, 0.0, 1.0)
    let pulse = 78.0 + 4.8 * dSin(24.0 * t)
    let core = t < 0.22 ? 18.0 + 21.0 * push : (strike ? 64.0 : 42.0 + 29.0 * hit)
    let r = (sustain ? pulse : core) * wave * u
    if r < 0.2 * u { return }
    if t < 0.22 { dbGlow(c, p.x, p.y, 2.05 * r, dbBlue, wave * 0.37) }
    if !sustain {
        for i in 0..<8 {
            let a = steering[i] + 0.019 * dSin(14.0 * t + toDouble(i))
            let width = (i % 2 == 0 ? 26.0 : 72.0) * u * (0.5 + 0.5 * push)
            dbPlasmaRay(c, p, a, f.full.width * 0.86, width, t < 0.22 ? 0.96 : (strike ? 0.32 : 0.12))
        }
    } else {
        for i in 0..<36 {
            let a = toDouble(i) * 0.17453 + hashUnit(i, 35) * 0.13 + 0.024 * dSin(9.0 * t + toDouble(i))
            let width = (i % 5 == 0 ? 30.0 : 3.1 + 8.8 * hashUnit(i, 36)) * u
            let aLight = (0.58 + 0.34 * dSin(t * 11.0 + toDouble(i))) * wave * (dSin(a) < -0.89 ? 0.09 : 1.0)
            dbPlasmaRay(c, p, a, f.full.width * 0.89, width, aLight)
        }
        dbEdgeSurge(c, f, t, wave)
    }
    if t >= 0.22 {
        let tick = floorInt(t * 8.3)
        let rootsX = [-565.0, -295.0, -140.0, 198.0, 437.0, 287.0, -521.0]
        let rootsY = [-181.0, -257.0, -255.0, -262.0, -45.0, 260.0, 164.0]
        for i in 0..<7 {
            let x = f.actorX + f.direction * u * rootsX[i]
            let y = f.actorY + u * rootsY[i]
            let offset = (i == 2 ? -71.0 : (i == 3 ? 52.0 : 0.0)) * u * f.direction
            dbTaperedBolt(c, x, y, p.x + offset, p.y, u * (sustain ? 15.0 : 9.0) * (0.92 + 0.52 * hashUnit(i, tick)), tick * 13 + i, wave)
        }
    }
    if t < 0.36 {
        let front = dClamp((t - 0.22) / 0.14, 0.0, 1.0)
        let size = t < 0.22 ? (61.0 + 159.0 * push) : (130.0 + 265.0 * front)
        let light = t < 0.22 ? 0.45 * push : 1.0 - front
        c.setShadow(blur: u * 10.0, color: withAlpha(dbBlue, light))
        c.drawArc(cx: p.x, cy: p.y, radius: size * u, startDeg: 0.0, endDeg: 360.0,
                  color: withAlpha(dbBlue, 0.76 * light), lineWidth: 10.0 * u, cap: DashLineCap.butt)
        c.clearShadow()
        c.drawArc(cx: p.x, cy: p.y, radius: size * u, startDeg: 0.0, endDeg: 360.0,
                  color: withAlpha(dbWhite, light), lineWidth: 4.0 * u, cap: DashLineCap.butt)
    }
    for i in 0..<28 {
        let a = toDouble(i) * 2.40 + hashUnit(i, 7) * 0.15
        let v = dRem(t * 3.15 + hashUnit(i, 8), 1.0)
        let dx = dCos(a)
        let dy = dSin(a)
        let start = r * (0.55 + 0.57 * v * v)
        dbNeedle(c, p.x + dx * start, p.y + dy * start, dx, dy,
                 r * (0.65 + 1.88 * hashUnit(i, 10)), u * (1.3 + 6.8 * hashUnit(i, 14)),
                 withAlpha(i % 3 == 0 ? dbBlue : dbWhite, wave * dSin(v * DASH_PI) * (dy < -0.87 ? 0.06 : 1.0)))
    }
    // The blast grows into the foreground. Keep the far rim below the eyes.
    let lens = p.y + (sustain ? 0.21 : 0.17 * hit) * r
    c.drawRadialGradient(cx: p.x, cy: lens, radius: r * 2.2,
                         colors: [withAlpha(dbWhite, wave), rgba(255.0, 255.0, 255.0, wave),
                                  rgba(164.0, 252.0, 255.0, 0.91 * wave), rgba(13.0, 205.0, 255.0, 0.62 * wave),
                                  rgba(0.0, 114.0, 255.0, 0.0)],
                         locations: [0.0, 0.225, 0.316, 0.405, t < 0.22 ? 1.0 : 0.68])
    if sustain {
        // Short, bright plasma tongues race around the wave front.
        for j in 0..<9 {
            let a = toDouble(j) * 0.698 + 1.7 * t
            let b = a + 0.47 + hashUnit(j, 12) * 0.69
            let outer = r * (dSin(b) < -0.88 ? 0.70 : 0.95 + 0.18 * dSin(a * 6.0 + t * 7.1))
            let inner = r * (0.54 + 0.18 * hashUnit(j, 55))
            dbTaperedBolt(c, p.x + dCos(a) * inner, lens + dSin(a) * inner,
                          p.x + dCos(b) * outer, lens + dSin(b) * outer,
                          0.085 * r, j + floorInt(t * 15.0), wave * 0.80)
        }
    }
    // White filaments peel off the bright central core in short streaks.
    for i in 0..<19 {
        let a = toDouble(i) * 2.40 + 0.11 * dSin(t * 13.0 + toDouble(i))
        let dx = dCos(a)
        let dy = dSin(a)
        let phase = dRem(hashUnit(i, 37) + 3.0 * t, 1.0)
        let start = r * (0.30 + phase * 0.34)
        dbNeedle(c, p.x + dx * start, lens + dy * start, dx, dy,
                 r * (0.33 + 0.87 * hashUnit(i, 42)), r * 0.085,
                 rgba(255.0, 255.0, 255.0, wave * dSin(phase * DASH_PI)))
    }
    c.fillCircle(cx: p.x, cy: lens, radius: r * 0.445, color: rgba(255.0, 255.0, 255.0, wave))
}

private func dbEdgeSurge(_ c: DashCanvas, _ f: DBLayout, _ t: Double, _ alpha: Double) {
    let top = 0.0
    let bottom = f.bottom
    for i in 0..<4 {
        let inward = (i % 2 == 0 ? 1.0 : -1.0) * f.unit
        let horizontal = i < 2
        let x = i == 2 ? f.left : f.right
        let y = i == 0 ? top : bottom
        let h = (29.0 + 11.0 * dSin(t * 17.0 + toDouble(i))) * inward
        c.fillLinearGradient(rect: f.full, x1: x, y1: y, x2: x + (horizontal ? 0.0 : h), y2: y + (horizontal ? h : 0.0),
                             colors: [rgba(159.0, 251.0, 255.0, 0.64 * alpha),
                                      rgba(0.0, 156.0, 255.0, 0.24 * alpha), rgba(0.0, 94.0, 255.0, 0.0)],
                             locations: [0.0, 0.21, 1.0])
    }
}

// The pane remains fractured while the energy dies. Irregular connecting
// segments follow the same angular divisions as the radial stress lines.
private func dbShatterLens(_ c: DashCanvas, _ f: DBLayout, _ p: DashPoint, _ t: Double) {
    let u = f.unit
    let v = dClamp((t - 0.22) / 0.14, 0.0, 1.0)
    let cool = smoothstep(dClamp((t - 0.96) / 0.60, 0.0, 1.0))
    let reach = (0.56 + 0.44 * v) * (1.0 - 0.55 * cool)
    let pressure = (1.0 - cool) * (t < 0.36 ? 0.92 : 0.42)
    let cracks = DashPath()
    for i in 0..<15 {
        let a = toDouble(i) * 0.418879 + 0.21 * hashUnit(i, 9)
        let next = toDouble(i + 1) * 0.418879 + 0.21 * hashUnit((i+1)%15, 9)
        let dx = dCos(a) * u
        let dy = dSin(a) * u
        let len = (185.0 + 158.0 * hashUnit(i, 51)) * reach
        cracks.moveTo(p.x, p.y)
        for j in 1...7 {
            let seed = 13 * i + j
            let offset = (hashUnit(seed, 24) - 0.5) * 34.0
            let d = len * toDouble(j) / 7.0
            let x = p.x + dx * d - dy * offset
            let y = p.y + dy * d + dx * offset
            cracks.lineTo(x, y)
            if j == 3 || j == 5 {
                let fork = 36.0 * (hashUnit(seed, 37) > 0.5 ? 1.0 : -1.0)
                cracks.lineTo(x + dx * 16.0 - dy * fork, y + dy * 16.0 + dx * fork)
                cracks.lineTo(x + dx * 39.0 - dy * fork * 1.12, y + dy * 39.0 + dx * fork * 1.12)
                cracks.moveTo(x, y)
            }
        }
        for j in 0..<3 {
            if hashUnit(i, j + 1) < 0.65 {
                let center = 64.0 + 66.0 * toDouble(j)
                let a0 = (center + 39.0 * hashUnit(i, j+8)) * u * reach
                let a1 = (center + 39.0 * hashUnit((i+1)%15, j+8)) * u * reach
                let m = (a + next) * 0.5
                cracks.moveTo(p.x + a0 * dCos(a), p.y + a0 * dSin(a))
                cracks.lineTo(p.x + a0 * 0.96 * dCos(m), p.y + a0 * 0.96 * dSin(m))
                cracks.lineTo(p.x + a1 * dCos(next), p.y + a1 * dSin(next))
            }
        }
    }
    c.strokePath(path: cracks, color: rgba(0.0, 4.0, 14.0, 0.74 * pressure), lineWidth: (2.7 - cool) * u)
    c.save()
    c.translate(dx: 0.95 * u, dy: -0.8 * u)
    c.strokePath(path: cracks, color: withAlpha(mixColor(dbWhite, dbBlue, 0.27 + 0.64 * cool), pressure),
                 lineWidth: (1.47 - 0.48 * cool) * u)
    c.restore()
    if t < 0.63 {
        let flight = (t - 0.22) / 0.41
        for i in 0..<16 {
            let a = toDouble(i) * 2.4 + hashUnit(i, 7) * 0.36
            let d = u * (122.0 + flight * (339.0 + 280.0 * hashUnit(i, 18)))
            let x = p.x + dCos(a) * d
            let y = p.y + dSin(a) * d + 80.0 * u * flight * flight
            let size = u * (5.0 + 14.0 * hashUnit(i, 36)) * (1.0 - 0.54 * flight)
            let vx = size * dCos(a + 6.0 * flight)
            let vy = size * dSin(a + 6.0 * flight)
            dbGlow(c, x, y, size * 1.9, dbBlue, 0.41 * (1.0 - flight))
            let chip = DashPath()
            chip.moveTo(x - vx, y - vy)
            chip.lineTo(x - 0.42 * vy, y + 0.42 * vx)
            chip.lineTo(x + vx * 0.74, y + vy * 0.74)
            chip.lineTo(x + vy * 0.76, y - vx * 0.76)
            chip.close()
            c.fillPath(path: chip, color: rgba(0.0, 2.0, 10.0, 1.0 - flight))
            c.drawLine(x1: x - vx, y1: y - vy, x2: x - vy * 0.42, y2: y + vx * 0.42,
                       color: withAlpha(dbSilver, 1.0 - flight), width: u * 1.6)
        }
    }
}

// Three depths of rising billows. Each crescent has a sunless slate
// underside and a broken blue edge lit by the last of the discharge.
private func dbScorchedSmoke(_ c: DashCanvas, _ f: DBLayout, _ t: Double) {
    let u = f.unit
    let v = dClamp((t - 0.96) / 0.60, 0.0, 1.0)
    let part = smoothstep(dClamp((t - 1.33) / 0.23, 0.0, 1.0))
    let air = smoothstep(dClamp((t - 0.96) / 0.23, 0.0, 1.0)) * (1.0 - part)
    let positions = [-312.0, -196.0, 103.0, -53.0, -454.0, 251.0]
    for bank in 0..<6 {
        let side = bank % 2 == 0 ? 1.0 : -1.0
        let tall = bank == 2 || bank == 1
        let depth = bank == 3 ? 0.42 : (bank == 1 ? 0.67 : 1.0)
        for j in 0..<8 {
            let key = bank * 11 + j
            let k = toDouble(j)
            let drift = 19.0 * dSin(0.71 * k - 3.5 * v + toDouble(bank))
            let dx = positions[bank] + side * (drift + k * 13.0) + (bank % 3 == 2 ? 1.0 : -1.0) * 116.0 * part
            let x = f.actorX + dx * u * f.direction
            let y = f.footer.y - u * (17.0 + k * (tall ? 22.0 : 11.0) + 94.0 * v + 16.0 * hashUnit(key, 3))
            let r = u * (15.0 + 4.7 * k + 10.0 * hashUnit(key, 11)) * (0.80 + 0.52 * v)
            let light = air * depth * (0.88 - 0.022 * k)
            let shadow = mixColor(rgba(22.0, 35.0, 53.0), rgba(83.0, 108.0, 125.0), 0.48 * k / 7.0 + 0.33 * hashUnit(key, 47))
            c.drawRadialGradient(cx: x, cy: y, radius: r * 1.45,
                                 colors: [withAlpha(shadow, light), withAlpha(shadow, 0.48 * light), withAlpha(shadow, 0.0)],
                                 locations: [0.0, 0.33, 1.0])
            let w = r * side * (0.81 + 0.47 * hashUnit(key, 27))
            let crest = DashPath()
            let rise = r * (0.58 + 0.66 * hashUnit(key, 52))
            crest.moveTo(x - 0.79 * w, y + 1.44 * rise)
            crest.quadTo(x - 0.81 * w, y + 0.48 * rise, x - 0.4 * w, y + 0.21 * rise)
            crest.quadTo(x - 1.12 * w, y - 0.13 * rise, x - 0.63 * w, y - 0.65 * rise)
            crest.quadTo(x - 0.57 * w, y - 1.16 * rise, x + 0.05 * w, y - 0.88 * rise)
            crest.quadTo(x + 0.34 * w, y - 1.19 * rise, x + 0.71 * w, y - 0.84 * rise)
            crest.quadTo(x + w, y - 0.72 * rise, x + 0.89 * w, y - 0.34 * rise)
            crest.quadTo(x + 1.21 * w, y + 0.23 * rise, x + 0.22 * w, y + 0.45 * rise)
            crest.quadTo(x + 0.16 * w, y + 0.76 * rise, x - 0.30 * w, y + 0.83 * rise)
            crest.quadTo(x - 0.60 * w, y + 1.06 * rise, x - 0.79 * w, y + 1.44 * rise)
            crest.close()
            let ash = mixColor(shadow, rgba(133.0, 157.0, 180.0), 0.31 + 0.24 * hashUnit(key, 49))
            c.fillPath(path: crest, color: withAlpha(ash, 0.80 * light))
            let curl = DashPath()
            curl.moveTo(x - 0.8 * w, y + rise)
            curl.quadTo(x - 0.76 * w, y + 0.04 * rise, x + 0.09 * w, y + 0.03 * rise)
            curl.quadTo(x + 0.33 * w, y - 0.71 * rise, x + 0.89 * w, y - 0.34 * rise)
            curl.quadTo(x + 1.21 * w, y + 0.23 * rise, x + 0.22 * w, y + 0.45 * rise)
            curl.quadTo(x - 0.37 * w, y + 0.41 * rise, x - 0.80 * w, y + rise)
            curl.close()
            c.fillPath(path: curl, color: withAlpha(shadow, 0.78 * light))
            let lip = DashPath()
            lip.moveTo(x - 0.63 * w, y - 0.65 * rise)
            lip.quadTo(x - 0.57 * w, y - 1.16 * rise, x + 0.05 * w, y - 0.88 * rise)
            lip.quadTo(x - 0.34 * w, y - 0.86 * rise, x - 0.63 * w, y - 0.65 * rise)
            lip.close()
            c.fillPath(path: lip, color: rgba(171.0, 230.0, 245.0, 0.47 * light))
        }
    }
    for i in 0..<54 {
        let x = dLerp(f.left, f.right, hashUnit(i, 36)) + u * 26.0 * dSin(v * 3.1 + toDouble(i))
        let y = f.footer.y - u * (hashUnit(i, 8) * 211.0 + v * (48.0 + 101.0 * hashUnit(i, 64)))
        let light = i % 3 == 0 ? dbBlue : rgba(255.0, 133.0, 44.0)
        let size = u * (0.67 + 1.54 * hashUnit(i, 61))
        dbGlow(c, x, y, size * 4.0, light, 0.6 * air)
        dbNeedle(c, x, y, 0.45, -0.89, size * 3.3, size, withAlpha(light, air))
        c.fillCircle(cx: x, cy: y, radius: size * 0.65, color: withAlpha(dbWhite, air))
    }
}

private func dbCosmicNight(_ c: DashCanvas, _ f: DBLayout, _ t: Double, _ light: Double) {
    let u = f.unit
    let height = f.footer.y - f.top
    let w = f.right - f.left
    // The star band sweeps diagonally behind the open sky. Uneven clusters
    // and two temperature ranges keep the horizon and valley readable.
    for i in 0..<19 {
        let v = toDouble(i) / 18.0
        let x = f.left + v * w
        let y = f.top + height * (0.75 - 0.85 * v + 0.22 * hashUnit(i, 14))
        let color = i % 3 == 0 ? rgba(121.0, 93.0, 228.0) : rgba(68.0, 111.0, 221.0)
        dbGlow(c, x, y, u * (43.0 + 72.0 * hashUnit(i, 44)), color, light * 0.21)
    }
    for i in 0..<318 {
        let v = hashUnit(i, 17)
        let x = f.left + w * v
        let band = 0.85 - 0.85 * v + 0.125 * (hashUnit(i, 23) + hashUnit(i, 32) - 1.0)
        let y = f.top + height * (i < 132 ? hashUnit(i, 73) * 0.72 : band)
        let size = hashUnit(i, 59)
        let twinkle = light * (0.53 + 0.23 * size + 0.23 * dSin(1.61 * t + toDouble(i)))
        let color = i % 4 == 1 ? dbSilver : dbWhite
        if i % 19 == 0 {
            dbGlow(c, x, y, 9.0 * u, dbSilver, 0.62 * twinkle)
            dbGlint(c, x, y, u * (2.0 + 2.9 * size), withAlpha(dbWhite, twinkle))
        } else {
            c.fillCircle(cx: x, cy: y, radius: u * (0.40 + size * size * 1.05), color: withAlpha(color, twinkle))
        }
    }
}

private func dbSilverCut(_ c: DashCanvas, _ f: DBLayout, _ a: Double) {
    for i in 0..<3 {
        let k = toDouble(i) - 1.0
        let x = f.actorX + k * f.unit * (1.0 + 1.0 * a)
        let width = i == 1 ? 2.0 : 0.85
        c.drawLine(x1: x, y1: f.nav.maxY + 4.0 * f.unit, x2: x, y2: f.actorY + 128.0 * f.unit,
                   color: withAlpha(dbSilver, 0.51 * a), width: (width + 4.0) * f.unit)
        c.drawLine(x1: x, y1: f.nav.maxY + 4.0 * f.unit, x2: x, y2: f.actorY + 128.0 * f.unit,
                   color: withAlpha(dbWhite, a), width: width * f.unit)
    }
}
