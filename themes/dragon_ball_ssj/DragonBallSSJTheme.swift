// @ninebot-theme
// id: dragon_ball_ssj
// version: 1.0.0
// minAppVersion: 1.6.8
// name: 七龙珠·超赛
// shortTag: 超赛觉醒
// subtitle: 黑发蓄力，金焰升腾，雷光破空
// author: SilenceXSJ
// authorUrl: https://github.com/SilenceXSJ
// license: UNLICENSED
// appearance: dark
// brands: all
// screens: all
// tags: racing, navigation
// entry: drawDragonBallSSJTheme
// nitroEntry: drawDragonBallSSJNitro
// reactive: true
// navigation: true
// mapBackdrop: true
// continuousDynamic: true
// fullScreenMap: false
// requiresNinebotBLE: false
// usesGear: false
// nitroOpaqueTakeover: false
// customWallpaper: false

private let ssjNight = rgba(4.0, 9.0, 23.0)
private let ssjWhite = rgba(255.0, 253.0, 245.0)
private let ssjFog = rgba(189.0, 212.0, 240.0)
private let ssjAmber = rgba(255.0, 188.0, 49.0)
private let ssjGold = rgba(255.0, 226.0, 104.0)
private let ssjIce = rgba(83.0, 219.0, 255.0)
private let ssjMint = rgba(63.0, 255.0, 176.0)
private let ssjPalette = DashThemePalette(
    isDark: true, bgPrimary: ssjNight, surfaceFill: ssjNight, surfaceStroke: ssjFog,
    trackFill: rgba(49.0, 69.0, 96.0), textPrimary: ssjWhite, textSecondary: ssjFog,
    textMuted: ssjFog, accentPrimary: ssjIce, accentSecondary: ssjGold,
    accentWarn: rgba(255.0, 142.0, 35.0), accentDanger: rgba(255.0, 65.0, 63.0), accentRegen: ssjMint
)

// All x offsets are measured from the speed side. Only positions mirror.
private struct DBSSJLayout {
    let full: DashRect
    let work: DashRect
    let home: Double
    let sign: Double
    let unit: Double
    let charScale: Double
    let actorX: Double
    let sole: Double
    let lane: Double
    let safeBottom: Double
    let footerH: Double
    let footerY: Double
    let dividerY: Double
    let meterY: Double
    let barLeft: Double
    let barRight: Double
    let arcLeft: Double
    let arcRight: Double
}

private func ssjLayout(_ sp: DashScreenProfile) -> DBSSJLayout {
    // The 6.2-inch host projects an 848 x 432 active viewport into the physical screen.
    let zeehoViewport = sp.id == "zeeho_6.2inch"
    var edge = 0.0
    if zeehoViewport && sp.width > 848.0 {
        edge = dMax(0.0, (sp.width - sp.height * 848.0 / 432.0) * 0.5)
    }
    let x0 = sp.leftInset + edge
    let x1 = sp.width - sp.rightInset - edge
    let y0 = sp.topInset
    var bottomReserve = dClamp(sp.height * 0.072, 24.0, 56.0)
    let panel43 = sp.id == "4.3inch"
    let panel5 = sp.id == "5inch"
    if panel43 {
        bottomReserve = 0.0
    } else if panel5 {
        bottomReserve = 26.0
    } else if sp.id == "7inch" {
        bottomReserve = 38.0
    } else if zeehoViewport {
        // Some hosts represent the active height with a cropped top inset.
        bottomReserve = (sp.height - y0) * 0.075
    } else if sp.id == "zeeho_ae3" {
        bottomReserve = 50.0
    } else if sp.id == "wide_sidebar" {
        bottomReserve = 28.0
    } else if sp.bottomInset > 0.5 {
        bottomReserve = dClamp(sp.height * 0.025, 10.0, 16.0)
    }
    let safeBottom = sp.height - sp.bottomInset - bottomReserve
    let h = dMax(160.0, safeBottom - y0)
    let w = x1 - x0
    let u = dMin(h / 402.0, w / 820.0)
    let mirror = sp.floatingAnchor == KeepoutAnchor.topLeft
    let home = mirror ? x1 : x0
    let sign = mirror ? -1.0 : 1.0
    let center = w * 0.50
    let actorX = home + sign * center
    var arcRight = x1 - 26.0 * u
    var barRight = panel5 ? 608.0 : x1 - 22.0 * u
    if let box = sp.floatingKeepout {
        if sp.floatingAnchor == KeepoutAnchor.bottomRight {
            arcRight = box.minX - 22.0 * u
            barRight = arcRight
        }
    }
    let m = computeScaleMetrics(screen: sp)
    let footerPt = zeehoViewport ? 20.5 * (sp.height - y0) / 480.0 : mSp(m, 20.5)
    // On the 5" panel keep the readouts left of the temporary cruise toast.
    // The meter stays full width above the toast. Only the footer is shorter.
    let footerH = panel43 ? 35.0 : dMax(28.0 * u, footerPt * (panel5 ? 2.14 : 1.42))
    let dividerY = panel43 ? 235.0 : safeBottom - footerH - 3.5 * u
    let meterY = dividerY - (panel43 ? 21.0 : 19.0) * u
    let work = DashRect(x: x0, y: y0, width: w, height: h)
    let full = DashRect(x: 0.0, y: 0.0, width: sp.width, height: sp.height)
    return DBSSJLayout(full: full, work: work, home: home, sign: sign, unit: u,
                       charScale: 0.93 * u, actorX: actorX, sole: meterY - 24.0 * u,
                       lane: center - 86.0 * u, safeBottom: safeBottom,
                       footerH: footerH, footerY: safeBottom - footerH * 0.5, dividerY: dividerY, meterY: meterY,
                       barLeft: panel43 ? 8.0 : x0 + 22.0 * u, barRight: barRight,
                       arcLeft: 2.0 * actorX - arcRight, arcRight: arcRight)
}

// FluxVM instantiates one program for all views. Preserve the bus per renderer
// using the six writable, otherwise unused rheostat channels. Read them BEFORE
// beginReactiveThemeFrame updates them. No global clock or shared pose state.
private struct DBSSJAnimBus {
    let tier: Int
    let dwell: Double
    let age: Double
    let phase: Double
    let charge: Double
    let stopped: Double
}

private func ssjRead(_ fx: ReactiveThemeState) -> DBSSJAnimBus {
    return DBSSJAnimBus(tier: fx.rheoActiveTier - 1, dwell: fx.rheoPeakHoldSec,
                        age: fx.rheoW1, phase: fx.rheoW2, charge: fx.rheoW3, stopped: fx.rheoSliderPos)
}

// The first qualifying sample starts the clock at zero. Do not credit
// the unknown interval immediately before it toward a sustained threshold.
private func ssjDuration(_ previous: Double, _ active: Bool, _ dt: Double) -> Double {
    if !active {
        return -1.0
    }
    return previous < 0.0 ? 0.0 : previous + dt
}

private func ssjStep(_ ctx: DashThemeContext, _ prev: DBSSJAnimBus) -> DBSSJAnimBus {
    let fx = ctx.fx
    let dt = fx.dt
    let speed = dMax(0.0, ctx.s.speedKmh)
    let scale = dMax(25.0, ctx.s.maxScaleKmh)
    let ratio = dMin(1.0, speed / scale)
    let moving = speed >= 2.0
    let first = speed >= scale * 0.16
    let second = speed >= scale * 0.88
    var tier = prev.tier
    var hold = prev.dwell
    var age = dMin(9.0, prev.age + dt)
    var phase = dRem(prev.phase + dt * (1.0 + 0.46 * ratio), 120.0)
    var charge = prev.charge
    var stopped = dMin(4.0, ssjDuration(prev.stopped, !moving, dt))
    if fx.didSnap {
        tier = second ? 2 : (first ? 1 : 0)
        hold = -1.0
        age = 9.0
        phase = 0.0
        charge = first ? 1.0 : (moving ? 0.69 : 0.0)
        stopped = moving ? -1.0 : 4.0
    } else if tier == 0 {
        // Two single exposures during the approach. Limit slew so a hard
        // launch still traverses both pulses in the half-second dwell.
        let target = dClamp((speed - 2.0) / (scale * 0.16 - 2.0), 0.0, 1.0)
        let ramp = dMin(1.0, charge + dt * 2.0)
        var next = dMin(ramp, dMax(charge + dt * 0.28, target))
        // Retain one exposure when a long frame would skip a whole flash.
        if charge < 0.24 && next > 0.40 {
            next = 0.32
        } else if charge < 0.61 && next > 0.77 {
            next = 0.69
        }
        charge = moving ? next : 0.0
        hold = ssjDuration(hold, first, dt)
        if hold >= 0.499999 {
            tier = 1
            age = 0.0
            hold = -1.0
            charge = 1.0
        }
    } else if tier == 1 {
        hold = ssjDuration(hold, second, dt)
        if stopped >= 2.999999 {
            tier = 0
            charge = 0.0
            age = 9.0
            hold = -1.0
        } else if hold >= 0.499999 && age >= 0.8 {
            tier = 2
            age = 0.0
            hold = -1.0
        }
    } else {
        hold = ssjDuration(hold, speed < scale * 0.74, dt)
        if hold >= 1.499999 {
            tier = 1
            // Negative ages play the downshift bridge without re-igniting.
            age = -0.72
            hold = -1.0
        }
    }
    if prev.age < 0.0 && age >= 0.0 && tier == 1 {
        age = 9.0
    }
    fx.rheoActiveTier = tier + 1
    fx.rheoPeakHoldSec = hold
    fx.rheoW1 = age
    fx.rheoW2 = phase
    fx.rheoW3 = charge
    fx.rheoSliderPos = stopped
    return DBSSJAnimBus(tier: tier, dwell: hold, age: age, phase: phase, charge: charge, stopped: stopped)
}

private func ssjPulse(_ q: Double) -> Double {
    let p = dMin(dAbs(q - 0.32), dAbs(q - 0.69))
    return 1.0 - smoothstep((p - 0.038) / 0.086)
}

private func ssjCoil(_ ctx: DashThemeContext, _ b: DBSSJAnimBus) -> Double {
    if b.tier != 1 || b.age < 0.8 || ctx.fx.didSnap {
        return 0.0
    }
    return smoothstep((ctx.s.speedKmh / dMax(25.0, ctx.s.maxScaleKmh) - 0.76) / 0.11)
}

// 0..15 base, 16..31 SSJ1, 32..47 SSJ2. All pose changes are cuts on
// registered cels. Blending two faces leaves ghosts in the encoder.
private func ssjPose(_ b: DBSSJAnimBus, _ coil: Double) -> Int {
    let t = b.phase
    if b.tier == 0 {
        if b.charge == 0.0 {
            let blink = dRem(t, 5.0)
            if blink > 3.78 && blink < 4.02 {
                return dAbs(blink - 3.90) < 0.065 ? 7 : 6
            }
            return floorInt(t * 3.0) % 6
        }
        if ssjPulse(b.charge) > 0.48 {
            return b.charge < 0.5 ? 12 : 13
        }
        if b.charge > 0.84 {
            return 14 + floorInt(t * 6.0) % 2
        }
        return 8 + floorInt(t * 4.0) % 4
    }
    if b.tier == 1 {
        if b.age < -0.50 {
            return b.age < -0.61 ? 46 : 47
        }
        if b.age < 0.0 {
            return 28 + iClamp(floorInt((b.age + 0.5) * 6.0), 0, 2)
        }
        if b.stopped > 2.1 {
            return 28 + iClamp(floorInt((b.stopped - 2.1) * 4.5), 0, 3)
        }
        if b.age < 0.8 {
            return 16 + iClamp(floorInt(b.age * 5.0), 0, 3)
        }
        if coil > 0.06 {
            return 24 + iClamp(floorInt(coil * 4.0), 0, 3)
        }
        return 20 + floorInt(t * 2.0) % 4
    }
    if b.age < 0.13 {
        return b.age < 0.065 ? 44 : 45
    }
    if b.age < 0.80 {
        return 32 + iClamp(floorInt((b.age - 0.13) * 6.0), 0, 3)
    }
    return 36 + floorInt(t * 6.0) % 8
}

private func ssjCell(_ c: DashCanvas, _ name: String, _ index: Int, _ columns: Int, _ rows: Int,
                     _ x: Double, _ y: Double, _ w: Double, _ h: Double, _ alpha: Double) {
    let ax = (toDouble(index % columns) + 0.5) / toDouble(columns)
    let ay = (toDouble(index / columns) + 0.5) / toDouble(rows)
    c.save()
    c.clipRect(rect: DashRect(x: x - w * 0.5, y: y - h * 0.5, width: w, height: h))
    c.drawImage(name: name, cx: x, cy: y, width: w * toDouble(columns), height: h * toDouble(rows),
                anchorX: ax, anchorY: ay, alpha: alpha)
    c.restore()
}

private func ssjGlow(_ c: DashCanvas, _ x: Double, _ y: Double, _ r: Double, _ tint: DashColor, _ a: Double) {
    c.drawRadialGlow(cx: x, cy: y, radius: r, innerColor: withAlpha(tint, a), outerColor: withAlpha(tint, 0.0))
}

private func ssjSky(_ c: DashCanvas, _ f: DBSSJLayout, _ phase: Double) {
    let r = f.full
    let zeehoViewport = c.screen.id == "zeeho_6.2inch"
    var scale = dMax(r.width / 1024.0, r.height / 576.0)
    if zeehoViewport && r.width <= 848.0 {
        // Match the physical-canvas overscan when the host scales this
        // logical viewport into the centre of the 1024 x 480 surface.
        scale = dMax(scale, (r.height - f.work.minY) / 480.0)
    }
    // Keep the basalt floor under the boots while covering both screen edges.
    scale = dMax(scale, dMax(f.sole / (0.788 * 576.0), (r.height - f.sole) / (0.212 * 576.0)))
    let h = 576.0 * scale
    let top = f.sole - 0.788 * h
    c.drawImage(name: "bg_basalt", cx: r.midX, cy: top + h * 0.5, width: 1024.0 * scale, height: h)
    let shade = 0.48 + 0.04 * dSin(phase * DASH_PI)
    let shadeLeft = zeehoViewport ? f.work.minX : r.minX
    let shadeRight = zeehoViewport ? f.work.maxX : r.maxX
    c.fillLinearGradient(rect: r, x1: shadeLeft, y1: 0.0, x2: shadeRight, y2: 0.0,
                         colors: [withAlpha(ssjNight, shade), withAlpha(ssjNight, 0.04), withAlpha(ssjNight, shade)],
                         locations: [0.0, 0.54, 1.0])
    let shadeTop = f.sole - 48.0 * f.unit
    let footerTop = (f.safeBottom - f.footerH - shadeTop) / (r.maxY - shadeTop)
    c.fillLinearGradient(rect: r, x1: 0.0, y1: shadeTop, x2: 0.0, y2: r.maxY,
                         colors: [withAlpha(ssjNight, 0.0), withAlpha(ssjNight, 0.94), withAlpha(ssjNight, 0.98)],
                         locations: [0.0, footerTop, 1.0])
}

private func ssjGround(_ c: DashCanvas, _ f: DBSSJLayout, _ force: Double, _ shock: Double) {
    let u = f.charScale
    c.save()
    c.translate(dx: f.actorX, dy: f.sole)
    c.scale(sx: u, sy: u)
    c.save()
    c.scale(sx: 1.0, sy: 0.10)
    ssjGlow(c, 0.0, 0.0, 151.0, ssjAmber, force * 0.63)
    ssjGlow(c, -48.0, 0.0, 43.0, ssjNight, 0.96)
    ssjGlow(c, 48.0, 0.0, 43.0, ssjNight, 0.96)
    c.restore()
    if force > 0.01 {
        let cracks = DashPath()
        for i in 0..<6 {
            let sign = i % 2 == 0 ? -1.0 : 1.0
            let reach = sign * force
            let y = toDouble(i / 2) * 7.0 - 7.0
            let x = sign * 48.0
            let dy = y + hashUnit(i, 21) * 4.0
            cracks.moveTo(x, -1.5)
            cracks.lineTo(x + 19.0 * reach, dy * force)
            cracks.lineTo(x + 31.0 * reach, (dy - 2.6) * force)
            cracks.lineTo(x + 58.0 * reach, (dy * 1.4 + 1.4) * force)
            cracks.lineTo(x + (66.0 + 37.0 * hashUnit(i, 33)) * reach, (dy * 1.6 - 0.6) * force)
            cracks.moveTo(x + 31.0 * reach, (dy - 2.6) * force)
            cracks.lineTo(x + 24.0 * reach, (dy * 1.38 - 4.5) * force)
        }
        c.strokePath(path: cracks, color: withAlpha(ssjGold, 0.62 * force), lineWidth: 2.6)
        c.translate(dx: 0.0, dy: 0.52)
        c.strokePath(path: cracks, color: withAlpha(ssjNight, force), lineWidth: 1.8)
    }
    if shock >= 0.0 && shock < 1.0 {
        let radius = 44.0 + 139.0 * shock * (2.0 - shock)
        let fade = 1.0 - smoothstep((shock - 0.26) / 0.74)
        let ring = DashPath()
        for j in 0...48 {
            let a = toDouble(j) * DASH_PI / 24.0
            let x = radius * dCos(a)
            let y = radius * 0.078 * dSin(a) - 4.0 + 1.2 * dSin(13.0 * a)
            if j == 0 {
                ring.moveTo(x, y)
            } else {
                ring.lineTo(x, y)
            }
            if j % 2 == 0 {
                let size = 1.0 + dSin(shock * DASH_PI) * (1.0 + 3.2 * hashUnit(j, 9))
                c.fillCircle(cx: x, cy: y - size, radius: size, color: rgba(241.0, 164.0, 92.0, 0.57 * fade))
            }
        }
        c.strokePath(path: ring, color: rgba(255.0, 178.0, 91.0, 0.53 * fade), lineWidth: 6.0)
        c.strokePath(path: ring, color: withAlpha(ssjWhite, 0.95 * fade), lineWidth: 1.6)
    }
    c.restore()
}

private func ssjAir(_ c: DashCanvas, _ f: DBSSJLayout, _ t: Double, _ lift: Double, _ heat: Double) {
    let u = f.charScale
    for i in 0..<12 {
        let side = i % 2 == 0 ? -1.0 : 1.0
        let k = hashUnit(i, 11)
        let p = toDouble(i) * 4.0 + t * DASH_PI
        let x = f.actorX + side * u * (86.0 + 61.0 * k + lift * 3.4 * dSin(p))
        let rise = 26.0 + 151.0 * hashUnit(i, 29) + 4.2 * dCos(p)
        let y = f.sole - (4.0 + rise * lift) * u
        let size = (5.2 + 6.0 * hashUnit(i, 7)) * u
        ssjCell(c, "db_rocks", i % 4, 2, 2, x, y, size, size, lift)
    }
    if heat > 0.01 {
        let flecks = DashPath()
        for i in 0..<20 {
            let side = i % 2 == 0 ? -1.0 : 1.0
            let p = dRem(t * 0.5 + hashUnit(i, 73), 1.0)
            let y = f.sole - u * (14.0 + 342.0 * p)
            let x = f.actorX + side * u * (79.0 + 54.0 * hashUnit(i, 39) + p * 16.0)
            let h = (2.8 + 5.5 * hashUnit(i, 5)) * u * dSin(p * DASH_PI)
            flecks.moveTo(x, y)
            flecks.lineTo(x + h * 0.19 * side, y - h)
        }
        c.strokePath(path: flecks, color: withAlpha(ssjGold, heat * 0.93), lineWidth: mLine(computeScaleMetrics(screen: c.screen), 1.45))
    }
}

// Angular branches track the shoulder, belt and shin. Keep a narrow white
// core over a slightly wider cyan conductor, including on compact screens.
private func ssjBolt(_ c: DashCanvas, _ x: Double, _ y: Double, _ dx: Double, _ dy: Double,
                     _ seed: Int, _ u: Double, _ alpha: Double) {
    let p = DashPath()
    let bend = (0.85 + 0.35 * hashUnit(seed, 29)) * u
    let side = dx < 0.0 ? -1.0 : 1.0
    let a = x + dx * 0.38
    let b = y + dy * 0.38 + bend * 5.0
    p.moveTo(x, y)
    p.lineTo(x + dx * 0.17, y + dy * 0.17 - 7.0 * bend)
    p.lineTo(x + dx * 0.21, y + dy * 0.21 + 1.0 * bend)
    p.lineTo(a, b)
    p.lineTo(a + 7.0 * side * bend, b + 10.0 * bend)
    p.lineTo(x + dx * 0.69, y + dy * 0.69 - 8.0 * bend)
    p.lineTo(x + dx * 0.72, y + dy * 0.72 + 2.0 * bend)
    p.lineTo(x + dx, y + dy)
    p.moveTo(a, b)
    p.lineTo(a - 4.0 * side * bend, b - 10.0 * bend)
    p.lineTo(a + 2.0 * side * bend, b - 14.0 * bend)
    p.lineTo(a - 6.0 * side * bend, b - 25.0 * bend)
    c.strokePath(path: p, color: rgba(30.0, 158.0, 255.0, 0.27 * alpha), lineWidth: 5.2 * u)
    c.strokePath(path: p, color: rgba(11.0, 202.0, 255.0, alpha), lineWidth: dMax(2.25, 3.1 * u))
    c.strokePath(path: p, color: withAlpha(ssjWhite, alpha), lineWidth: dMax(1.1, 1.5 * u))
}

private func ssjLightning(_ c: DashCanvas, _ f: DBSSJLayout, _ t: Double, _ boost: Double) {
    let packet = floorInt(t * 2.5)
    let flip = packet % 2 == 0 ? 1.0 : -1.0
    let count = 1 + (packet + 1) % 3
    let u = f.charScale
    for i in 0..<count {
        let side = i == 1 ? flip : -flip
        let seed = 11 * packet + i
        let level = i == 0 ? 226.0 : (i == 1 ? 161.0 : 55.0)
        let x = f.actorX + side * (34.0 + 15.0 * hashUnit(seed, 4)) * u
        let y = f.sole - (level + 14.0 * hashUnit(seed, 3)) * u
        let dx = side * (75.0 + 19.0 * hashUnit(seed, 9)) * u
        let dy = (i == 0 ? -52.0 : (i == 1 ? -32.0 : 27.0)) * u
        ssjBolt(c, x, y, dx, dy, seed, u, 0.92 + 0.08 * boost)
    }
}

private func ssjScene(_ c: DashCanvas, _ f: DBSSJLayout, _ ctx: DashThemeContext, _ b: DBSSJAnimBus) {
    let u = f.charScale
    let coil = ssjCoil(ctx, b)
    let t = b.phase
    let q = b.charge
    let flash = b.tier == 0 ? ssjPulse(q) : 0.0
    let shock = b.tier == 0 ? 2.0 : b.age / 0.8
    let hit = shock >= 0.0 ? 1.0 - smoothstep(shock * 1.65) : 0.0
    let release = 1.0 - smoothstep((b.stopped - 2.12) / 0.83)
    let energy = b.tier == 0 ? flash : release
    let force = smoothstep(q * 1.6) * release
    let overdrive = ctx.fx.nitroMix
    let fierce = b.tier == 2
    let frame = ssjPose(b, coil)
    ssjSky(c, f, t)
    ssjGround(c, f, force, shock)
    if energy > 0.005 || overdrive > 0.005 {
        let glow = dMax(energy, overdrive)
        let swell = 1.0 + hit * 0.12 + overdrive * 0.08
        let width = u * (361.0 - coil * 47.0) * swell
        let cycle = floorInt(t * 6.0) % 6
        let flame = fierce ? 1.0 : overdrive
        let y = f.sole - 179.0 * u
        ssjGlow(c, f.actorX, y, 220.0 * u, ssjAmber, glow * (0.20 + hit * 0.55))
        if flame < 0.995 {
            ssjCell(c, "aura_ssj1", cycle, 6, 1, f.actorX, y, width, 362.7 * u, energy * (1.0 - flame))
        }
        if flame > 0.005 {
            ssjCell(c, "aura_ssj2", cycle, 6, 1, f.actorX, y, width, 362.7 * u, flame)
        }
    }
    if force > 0.01 {
        ssjAir(c, f, t, force, energy)
    }
    let sheet = frame < 16 ? "goku_base" : (frame < 32 ? "goku_ssj1" : "goku_ssj2")
    ssjCell(c, sheet, frame % 16, 8, 2, f.actorX, f.sole - 166.0 * u, 208.0 * u, 352.0 * u, 1.0)
    if fierce && overdrive < 0.5 {
        ssjLightning(c, f, t, hit)
    }
}

// The viewport uses the host's projected route. A single shared transform
// keeps the map tile, past track, next turn and destination registered.
private func ssjTrack(_ c: DashCanvas, _ points: [NavigationMapPoint], _ ahead: Bool, _ zoom: Double, _ alpha: Double) {
    let count = points.count
    if count < 2 {
        return
    }
    let path = DashPath()
    let n = iMin(count, ahead ? 96 : 28)
    let start = ahead ? 0 : count - n
    let first = points[start]
    path.moveTo(first.x * zoom, first.y * zoom)
    for i in 1..<n {
        let point = points[start + i]
        path.lineTo(point.x * zoom, point.y * zoom)
    }
    if ahead {
        c.strokePath(path: path, color: rgba(1.0, 45.0, 38.0, alpha), lineWidth: 12.0, cap: DashLineCap.round, join: DashLineJoin.round)
        c.strokePath(path: path, color: rgba(250.0, 255.0, 192.0, alpha), lineWidth: 6.0, cap: DashLineCap.round, join: DashLineJoin.round)
    } else {
        c.strokePath(path: path, color: rgba(224.0, 255.0, 218.0, 0.72 * alpha), lineWidth: 4.0, cap: DashLineCap.round, join: DashLineJoin.round, dash: [6.0, 9.0])
    }
}

private func ssjRadarGridPath() -> DashPath {
    let grid = DashPath()
    for i in 0..<9 {
        let v = toDouble(i - 4) * 20.0
        grid.moveTo(-94.0, v)
        grid.lineTo(94.0, v)
        grid.moveTo(v, -94.0)
        grid.lineTo(v, 94.0)
    }
    return grid
}

private let ssjRadarGrid = ssjRadarGridPath()

private func ssjRadarFace(_ c: DashCanvas, _ ctx: DashThemeContext, _ a: Double, _ route: Bool) {
    let nav = ctx.effectiveNav
    let tx = dAbs(nav.nextTurnX)
    let ty = dAbs(nav.nextTurnY)
    let reach = dMax(tx, ty) + 0.42 * dMin(tx, ty)
    let zoom = nav.hasNextTurnPoint ? dMin(1.8, 70.0 / dMax(1.0, reach)) : 0.85
    let bezel = rgba(204.0, 222.0, 231.0, a)
    let shade = rgba(66.0, 85.0, 105.0, a)
    // Machined plunger, light upper lip and recessed green phosphor face.
    c.fillRect(rect: DashRect(x: -11.0, y: -121.0, width: 22.0, height: 20.0), color: shade)
    c.fillRect(rect: DashRect(x: -7.0, y: -121.0, width: 10.0, height: 18.0), color: bezel)
    c.drawLine(x1: -14.0, y1: -122.0, x2: 14.0, y2: -122.0, color: shade, width: 10.0, cap: DashLineCap.round)
    c.drawLine(x1: -14.0, y1: -124.0, x2: 14.0, y2: -124.0, color: withAlpha(ssjWhite, a), width: 6.0, cap: DashLineCap.round)
    c.fillCircle(cx: 0.0, cy: 1.0, radius: 111.0, color: withAlpha(ssjNight, a))
    c.fillCircle(cx: 0.0, cy: 1.0, radius: 108.0, color: shade)
    c.fillCircle(cx: 0.0, cy: -2.0, radius: 106.0, color: bezel)
    c.drawArc(cx: 0.0, cy: -2.0, radius: 102.0, startDeg: 195.0, endDeg: 316.0, color: withAlpha(ssjWhite, a), lineWidth: 6.0, cap: DashLineCap.round)
    c.fillCircle(cx: 0.0, cy: 0.0, radius: 96.0, color: rgba(6.0, 46.0, 46.0, a))
    let disc = DashPath()
    disc.addRoundedRect(DashRect(x: -91.0, y: -91.0, width: 182.0, height: 182.0), 91.0)
    c.save()
    c.clipPath(path: disc, evenOdd: false)
    c.drawRadialGradient(cx: 0.0, cy: 0.0, radius: 92.0,
                         colors: [rgba(85.0, 229.0, 110.0, a), rgba(22.0, 175.0, 90.0, a), rgba(0.0, 98.0, 66.0, a)],
                         locations: [0.0, 0.76, 1.0])
    if route && nav.hasMapBackdrop {
        let tile = dMax(256.0, nav.mapBackdropTilePx)
        let size = tile * dMax(0.25, nav.mapBackdropScale) * zoom
        let heading = nav.isNorthUp ? 0.0 : nav.mapHeadingDeg
        c.drawImage(name: "__nav_map_backdrop", cx: 0.0, cy: 0.0, width: size, height: size,
                    anchorX: 0.5 + nav.mapBackdropOffsetX / tile, anchorY: 0.5 + nav.mapBackdropOffsetY / tile,
                    rotationDeg: -heading, alpha: 0.56 * a)
    }
    c.strokePath(path: ssjRadarGrid, color: rgba(0.0, 62.0, 38.0, 0.61 * a), lineWidth: 1.9)
    let angle = dRem(ctx.now, 5.0) * DASH_PI * 0.4
    let dx = 93.0 * dCos(angle)
    let dy = 93.0 * dSin(angle)
    let sweep = DashPath()
    sweep.moveTo(0.0, 0.0)
    sweep.lineTo(dx, dy)
    sweep.lineTo(dx + dy * 0.68, dy - dx * 0.68)
    sweep.close()
    c.fillPath(path: sweep, color: rgba(203.0, 255.0, 99.0, 0.19 * a))
    c.drawLine(x1: 0.0, y1: 0.0, x2: dx, y2: dy, color: rgba(210.0, 255.0, 145.0, 0.68 * a), width: 2.2)
    if route {
        ssjTrack(c, nav.passedPoints, false, zoom, a)
        ssjTrack(c, nav.upcomingPoints, true, zoom, a)
        if nav.hasDestPoint {
            let x = nav.destX * zoom
            let y = nav.destY * zoom
            c.fillCircle(cx: x, cy: y, radius: 9.0, color: withAlpha(ssjNight, a))
            c.drawArc(cx: x, cy: y, radius: 6.0, startDeg: 0.0, endDeg: 360.0, color: withAlpha(ssjWhite, a), lineWidth: 3.0, cap: DashLineCap.round)
        }
        if nav.hasNextTurnPoint {
            let x = nav.nextTurnX * zoom
            let y = nav.nextTurnY * zoom
            c.fillCircle(cx: x, cy: y, radius: 16.0 + 3.0 * dSin(angle * 4.0), color: rgba(255.0, 235.0, 80.0, 0.38 * a))
            c.fillCircle(cx: x, cy: y, radius: 11.0, color: rgba(72.0, 65.0, 8.0, a))
            c.fillCircle(cx: x, cy: y, radius: 8.2, color: withAlpha(ssjGold, a))
        }
        let heading = nav.isNorthUp ? nav.riderHeadingDeg * DASH_PI / 180.0 : 0.0
        let ux = dSin(heading)
        let uy = -dCos(heading)
        let ship = DashPath()
        ship.moveTo(ux * 17.0, uy * 17.0)
        ship.lineTo(-ux * 12.0 - uy * 12.0, -uy * 12.0 + ux * 12.0)
        ship.lineTo(-ux * 6.0, -uy * 6.0)
        ship.lineTo(-ux * 12.0 + uy * 12.0, -uy * 12.0 - ux * 12.0)
        ship.close()
        c.strokePath(path: ship, color: withAlpha(ssjNight, a), lineWidth: 8.0, cap: DashLineCap.round, join: DashLineJoin.round)
        c.fillPath(path: ship, color: withAlpha(ssjWhite, a))
    } else if nav.status == NavigationStatus.navigating || nav.status == NavigationStatus.arrived {
        let action = nav.status == NavigationStatus.arrived ? NavigationManeuver.arrive : nav.maneuver
        drawNavTurnGlyph(canvas: c, cx: 0.0, cy: 0.0, scale: 4.2, maneuver: action, color: withAlpha(ssjNight, a))
    }
    c.restore()
}

private func ssjRadar(_ c: DashCanvas, _ ctx: DashThemeContext, _ a: Double) {
    let nav = ctx.effectiveNav
    let active = nav.status == NavigationStatus.navigating
    // At the turn the rider and target would merge. Switch to the host's
    // large maneuver glyph instead of moving either point off the route.
    let near = nav.hasNextTurnPoint && nav.nextTurnX * nav.nextTurnX + nav.nextTurnY * nav.nextTurnY < 484.0
    let route = active && !nav.simpleMode && !near && (nav.upcomingPoints.count > 1 || nav.hasMapBackdrop || nav.hasNextTurnPoint)
    ssjRadarFace(c, ctx, a, route)
    var title = navFormatLargeTurnDist(nav.nextTurnDistanceMeters)
    var road = nav.nextRoadName.isEmpty ? navManeuverActionLabel(nav.maneuver) : nav.nextRoadName
    if !active {
        title = nav.status == NavigationStatus.arrived ? "已到达" : (nav.status == NavigationStatus.rerouting ? "偏航重算" : "规划中")
        road = nav.destinationName
    }
    let white = withAlpha(ssjWhite, a)
    let mint = withAlpha(ssjMint, a)
    let size = dMin(46.0, (route ? 146.0 : 206.0) / (0.72 * toDouble(strLen(title)) + 0.36))
    if route {
        drawNavTurnGlyph(canvas: c, cx: -82.0, cy: -192.0, scale: 1.85, maneuver: nav.maneuver, color: mint)
    }
    ssjText(c, title, route ? 26.0 : 0.0, -192.0, size, white)
    if !road.isEmpty {
        ssjText(c, truncateLabel(road, 8), 0.0, -149.0, 25.0, white)
    }
    if active {
        let distance = "余" + navFormatRemainingDist(nav.remainingDistanceMeters)
        let eta = navFormatRemainingTime(nav.remainingDurationSeconds)
        let pt = dMin(23.0, 210.0 / (toDouble(strLen(distance)) * 0.67 + toDouble(strLen(eta)) * 0.84 + 0.9))
        if pt < 20.0 {
            ssjText(c, distance, 0.0, 130.0, 23.0, white)
            ssjText(c, eta, 0.0, 158.0, 22.0, mint)
        } else {
            ssjText(c, distance, -52.0, 137.0, pt, white)
            ssjText(c, eta, 62.0, 137.0, pt, mint)
        }
    }
}

// The navigation gate and hero share the same animated boundary. A partially
// visible viewport must not cover the first digit, even on a 480 px display.
private func ssjHero(_ c: DashCanvas, _ f: DBSSJLayout, _ ctx: DashThemeContext) {
    let m = ctx.metrics
    let stage = resolveResponsiveStage(ctx: ctx, policy: UpperLayoutPolicy.expandHeroWhenNoNav)
    let nav = stage.navSlot
    let progress = stage.navMixEase
    let natural = nav.rect.width + mWx(m, 4.0)
    let fit = dClamp((f.lane - 178.0 * f.unit) / natural, 0.66, 0.94)
    let navW = natural * fit
    let taken = navW * progress
    if ctx.fx.navMix > 0.01 && nav.isVisible {
        c.save()
        c.clipRect(rect: f.work)
        let h = f.sole - f.work.minY - 32.0 * f.unit
        let size = dMin(navW / 236.0, h / 406.0)
        let x = f.home + f.sign * (taken - navW * 0.5) + stage.navSlideOffsetX
        let y = f.work.minY + h * 0.56
        c.translate(dx: x, dy: y)
        c.scale(sx: size, sy: size)
        ssjRadar(c, ctx, nav.alpha)
        c.restore()
    }
    let u = f.unit
    let box = f.work
    let available = f.lane - taken - 14.0 * u * progress
    let laneCenter = taken + available * dLerp(0.46, 0.50, progress)
    let cx = f.home + f.sign * laneCenter
    let y = box.y + (f.sole - box.y) * dLerp(0.36, 0.34, progress)
    let speed = dashboardSpeedText(ctx.s)
    let pt = dMin(mSp(m, dLerp(168.0, 98.0, progress)), 174.0 * u)
    let digits = ctx.s.maxScaleKmh >= 100.0 || strLen(speed) >= 3 ? 3.0 : 2.0
    let factor = dMin(1.0, (available - 13.0 * u) / ((digits * 0.67 + 0.15) * pt))
    c.save()
    c.translate(dx: cx, dy: y)
    c.scale(sx: factor, sy: 1.0)
    c.drawText(text: speed, x: -0.068 * pt, y: 0.0, size: pt, weight: DashFontWeight.heavy, color: ssjWhite,
               align: DashTextAlign.center, monoDigits: true, glowColor: withAlpha(ssjIce, 0.24),
               skew: 0.18, kern: -0.045 * pt)
    c.restore()
    let uy = y + pt * 0.45 + 14.0 * u
    let extent = dMin(107.0 * u, available * 0.39)
    let unitPt = dMin(mSp(m, 20.0), extent * 0.33)
    for i in 0..<2 {
        let s = i == 0 ? -1.0 : 1.0
        let x = cx + s * unitPt * 1.76
        c.drawLine(x1: x, y1: uy, x2: cx + s * extent, y2: uy,
                   color: withAlpha(ssjAmber, 0.72), width: mLine(m, 1.65))
    }
    c.drawText(text: "km/h", x: cx - 1.2 * u, y: uy, size: unitPt, weight: DashFontWeight.heavy,
               color: ssjGold, align: DashTextAlign.center, monoDigits: true, skew: 0.16)
    ssjBattery(c, ctx, cx, uy + 30.0 * u, available - 6.0 * u * progress, u)
    if ctx.screen.id == "4.3inch" {
        if let range = ctx.s.vehicleRangeKm {
            let hasBattery = ctx.s.vehicleBatteryPercent != nil || (ctx.s.vehicleBatteryVoltage ?? 0.0) > 0.0
            ssjDistance(c, true, range, cx, uy + (hasBattery ? 57.0 : 30.0) * u, available - 10.0 * u, u, m)
        }
    }
}

private func ssjText(_ c: DashCanvas, _ label: String, _ x: Double, _ y: Double, _ pt: Double, _ color: DashColor) {
    c.drawText(text: label, x: x, y: y, size: pt, weight: DashFontWeight.heavy, color: color,
               align: DashTextAlign.center, monoDigits: true, glowColor: withAlpha(ssjNight, 0.97))
}

private func ssjBattery(_ c: DashCanvas, _ ctx: DashThemeContext, _ x: Double, _ y: Double,
                        _ available: Double, _ u: Double) {
    let m = ctx.metrics
    let pct = ctx.s.vehicleBatteryPercent
    let volts = ctx.s.vehicleBatteryVoltage ?? 0.0
    let battery = pct != nil ? fmt0(toDouble(pct ?? 0)) + "%" : ""
    let voltage = volts > 0.0 ? fmt1(volts) + "V" : ""
    let batteryPt = dMin(mSp(m, 23.0), 23.5 * u)
    let voltagePt = dMin(mSp(m, 20.0), 20.5 * u)
    let batteryW = toDouble(strLen(battery)) * 0.70 * batteryPt
    let voltageW = toDouble(strLen(voltage)) * 0.66 * voltagePt
    let gap = pct != nil && volts > 0.0 ? 12.0 * u : 0.0
    let width = batteryW + voltageW + gap
    if width > 0.0 {
        let fit = dMin(1.0, (available - 10.0 * u) / width)
        if let value = pct {
            let tint = value <= 15 ? ssjPalette.accentDanger : ssjGold
            ssjText(c, battery, x - (voltageW + gap) * 0.5 * fit, y, batteryPt * fit, tint)
        }
        if volts > 0.0 {
            ssjText(c, voltage, x + (batteryW + gap) * 0.5 * fit, y, voltagePt * fit, ssjWhite)
        }
    }
}

// Golden charge bolt for range, flying cloud and winding trail for trip.
private func ssjDistanceIcon(_ c: DashCanvas, _ isRange: Bool, _ x: Double, _ y: Double, _ width: Double) {
    c.save()
    c.translate(dx: x, dy: y)
    c.scale(sx: width / 32.0, sy: width / 32.0)
    let outline = DashPath()
    if isRange {
        outline.moveTo(-3.0, -7.5)
        outline.lineTo(-11.5, -7.5)
        outline.quadTo(-14.0, -7.5, -14.0, -5.0)
        outline.lineTo(-14.0, 5.0)
        outline.quadTo(-14.0, 7.5, -11.5, 7.5)
        outline.lineTo(-8.0, 7.5)
        outline.moveTo(3.0, -7.5)
        outline.lineTo(9.5, -7.5)
        outline.quadTo(12.0, -7.5, 12.0, -5.0)
        outline.lineTo(12.0, 5.0)
        outline.quadTo(12.0, 7.5, 9.5, 7.5)
        outline.lineTo(0.0, 7.5)
        outline.moveTo(15.0, -2.5)
        outline.lineTo(15.0, 2.5)
        c.strokePath(path: outline, color: ssjGold, lineWidth: 2.3, cap: DashLineCap.round, join: DashLineJoin.round)
        let bolt = DashPath()
        bolt.moveTo(1.0, -11.0)
        bolt.lineTo(-8.0, 1.5)
        bolt.lineTo(-2.5, 1.5)
        bolt.lineTo(-5.0, 11.0)
        bolt.lineTo(6.0, -1.7)
        bolt.lineTo(-0.8, -1.7)
        bolt.close()
        c.fillPath(path: bolt, color: ssjAmber)
    } else {
        outline.moveTo(-15.5, 7.5)
        outline.quadTo(-5.0, 7.5, -9.5, 3.0)
        outline.quadTo(-15.5, -2.5, -3.5, -1.5)
        c.strokePath(path: outline, color: ssjGold, lineWidth: 2.8, cap: DashLineCap.round, join: DashLineJoin.round)
        let cloud = DashPath()
        cloud.moveTo(-5.0, 3.5)
        cloud.quadTo(-10.5, -4.5, -3.2, -5.2)
        cloud.quadTo(0.0, -13.8, 7.5, -8.0)
        cloud.quadTo(13.5, -9.0, 13.0, -3.7)
        cloud.quadTo(19.0, -1.0, 14.0, 4.0)
        cloud.quadTo(11.0, 7.0, 8.0, 5.3)
        cloud.quadTo(4.0, 10.0, 0.0, 5.8)
        cloud.quadTo(-4.0, 7.0, -5.0, 3.5)
        cloud.close()
        c.fillPath(path: cloud, color: ssjGold)
        let curl = DashPath()
        curl.moveTo(-2.0, 3.0)
        curl.quadTo(3.0, 5.0, 6.0, 0.5)
        curl.quadTo(8.0, -4.5, 3.0, -4.0)
        curl.quadTo(0.0, -3.0, 2.0, -0.5)
        c.strokePath(path: curl, color: rgba(233.0, 110.0, 10.0), lineWidth: 2.2, cap: DashLineCap.round, join: DashLineJoin.round)
    }
    c.restore()
}

private func ssjDistance(_ c: DashCanvas, _ isRange: Bool, _ value: Double, _ x: Double, _ y: Double,
                         _ room: Double, _ u: Double, _ m: DashScaleMetrics) {
    let km = value >= 1000.0 ? fmt0(value) : fmt1(value)
    let pt = dMin(mSp(m, 23.0), 23.5 * u)
    let small = dMin(mSp(m, 15.0), 16.0 * u)
    let labelW = 2.14 * small
    let valueW = pt * 0.64 * toDouble(strLen(km))
    let unitW = 1.6 * small
    let gap = 5.0 * u
    let width = labelW + valueW + unitW + 2.0 * gap
    let fit = dMin(1.0, room / width)
    let left = x - width * fit * 0.5
    ssjDistanceIcon(c, isRange, left + labelW * 0.5 * fit, y, labelW * fit)
    ssjText(c, km, left + (labelW + gap + valueW * 0.5) * fit, y, pt * fit, ssjWhite)
    ssjText(c, "km", x + (width - unitW) * 0.5 * fit, y, small * fit, ssjFog)
}

private func ssjSlash(_ c: DashCanvas, _ x: Double, _ y: Double, _ u: Double, _ m: DashScaleMetrics) {
    c.drawLine(x1: x + 1.5 * u, y1: y - 7.5 * u, x2: x - 1.5 * u, y2: y + 7.5 * u,
               color: withAlpha(ssjFog, 0.36), width: mLine(m, 1.45))
}

private func ssjWeatherPath(_ kind: String) -> DashPath {
    let p = DashPath()
    if kind == "晴" {
        p.addRoundedRect(DashRect(x: -4.3, y: -4.3, width: 8.6, height: 8.6), 4.3)
        for i in 0..<8 {
            let a = toDouble(i) * DASH_PI / 4.0
            p.moveTo(7.4 * dCos(a), 7.4 * dSin(a))
            p.lineTo(10.0 * dCos(a), 10.0 * dSin(a))
        }
    } else if kind == "风" {
        p.moveTo(-9.5, -2.0)
        p.lineTo(2.0, -2.0)
        p.quadTo(11.0, -2.0, 7.0, -7.0)
        p.quadTo(4.0, -10.0, 2.0, -6.4)
        p.moveTo(-7.0, 2.5)
        p.lineTo(4.0, 2.5)
        p.quadTo(11.0, 2.5, 7.0, 7.0)
        p.quadTo(5.0, 9.0, 3.0, 7.0)
    } else if kind == "气温" {
        p.moveTo(-2.5, 1.5)
        p.lineTo(-2.5, -6.5)
        p.quadTo(-2.5, -11.0, 1.2, -9.0)
        p.quadTo(2.5, -8.2, 2.5, -6.5)
        p.lineTo(2.5, 1.5)
        p.quadTo(8.0, 9.5, 0.0, 9.5)
        p.quadTo(-8.0, 9.5, -2.5, 1.5)
        p.close()
        p.moveTo(0.0, -2.0)
        p.lineTo(0.0, 5.5)
    } else {
        let base = (kind == "阴" || kind == "多云") ? 5.5 : 1.5
        p.moveTo(-5.8, base)
        p.quadTo(-12.0, base - 0.2, -9.0, base - 5.0)
        p.quadTo(-7.8, base - 7.0, -5.2, base - 6.2)
        p.quadTo(-2.5, base - 13.8, 3.0, base - 10.0)
        p.quadTo(5.0, base - 8.6, 5.1, base - 6.3)
        p.quadTo(10.0, base - 6.5, 10.0, base - 2.8)
        p.quadTo(9.8, base, 6.1, base)
        p.close()
        if kind == "多云" {
            p.moveTo(2.8, -6.7)
            p.quadTo(8.0, -12.2, 10.0, -5.4)
        } else if kind == "雷" {
            p.moveTo(1.7, 3.2)
            p.lineTo(-2.5, 6.8)
            p.lineTo(1.1, 6.8)
            p.lineTo(-1.8, 10.2)
        } else if kind == "雪" {
            for i in 0..<3 {
                let a = DASH_PI * (0.5 + toDouble(i) / 3.0)
                p.moveTo(-3.4 * dCos(a), 7.0 - 3.4 * dSin(a))
                p.lineTo(3.4 * dCos(a), 7.0 + 3.4 * dSin(a))
            }
        } else if kind == "雨" {
            for i in 0..<3 {
                let x = -4.5 + 5.0 * toDouble(i)
                p.moveTo(x, 4.5)
                p.lineTo(x - 2.0, 8.8)
            }
        } else if kind == "雾" {
            p.moveTo(-7.8, 5.0)
            p.lineTo(5.3, 5.0)
            p.moveTo(-4.7, 9.0)
            p.lineTo(8.3, 9.0)
        }
    }
    return p
}

// Build each 24-unit outline once. Precipitation takes priority in compound
// conditions such as 雷阵雨 and 雨夹雪.
private let ssjThunder = ssjWeatherPath("雷")
private let ssjSnow = ssjWeatherPath("雪")
private let ssjRain = ssjWeatherPath("雨")
private let ssjHaze = ssjWeatherPath("雾")
private let ssjPartlyCloudy = ssjWeatherPath("多云")
private let ssjCloud = ssjWeatherPath("阴")
private let ssjSun = ssjWeatherPath("晴")
private let ssjWind = ssjWeatherPath("风")
private let ssjThermometer = ssjWeatherPath("气温")

private func ssjWeatherIcon(_ text: String) -> DashPath {
    if text.contains("雷") {
        return ssjThunder
    }
    if text.contains("雪") || text.contains("冰雹") || text.contains("冰粒") {
        return ssjSnow
    }
    if text.contains("雨") {
        return ssjRain
    }
    if text.contains("雾") || text.contains("霾") || text.contains("沙") || text.contains("尘") {
        return ssjHaze
    }
    if text.contains("多云") || text.contains("少云") || text.contains("晴间云") {
        return ssjPartlyCloudy
    }
    if text.contains("阴") || text.contains("云") {
        return ssjCloud
    }
    if text.contains("晴") {
        return ssjSun
    }
    if text.contains("风") || text.contains("飓") || text.contains("龙卷") {
        return ssjWind
    }
    return ssjThermometer
}

private func ssjLabel(_ c: DashCanvas, _ text: String, _ x: Double, _ y: Double, _ size: Double, _ tint: DashColor) {
    c.drawText(text: text, x: x, y: y, size: size, weight: DashFontWeight.heavy, color: tint,
               align: DashTextAlign.center, monoDigits: true)
}

private func ssjDegrees(_ value: Double?) -> String {
    if let degrees = value {
        return fmt0(degrees) + "°C"
    }
    return ""
}

private func ssjWeatherUnits(_ temp: String) -> Double {
    return temp.isEmpty ? 1.20 : 1.40 + 0.67 * toDouble(strLen(temp))
}

private func ssjWeather(_ c: DashCanvas, _ condition: String, _ temp: String,
                        _ x: Double, _ y: Double, _ room: Double, _ pt: Double) {
    let units = ssjWeatherUnits(temp)
    let size = dMin(pt, room / units)
    let left = x - units * size * 0.5
    c.save()
    c.translate(dx: left + 0.60 * size, dy: y)
    c.scale(sx: size / 20.0, sy: size / 20.0)
    c.strokePath(path: ssjWeatherIcon(condition), color: ssjIce, lineWidth: 2.1, cap: DashLineCap.round, join: DashLineJoin.round)
    c.restore()
    if !temp.isEmpty {
        ssjLabel(c, temp, x + size * 0.70, y, size, ssjWhite)
    }
}

// Keep pressure and temperature independent. A single working sensor should
// never produce a fabricated value or placeholder for its partner.
private func ssjWheel(_ c: DashCanvas, _ tag: String, _ pressure: Double?, _ degrees: Double?,
                      _ x: Double, _ y: Double, _ room: Double, _ pt: Double, _ stacked: Bool, _ alpha: Double) {
    if pressure == nil && degrees == nil {
        return
    }
    let p = pressure ?? 2.4
    let t = degrees ?? 25.0
    let danger = p < 1.55 || p > 3.35 || t >= 62.0
    let warn = p < 1.85 || p > 3.10 || t >= 52.0
    let accent = danger ? ssjPalette.accentDanger : (warn ? ssjPalette.accentWarn : ssjMint)
    let number = pressure == nil ? "" : fmt1(p)
    let temp = ssjDegrees(degrees)
    let second = stacked && degrees != nil
    let small = pt * 0.80
    let pressureW = pt * 0.62 * toDouble(strLen(number))
    let tempW = small * 0.67 * toDouble(strLen(temp))
    let firstW = pt * 1.14 + pressureW
    let width = second ? dMax(firstW, tempW) : firstW + (degrees != nil ? pt * 0.22 + tempW : 0.0)
    let fit = dMin(1.0, room / width)
    let start = x - (second ? firstW : width) * fit * 0.5
    let py = second ? y - pt * 0.43 : y
    c.fillCircle(cx: start + pt * 0.15 * fit, cy: py, radius: pt * 0.15 * fit, color: withAlpha(accent, alpha))
    ssjLabel(c, tag, start + pt * 0.73 * fit, py, small * fit, withAlpha(ssjFog, alpha))
    if pressure != nil {
        ssjLabel(c, number, start + (firstW - pressureW * 0.5) * fit, py, pt * fit, withAlpha(warn ? accent : ssjWhite, alpha))
    }
    if degrees != nil {
        let tx = second ? x : start + (width - tempW * 0.5) * fit
        let ty = second ? y + pt * 0.50 : y
        ssjLabel(c, temp, tx, ty, small * fit, withAlpha(t >= 52.0 ? accent : ssjFog, alpha))
    }
}

// The 480 x 272 cluster draws ABS/lock at 165...217, TCS at 272...295 and
// the entire headlight bank at 379...479. Never flow content across a gap.
private func ssjPanelFooter(_ c: DashCanvas, _ f: DBSSJLayout, _ ctx: DashThemeContext) {
    let s = ctx.s
    let y = f.footerY - 1.0
    ssjLabel(c, snapshotClockText(s), 30.5, y, 14.5, ssjWhite)
    ssjSlash(c, 56.0, y, 1.0, ctx.metrics)
    let trip = s.displayedTripDistanceKm
    let text = (trip >= 1000.0 ? fmt0(trip) : fmt1(trip)) + " km"
    ssjDistanceIcon(c, false, 86.0, y - 7.7, 24.0)
    ssjLabel(c, text, 86.0, y + 6.5, dMin(12.5, 53.0 / (0.64 * toDouble(strLen(text)))), ssjWhite)
    if hasPriorityTirePressure(ctx) {
        let tires = ctx.effectiveTires
        ssjWheel(c, "F", tires.frontPressureBar, tires.frontTemperatureC, 140.0, y, 45.0, 15.0, true, ctx.fx.tireMix)
        ssjWheel(c, "R", tires.rearPressureBar, tires.rearTemperatureC, 246.5, y, 44.0, 15.0, true, ctx.fx.tireMix)
    }
    let weather = s.weather
    if weather.hasData {
        ssjWeather(c, weather.conditionText, ssjDegrees(weather.temperatureC), 337.5, y, 70.0, 16.5)
    }
}

private func ssjTelemetry(_ c: DashCanvas, _ f: DBSSJLayout, _ ctx: DashThemeContext) {
    let m = ctx.metrics
    let u = f.unit
    let s = ctx.s
    let y = f.footerY
    let width = f.barRight - f.barLeft
    let lineH = mLine(m, 1.0)
    let horizon = DashRect(x: f.barLeft, y: f.dividerY - lineH * 0.5, width: width, height: lineH)
    let clear = withAlpha(ssjFog, 0.0)
    c.fillLinearGradient(rect: horizon, x1: f.barLeft, y1: f.dividerY, x2: f.barRight, y2: f.dividerY,
                         colors: [clear, withAlpha(ssjFog, 0.28), clear], locations: [0.0, 0.50, 1.0])
    if ctx.screen.id == "4.3inch" {
        ssjPanelFooter(c, f, ctx)
        return
    }

    // The clock and optional weather grow from the left. Reserve only the
    // sampled wheels on the right, then fit the distances in the remainder.
    // A lower-right card leaves a pocket beside the short, symmetric meter.
    // Put time and weather there so both wheels still fit inline below it.
    let split = ctx.screen.floatingAnchor == KeepoutAnchor.bottomRight
    let stacked = ctx.screen.id == "5inch"
    let scale = dMin(dMin(m.fontScale, u * 1.05), width / (stacked || split ? 575.0 : 715.0))
    let gap = (stacked ? 9.0 : 13.0) * scale
    let clockY = split ? f.meterY : y
    let clockPt = 22.5 * scale
    let clock = snapshotClockText(s)
    let clockW = 0.63 * clockPt * toDouble(strLen(clock))
    ssjLabel(c, clock, f.barLeft + clockW * 0.5, clockY, clockPt, ssjWhite)
    var left = f.barLeft + clockW + gap
    let weather = s.weather
    if weather.hasData {
        ssjSlash(c, left, clockY, scale, m)
        let temp = ssjDegrees(weather.temperatureC)
        let size = 20.0 * scale
        let room = split ? f.arcLeft - left - 3.0 * gap : width * 0.17
        let weatherW = dMin(size * ssjWeatherUnits(temp), room)
        ssjWeather(c, weather.conditionText, temp, left + gap + weatherW * 0.5, clockY, weatherW, size)
        left += weatherW + 2.0 * gap
    }
    if split {
        left = f.barLeft
    } else {
        ssjSlash(c, left, y, scale, m)
        left += gap
    }
    var right = f.barRight
    let tires = ctx.effectiveTires
    if hasPriorityTirePressure(ctx) && tires.hasSamples {
        let wheelW = (stacked ? 62.0 : 119.0) * scale
        let front = tires.frontPressureBar != nil || tires.frontTemperatureC != nil
        let rear = tires.rearPressureBar != nil || tires.rearTemperatureC != nil
        if rear {
            ssjWheel(c, "R", tires.rearPressureBar, tires.rearTemperatureC, right - wheelW * 0.5, y, wheelW, 18.0 * scale, stacked, ctx.fx.tireMix)
            right -= wheelW
        }
        if front {
            if rear {
                right -= gap
            }
            ssjWheel(c, "F", tires.frontPressureBar, tires.frontTemperatureC, right - wheelW * 0.5, y, wheelW, 18.0 * scale, stacked, ctx.fx.tireMix)
            right -= wheelW
        }
        ssjSlash(c, right - gap, y, scale, m)
        right -= 2.0 * gap
    }
    let mid = (left + right) * 0.5
    if let range = s.vehicleRangeKm {
        let room = (right - left) * 0.5 - gap
        ssjDistance(c, true, range, left + room * 0.5, y, room, u, m)
        ssjSlash(c, mid, y, scale, m)
        ssjDistance(c, false, s.displayedTripDistanceKm, right - room * 0.5, y, room, u, m)
    } else {
        ssjDistance(c, false, s.displayedTripDistanceKm, mid, y, right - left, u, m)
    }
}

// Both wings describe one projected ring. Drive grows out from the readout,
// regeneration flows inward. Keep the unlit scale visible at zero load.
private func ssjMeter(_ c: DashCanvas, _ f: DBSSJLayout, _ ctx: DashThemeContext) {
    let u = f.unit
    let fx = ctx.fx
    let cx = f.actorX
    let cy = f.meterY
    let gap = 90.0 * u
    let watts = ctx.s.vehiclePowerWatts ?? fx.lastValidPowerWatts
    let mix = dClamp(fx.powerMix, 0.0, 1.0)
    let regen = mix >= 0.5 ? watts < 0.0 : ctx.s.longitudinalG < 0.0
    let fill = dClamp(regen ? fx.loadRegenFrac : fx.loadOutFrac, 0.0, 1.0)
    let accent = regen ? ssjMint : ssjAmber
    let dim = rgba(77.0, 95.0, 121.0, 0.62)
    let short = ctx.screen.floatingAnchor == KeepoutAnchor.bottomRight
    let segments = short ? 6 : 15
    let rise = short ? 0.56 : 1.0
    for side in 0..<2 {
        let sign = side == 0 ? -1.0 : 1.0
        let x0 = cx + sign * gap
        let end = side == 0 ? f.arcLeft : f.arcRight
        let length = end - x0
        let path = DashPath()
        path.moveTo(x0, cy)
        path.quadTo(x0 + length * 0.82, cy - 4.0 * u * rise, end, cy - 24.0 * u * rise)
        c.strokePath(path: path, color: withAlpha(ssjNight, 0.80), lineWidth: 20.0 * u)
        c.strokePath(path: path, color: dim, lineWidth: 13.0 * u)
        if fill > 0.002 {
            c.save()
            let px = regen ? 1.0 - fill : fill
            let dist = length * px * (1.64 - 0.64 * px)
            let start = regen ? x0 + dist : x0
            let stop = regen ? x0 + length + sign * 12.0 * u : x0 + dist
            let clip = DashRect(x: dMin(start, stop), y: cy - 50.0 * u, width: dAbs(stop - start), height: 64.0 * u)
            c.clipRect(rect: clip)
            c.setShadow(blur: 10.0 * u, color: withAlpha(accent, 0.87))
            c.strokePath(path: path, color: accent, lineWidth: 13.0 * u)
            c.clearShadow()
            c.translate(dx: 0.0, dy: -4.0 * u)
            c.strokePath(path: path, color: withAlpha(ssjWhite, 0.86), lineWidth: 2.0 * u)
            c.restore()
        }
        let cuts = DashPath()
        for j in 1..<segments {
            let p = toDouble(j) / toDouble(segments)
            let x = x0 + length * p * (1.64 - 0.64 * p)
            let y = cy - p * (8.0 + 16.0 * p) * u * rise
            let slope = sign * (2.0 + p * 3.0) * u
            cuts.moveTo(x - slope, y - 8.0 * u)
            cuts.lineTo(x + slope, y + 8.0 * u)
        }
        c.strokePath(path: cuts, color: withAlpha(ssjNight, 0.96), lineWidth: mLine(ctx.metrics, 2.2))
    }
    let pt = dMin(mSp(ctx.metrics, 28.0), 29.0 * u)
    if mix > 0.01 {
        let text = fmt0(watts) + " W"
        let tint = watts < 0.0 ? ssjMint : ssjWhite
        ssjText(c, text, cx, cy, pt, withAlpha(tint, mix))
    }
    if mix < 0.99 {
        let color = ctx.s.longitudinalG < 0.0 ? ssjMint : ssjWhite
        ssjText(c, fmtSigned2(ctx.s.longitudinalG) + " G", cx, cy, pt, withAlpha(color, 1.0 - mix))
    }
}

public func drawDragonBallSSJTheme(canvas: DashCanvas, powerFX: PowerFXState, reactiveFX: ReactiveThemeState, s: TelemetrySnapshot) {
    let previous = ssjRead(reactiveFX)
    let ctx = beginReactiveThemeFrame(themeKey: "dragon_ball_ssj", canvas: canvas, state: reactiveFX, powerFX: powerFX, s: s)
    let bus = ssjStep(ctx, previous)
    let f = ssjLayout(ctx.screen)
    ssjScene(canvas, f, ctx, bus)
    if ctx.screen.id == "4.3inch" {
        canvas.fillRect(rect: DashRect(x: 0.0, y: f.dividerY, width: f.full.width, height: f.full.height - f.dividerY), color: ssjNight)
    }
    canvas.save()
    canvas.clipOutKeepouts()
    canvas.clipRect(rect: DashRect(x: 0.0, y: 0.0, width: f.full.width, height: f.safeBottom))
    canvas.save()
    canvas.clipRect(rect: DashRect(x: 0.0, y: 0.0, width: f.full.width, height: f.dividerY - 1.0))
    ssjHero(canvas, f, ctx)
    ssjMeter(canvas, f, ctx)
    canvas.restore()
    ssjTelemetry(canvas, f, ctx)
    canvas.restore()
}

// The host supplies an unclipped physical canvas here, including the two
// margins outside the virtual 6.2-inch viewport. Never advance the bus twice.
public func drawDragonBallSSJNitro(canvas: DashCanvas, ctx: NitroEffectContext) {
    let fx = ctx.fx
    let mix = dClamp(fx.activeMix, 0.0, 1.0)
    if mix <= 0.01 {
        return
    }
    let f = ssjLayout(ctx.screen)
    let u = f.unit
    let charScale = f.charScale
    let t = fx.didSnap ? 0.37 : fx.effectTime
    let delay = dClamp(ctx.s.nitro.strobeDelaySec, 0.0, 3.0)
    let ready = fx.didSnap || delay < 0.001 || fx.entryElapsed >= delay
    let wave = 0.5 + 0.5 * dCos(fx.strobePhase * DASH_PI * 2.0)
    let gain = ready ? 1.0 : 0.33 + 0.26 * wave
    let intensity = mix * gain * fx.smoothedIntensity
    let w = f.full.width
    let h = f.full.height
    let x = f.actorX
    let y = f.sole - 176.0 * charScale
    if ctx.screen.id == "zeeho_6.2inch" && f.work.minX > 0.0 {
        let margins = DashPath()
        margins.addRect(DashRect(x: 0.0, y: 0.0, width: f.work.minX, height: h))
        margins.addRect(DashRect(x: f.work.maxX, y: 0.0, width: w - f.work.maxX, height: h))
        canvas.save()
        canvas.clipPath(path: margins, evenOdd: false)
        ssjSky(canvas, f, ctx.reactiveFX.rheoW2)
        canvas.restore()
    }
    let navigating = ctx.reactiveFX.navMix > 0.01
    canvas.save()
    if ctx.screen.id == "4.3inch" {
        canvas.clipRect(rect: DashRect(x: 0.0, y: 0.0, width: w, height: f.dividerY))
    }
    let rays = DashPath()
    for i in 0..<40 {
        let k = (toDouble(i % 10) + hashUnit(i, 1)) * 0.10
        let sx = i < 20 ? w * toDouble(i % 2) : k * w
        let sy = i < 20 ? k * h : h * toDouble(i % 2)
        let p = dRem(t * 1.5 + hashUnit(i, 45), 1.0)
        // Long streaks fan out above the actor. Shorten the side and floor
        // streaks before they cross the navigation, telemetry and meter.
        var length = 0.024 + 0.029 * p
        if sy == 0.0 {
            length = 0.06 + 0.08 * p
            if sx > x - 128.0 * u && sx < x + 128.0 * u {
                length = 0.11 + 0.15 * p
            }
        } else if sy == h {
            length = 0.018 + 0.032 * p
        } else if sy > f.dividerY {
            length = 0.0
        }
        if navigating && (sx - f.home) * f.sign < w * 0.32 && sy < h * 0.58 {
            length = 0.0
        }
        length *= gain
        rays.moveTo(sx, sy)
        rays.lineTo(dLerp(sx, x, length), dLerp(sy, y, length))
    }
    canvas.strokePath(path: rays, color: withAlpha(ssjIce, intensity * 0.29), lineWidth: 4.8 * u)
    canvas.strokePath(path: rays, color: withAlpha(ssjGold, intensity * 0.89), lineWidth: mLine(ctx.metrics, 1.6))
    for i in 0..<2 {
        let side = i == 0 ? -1.0 : 1.0
        let edge = i == 0 ? 0.0 : w
        let pulse = 0.44 + 0.1 * dSin(8.0 * t) + 0.26 * fx.ignitionFlash + 0.22 * fx.strobeMix * wave
        let sideY = 0.48 * h
        ssjGlow(canvas, edge, sideY, f.dividerY - sideY, ssjIce, pulse * mix)
        ssjGlow(canvas, edge, 0.02 * h, h * 0.48, ssjAmber, intensity * 0.53)
        let seed = floorInt(t * 6.0) + i
        let ey = (0.09 + 0.035 * hashUnit(seed, 4)) * h
        if navigating && side == -f.sign {
            ssjBolt(canvas, f.home + f.sign * f.work.width * 0.32, 0.0, f.sign * 82.0 * u, 24.0 * u, seed, u, intensity)
        } else {
            ssjBolt(canvas, edge, ey, -side * 96.0 * u, -ey, seed, u, intensity)
        }
        ssjBolt(canvas, x + side * 73.0 * charScale, y + side * 62.0 * charScale,
                side * 68.0 * charScale, -97.0 * charScale, seed + 40, charScale, intensity)
        ssjGlow(canvas, x + side * 94.0 * charScale, y, 118.0 * charScale, ssjGold, intensity * 0.28)
    }
    canvas.restore()
}
