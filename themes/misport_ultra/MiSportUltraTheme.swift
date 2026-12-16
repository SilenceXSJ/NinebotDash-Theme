// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).

// Unofficial derivative by SilenceXSJ, modified 2026-12-16.
// Original MiSport 1.1.1 by @Fancy (https://github.com/zyfzsi).
// https://github.com/zyfzsi/NinebotDash-Themes/blob/b8a203ac35b48ad693da3341b4a0cc5be0e49a32/themes/misport/MiSportTheme.swift

import Foundation

// @ninebot-theme
// schemaVersion: 1
// id: misport_ultra
// entryFile: MiSportUltraTheme.swift
// preview: preview.jpg
// assets: []
// mirrors: https://gitee.com/SilenceXSJ/NinebotDash-Theme
// license: GPL-3.0-only
// minAppVersion: 1.6.8
// swiftCase: miSportUltra
// kotlinCase: MI_SPORT_ULTRA
// tier: community
// version: 1.4.1
// name: MiSport Ultra
// shortTag: 亮金双弧仪表
// subtitle: SU7 Ultra 风格 · 高能金色点阵 · 氮气加速光浪
// description: 基于 @Fancy 的 MiSport 1.1.1 改制的非官方主题。码表、能量条与换挡光波共用中轴，双弧与水平光翼随挡位变色。高能光浪随输出功率和车速向外推进，氮气强度控制加速节奏。回收时下弧染绿，无功率时显示纵向 G 值。支持导航分屏与自定义壁纸。
// author: @Fancy / SilenceXSJ
// authorUrl: https://github.com/zyfzsi
// appearance: dark
// brands: all
// screens: all
// tags: scifi, racing, navigation
// entry: drawMiSportUltraTheme
// nitroEntry: drawMiSportUltraNitro
// nitroOpaqueTakeover: false
// reactive: true
// navigation: true
// mapBackdrop: true
// continuousDynamic: false
// fullScreenMap: false
// requiresNinebotBLE: false
// usesGear: true
// customWallpaper: true

// The native 4.3" lamp area and the transient 5" cruise popup are
// not included in the host's static keepouts.
private func fwWorkBottom(_ sp: DashScreenProfile) -> Double {
    return dMin(sp.height - sp.bottomInset, sp.id == "4.3inch" ? 235.0 : sp.height)
}

// Use the same physical bar boundary in the cockpit and the nitro overlay.
private func fwDockBarHeight(_ sp: DashScreenProfile, _ m: DashScaleMetrics, _ workH: Double) -> Double {
    if sp.id == "4.3inch" { return 27.0 }
    if sp.id == "5inch" { return 78.0 }
    return dClamp(workH * 0.088, mHy(m, 32.0), mHy(m, 42.0))
}

private func fwPopupEdge(_ sp: DashScreenProfile, _ right: Double) -> Double {
    return sp.id == "5inch" ? dMin(608.0, right) : right
}

// Cards shorten a wing, never move the instrument. Respect asymmetric phone
// insets and the logical (pre-transform) ZEEHO width in the overlay.
private func fwAxis(_ sp: DashScreenProfile, _ width: Double) -> Double {
    return sp.leftInset + width * 0.5
}

private func fwDialRoom(_ sp: DashScreenProfile, _ mid: Double, _ gutter: Double) -> Double {
    var half = dMin(mid - sp.leftInset, sp.width - sp.rightInset - mid) - gutter
    if let card = sp.floatingKeepout {
        if sp.floatingAnchor == KeepoutAnchor.topRight { half = dMin(half, card.minX - mid) }
        if sp.floatingAnchor == KeepoutAnchor.topLeft { half = dMin(half, mid - card.maxX) }
    }
    return dMax(64.0, half)
}

private let fwHighOutput = 0.72
private let ultraYellow = rgba(255.0, 229.0, 31.0)
private let ultraGoldCore = rgba(255.0, 248.0, 196.0)
private let trackCrimson = rgba(255.0, 59.0, 69.0)
private let kineticEmerald = rgba(40.0, 223.0, 152.0)
private let titanium = rgba(210.0, 222.0, 236.0)
private let whiteCore = rgba(255.0, 255.0, 255.0)

private struct MiSportGearDomain {
    let horizon: DashColor
    let core: DashColor
    let scale: DashColor
    let name: String
    let accent: DashColor
}

private struct MiSportStyle {
    let horizonGlow: DashColor
    let coreColor: DashColor
    let scaleColor: DashColor
    let modeName: String
    let fire: Double
    let accentColor: DashColor
    let shiftRaw: Double
    let shiftDir: Int
    let modeColor: DashColor
    let isLowSoc: Bool
    let isRegen: Bool
    let hpDotMix: Double
    let dotMix: Double
    let lowPulse: Double
}

private func fwPeriodicRad(now: Double, periodSec: Double) -> Double {
    let cyc = dRem(dAbs(now), periodSec)
    return (cyc / periodSec) * DASH_PI * 2.0
}

private func fwSpeedGlow(_ ctx: DashThemeContext, _ st: MiSportStyle) -> DashColor? {
    let a = 0.16 * (1.0 - st.dotMix) * smoothstep((fwLoad(ctx, true) - 0.68) / 0.15)
    return a > 0.003 ? withAlpha(st.accentColor, a) : nil
}

private func fwDrawWideText(
    canvas: DashCanvas,
    text: String,
    x: Double,
    y: Double,
    stretchX: Double,
    size: Double,
    weight: DashFontWeight,
    color: DashColor,
    align: DashTextAlign,
    monoDigits: Bool,
    glowColor: DashColor? = nil
) {
    canvas.save()
    canvas.translate(dx: x, dy: y)
    canvas.scale(sx: stretchX, sy: 1.0)
    canvas.drawText(
        text: text,
        x: 0.0,
        y: 0.0,
        size: size,
        weight: weight,
        color: color,
        align: align,
        monoDigits: monoDigits,
        glowColor: glowColor
    )
    canvas.restore()
}

private func fwResolveGearDomain(_ label: String) -> MiSportGearDomain {
    if label == "D" || label == "N" || label == "1" || label == "2" {
        return MiSportGearDomain(horizon: rgba(28.0, 104.0, 200.0), core: rgba(212.0, 236.0, 255.0),
            scale: rgba(98.0, 180.0, 255.0), name: "舒适", accent: rgba(58.0, 156.0, 255.0))
    }
    if label == "A" {
        return MiSportGearDomain(horizon: rgba(46.0, 136.0, 200.0), core: rgba(220.0, 244.0, 255.0),
            scale: rgba(132.0, 212.0, 255.0), name: "助力", accent: rgba(100.0, 198.0, 255.0))
    }
    if label == "E" {
        return MiSportGearDomain(horizon: rgba(18.0, 154.0, 110.0), core: rgba(200.0, 255.0, 232.0),
            scale: rgba(60.0, 232.0, 166.0), name: "经济", accent: kineticEmerald)
    }
    if label == "X1" {
        return MiSportGearDomain(horizon: rgba(184.0, 24.0, 38.0), core: rgba(255.0, 210.0, 213.0),
            scale: rgba(255.0, 70.0, 80.0), name: "大师模式", accent: trackCrimson)
    }
    if label == "X2" {
        return MiSportGearDomain(horizon: rgba(200.0, 30.0, 46.0), core: rgba(255.0, 232.0, 120.0),
            scale: rgba(255.0, 94.0, 66.0), name: "赛道模式", accent: rgba(255.0, 42.0, 60.0))
    }
    if label == "R" {
        return MiSportGearDomain(horizon: rgba(184.0, 116.0, 16.0), core: rgba(255.0, 230.0, 176.0),
            scale: rgba(255.0, 184.0, 69.0), name: "倒挡", accent: rgba(245.0, 166.0, 35.0))
    }
    return MiSportGearDomain(horizon: rgba(200.0, 155.0, 8.0), core: ultraGoldCore,
        scale: rgba(255.0, 217.0, 46.0), name: label == "S" ? "运动" : "", accent: ultraYellow)
}

private func fwResolveStyle(ctx: DashThemeContext) -> MiSportStyle {
    let low = (ctx.s.vehicleBatteryPercent ?? 100) <= 18
    let regen = ctx.signals.hasPower && (ctx.s.vehiclePowerWatts ?? 0.0) < 0.0
    let gear = ctx.signals.hasVehicleGear && ctx.fx.gearMix > 0.02
    let label = gear ? ctx.effectiveGear.label : ""
    let outF = fwLoad(ctx, true)
    let current = fwResolveGearDomain(label)
    var horizon = current.horizon
    var core = current.core
    var scale = current.scale
    var accent = current.accent
    var progress = 1.0
    var pulse = 1.0
    var fire = 0.0
    if low {
        horizon = rgba(184.0, 22.0, 32.0)
        accent = rgba(255.0, 59.0, 48.0)
        core = rgba(255.0, 196.0, 192.0)
        scale = rgba(255.0, 86.0, 76.0)
        pulse = 0.90 + 0.10 * dSin(fwPeriodicRad(now: ctx.now, periodSec: 0.95))
    } else {
        if !gear && !ctx.signals.hasBLEMode {
            let blue = fwResolveGearDomain("D")
            let heat = smoothstep(dClamp(ctx.fx.speedFrac, 0.0, 1.0))
            horizon = mixColor(blue.horizon, horizon, heat)
            core = mixColor(blue.core, core, heat)
            scale = mixColor(blue.scale, scale, heat)
            accent = mixColor(blue.accent, accent, heat)
        }
        if label == "S" && outF >= 0.78 {
            fire = smoothstep((outF - 0.78) / 0.22)
        }
        let prev = ctx.fx.previousGearLabel
        if gear && !prev.isEmpty && prev != label && ctx.fx.gearShiftElapsedSec < 0.72 {
            progress = dClamp(ctx.fx.gearShiftElapsedSec / 0.72, 0.0, 1.0)
            let old = fwResolveGearDomain(prev)
            let mix = smoothstep(progress)
            // Transition via a luminous neutral instead of complementary RGB grey.
            let flash = 4.0 * mix * (1.0 - mix)
            horizon = mixColor(old.horizon, horizon, mix)
            core = mixColor(old.core, core, mix)
            scale = mixColor(old.scale, scale, mix)
            accent = mixColor(old.accent, accent, mix)
            let pearl = rgba(255.0, 239.0, 209.0)
            accent = mixColor(accent, pearl, 0.80 * flash)
            horizon = mixColor(horizon, rgba(255.0, 181.0, 76.0), 0.80 * flash)
            scale = mixColor(scale, pearl, 0.76 * flash)
            fire = fire * mix
        }
        if regen {
            horizon = gear ? mixColor(horizon, kineticEmerald, 0.18) : rgba(18.0, 154.0, 110.0)
        }
    }
    let navEase = smoothstep(ctx.fx.navMix)
    let nitroMix = !low && !regen && ctx.fx.navMix <= 0.08 && !isNavigationSessionActive(ctx.s.navigation)
        ? dClamp(ctx.fx.nitroMix, 0.0, 1.0) : 0.0
    let high = ctx.signals.hasPower && !regen && !low && !isNavigationSessionActive(ctx.s.navigation) && navEase < 0.08 && outF >= fwHighOutput
    let hpDotMix = high ? smoothstep((outF - fwHighOutput) / 0.24) * (1.0 - nitroMix) : 0.0
    return MiSportStyle(horizonGlow: horizon, coreColor: core, scaleColor: scale,
        modeName: gear ? current.name : "", fire: fire, accentColor: accent,
        shiftRaw: progress, shiftDir: ctx.fx.gearShiftDirection, modeColor: low ? accent : current.accent,
        isLowSoc: low, isRegen: regen, hpDotMix: hpDotMix, dotMix: hpDotMix + nitroMix, lowPulse: pulse)
}

private func fwMakePalette(st: MiSportStyle) -> DashThemePalette {
    return DashThemePalette(
        isDark: true,
        bgPrimary: rgba(0.0, 0.0, 0.0),
        surfaceFill: rgba(14.0, 18.0, 26.0),
        surfaceStroke: rgba(255.0, 255.0, 255.0, 0.14),
        trackFill: rgba(28.0, 34.0, 46.0, 0.94),
        textPrimary: rgba(255.0, 255.0, 255.0),
        textSecondary: rgba(210.0, 222.0, 236.0),
        textMuted: rgba(136.0, 152.0, 174.0),
        accentPrimary: st.accentColor,
        accentSecondary: st.modeColor,
        accentWarn: rgba(255.0, 184.0, 77.0),
        accentDanger: rgba(255.0, 69.0, 58.0),
        accentRegen: rgba(40.0, 223.0, 152.0)
    )
}

private func fwBeam(_ c: DashCanvas, _ x: Double, _ y: Double, _ w: Double, _ h: Double, _ ink: DashColor) {
    let clear = withAlpha(ink, 0.0)
    c.fillLinearGradient(rect: DashRect(x: x, y: y - h * 0.5, width: w, height: h),
        x1: x, y1: y, x2: x + w, y2: y, colors: [clear, ink, ink, clear], locations: [0.0, 0.27, 0.73, 1.0])
}

private func fwDivider(_ c: DashCanvas, _ x: Double, _ y0: Double, _ y1: Double, _ accent: DashColor) {
    let clear = withAlpha(accent, 0.0)
    c.fillLinearGradient(rect: DashRect(x: x - 0.8, y: y0, width: 1.6, height: y1 - y0),
        x1: x, y1: y0, x2: x, y2: y1, colors: [clear, withAlpha(accent, 0.32), clear], locations: [0.0, 0.5, 1.0])
}

private func fwBottomMist(_ c: DashCanvas, _ mid: Double, _ w: Double, _ top: Double, _ bottom: Double,
                          _ st: MiSportStyle, _ breath: Double, _ u: Double, _ load: Double) {
    let gain = st.lowPulse * (1.0 - 0.88 * st.dotMix)
    let glow = st.horizonGlow
    let clear = withAlpha(glow, 0.0)
    c.save()
    c.translate(dx: mid, dy: bottom + 12.0 * u)
    c.scale(sx: w * 0.48, sy: bottom - top + 12.0 * u)
    c.drawRadialGlow(cx: 0.0, cy: 0.0, radius: 1.0,
        innerColor: withAlpha(glow, 0.30 * gain * breath), outerColor: clear)
    c.scale(sx: 0.64, sy: 0.59)
    c.drawRadialGlow(cx: 0.0, cy: 0.0, radius: 1.0,
        innerColor: withAlpha(glow, (0.14 + 0.14 * load) * gain), outerColor: clear)
    c.restore()
}

// One continuous color transition under both traveling wavefronts.
private func fwDrawGearShiftLayer(_ c: DashCanvas, _ mid: Double, _ w: Double, _ top: Double, _ bottom: Double,
                                  _ st: MiSportStyle, _ breath: Double, _ u: Double, _ wallpaper: Bool, _ load: Double) {
    if bottom <= top || (wallpaper && st.shiftRaw >= 1.0) { return }
    c.save()
    let bounds = DashRect(x: mid - w * 0.5, y: top, width: w, height: bottom - top)
    c.clipRect(rect: bounds)
    if !wallpaper { fwBottomMist(c, mid, w, top, bottom, st, breath, u, load) }
    if st.shiftRaw < 1.0 {
        let h = bottom - top
        let phase = smoothstep(st.shiftRaw)
        let t = st.shiftDir < 0 ? 1.0 - phase : phase
        let dx = h * 1.19
        let offset = (w * 0.5 + dx) * t - dx
        let fade = dSin(st.shiftRaw * DASH_PI) * (1.0 - st.dotMix * 0.94)
        let trail = st.shiftDir < 0 ? w * 0.075 : -w * 0.075
        let wings = DashPath()
        let blades = DashPath()
        for i in 0...1 {
            let sign = i == 0 ? -1.0 : 1.0
            let x = mid + sign * dMax(0.0, offset)
            let tip = mid + sign * (offset + dx)
            let control = x + (tip - x) * 0.36
            wings.moveTo(tip, top)
            wings.quadTo(control, top + h * 0.72, x, bottom)
            wings.lineTo(x + sign * trail, bottom)
            wings.quadTo(control, top + h * 0.72, tip, top)
            wings.close()
            blades.moveTo(tip, top)
            blades.quadTo(control, top + h * 0.72, x, bottom)
        }
        c.save()
        c.clipPath(path: wings, evenOdd: false)
        c.fillLinearGradient(rect: bounds, x1: mid, y1: top, x2: mid, y2: bottom,
            colors: [withAlpha(st.modeColor, 0.0), withAlpha(st.modeColor, 0.34 * fade)], locations: [0.0, 1.0])
        c.restore()
        c.clipStrokedPath(path: blades, lineWidth: dMax(1.2, 1.8 * u), cap: DashLineCap.butt, join: DashLineJoin.round)
        c.fillLinearGradient(rect: bounds, x1: mid, y1: top, x2: mid, y2: bottom,
            colors: [withAlpha(st.modeColor, 0.0), withAlpha(lightenColor(st.modeColor, 0.73), 0.92 * fade)], locations: [0.0, 1.0])
    }
    c.restore()
}

private func fwLoad(_ ctx: DashThemeContext, _ positive: Bool) -> Double {
    if !ctx.signals.hasPower && dAbs(ctx.s.longitudinalG) <= 0.04 { return 0.0 }
    let sample = ctx.signals.hasPower ? (ctx.s.vehiclePowerWatts ?? 0.0) : ctx.s.longitudinalG
    if positive {
        return sample > 0.0 ? dClamp(ctx.fx.loadOutFrac, 0.0, 1.0) : 0.0
    }
    return sample < 0.0 ? dClamp(ctx.fx.loadRegenFrac, 0.0, 1.0) : 0.0
}

private func fwHold(_ ctx: DashThemeContext, _ outF: Double) -> Double {
    let peak = dClamp(ctx.fx.loadHoldFrac, 0.0, 1.0)
    return ctx.signals.hasPower && (ctx.s.vehiclePowerWatts ?? 0.0) >= 0.0 && peak > outF + 0.04 ? peak : 0.0
}

private func fwArcPair(_ c: DashCanvas, _ cx: Double, _ r: Double, _ start: Double,
                       _ end: Double, _ color: DashColor, _ width: Double) {
    c.drawArc(cx: cx, cy: 0.0, radius: r, startDeg: 180.0 + start, endDeg: 180.0 + end,
        color: color, lineWidth: width, cap: DashLineCap.butt)
    c.drawArc(cx: -cx, cy: 0.0, radius: r, startDeg: -end, endDeg: -start,
        color: color, lineWidth: width, cap: DashLineCap.butt)
}

private func fwArcTip(_ c: DashCanvas, _ cx: Double, _ r: Double, _ deg: Double,
                      _ span: Double, _ color: DashColor, _ width: Double) {
    let angle = deg * DASH_PI / 180.0
    let x = r * dCos(angle) - cx
    let y = -r * dSin(angle)
    let half = span * 0.5
    c.drawLine(x1: x - half, y1: y, x2: x + half, y2: y, color: color, width: width, cap: DashLineCap.butt)
    c.drawLine(x1: -x - half, y1: y, x2: -x + half, y2: y, color: color, width: width, cap: DashLineCap.butt)
}

private func fwFullScale(_ w: Double, _ h: Double) -> Double {
    return dMin(h / 380.0, w / 1040.0)
}

// Keep both data wings outside the optical tips, including on narrow phones.
private func fwWingEdge(_ w: Double, _ sc: Double) -> Double {
    return dMin(412.0 * sc, w * 0.5 - 180.0 * sc)
}

// A narrow optical waist and a fine horizon ray. The two elliptical
// gradients fade to zero on their own, without a clipped triangular fan.
private func fwWingPair(_ c: DashCanvas, _ v: Double, _ tip: Double, _ sc: Double,
                        _ tint: DashColor, _ core: DashColor, _ a: Double) {
    let reach = tip - v
    if reach < 2.0 || a < 0.004 { return }
    let clear = withAlpha(tint, 0.0)
    let beam = dMax(1.3 / sc, 1.6)
    for i in 0...1 {
        let sign = i == 0 ? -1.0 : 1.0
        c.save()
        c.translate(dx: sign * v, dy: 0.0)
        c.scale(sx: sign, sy: 1.0)
        c.save()
        c.scale(sx: dMin(reach, 54.0), sy: dMin(v * 0.39, reach * 0.94))
        c.drawRadialGradient(cx: 0.0, cy: 0.0, radius: 1.0,
            colors: [withAlpha(tint, 0.84 * a), withAlpha(tint, 0.29 * a), withAlpha(tint, 0.055 * a), clear],
            locations: [0.0, 0.27, 0.60, 1.0])
        c.restore()
        c.fillLinearGradient(rect: DashRect(x: 0.0, y: -beam * 0.5, width: reach, height: beam),
            x1: 0.0, y1: 0.0, x2: reach, y2: 0.0,
            colors: [withAlpha(core, a), withAlpha(tint, 0.93 * a), clear], locations: [0.0, 0.49, 1.0])
        c.scale(sx: reach, sy: dMin(24.0, reach * 0.20))
        c.clipRect(rect: DashRect(x: 0.0, y: -1.0, width: 1.0, height: 2.0))
        c.drawRadialGradient(cx: 0.0, cy: 0.0, radius: 1.0,
            colors: [withAlpha(tint, 0.74 * a), withAlpha(tint, 0.22 * a), withAlpha(tint, 0.045 * a), clear],
            locations: [0.0, 0.22, 0.53, 1.0])
        c.restore()
    }
}

// Fade along both axes inside the rim. The outer curve clips only the
// bright edge; the gradient is already transparent at the other edges.
private func fwCrescents(_ v: Double, _ r: Double) -> DashPath {
    let p = DashPath()
    let h = r * dSin(DASH_PI / 8.0)
    for i in 0...1 {
        let sign = i == 0 ? -1.0 : 1.0
        let shoulder = sign * (v + r * (dCos(DASH_PI / 8.0) - 1.0))
        let control = sign * v
        p.moveTo(shoulder, -h)
        p.quadTo(control, -h * 0.52, sign * v, 0.0)
        p.quadTo(control, h * 0.52, shoulder, h)
        p.lineTo(sign * (v - 94.0), h)
        p.lineTo(sign * (v - 94.0), -h)
        p.close()
    }
    return p
}

private let fwLargeGlow = fwCrescents(208.0, 320.0)
private let fwSmallGlow = fwCrescents(148.0, 238.0)

private func fwInnerGlow(_ c: DashCanvas, _ v: Double, _ r: Double, _ tint: DashColor, _ opacity: Double) {
    if opacity < 0.004 { return }
    c.save()
    c.clipPath(path: v > 150.0 ? fwLargeGlow : fwSmallGlow, evenOdd: false)
    let depth = v * 0.37
    c.scale(sx: depth, sy: r * 0.382)
    let stops = [withAlpha(tint, opacity), withAlpha(tint, opacity * 0.45),
        withAlpha(tint, opacity * 0.12), withAlpha(tint, 0.0)]
    let loc = [0.0, 0.39, 0.72, 1.0]
    c.drawRadialGradient(cx: -v / depth, cy: 0.0, radius: 1.0, colors: stops, locations: loc)
    c.drawRadialGradient(cx: v / depth, cy: 0.0, radius: 1.0, colors: stops, locations: loc)
    c.restore()
}

private func fwTickGrid(_ inner: Double, _ interval: Int) -> DashPath {
    let p = DashPath()
    let pitch = 74.0 / toDouble(interval)
    for j in 0...56 {
        let k = j - 28
        if dAbs(toDouble(k) * pitch) <= 174.0 {
            let y = toDouble(k) * pitch
            let len = k % interval == 0 ? 20.0 : (k % 5 == 0 ? 13.2 : 10.0)
            p.moveTo(-inner, y)
            p.lineTo(-inner - len, y)
            p.moveTo(inner, y)
            p.lineTo(inner + len, y)
        }
    }
    return p
}

private let fwTen = fwTickGrid(132.0, 10)
private let fwFive = fwTickGrid(132.0, 5)
private let fwSmallTen = fwTickGrid(102.0, 10)
private let fwSmallFive = fwTickGrid(102.0, 5)

private func fwDrawScale(_ c: DashCanvas, _ speed: Double, _ low: Bool, _ large: Bool,
                         _ sc: Double, _ ink: DashColor, _ a: Double) {
    let step = low ? 5 : 10
    let pitch = low ? 14.8 : 7.4
    let base = floorInt(speed / toDouble(step)) * step
    let offset = (speed - toDouble(base)) * pitch
    let grid = large ? (low ? fwFive : fwTen) : (low ? fwSmallFive : fwSmallTen)
    let clear = withAlpha(ink, 0.0)
    let bright = withAlpha(ink, a)
    let span = large ? 104.0 : 85.0
    c.save()
    c.translate(dx: 0.0, dy: offset)
    c.clipStrokedPath(path: grid, lineWidth: dMax(1.1 / sc, 1.75), cap: DashLineCap.butt, join: DashLineJoin.miter)
    c.fillLinearGradient(rect: DashRect(x: -154.0, y: -span - offset, width: 308.0,
        height: span + dMin(span, speed * pitch + 3.0)), x1: 0.0, y1: -span - offset, x2: 0.0, y2: span - offset,
        colors: [clear, bright, bright, clear], locations: [0.0, 0.16, 0.84, 1.0])
    c.restore()

    let inner = large ? 127.0 : 97.0
    let edge = large ? 206.5 : 146.5
    let rod = DashPath()
    rod.moveTo(inner, 0.0)
    rod.lineTo(edge, 0.0)
    rod.moveTo(-inner, 0.0)
    rod.lineTo(-edge, 0.0)
    let lw = dMax(1.8 / sc, 3.0)
    c.strokePath(path: rod, color: withAlpha(whiteCore, 0.24 * a), lineWidth: lw * 2.2, cap: DashLineCap.butt, join: DashLineJoin.miter)
    c.strokePath(path: rod, color: withAlpha(whiteCore, 0.98 * a), lineWidth: lw, cap: DashLineCap.butt, join: DashLineJoin.miter)
    if !large { return }
    let number = lightenColor(ink, 0.20)
    for j in 0...3 {
        let k = base + (j - 1) * step
        let y = offset - toDouble(j - 1) * 74.0
        if k >= 0 && dAbs(y) <= 87.0 {
            let size = k >= 100 ? dMin(17.0, dMax(14.0, 8.0 / sc)) : dMax(16.0, 9.0 / sc)
            let col = withAlpha(number, a * (1.0 - 0.62 * y * y / 7569.0))
            let near = dAbs(y) < size * 0.68
            if near {
                let black = rgba(0.0, 0.0, 0.0, 0.98)
                c.setShadow(blur: 6.0, color: black)
                c.drawText(text: "\(k)", x: -175.0, y: y, size: size, weight: DashFontWeight.bold, color: black,
                    align: DashTextAlign.center, monoDigits: true, strokeColor: black, strokeWidthPercent: -17.0)
                c.drawText(text: "\(k)", x: 175.0, y: y, size: size, weight: DashFontWeight.bold, color: black,
                    align: DashTextAlign.center, monoDigits: true, strokeColor: black, strokeWidthPercent: -17.0)
                c.clearShadow()
            }
            c.drawText(text: "\(k)", x: -175.0, y: y, size: size, weight: DashFontWeight.bold, color: col,
                align: DashTextAlign.center, monoDigits: true)
            c.drawText(text: "\(k)", x: 175.0, y: y, size: size, weight: DashFontWeight.bold, color: col,
                align: DashTextAlign.center, monoDigits: true)
        }
    }
}

// Unitless lattice coefficients for a single quadrant. No screen dimensions,
// keepouts or paths are cached. The ordinate affects phase, never column position.
// 9.6 pitches between fronts fit inside the ~13-pitch wing. The next
// crest therefore rises behind the previous one before it reaches the edge.
private struct MiSportCell {
    let x: Double
    let angle: Double
    let aperture: Double
    let text: Double
}

private func fwLattice() -> [[MiSportCell]] {
    var result: [[MiSportCell]] = []
    for j in 0..<9 {
        var row: [MiSportCell] = []
        let y = (toDouble(j) + 0.5) * 0.96
        for i in 9..<22 {
            let x = toDouble(i) + 0.5
            let sq = x * x + y * y
            var dist = x
            for _ in 0..<5 { dist = 0.5 * (dist + sq / dist) }
            let aperture = smoothstep((dist - 9.1) * 0.36) * smoothstep((22.0 - x) * 0.30)
            row.append(MiSportCell(x: x, angle: (dist - 11.9) * 2.0 * DASH_PI / 9.6,
                aperture: aperture, text: smoothstep((x - 10.45) * 0.26)))
        }
        result.append(row)
    }
    return result
}

private let fwCells = fwLattice()

// Work in square LED pitches. Four reflected cells share one continuous
// wave sample. Apply the aperture before colour selection in both passes.
// Stroke the same round paths concentrically, then fill the smaller cores.
// This gives both software renderers the same penumbra without setShadow.
private func fwDrawLEDWave(
    _ c: DashCanvas, _ sp: DashScreenProfile, _ cx: Double, _ cy: Double, _ width: Double,
    _ top: Double, _ bottom: Double, _ sc: Double, _ mix: Double, _ glow: DashColor, _ phase: Double
) {
    if mix <= 0.0019 || bottom - top < 32.0 || width < 64.0 { return }
    // Keep the pitch tied to the dial, not the width of a floating card.
    // Draw a left-hand card in mirrored coordinates to share the cutoff.
    var span = dMin(cy - top, bottom - cy)
    let dock = sp.floatingKeepout != nil
    let step = dock ? dMin(width / 44.0, sc * 22.4) : width / 44.0
    var edge = 25.0
    var sign = 1.0
    if let card = sp.floatingKeepout {
        if sp.floatingAnchor == KeepoutAnchor.bottomRight || sp.floatingAnchor == KeepoutAnchor.bottomLeft {
            span = dMin(span, card.minY - cy)
        } else if sp.floatingAnchor == KeepoutAnchor.topLeft {
            sign = -1.0
            edge = (cx - card.maxX) / step
        } else {
            edge = (card.minX - cx) / step
        }
    }
    if span < 2.0 || step < 1.0 { return }
    let height = dMin(9.3, span / step)
    let rows = floorInt(height + 0.5)
    // In a short wing the crest can travel behind the card. Keep an amber
    // shoulder on the visible side, fading it out before the reserved edge.
    let shoulder = 0.43 * smoothstep((19.0 - edge) / 4.0)
    let fadeStart = shoulder > 0.0 ? 0.0 : edge - 2.8
    let front = phase + 0.32 * (1.0 - dCos(phase))
    let batches = [DashPath(), DashPath(), DashPath(), DashPath(), DashPath(), DashPath(), DashPath(), DashPath()]
    for j in 0..<rows {
        let y = toDouble(j) + 0.5
        let taper = smoothstep((height - y + 0.12) * 0.59)
        // A soft two-axis well over the side readouts. In dock mode the
        // feather ends before the telemetry deck, including a lower card.
        let shade = dock ? 0.0 : 0.76 * (1.0 - smoothstep((y * step / sc - 63.0) / 70.0))
        for cell in fwCells[j] {
            let x = cell.x
            let env = taper * cell.aperture * (1.0 - shade * cell.text)
            let e = env * (0.61 + 0.39 * dCos(cell.angle - front))
            // Reserve the platinum tier for the innermost 1–2 columns.
            let bin = batches[floorInt(e * 7.48)]
            // Radius follows the unquantized signal throughout all eight
            // colour bands, including the transition into the white tip.
            let r = 0.055 + e * 0.157
            let size = r + r
            let lx = -x - r
            let ty = -y - r
            let by = y - r
            bin.addRoundedRect(DashRect(x: lx, y: ty, width: size, height: size), r)
            bin.addRoundedRect(DashRect(x: lx, y: by, width: size, height: size), r)
            if x < fadeStart {
                let rx = x - r
                bin.addRoundedRect(DashRect(x: rx, y: ty, width: size, height: size), r)
                bin.addRoundedRect(DashRect(x: rx, y: by, width: size, height: size), r)
            } else if x < edge - 0.3 {
                let feather = smoothstep((edge - x) / (2.8 - 1.9 * shoulder))
                let light = (e + shoulder * (env - e)) * feather
                let soft = batches[floorInt(light * 7.48)]
                let rad = 0.055 + light * 0.157
                let d = rad + rad
                soft.addRoundedRect(DashRect(x: x - rad, y: -y - rad, width: d, height: d), rad)
                soft.addRoundedRect(DashRect(x: x - rad, y: y - rad, width: d, height: d), rad)
            }
        }
    }

    c.save()
    c.clipRect(rect: DashRect(x: cx - width * 0.5, y: top, width: width, height: bottom - top))
    c.translate(dx: cx, dy: cy)
    c.scale(sx: sign * step, sy: step)
    // Compensate source-over attenuation during a two-pass handoff.
    let a = mix * (1.0 + 0.46 * (1.0 - mix))
    let orange = rgba(255.0, 112.0, 4.0)
    let colors = [rgba(157.0, 88.0, 31.0, 0.27 * a), rgba(194.0, 113.0, 28.0, 0.40 * a),
        rgba(232.0, 131.0, 13.0, 0.62 * a), rgba(255.0, 156.0, 21.0, 0.73 * a),
        withAlpha(mixColor(glow, rgba(255.0, 184.0, 31.0), 0.65), 0.83 * a), withAlpha(mixColor(glow, ultraYellow, 0.57), 0.90 * a),
        rgba(255.0, 225.0, 96.0, 0.96 * a), rgba(255.0, 245.0, 167.0, a)]
    let bloom = DashPath()
    for i in 4..<8 { bloom.addPath(batches[i]) }
    c.strokePath(path: bloom, color: rgba(255.0, 146.0, 10.0, 0.095 * a), lineWidth: 0.315,
        cap: DashLineCap.round, join: DashLineJoin.round)
    for i in 0..<8 {
        let p = batches[i]
        if i >= 3 {
            let brightness = (toDouble(i) - 2.0) * a
            c.strokePath(path: p, color: withAlpha(orange, 0.015 * brightness), lineWidth: 0.48,
                cap: DashLineCap.round, join: DashLineJoin.round)
            c.strokePath(path: p, color: withAlpha(glow, 0.056 * brightness), lineWidth: 0.184,
                cap: DashLineCap.round, join: DashLineJoin.round)
        }
        if i >= 6 {
            c.strokePath(path: p, color: withAlpha(ultraYellow, a * (i == 6 ? 0.16 : 0.29)),
                lineWidth: 0.077, cap: DashLineCap.round, join: DashLineJoin.round)
        }
        c.fillPath(path: p, color: colors[i])
    }
    c.restore()
}

private func fwDrawScrollingSpeedBrackets(
    canvas: DashCanvas, ctx: DashThemeContext, midX: Double, midY: Double, sc: Double,
    speedVal: Double, style: MiSportStyle, limit: Double, dotTop: Double, dotBottom: Double,
    alpha: Double, showNumbers: Bool
) {
    let v = showNumbers ? 208.0 : 148.0
    let r = showNumbers ? 320.0 : 238.0
    let cx = r - v
    let outF = fwLoad(ctx, true)
    let regF = fwLoad(ctx, false)
    let peak = fwHold(ctx, outF)
    let down = regF > 0.0
    let load = down ? regF : outF
    let a = alpha * style.lowPulse
    let arc = style.accentColor
    let focus = 1.0 - style.dotMix
    let hot = mixColor(arc, trackCrimson, style.fire * focus)
    let core = mixColor(style.coreColor, rgba(255.0, 210.0, 213.0), style.fire * focus)
    let tint = down ? kineticEmerald : hot
    canvas.save()
    if style.hpDotMix > 0.0019 {
        let sp = ctx.screen
        let phase = ctx.fx.ambientPhase * 2.0 * DASH_PI
        fwDrawLEDWave(canvas, sp, midX, midY, sp.width - sp.leftInset - sp.rightInset,
            dotTop, dotBottom, sc, style.hpDotMix, rgba(255.0, 181.0, 20.0), phase)
    }
    canvas.translate(dx: midX, dy: midY)
    canvas.scale(sx: sc, sy: sc)
    let master = ctx.signals.hasVehicleGear && ctx.effectiveGear.label == "X1"
    let wasMaster = ctx.fx.previousGearLabel == "X1"
    let shift = smoothstep(style.shiftRaw)
    let wings = master ? (wasMaster ? 0.0 : 1.0 - shift) : (wasMaster ? shift : 1.0)
    let wingAlpha = a * focus * focus * wings
    fwWingPair(canvas, v, v + (limit / sc - v) * 0.96, sc, mixColor(hot, style.horizonGlow, 0.17), core, wingAlpha)
    fwInnerGlow(canvas, v, r, down ? mixColor(arc, tint, 0.31) : arc, (0.26 + 0.09 * load) * a * focus)
    let line = a * (1.0 - 0.57 * style.dotMix)
    let width = dMax(3.0 / sc, 4.8)
    fwArcPair(canvas, cx, r, -22.5, 22.5, withAlpha(arc, 0.22 * a * focus), width * 2.0)
    fwArcPair(canvas, cx, r, -22.5, 22.5, withAlpha(arc, 0.94 * line), width)
    fwArcPair(canvas, cx, r, -8.0, 8.0, withAlpha(style.coreColor, 0.72 * line), 1.4)
    if load > 0.0 {
        let deg = 22.5 * load
        let start = down ? -deg : 0.0
        let end = down ? 0.0 : deg
        if down || style.fire * focus > 0.002 {
            let strength = down ? 1.0 : style.fire * focus
            fwArcPair(canvas, cx, r, start, end, withAlpha(tint, a * strength * 0.48 * focus), width * 2.0)
            fwArcPair(canvas, cx, r, start, end, withAlpha(tint, a * strength), width * 1.28)
        }
        fwArcPair(canvas, cx, r, start, end, withAlpha(down ? rgba(200.0, 255.0, 232.0) : core, line), dMax(1.8 / sc, 2.6))
        fwArcTip(canvas, cx, r, down ? start : end, 4.8, whiteCore, dMax(1.1 / sc, 1.4))
    }
    if peak > 0.0 { fwArcTip(canvas, cx, r, peak * 22.5, 5.5, whiteCore, dMax(1.0 / sc, 1.2)) }
    fwDrawScale(canvas, speedVal, ctx.s.maxScaleKmh <= 35.0, showNumbers, sc, style.scaleColor, alpha * (1.0 - 0.45 * style.dotMix))
    canvas.restore()
}

private func fwBracketScale(_ height: Double, _ half: Double, _ u: Double) -> Double {
    let limit = height >= 150.0 ? height * 0.5 - 23.0 : height * 0.425
    return dClamp(dMin(limit / 122.5, (half - 3.0 * u) / 274.0), 0.36, 1.35)
}

private func fwLineHeight(_ ctx: DashThemeContext) -> Double {
    return dClamp(mHy(ctx.metrics, 4.2), 3.2, 4.2)
}

private func fwTrack(_ c: DashCanvas, _ x: Double, _ y: Double, _ w: Double, _ h: Double, _ a: Double) {
    c.fillRect(rect: DashRect(x: x, y: y - h * 0.5, width: w, height: h), color: withAlpha(whiteCore, 0.16 * a))
}

private func fwFilament(_ c: DashCanvas, _ start: Double, _ end: Double, _ y: Double, _ h: Double,
                        _ lead: DashColor, _ tint: DashColor, _ tip: DashColor, _ a: Double) {
    let w = dAbs(end - start)
    if w < 0.1 { return }
    let x = dMin(start, end)
    c.fillRect(rect: DashRect(x: x, y: y - h, width: w, height: h * 2.0), color: withAlpha(tint, 0.09 * a))
    c.fillLinearGradient(rect: DashRect(x: x, y: y - h * 0.5, width: w, height: h),
        x1: start, y1: y, x2: end, y2: y, colors: [withAlpha(lead, a), withAlpha(tint, a), withAlpha(tip, a)],
        locations: [0.0, 0.54, 1.0])
    c.fillCircle(cx: end, cy: y, radius: h * 0.53, color: withAlpha(lightenColor(tip, 0.63), a))
}

private func fwEnergyLine(_ c: DashCanvas, _ x: Double, _ y: Double, _ w: Double, _ h: Double,
                          _ ctx: DashThemeContext, _ st: MiSportStyle, _ a: Double) {
    fwTrack(c, x, y, w, h, a)
    let battery = ctx.battery.percent != nil
    let ratio = dClamp(battery ? ctx.fx.batFrac : ctx.fx.speedFrac, 0.0, 1.0)
    if ratio > 0.0 && (ctx.battery.percent ?? 100) > 0 {
        let tint = battery ? (st.isLowSoc ? trackCrimson : kineticEmerald) : titanium
        fwFilament(c, x, x + w * ratio, y, h, tint, tint, lightenColor(tint, 0.18), st.lowPulse * a)
    }
}

private func fwDrawUltraPowerBar(canvas: DashCanvas, x: Double, midY: Double, w: Double, h: Double,
                                 sc: Double, ctx: DashThemeContext, alpha: Double, rightwardDrive: Bool) {
    let a = dClamp(alpha, 0.0, 1.0)
    let z = x + w * (rightwardDrive ? 0.34 : 0.66)
    let outF = fwLoad(ctx, true)
    let regF = fwLoad(ctx, false)
    let peak = fwHold(ctx, outF)
    let reach = w * (rightwardDrive ? 0.66 : -0.66)
    fwTrack(canvas, x, midY, w, h, a)
    if outF > 0.0 {
        let fire = smoothstep(dClamp((outF - 0.78) / 0.22, 0.0, 1.0))
        let hot = mixColor(ultraYellow, trackCrimson, fire)
        fwFilament(canvas, z, z + reach * outF, midY, h, whiteCore, ultraYellow, hot, a)
    } else if regF > 0.0 {
        let end = z + w * 0.34 * (rightwardDrive ? -regF : regF)
        fwFilament(canvas, z, end, midY, h, rgba(200.0, 255.0, 232.0), kineticEmerald, kineticEmerald, a)
    }
    if peak > 0.0 {
        canvas.fillCircle(cx: z + reach * peak, cy: midY, radius: h * 0.68, color: withAlpha(whiteCore, a))
    }
    let radius = h * 0.5 + 3.5 * sc
    canvas.drawLine(x1: z, y1: midY - radius, x2: z, y2: midY + radius,
        color: withAlpha(whiteCore, a), width: dMax(1.4, 2.0 * sc), cap: DashLineCap.butt)
}

private func fwDrawGearGlyphText(
    canvas: DashCanvas,
    cx: Double,
    cy: Double,
    fontSize: Double,
    ctx: DashThemeContext,
    st: MiSportStyle,
    alpha: Double
) {
    let gMix = dClamp(ctx.fx.gearMix, 0.0, 1.0) * dClamp(alpha, 0.0, 1.0)
    if !ctx.signals.hasVehicleGear || gMix <= 0.02 {
        return
    }
    let label = ctx.effectiveGear.label
    let shiftPulse = dClamp(ctx.fx.gearShiftPulse, 0.0, 1.0)
    let sz = fontSize * (1.0 + 0.09 * shiftPulse) * (strLen(label) >= 2 ? 0.82 : 1.0)
    let baseCol = st.isLowSoc
        ? rgba(255.0, 69.0, 58.0, gMix)
        : withAlpha(lightenColor(st.modeColor, 0.20 + 0.24 * shiftPulse), gMix)
    let glowCol: DashColor? = shiftPulse > 0.04
        ? withAlpha(st.modeColor, (0.35 + 0.45 * shiftPulse) * gMix)
        : withAlpha(st.modeColor, 0.26 * gMix)

    if smoothstep(ctx.fx.navMix) < 0.24 && ctx.screen.id != "5inch" && ctx.screen.id != "4.3inch" {
        canvas.drawArc(cx: cx, cy: cy, radius: fontSize * 0.85, startDeg: 130.0, endDeg: 410.0,
            color: withAlpha(lightenColor(st.modeColor, 0.54), 0.82 * gMix),
            lineWidth: dMax(1.1, fontSize * 0.054), cap: DashLineCap.butt)
    }
    fwDrawWideText(
        canvas: canvas,
        text: label,
        x: cx,
        y: cy,
        stretchX: strLen(label) >= 2 ? 1.04 : 1.12,
        size: sz,
        weight: DashFontWeight.heavy,
        color: baseCol,
        align: DashTextAlign.center,
        monoDigits: true,
        glowColor: glowCol
    )
}

private func fwDrawPowerReadoutText(
    canvas: DashCanvas,
    rightX: Double,
    y: Double,
    numSize: Double,
    unitSize: Double,
    ctx: DashThemeContext,
    st: MiSportStyle,
    alpha: Double
) {
    let a = dClamp(alpha, 0.0, 1.0)
    // Switch number, title and unit together. Keep a single legible readout.
    let transition = dClamp(ctx.fx.powerMix, 0.0, 1.0)
    let pm = ctx.signals.hasPower ? a * (0.78 + transition * 0.22) : 0.0
    let gm = ctx.signals.hasPower ? 0.0 : a * (1.0 - transition * 0.22)
    let isHighOut = fwLoad(ctx, true) >= fwHighOutput

    if pm > 0.02 {
        let watts = ctx.s.vehiclePowerWatts ?? 0.0
        let wInt = roundInt(watts)
        let numStr = "\(wInt)"
        let valCol = st.isRegen
            ? rgba(40.0, 223.0, 152.0, pm)
            : (isHighOut ? rgba(255.0, 246.0, 192.0, pm) : rgba(255.0, 255.0, 255.0, pm))
        let unitCol = st.isRegen
            ? rgba(40.0, 223.0, 152.0, 0.90 * pm)
            : rgba(226.0, 236.0, 248.0, 0.90 * pm)
        let unitW = unitSize * 1.15
        canvas.drawText(text: "W", x: rightX, y: y + numSize * 0.12, size: unitSize, weight: DashFontWeight.bold, color: unitCol, align: DashTextAlign.right)
        fwDrawWideText(
            canvas: canvas,
            text: numStr,
            x: rightX - unitW,
            y: y,
            stretchX: 1.08,
            size: numSize,
            weight: DashFontWeight.heavy,
            color: valCol,
            align: DashTextAlign.right,
            monoDigits: true
        )
    }

    if gm > 0.02 {
        let gStr = fmtSigned2(ctx.s.longitudinalG)
        let valCol = ctx.s.longitudinalG < -0.04
            ? rgba(40.0, 223.0, 152.0, gm)
            : rgba(255.0, 255.0, 255.0, gm)
        let unitCol = rgba(210.0, 222.0, 236.0, 0.90 * gm)
        let unitW = unitSize * 1.05
        canvas.drawText(text: "G", x: rightX, y: y + numSize * 0.12, size: unitSize, weight: DashFontWeight.bold, color: unitCol, align: DashTextAlign.right)
        fwDrawWideText(
            canvas: canvas,
            text: gStr,
            x: rightX - unitW,
            y: y,
            stretchX: 1.06,
            size: numSize * 0.92,
            weight: DashFontWeight.heavy,
            color: valCol,
            align: DashTextAlign.right,
            monoDigits: true
        )
    }
}

private func fwPowerTitleText(ctx: DashThemeContext, st: MiSportStyle) -> String {
    if ctx.signals.hasPower {
        if st.isRegen {
            return "动能回收"
        }
        if fwLoad(ctx, true) >= fwHighOutput {
            return fwLoad(ctx, true) >= 0.84 ? "巅峰输出" : "高能输出"
        }
        return "瞬时功率"
    }
    return ctx.s.longitudinalG < -0.04 ? "纵向减速" : "纵向加速"
}

private func fwPowerTitleColor(ctx: DashThemeContext, st: MiSportStyle, alpha: Double) -> DashColor {
    if st.isRegen || (!ctx.signals.hasPower && ctx.s.longitudinalG < -0.04) {
        return rgba(40.0, 223.0, 152.0, alpha)
    }
    if ctx.signals.hasPower && (fwLoad(ctx, true) >= fwHighOutput) {
        return withAlpha(fwLoad(ctx, true) >= 0.84 ? mixColor(trackCrimson, rgba(255.0, 201.0, 68.0), st.dotMix) : ultraYellow, alpha)
    }
    return rgba(236.0, 242.0, 250.0, 0.92 * alpha)
}

private func fwCompactPowerLabel(ctx: DashThemeContext, st: MiSportStyle) -> String {
    if ctx.signals.hasPower {
        if st.isRegen {
            return "回收"
        }
        if fwLoad(ctx, true) >= fwHighOutput {
            return fwLoad(ctx, true) >= 0.84 ? "巅峰" : "高能"
        }
        return "功率"
    }
    return ctx.s.longitudinalG < -0.04 ? "减速" : "加速"
}

// ============================================================================
// 4. Unified Lower-Right Essential Telemetry Panel (Navigation Mode)
//    Strictly essential driving data only: Big Speed, Power + Bar, Battery, TPMS
// ============================================================================

private func fwDrawCompactNavTelemetryPanel(
    canvas: DashCanvas,
    rect: DashRect,
    ctx: DashThemeContext,
    pal: DashThemePalette,
    st: MiSportStyle,
    alpha: Double
) {
    let a = dClamp(alpha, 0.0, 1.0)
    if a <= 0.02 || rect.width < 64.0 || rect.height < 72.0 {
        return
    }
    let m = ctx.metrics
    let hiScale = dMax(1.0, m.geomScale)
    let padX = dClamp(rect.width * 0.035, 3.0, 12.0 * hiScale)
    let innerX = rect.x + padX
    let innerW = dMax(56.0, rect.width - padX * 2.0)
    let innerRight = innerX + innerW
    let innerMidX = innerX + innerW * 0.5
    let h = rect.height
    // The space under the native dock is only 74 px on the 4.3" TFT.
    // Keep three rows. TPMS stays on the regular riding screen.
    if ctx.screen.id == "4.3inch" || ctx.screen.id == "5inch" {
        let small = ctx.screen.id == "4.3inch"
        let labelSize = small ? 10.5 : 15.0
        let speed = dashboardSpeedText(ctx.s)
        let big = strLen(speed) >= 3
        let font = dMin(h * 0.48, innerW * (big ? 0.29 : 0.38))
        let mainY = rect.y + h * (small ? 0.20 : 0.235)
        fwDrawWideText(canvas: canvas, text: speed, x: innerX, y: mainY, stretchX: 1.04,
            size: font, weight: DashFontWeight.heavy, color: withAlpha(pal.textPrimary, a),
            align: DashTextAlign.left, monoDigits: true)
        let gear = ctx.signals.hasVehicleGear && ctx.fx.gearMix > 0.02
        let unitX = innerRight - labelSize * 1.25
        canvas.drawText(text: "km/h", x: unitX, y: mainY + (gear ? h * 0.105 : 0.0),
            size: labelSize, weight: DashFontWeight.semibold, color: withAlpha(pal.textSecondary, a), align: DashTextAlign.center)
        if gear {
            fwDrawGearGlyphText(canvas: canvas, cx: unitX, cy: mainY - h * 0.10,
                fontSize: labelSize * 1.28, ctx: ctx, st: st, alpha: a)
        }
        let pwrY = rect.y + h * (small ? 0.531 : 0.585)
        canvas.drawText(text: fwCompactPowerLabel(ctx: ctx, st: st), x: innerX, y: pwrY,
            size: labelSize, weight: DashFontWeight.bold, color: fwPowerTitleColor(ctx: ctx, st: st, alpha: a), align: DashTextAlign.left)
        fwDrawPowerReadoutText(canvas: canvas, rightX: innerRight, y: pwrY, numSize: labelSize * 1.38,
            unitSize: labelSize, ctx: ctx, st: st, alpha: a)
        fwDrawUltraPowerBar(canvas: canvas, x: innerX, midY: rect.y + h * (small ? 0.685 : 0.725),
            w: innerW, h: fwLineHeight(ctx), sc: small ? 0.52 : 0.8, ctx: ctx, alpha: a, rightwardDrive: true)
        let batY = rect.y + h * (small ? 0.834 : 0.864)
        var primary = snapshotClockText(ctx.s)
        var secondary = "\(fmt1(dMax(0.0, ctx.s.displayedTripDistanceKm))) km"
        var tint = pal.textSecondary
        if ctx.battery.percent != nil {
            primary = ctx.battery.percentText
            tint = st.isLowSoc ? rgba(255.0, 78.0, 75.0) : rgba(40.0, 223.0, 152.0)
            secondary = ctx.battery.voltageText ?? ""
            if let km = ctx.s.vehicleRangeKm {
                secondary = "\(roundInt(dMax(0.0, km))) km"
            }
        } else if let voltage = ctx.battery.voltageText {
            primary = voltage
        }
        canvas.drawText(text: primary, x: innerX, y: batY, size: labelSize * 1.12, weight: DashFontWeight.heavy,
            color: withAlpha(tint, a), align: DashTextAlign.left, monoDigits: true)
        canvas.drawText(text: secondary, x: innerRight, y: batY, size: labelSize, weight: DashFontWeight.bold,
            color: withAlpha(pal.textSecondary, a), align: DashTextAlign.right, monoDigits: true)
        if ctx.battery.percent != nil {
            fwEnergyLine(canvas, innerX, rect.y + h * 0.972, innerW, fwLineHeight(ctx), ctx, st, a)
        }
        return
    }
    let barSc = dClamp(dMin(innerW / 180.0, h / 210.0), 0.55, 2.2)

    // 1. Giant Speed + km/h + Pure-Character Gear Centered Underneath
    let hasGear = ctx.signals.hasVehicleGear && ctx.fx.gearMix > 0.02
    let speedStr = dashboardSpeedText(ctx.s)
    let is3 = strLen(speedStr) >= 3
    let speedPt = dClamp(dMin(h * (hasGear ? 0.268 : 0.285), innerW * (is3 ? 0.30 : 0.42)), 23.0, 120.0 * hiScale)
    let speedY = rect.y + h * (hasGear ? 0.145 : 0.195)

    canvas.save()
    canvas.setShadow(blur: 10.0 * m.geomScale, color: rgba(0.0, 0.0, 0.0, 0.88))
    fwDrawWideText(
        canvas: canvas,
        text: speedStr,
        x: innerMidX,
        y: speedY,
        stretchX: is3 ? 1.03 : 1.08,
        size: speedPt,
        weight: DashFontWeight.heavy,
        color: rgba(255.0, 255.0, 255.0, a),
        align: DashTextAlign.center,
        monoDigits: true
    )
    canvas.clearShadow()
    canvas.restore()

    let unitPt = dClamp(h * 0.062, 9.0, 20.0 * hiScale)
    canvas.drawText(
        text: "km/h",
        x: innerMidX,
        y: rect.y + h * (hasGear ? 0.295 : 0.362),
        size: unitPt,
        weight: DashFontWeight.semibold,
        color: rgba(218.0, 230.0, 244.0, 0.86 * a),
        align: DashTextAlign.center
    )

    if hasGear {
        let gearPt = dClamp(h * 0.092, 11.5, 28.0 * hiScale)
        fwDrawGearGlyphText(
            canvas: canvas,
            cx: innerMidX,
            cy: rect.y + h * 0.396,
            fontSize: gearPt,
            ctx: ctx,
            st: st,
            alpha: a
        )
    }

    // 2. Real-Time Power (Integer Watts or ±G) + Signature 66%-Zero-Point Bidirectional Bar
    let pwrRowY = rect.y + h * 0.502
    let pwrBarY = rect.y + h * 0.590
    let pwrLblPt = dClamp(h * 0.064, 9.5, 19.0 * hiScale)
    let pwrNumPt = dClamp(dMin(h * 0.110, innerW * 0.148), 13.5, 38.0 * hiScale)
    let pwrUnitPt = dClamp(pwrNumPt * 0.56, 9.5, 21.0 * hiScale)

    canvas.drawText(
        text: fwCompactPowerLabel(ctx: ctx, st: st),
        x: innerX,
        y: pwrRowY + pwrNumPt * 0.08,
        size: pwrLblPt,
        weight: DashFontWeight.bold,
        color: fwPowerTitleColor(ctx: ctx, st: st, alpha: 0.90 * a),
        align: DashTextAlign.left
    )
    fwDrawPowerReadoutText(
        canvas: canvas,
        rightX: innerRight,
        y: pwrRowY,
        numSize: pwrNumPt,
        unitSize: pwrUnitPt,
        ctx: ctx,
        st: st,
        alpha: a
    )
    fwDrawUltraPowerBar(
        canvas: canvas,
        x: innerX,
        midY: pwrBarY,
        w: innerW,
        h: fwLineHeight(ctx),
        sc: barSc,
        ctx: ctx,
        alpha: a,
        rightwardDrive: true
    )

    // 3. Vehicle Battery (SOC % + Range/Voltage + Emerald SOC Bar; GPS-only degrades cleanly to Trip + Clock)
    let batRowY = rect.y + h * 0.682
    let batBarY = rect.y + h * 0.742
    let batBarH = fwLineHeight(ctx)

    if ctx.battery.percent != nil {
        let socPt = dClamp(h * 0.084, 11.5, 28.0 * hiScale)
        let subPt = dClamp(h * 0.068, 10.0, 22.0 * hiScale)
        let socCol = st.isLowSoc
            ? rgba(255.0, 69.0, 58.0, st.lowPulse * a)
            : rgba(40.0, 223.0, 152.0, a)
        canvas.drawText(
            text: ctx.battery.percentText,
            x: innerX,
            y: batRowY,
            size: socPt,
            weight: DashFontWeight.heavy,
            color: socCol,
            align: DashTextAlign.left,
            monoDigits: true
        )
        let rightBatStr: String
        if let rng = ctx.s.vehicleRangeKm {
            rightBatStr = "\(roundInt(dMax(0.0, rng)))km"
        } else {
            if let vt = ctx.battery.voltageText {
                rightBatStr = vt
            } else {
                rightBatStr = ""
            }
        }
        if !rightBatStr.isEmpty {
            canvas.drawText(
                text: rightBatStr,
                x: innerRight,
                y: batRowY + 1.0,
                size: subPt,
                weight: DashFontWeight.bold,
                color: rgba(216.0, 228.0, 242.0, 0.90 * a),
                align: DashTextAlign.right,
                monoDigits: true
            )
        }
        fwEnergyLine(canvas, innerX, batBarY, innerW, batBarH, ctx, st, a)
    } else {
        let tripPt = dClamp(h * 0.078, 11.0, 22.0)
        let clkPt = dClamp(h * 0.066, 10.0, 18.0)
        canvas.drawText(
            text: "\(fmt1(dMax(0.0, ctx.s.displayedTripDistanceKm))) km",
            x: innerX,
            y: batRowY,
            size: tripPt,
            weight: DashFontWeight.bold,
            color: rgba(255.0, 255.0, 255.0, a),
            align: DashTextAlign.left,
            monoDigits: true
        )
        canvas.drawText(
            text: ctx.battery.voltageText ?? snapshotClockText(ctx.s),
            x: innerRight,
            y: batRowY,
            size: clkPt,
            weight: DashFontWeight.bold,
            color: rgba(180.0, 198.0, 218.0, 0.88 * a),
            align: DashTextAlign.right,
            monoDigits: true
        )
        fwEnergyLine(canvas, innerX, batBarY, innerW, batBarH, ctx, st, a)
    }

    // 4. Stack tire readings when the remaining lane is narrow.
    let tpTop = rect.y + h * 0.774
    let tpH = dMax(20.0, (rect.y + h) - tpTop)
    if hasPriorityTirePressure(ctx) {
        let preferTwoRows = innerW < 214.0 * m.geomScale && tpH >= mSp(m, 16.0) * 1.90
        if preferTwoRows {
            let tpW = dMin(innerW, 172.0 * m.geomScale)
            let tpX = innerMidX - tpW * 0.5
            let tpRect = DashRect(x: tpX, y: tpTop, width: tpW, height: tpH)
            drawTirePressureWidget(canvas: canvas, rect: tpRect, ctx: ctx, pal: pal, showFrame: false)
        } else {
            let estWheelVis = mPx(m, 6.0) + mWx(m, 5.5) + mSp(m, 13.5) * 0.96 + mSp(m, 17.5) * 2.02 + mSp(m, 13.5) * 2.52
            let tpGap = mWx(m, 10.0)
            let tpW = dMin(innerW, dMax(estWheelVis * 2.0 + mWx(m, 26.0), mWx(m, 224.0)))
            let actualHalfW = (tpW - tpGap) * 0.5
            let visSpan = dMin(tpW, actualHalfW + tpGap + estWheelVis)
            let tpX = dClamp(innerMidX - visSpan * 0.5, innerX, innerRight - tpW)
            let tpRect = DashRect(x: tpX, y: tpTop, width: tpW, height: tpH)
            drawTirePressureWidget(canvas: canvas, rect: tpRect, ctx: ctx, pal: pal, showFrame: false)
        }
    } else {
        let src = sourceIndicator(s: ctx.s, darkStyle: true)
        let rowY = tpTop + tpH * 0.54
        let dotR = dMax(2.8, 3.4 * m.geomScale)
        canvas.fillCircle(cx: innerX + dotR, cy: rowY, radius: dotR, color: withAlpha(src.color, a))
        canvas.drawText(
            text: src.label,
            x: innerX + dotR * 2.0 + 6.0 * m.geomScale,
            y: rowY,
            size: dClamp(h * 0.064, 9.5, 16.0),
            weight: DashFontWeight.bold,
            color: rgba(190.0, 206.0, 224.0, 0.88 * a),
            align: DashTextAlign.left,
            monoDigits: true
        )
        canvas.drawText(
            text: ctx.battery.percent != nil ? snapshotClockText(ctx.s) : ctx.s.compassLabel,
            x: innerRight,
            y: rowY,
            size: dClamp(h * 0.064, 9.5, 16.0),
            weight: DashFontWeight.bold,
            color: rgba(216.0, 228.0, 242.0, 0.90 * a),
            align: DashTextAlign.right,
            monoDigits: true
        )
    }
}

// ============================================================================
// 5. Frameless Symmetrical Bottom Telemetry Bar (Cruise Mode: Clock/Source | TPMS | Source/Load)
// ============================================================================

private func fwDrawBottomHairlineBar(
    canvas: DashCanvas,
    axis: Double,
    x: Double,
    lineY: Double,
    w: Double,
    h: Double,
    ctx: DashThemeContext,
    pal: DashThemePalette,
    st: MiSportStyle,
    showClockLeft: Bool,
    hasWallpaper: Bool
) {
    let m = ctx.metrics
    let midY = lineY + h * 0.50

    // The divider sits above the 5" cruise popup. Keep it centred even
    // when the clock and source have to share a shorter row below.
    if !hasWallpaper {
        let lineW = ctx.screen.id == "5inch" ? 2.0 * (axis - x) : w
        fwBeam(canvas, x, lineY, lineW, dMax(1.2, mLine(m, 1.2)), withAlpha(whiteCore, 0.29))
    }

    // Left: Clock (+ Weather Temp) + Status Dot on keepout screens, or Source Dot + Label on clean screens
    let srcInfo = sourceIndicator(s: ctx.s, darkStyle: true)
    let edgeTextSize = dClamp(mSp(m, ctx.screen.id == "5inch" ? 18.5 : 16.5), 12.0, 22.0)
    var leftEndX = x
    if showClockLeft {
        let clk = snapshotClockText(ctx.s)
        canvas.drawText(
            text: clk,
            x: x,
            y: midY,
            size: edgeTextSize,
            weight: DashFontWeight.heavy,
            color: pal.textPrimary,
            align: DashTextAlign.left,
            monoDigits: true
        )
        leftEndX = x + edgeTextSize * 3.25
        if let wt = ctx.s.weather.temperatureC {
            let wtStr = "\(roundInt(wt))°"
            let wtSize = dClamp(mSp(m, 14.5), 11.0, 19.0)
            canvas.drawText(
                text: wtStr,
                x: leftEndX + 8.0 * m.geomScale,
                y: midY + 0.5,
                size: wtSize,
                weight: DashFontWeight.bold,
                color: pal.textSecondary,
                align: DashTextAlign.left,
                monoDigits: true
            )
            leftEndX = leftEndX + 8.0 * m.geomScale + wtSize * 2.1
        }
        let dotR = dMax(3.0, 3.6 * m.geomScale)
        canvas.fillCircle(cx: leftEndX + 10.0 * m.geomScale, cy: midY, radius: dotR, color: srcInfo.color)
        leftEndX = leftEndX + 18.0 * m.geomScale
    } else {
        let dotR = dMax(3.2, 3.8 * m.geomScale)
        canvas.fillCircle(cx: x + dotR, cy: midY, radius: dotR, color: srcInfo.color)
        let srcSz = dClamp(mSp(m, 15.0), 11.5, 19.5)
        canvas.drawText(
            text: srcInfo.label,
            x: x + dotR * 2.0 + 7.0 * m.geomScale,
            y: midY,
            size: srcSz,
            weight: DashFontWeight.bold,
            color: pal.textSecondary,
            align: DashTextAlign.left,
            monoDigits: true
        )
        leftEndX = x + dotR * 2.0 + 7.0 * m.geomScale + srcSz * 4.5
    }

    // The clock and source occupy opposite ends on Ninebot screens.
    let shortCode = ctx.s.isSimulated ? "DEMO" : (ctx.signals.hasBLEMode ? "BLE" : "GPS")
    let source = showClockLeft ? shortCode : "\(ctx.s.compassLabel) \(fmtDeg3(ctx.s.headingDegrees))°"
    let rightText = st.isLowSoc ? "低电预警" : source
    let rightCol = st.isLowSoc
        ? rgba(255.0, 69.0, 58.0, st.lowPulse)
        : (showClockLeft ? pal.textPrimary : pal.textSecondary)
    let rightSize = showClockLeft ? edgeTextSize : dClamp(mSp(m, 15.5), 11.5, 20.5)
    canvas.drawText(
        text: rightText,
        x: x + w,
        y: midY,
        size: rightSize,
        weight: DashFontWeight.heavy,
        color: rightCol,
        align: DashTextAlign.right,
        monoDigits: true
    )
    let rightStartX = x + w - rightSize * (st.isLowSoc ? 4.2 : 3.9)

    // Align TPMS with the speed. Bound the group between the clock and
    // source label even on screens reserving space for a cruise popup.
    let leftBound = leftEndX + 8.0 * m.geomScale
    let rightBound = rightStartX - 8.0 * m.geomScale
    let barMidX = dClamp(axis, leftBound + 45.0, rightBound - 45.0)
    let symHalfSpan = dMin(barMidX - leftBound, rightBound - barMidX)
    let totalAvailW = rightBound - leftBound
    if hasPriorityTirePressure(ctx) && totalAvailW > 110.0 {
        let estWheelVis = mPx(m, 6.0) + mWx(m, 5.5) + mSp(m, 13.5) * 0.96 + mSp(m, 17.5) * 2.02 + mSp(m, 13.5) * 2.52
        let tpGap = mWx(m, 10.0)
        let idealHalfW = dMax(estWheelVis + mWx(m, 15.0), mWx(m, 114.0))
        let maxCenteredW = dMax(110.0, dMin(totalAvailW, symHalfSpan * 2.0))
        let tpW = dMin(maxCenteredW, idealHalfW * 2.0 + tpGap)
        let actualHalfW = (tpW - tpGap) * 0.5
        let visualSpan = dMin(tpW, actualHalfW + tpGap + estWheelVis)
        let tpX = dClamp(barMidX - visualSpan * 0.5, leftBound, rightBound - tpW)
        let tpH = dMin(h * 0.90, mHy(m, 30.0))
        let tpRect = DashRect(x: tpX, y: midY - tpH * 0.5, width: tpW, height: tpH)
        drawTirePressureWidget(canvas: canvas, rect: tpRect, ctx: ctx, pal: pal, showFrame: false)
    } else if totalAvailW > 90.0 && showClockLeft {
        let deg = iMax(0, roundInt(ctx.s.headingDegrees)) % 360
        let headingStr = "\(ctx.s.compassLabel) \(fmtDeg3(toDouble(deg)))°"
        let hSize = dClamp(mSp(m, 14.5), 11.0, 18.5)
        canvas.drawText(
            text: headingStr,
            x: barMidX,
            y: midY,
            size: hSize,
            weight: DashFontWeight.bold,
            color: pal.textMuted,
            align: DashTextAlign.center,
            monoDigits: true
        )
    }
}

// ============================================================================
// 5. Mode A: Clean / Full-Screen Symmetric 3-Column Cockpit (ZEEHO / Phone / Clean)
// ============================================================================

private func fwDrawCleanTopStatusBar(
    canvas: DashCanvas,
    x: Double,
    y: Double,
    w: Double,
    h: Double,
    ctx: DashThemeContext,
    pal: DashThemePalette,
    st: MiSportStyle
) {
    let sc = dMin(ctx.metrics.geomScale, dMin(w / 780.0, h / 46.0))
    let midY = y + h * 0.42
    let bat = ctx.battery

    // Left: Real Vehicle Battery + Range + Emerald SOC bar (never fakes or leaks phone battery!)
    if ctx.battery.percent != nil {
        let txtX = x
        let primarySize = dMax(14.5, 21.0 * sc)
        let leftMain: String
        if let rng = ctx.s.vehicleRangeKm {
            leftMain = "\(bat.percentText)  \(roundInt(dMax(0.0, rng)))km"
        } else {
            if let vt = bat.voltageText {
                leftMain = "\(bat.percentText)  \(vt)"
            } else {
                leftMain = bat.percentText
            }
        }
        canvas.drawText(
            text: leftMain,
            x: txtX,
            y: midY,
            size: primarySize,
            weight: DashFontWeight.bold,
            color: st.isLowSoc ? rgba(255.0, 82.0, 74.0) : pal.textPrimary,
            align: DashTextAlign.left,
            monoDigits: true
        )

        // Optical SOC progress bar beneath battery readout
        let barW = dClamp(toDouble(strLen(leftMain)) * primarySize * 0.56 + 24.0 * sc, 94.0 * sc, w * 0.30)
        let barH = fwLineHeight(ctx)
        let barY = midY + 14.5 * sc
        fwEnergyLine(canvas, x, barY + barH * 0.5, barW, barH, ctx, st, 1.0)
    } else {
        let src = sourceIndicator(s: ctx.s, darkStyle: true)
        canvas.fillCircle(cx: x + 6.0 * sc, cy: midY, radius: dMax(3.5, 4.2 * sc), color: src.color)
        canvas.drawText(
            text: src.label,
            x: x + 16.0 * sc,
            y: midY,
            size: dMax(13.5, 17.5 * sc),
            weight: DashFontWeight.bold,
            color: pal.textPrimary,
            align: DashTextAlign.left,
            monoDigits: true
        )
    }

    // Place a real mode next to the clock. Without a gear, only identify the source.
    let clockSize = dMax(15.0, 21.5 * sc)
    let hasMode = !st.modeName.isEmpty && !st.isLowSoc
    let centerTag: String
    let centerCol: DashColor
    if st.isLowSoc {
        centerTag = "LOW BATTERY"
        centerCol = rgba(255.0, 69.0, 58.0, st.lowPulse)
    } else if !st.modeName.isEmpty {
        centerTag = st.modeName
        centerCol = st.accentColor
    } else if ctx.signals.hasBLEMode {
        centerTag = "ULTRA · BLE"
        centerCol = st.accentColor
    } else if ctx.s.isSimulated {
        centerTag = "DEMO"
        centerCol = rgba(168.0, 132.0, 255.0)
    } else {
        centerTag = "GPS"
        centerCol = rgba(72.0, 168.0, 255.0)
    }
    canvas.drawText(
        text: centerTag,
        x: hasMode ? x + w - clockSize * (ctx.s.weather.temperatureC != nil ? 6.35 : 3.45) : x + w * 0.5,
        y: midY + 1.0 * sc,
        size: dMax(14.5, 20.0 * sc),
        weight: DashFontWeight.heavy,
        color: centerCol,
        align: hasMode ? DashTextAlign.right : DashTextAlign.center,
        kern: 1.4 * sc
    )

    // Right: Real Weather Temp (when available) + Real Clock (`HH:mm`)
    let clockStr = snapshotClockText(ctx.s)
    canvas.drawText(
        text: clockStr,
        x: x + w,
        y: midY + 1.0 * sc,
        size: clockSize,
        weight: DashFontWeight.bold,
        color: pal.textPrimary,
        align: DashTextAlign.right,
        monoDigits: true
    )
    if let tempC = ctx.s.weather.temperatureC {
        let tStr = "\(roundInt(tempC))°"
        let tSize = dMax(14.0, 19.5 * sc)
        canvas.drawText(
            text: tStr,
            x: x + w - clockSize * 3.45,
            y: midY + 1.0 * sc,
            size: tSize,
            weight: DashFontWeight.bold,
            color: pal.textSecondary,
            align: DashTextAlign.right,
            monoDigits: true
        )
    }
}

private func fwDrawFullScreenCockpit(
    canvas: DashCanvas,
    midX: Double,
    stageX: Double,
    stageTop: Double,
    stageW: Double,
    stageH: Double,
    workY0: Double,
    workY1: Double,
    topBarY: Double,
    topBarH: Double,
    botLineY: Double,
    botBarH: Double,
    ctx: DashThemeContext,
    pal: DashThemePalette,
    st: MiSportStyle,
    hasWallpaper: Bool
) {
    let navEase = smoothstep(dClamp(ctx.fx.navMix, 0.0, 1.0))
    // Keep the speed opaque. Only the map and ambient light animate.
    let nonNavAlpha = navEase < 0.24 ? 1.0 : 0.0
    let sc = fwFullScale(stageW, stageH)
    let midY = stageTop + stageH * 0.48

    // 1. Cruise 3-Column Symmetric Stage (with Top Status Bar & Bottom Hairline Bar)
    if nonNavAlpha > 0.02 {
        fwDrawCleanTopStatusBar(
            canvas: canvas,
            x: stageX,
            y: topBarY,
            w: stageW,
            h: topBarH,
            ctx: ctx,
            pal: pal,
            st: st
        )

        let showNums = stageW >= 620.0 * sc
        let bracketHalfH = (showNums ? 122.5 : 91.1) * sc
        let hasGear = ctx.signals.hasVehicleGear && ctx.fx.gearMix > 0.02
        let speedStr = dashboardSpeedText(ctx.s)
        let isThreeDigit = strLen(speedStr) >= 3
        let speedSize = dMax(70.0, (isThreeDigit ? 104.0 : 128.0) * sc)
        if hasWallpaper { canvas.setShadow(blur: 14.0 * sc, color: rgba(0.0, 0.0, 0.0, 0.90)) }
        fwDrawWideText(
            canvas: canvas,
            text: speedStr,
            x: midX,
            y: midY,
            stretchX: isThreeDigit ? 1.04 : 1.12,
            size: speedSize,
            weight: DashFontWeight.heavy,
            color: rgba(255.0, 255.0, 255.0, nonNavAlpha),
            align: DashTextAlign.center,
            monoDigits: true,
            glowColor: fwSpeedGlow(ctx, st)
        )
        if hasWallpaper { canvas.clearShadow() }

        canvas.drawText(
            text: "km/h",
            x: midX,
            y: midY + speedSize * 0.515,
            size: dMax(13.0, 18.0 * sc),
            weight: DashFontWeight.semibold,
            color: rgba(232.0, 240.0, 250.0, 0.88 * nonNavAlpha),
            align: DashTextAlign.center, kern: 0.8 * sc
        )

        if hasGear {
            let gearPt = dMax(18.0, 28.0 * sc)
            let gearCy = midY + bracketHalfH - gearPt * 0.12
            fwDrawGearGlyphText(
                canvas: canvas,
                cx: midX,
                cy: gearCy,
                fontSize: gearPt,
                ctx: ctx,
                st: st,
                alpha: nonNavAlpha
            )
        }

        let wingEdge = fwWingEdge(stageW, sc)
        fwDrawScrollingSpeedBrackets(
            canvas: canvas,
            ctx: ctx,
            midX: midX,
            midY: midY,
            sc: sc,
            speedVal: dMax(0.0, ctx.s.speedKmh),
            style: st, limit: wingEdge - 6.0 * sc,
            dotTop: workY0, dotBottom: botLineY,
            alpha: nonNavAlpha,
            showNumbers: showNums
        )

        if st.dotMix > 0.0 {
            canvas.setShadow(blur: 10.0 * ctx.metrics.geomScale, color: rgba(0.0, 0.0, 0.0, 0.96))
        }
        // Left Frameless Wing: Trip Distance + Progress Bar + Max/Avg Speed + Real Voltage
        let leftAvailRight = midX - wingEdge
        let leftMinX = stageX + 6.0 * sc
        let wingW = dClamp(leftAvailRight - leftMinX, 114.0 * sc, 224.0 * sc)
        let leftX = dMax(leftMinX, leftAvailRight - wingW)
        let barH = fwLineHeight(ctx)

        let distStr = fmt1(dMax(0.0, ctx.s.displayedTripDistanceKm))
        let numSize = dMax(20.0, 40.0 * sc)
        let distSize = dMin(numSize, (wingW - 40.0 * sc) / (toDouble(strLen(distStr)) * 0.68))
        let unitSize = dMax(12.5, 19.5 * sc)
        let topY = midY - 36.0 * sc
        let distCharW = toDouble(strLen(distStr)) * distSize * 0.63
        fwDrawWideText(
            canvas: canvas,
            text: distStr,
            x: leftX,
            y: topY,
            stretchX: 1.08,
            size: distSize,
            weight: DashFontWeight.heavy,
            color: rgba(255.0, 255.0, 255.0, nonNavAlpha),
            align: DashTextAlign.left,
            monoDigits: true
        )
        canvas.drawText(
            text: "km",
            x: leftX + distCharW + 7.0 * sc,
            y: topY + numSize * 0.14,
            size: unitSize,
            weight: DashFontWeight.semibold,
            color: rgba(224.0, 234.0, 246.0, 0.90 * nonNavAlpha),
            align: DashTextAlign.left
        )

        // Mirrored left optical bar
        fwEnergyLine(canvas, leftX, midY, wingW, barH, ctx, st, nonNavAlpha)

        // Lower Row 1: Max Speed / Avg Speed (real ride stats)
        let botY = midY + 34.0 * sc
        let subValSize = dMax(15.5, 24.5 * sc)
        let maxStr = fmt1(dMax(0.0, ctx.s.maxSpeedKmh))
        let avgStr = fmt1(dMax(0.0, ctx.s.avgSpeedKmh))
        canvas.drawText(
            text: "极速 \(maxStr)",
            x: leftX,
            y: botY,
            size: subValSize,
            weight: DashFontWeight.bold,
            color: rgba(255.0, 255.0, 255.0, 0.96 * nonNavAlpha),
            align: DashTextAlign.left,
            monoDigits: true
        )

        // Lower Row 2: Real Battery Voltage (when available) + Avg Speed
        let infoY = botY + 34.0 * sc
        let infoSize = dMin(dMax(13.5, 19.5 * sc), wingW / 10.3)
        if let vt = ctx.battery.voltageText {
            canvas.drawText(
                text: "\(vt)  ·  均速 \(avgStr)",
                x: leftX,
                y: infoY,
                size: infoSize,
                weight: DashFontWeight.bold,
                color: st.isLowSoc
                    ? rgba(255.0, 108.0, 102.0, nonNavAlpha)
                    : rgba(206.0, 224.0, 244.0, 0.92 * nonNavAlpha),
                align: DashTextAlign.left,
                monoDigits: true
            )
        } else {
            canvas.drawText(
                text: "均速 \(avgStr) km/h",
                x: leftX,
                y: infoY,
                size: infoSize,
                weight: DashFontWeight.semibold,
                color: rgba(196.0, 214.0, 234.0, 0.88 * nonNavAlpha),
                align: DashTextAlign.left,
                monoDigits: true
            )
        }

        // Right Frameless Wing: Perfectly Symmetrical Bidirectional Zero-Point Power/G Bar + Peak Power
        let barX = midX + wingEdge
        let barMaxRight = stageX + stageW - 6.0 * sc
        let barW = dMin(wingW, dMax(104.0 * sc, barMaxRight - barX))
        let barRight = barX + barW

        canvas.drawText(
            text: fwPowerTitleText(ctx: ctx, st: st),
            x: barRight,
            y: topY,
            size: dMax(14.0, 21.0 * sc),
            weight: DashFontWeight.bold,
            color: fwPowerTitleColor(ctx: ctx, st: st, alpha: nonNavAlpha),
            align: DashTextAlign.right
        )

        fwDrawUltraPowerBar(
            canvas: canvas,
            x: barX,
            midY: midY,
            w: barW,
            h: barH,
            sc: sc,
            ctx: ctx,
            alpha: nonNavAlpha,
            rightwardDrive: false
        )

        fwDrawPowerReadoutText(
            canvas: canvas,
            rightX: barRight,
            y: botY,
            numSize: numSize,
            unitSize: unitSize,
            ctx: ctx,
            st: st,
            alpha: nonNavAlpha
        )

        if ctx.signals.hasPower {
            let pk = dMax(ctx.s.peakPowerWatts, dMax(0.0, ctx.s.vehiclePowerWatts ?? 0.0))
            if pk >= 80.0 {
                canvas.drawText(
                    text: "峰值 \(roundInt(pk)) W",
                    x: barRight,
                    y: infoY,
                    size: infoSize,
                    weight: DashFontWeight.semibold,
                    color: rgba(206.0, 222.0, 240.0, 0.88 * nonNavAlpha),
                    align: DashTextAlign.right,
                    monoDigits: true
                )
            }
        }

        if st.dotMix > 0.0 { canvas.clearShadow() }
        fwDrawBottomHairlineBar(
            canvas: canvas,
            axis: midX,
            x: stageX,
            lineY: botLineY,
            w: stageW,
            h: botBarH,
            ctx: ctx,
            pal: pal,
            st: st,
            showClockLeft: false,
            hasWallpaper: hasWallpaper
        )
    }

    // 2. Seamless Navigation Split Stage: LEFT Full-Height Map + LOWER-RIGHT Essential Vehicle Telemetry
    if nonNavAlpha == 0.0 {
        let navGap = dMax(10.0, 14.0 * ctx.metrics.geomScale)
        let navW = stageW * 0.655
        let navY = workY0 + 6.0 * ctx.metrics.heightScale
        let navH = dMax(120.0, (workY1 - 6.0 * ctx.metrics.heightScale) - navY)
        let navSlot = SlotPlacement(
            rect: DashRect(x: stageX, y: navY, width: navW, height: navH),
            alpha: 0.45 + 0.55 * navEase,
            scale: 0.96 + 0.04 * navEase
        )
        drawNavViewportWidget(
            canvas: canvas,
            slot: navSlot,
            slideOffsetX: -16.0 * sc * (1.0 - navEase),
            ctx: ctx,
            pal: pal,
            frameStyle: NavFrameStyle.seamlessVignette
        )

        // Subtle vertical divider separating full-height left map and right telemetry column
        let sepX = stageX + navW + navGap * 0.5
        fwDivider(canvas, sepX, navY + 12.0 * ctx.metrics.heightScale, navY + navH - 12.0 * ctx.metrics.heightScale, st.accentColor)

        let rightX = stageX + navW + navGap
        let rightW = dMax(110.0, (stageX + stageW) - rightX)

        // Top-right minimal clock + status header, anchoring core telemetry cleanly in the lower-right panel
        let hiSc = dMax(1.0, ctx.metrics.geomScale)
        let headerH = dClamp(navH * 0.13, 30.0, 56.0 * hiSc)
        let hdrY = navY + headerH * 0.45
        let clkPt = dClamp(headerH * 0.44, 14.0, 24.0 * hiSc)
        let statusTag = ctx.signals.hasBLEMode ? "BLE" : (ctx.s.isSimulated ? "DEMO" : "GPS")
        let statusCol = ctx.signals.hasBLEMode
            ? rgba(40.0, 223.0, 152.0, navEase)
            : rgba(72.0, 168.0, 255.0, navEase)
        canvas.drawText(
            text: statusTag,
            x: rightX + 6.0 * hiSc,
            y: hdrY,
            size: dClamp(clkPt * 0.82, 12.0, 20.0 * hiSc),
            weight: DashFontWeight.heavy,
            color: statusCol,
            align: DashTextAlign.left,
            kern: 1.0
        )
        canvas.drawText(
            text: snapshotClockText(ctx.s),
            x: rightX + rightW - 4.0,
            y: hdrY,
            size: clkPt,
            weight: DashFontWeight.bold,
            color: rgba(240.0, 246.0, 255.0, 0.94 * navEase),
            align: DashTextAlign.right,
            monoDigits: true
        )

        // Anchor essential vehicle data (Big Speed, Power, Battery, TPMS) in the lower-right area
        let panelH = dMin(navH - headerH - 6.0, dMax(navH * 0.72, 235.0 * ctx.metrics.heightScale))
        let panelY = navY + navH - panelH
        let infoRect = DashRect(x: rightX, y: panelY, width: rightW, height: panelH)
        fwDrawCompactNavTelemetryPanel(
            canvas: canvas,
            rect: infoRect,
            ctx: ctx,
            pal: pal,
            st: st,
            alpha: 1.0
        )
    }
}

// ============================================================================
// 6. Mode B: Keepout-Aware Multi-Screen Layout (Ninebot 4.3" / 5" / 7" & Mirrored)
//    - Centre the instrument and shorten only the obstructed wing.
//    - Place navigation beside the floating card and telemetry in the remaining slot.
// ============================================================================

private func fwDrawKeepoutAwareCockpit(
    canvas: DashCanvas,
    heroMidX: Double,
    stage: ResponsiveStage,
    pillarGutter: Double,
    compactEdgeGutter: Double,
    botLineY: Double,
    botBarH: Double,
    ctx: DashThemeContext,
    pal: DashThemePalette,
    st: MiSportStyle,
    hasWallpaper: Bool
) {
    let m = ctx.metrics
    let sp = ctx.screen
    let W = sp.width
    let workY0 = sp.topInset
    let workY1 = dMax(workY0 + 120.0, fwWorkBottom(sp))
    let navEase = smoothstep(dClamp(ctx.fx.navMix, 0.0, 1.0))
    // Keep the speed opaque. Only the map and ambient light animate.
    let nonNavAlpha = navEase < 0.24 ? 1.0 : 0.0

    // --- A. Cruise layout ---
    if nonNavAlpha > 0.02 {
        let upperRect = stage.upperFreeRect
        let heroMidY = upperRect.midY
        let symHalfW = fwDialRoom(sp, heroMidX, pillarGutter)

        let scH = upperRect.height / 216.0
        let showBracketNums = symHalfW >= 102.0 * scH
        let showBrackets = symHalfW >= 80.0 * scH
        let horizLimit = (symHalfW - 8.0 * m.geomScale) / (showBracketNums ? 212.0 : 152.0)
        let bracketSc = showBracketNums
            ? fwBracketScale(upperRect.height, symHalfW, m.geomScale)
            : dMin(upperRect.height * 0.445 / 91.1, horizLimit)
        let bracketHalfH = (showBracketNums ? 122.5 : 91.1) * bracketSc

        let hasGear = ctx.signals.hasVehicleGear && ctx.fx.gearMix > 0.02
        let speedStr = dashboardSpeedText(ctx.s)
        let isThreeDigit = strLen(speedStr) >= 3
        let baseSpeedPt = isThreeDigit ? 84.0 : 106.0
        let bracketCapPt = bracketSc * (isThreeDigit ? 108.0 : 132.0)
        let speedPt = dMin(
            dMin(mSp(m, baseSpeedPt), upperRect.height * 0.48),
            showBrackets ? bracketCapPt : (symHalfW * 0.90)
        )

        // Align the speed with the two index pointers.
        if hasWallpaper { canvas.setShadow(blur: 12.0 * m.geomScale, color: rgba(0.0, 0.0, 0.0, 0.90)) }
        fwDrawWideText(
            canvas: canvas,
            text: speedStr,
            x: heroMidX,
            y: heroMidY,
            stretchX: isThreeDigit ? 1.04 : 1.12,
            size: speedPt,
            weight: DashFontWeight.heavy,
            color: rgba(255.0, 255.0, 255.0, nonNavAlpha),
            align: DashTextAlign.center,
            monoDigits: true,
            glowColor: fwSpeedGlow(ctx, st)
        )
        if hasWallpaper { canvas.clearShadow() }

        canvas.drawText(
            text: "km/h",
            x: heroMidX,
            y: heroMidY + speedPt * 0.515,
            size: dMax(10.5, mSp(m, 14.8) * dMin(1.0, scH * 1.05)),
            weight: DashFontWeight.semibold,
            color: rgba(226.0, 236.0, 248.0, 0.88 * nonNavAlpha),
            align: DashTextAlign.center, kern: 0.8 * bracketSc
        )

        if hasGear {
            let gearPt = dClamp(speedPt * 0.25, 13.0, 30.0)
            let gearCy = showBrackets
                ? (heroMidY + bracketHalfH - gearPt * 0.12)
                : (heroMidY + speedPt * 0.78)
            fwDrawGearGlyphText(
                canvas: canvas,
                cx: heroMidX,
                cy: gearCy,
                fontSize: gearPt,
                ctx: ctx,
                st: st,
                alpha: nonNavAlpha
            )
        }

        if showBrackets {
            fwDrawScrollingSpeedBrackets(
                canvas: canvas,
                ctx: ctx,
                midX: heroMidX,
                midY: heroMidY,
                sc: bracketSc,
                speedVal: dMax(0.0, ctx.s.speedKmh),
                style: st, limit: symHalfW - 2.0 * m.geomScale,
                dotTop: workY0, dotBottom: sp.id == "4.3inch" ? workY1 : botLineY,
                alpha: nonNavAlpha,
                showNumbers: showBracketNums
            )
        }

        let midSlot = stage.midLoadSlot.rect
        let bandX0 = dMax(midSlot.minX, sp.leftInset + pillarGutter)
        let bandX1 = dMin(midSlot.maxX, W - sp.rightInset - pillarGutter)
        let normalBottom = dMax(midSlot.maxY, botLineY - mHy(m, 10.0))
        let availMidBotY = sp.id == "4.3inch" ? botLineY - 2.0 : (sp.id == "5inch" ? botLineY - 4.0 : normalBottom)
        let bandH = dMax(42.0, availMidBotY - midSlot.minY)
        let bandMidY = (midSlot.minY + availMidBotY) * 0.5 + (sp.id == "5inch" ? 3.0 : 0.0)
        let wingGap = mWx(m, 26.0)
        let leftWingW = heroMidX - wingGap * 0.5 - bandX0
        let rightWingX = heroMidX + wingGap * 0.5
        let rightWingW = bandX1 - rightWingX
        let barH = fwLineHeight(ctx)
        let wingSc = dMin(m.geomScale, bandH / 106.0)

        let topRowY = bandMidY - dClamp(bandH * 0.27, mHy(m, 20.0), mHy(m, 34.0))
        let botRowY = bandMidY + dClamp(bandH * 0.29, mHy(m, 22.0), mHy(m, 36.0))

        // Left Wing: Trip Distance + SOC/Battery + Optical Bar + Voltage & Avg
        let distStr = fmt1(dMax(0.0, ctx.s.displayedTripDistanceKm))
        let tripNumSz = dMin(dClamp(mSp(m, 26.0), 17.5, 34.0), leftWingW * 0.52 / (toDouble(strLen(distStr)) * 0.66 + 2.0))
        let subSz = dClamp(mSp(m, 15.5), 11.5, 20.0)
        canvas.drawText(
            text: "\(distStr) km",
            x: bandX0,
            y: topRowY,
            size: tripNumSz,
            weight: DashFontWeight.heavy,
            color: rgba(255.0, 255.0, 255.0, nonNavAlpha),
            align: DashTextAlign.left,
            monoDigits: true
        )

        if ctx.battery.percent != nil {
            let batTopStr: String
            if let rng = ctx.s.vehicleRangeKm {
                batTopStr = "\(ctx.battery.percentText) · \(roundInt(dMax(0.0, rng)))km"
            } else {
                batTopStr = ctx.battery.percentText
            }
            canvas.drawText(
                text: batTopStr,
                x: bandX0 + leftWingW,
                y: topRowY + mHy(m, 2.0),
                size: dClamp(mSp(m, 18.0), 12.5, 24.0),
                weight: DashFontWeight.bold,
                color: st.isLowSoc
                    ? rgba(255.0, 69.0, 58.0, st.lowPulse * nonNavAlpha)
                    : rgba(40.0, 223.0, 152.0, nonNavAlpha),
                align: DashTextAlign.right,
                monoDigits: true
            )
        } else {
            canvas.drawText(
                text: "极速 \(fmt1(dMax(0.0, ctx.s.maxSpeedKmh)))",
                x: bandX0 + leftWingW,
                y: topRowY + mHy(m, 2.0),
                size: subSz,
                weight: DashFontWeight.bold,
                color: withAlpha(pal.textSecondary, nonNavAlpha),
                align: DashTextAlign.right,
                monoDigits: true
            )
        }

        fwEnergyLine(canvas, bandX0, bandMidY, leftWingW, barH, ctx, st, nonNavAlpha)

        let avgStr = fmt1(dMax(0.0, ctx.s.avgSpeedKmh))
        if let vt = ctx.battery.voltageText {
            canvas.drawText(
                text: vt,
                x: bandX0,
                y: botRowY,
                size: dClamp(mSp(m, 18.0), 13.0, 23.0),
                weight: DashFontWeight.bold,
                color: st.isLowSoc
                    ? rgba(255.0, 108.0, 102.0, nonNavAlpha)
                    : rgba(226.0, 238.0, 252.0, nonNavAlpha),
                align: DashTextAlign.left,
                monoDigits: true
            )
            canvas.drawText(
                text: "均速 \(avgStr)",
                x: bandX0 + leftWingW,
                y: botRowY,
                size: subSz,
                weight: DashFontWeight.semibold,
                color: withAlpha(pal.textSecondary, nonNavAlpha),
                align: DashTextAlign.right,
                monoDigits: true
            )
        } else {
            canvas.drawText(
                text: "均速 \(avgStr) km/h",
                x: bandX0,
                y: botRowY,
                size: subSz,
                weight: DashFontWeight.bold,
                color: withAlpha(pal.textSecondary, nonNavAlpha),
                align: DashTextAlign.left,
                monoDigits: true
            )
        }

        // Right Wing: Power/G Title + Signature 66%-Zero-Point Bidirectional Stepless Bar + Giant Integer Watts
        let rightWingMaxX = rightWingX + rightWingW
        canvas.drawText(
            text: fwPowerTitleText(ctx: ctx, st: st),
            x: rightWingMaxX,
            y: topRowY + mHy(m, 2.0),
            size: dClamp(mSp(m, 17.5), 12.5, 23.0),
            weight: DashFontWeight.bold,
            color: fwPowerTitleColor(ctx: ctx, st: st, alpha: nonNavAlpha),
            align: DashTextAlign.right
        )

        if ctx.signals.hasPower {
            let pk = dMax(ctx.s.peakPowerWatts, dMax(0.0, ctx.s.vehiclePowerWatts ?? 0.0))
            if pk >= 80.0 {
                canvas.drawText(
                    text: "峰值 \(roundInt(pk)) W",
                    x: rightWingX,
                    y: topRowY + mHy(m, 2.0),
                    size: subSz,
                    weight: DashFontWeight.semibold,
                    color: withAlpha(pal.textSecondary, nonNavAlpha),
                    align: DashTextAlign.left,
                    monoDigits: true
                )
            }
        }

        fwDrawUltraPowerBar(
            canvas: canvas,
            x: rightWingX,
            midY: bandMidY,
            w: rightWingW,
            h: barH,
            sc: wingSc,
            ctx: ctx,
            alpha: nonNavAlpha,
            rightwardDrive: false
        )

        fwDrawPowerReadoutText(
            canvas: canvas,
            rightX: rightWingMaxX,
            y: botRowY,
            numSize: dClamp(mSp(m, 29.0), 18.5, 38.0),
            unitSize: dClamp(mSp(m, 16.0), 11.5, 21.0),
            ctx: ctx,
            st: st,
            alpha: nonNavAlpha
        )

        // Bottom Hairline Bar (Clock + Weather + Frameless 17.5pt TPMS + Mode Tag)
        let lowLeft = stage.lowerLeftSlot.rect
        let lowRight = stage.lowerRightSlot.rect
        let botX0 = dMax(lowLeft.minX, sp.leftInset + pillarGutter)
        let botX1 = fwPopupEdge(sp, dMin(lowRight.maxX, W - sp.rightInset - pillarGutter))
        let botW = dMax(180.0, botX1 - botX0)

        fwDrawBottomHairlineBar(
            canvas: canvas,
            axis: heroMidX,
            x: botX0,
            lineY: botLineY,
            w: botW,
            h: botBarH,
            ctx: ctx,
            pal: pal,
            st: st,
            showClockLeft: true,
            hasWallpaper: hasWallpaper
        )
    }

    // --- B. Navigation Mode: Full-Height LEFT Map + Lower-Right Compact Essential Vehicle Info ---
    if nonNavAlpha == 0.0 {
        let navPadV = dMax(4.0, 5.0 * m.heightScale)
        let navTopY = workY0 + navPadV
        let navBotY = workY1 - navPadV
        let navH = dMax(110.0, navBotY - navTopY)
        let gapX = dMax(8.0, 10.0 * m.geomScale)

        let leftBound = sp.leftInset + pillarGutter
        let rightBound = W - sp.rightInset - compactEdgeGutter

        var navRect = DashRect(x: leftBound, y: navTopY, width: dMax(140.0, (rightBound - leftBound) * 0.68), height: navH)
        var infoRect = DashRect(x: navRect.maxX + gapX, y: navTopY + navH * 0.45, width: dMax(90.0, rightBound - navRect.maxX - gapX), height: navH * 0.55)
        var slideSign = -1.0
        var sepX = navRect.maxX + gapX * 0.5
        var sepY0 = infoRect.minY
        var sepY1 = infoRect.maxY

        if let fk = sp.floatingKeepout {
            if sp.floatingAnchor == KeepoutAnchor.topRight {
                // Standard Ninebot (5" / 4.3" / 7"): FULL-HEIGHT LEFT Map + Lower-Right Info Panel below `fk`
                let mapRight = fwPopupEdge(sp, fk.minX - gapX)
                navRect = DashRect(x: leftBound, y: navTopY, width: dMax(140.0, mapRight - leftBound), height: navH)
                let infoTop = fk.maxY + dMax(5.0, 6.0 * m.heightScale)
                let infoBottom = sp.id == "5inch" ? dMin(navBotY, 399.0) : navBotY
                infoRect = DashRect(
                    x: fk.minX + 2.0,
                    y: infoTop,
                    width: dMax(88.0, rightBound - (fk.minX + 2.0)),
                    height: dMax(0.0, infoBottom - infoTop)
                )
                slideSign = -1.0
                sepX = mapRight + gapX * 0.55
                sepY0 = infoTop + 4.0
                sepY1 = infoBottom - 4.0
            } else if sp.floatingAnchor == KeepoutAnchor.topLeft {
                // Mirrored Top-Left Keepout: FULL-HEIGHT RIGHT Map + Lower-Left Info Panel below `fk`
                let mapLeft = fk.maxX + gapX
                let rightNavEdge = W - sp.rightInset - pillarGutter
                navRect = DashRect(x: mapLeft, y: navTopY, width: dMax(140.0, rightNavEdge - mapLeft), height: navH)
                let infoTop = fk.maxY + dMax(5.0, 6.0 * m.heightScale)
                let infoLeft = sp.leftInset + compactEdgeGutter
                infoRect = DashRect(
                    x: infoLeft,
                    y: infoTop,
                    width: dMax(88.0, fk.maxX - infoLeft),
                    height: dMax(90.0, navBotY - infoTop)
                )
                slideSign = 1.0
                sepX = fk.maxX + gapX * 0.45
                sepY0 = infoTop + 4.0
                sepY1 = navBotY - 4.0
            } else if sp.floatingAnchor == KeepoutAnchor.bottomRight {
                // Bottom-Right Keepout: FULL-HEIGHT LEFT Map + Upper-Right Info Panel above `fk`
                let mapRight = fwPopupEdge(sp, fk.minX - gapX)
                navRect = DashRect(x: leftBound, y: navTopY, width: dMax(140.0, mapRight - leftBound), height: navH)
                let infoBot = fk.minY - dMax(5.0, 6.0 * m.heightScale)
                infoRect = DashRect(
                    x: fk.minX + 2.0,
                    y: navTopY,
                    width: dMax(88.0, rightBound - (fk.minX + 2.0)),
                    height: dMax(90.0, infoBot - navTopY)
                )
                slideSign = -1.0
                sepX = fk.minX - gapX * 0.45
                sepY0 = navTopY + 4.0
                sepY1 = infoBot - 4.0
            }
        }

        let navSlot = SlotPlacement(
            rect: navRect,
            alpha: 0.45 + 0.55 * navEase,
            scale: 0.96 + 0.04 * navEase
        )
        drawNavViewportWidget(
            canvas: canvas,
            slot: navSlot,
            slideOffsetX: slideSign * 16.0 * m.geomScale * (1.0 - navEase),
            ctx: ctx,
            pal: pal,
            frameStyle: NavFrameStyle.seamlessVignette
        )

        // Subtle vertical divider between full-height map and compact essential vehicle info panel
        fwDivider(canvas, sepX, sepY0, sepY1, st.accentColor)

        fwDrawCompactNavTelemetryPanel(
            canvas: canvas,
            rect: infoRect,
            ctx: ctx,
            pal: pal,
            st: st,
            alpha: 1.0
        )
    }
}

// ============================================================================
// 7. Public Main Theme Entry (`// entry: drawMiSportUltraTheme`)
// ============================================================================

public func drawMiSportUltraTheme(
    canvas: DashCanvas,
    powerFX: PowerFXState,
    reactiveFX: ReactiveThemeState,
    s: TelemetrySnapshot
) {
    // Integrate the rate, not elapsed time times the latest rate. Both passes
    // read this one clock, including a zero-delay nitro transition.
    let previousPhase = reactiveFX.ambientPhase
    let ctx = beginReactiveThemeFrame(
        themeKey: "misport_ultra",
        canvas: canvas,
        state: reactiveFX,
        powerFX: powerFX,
        s: s
    )
    let sp = ctx.screen
    let m = ctx.metrics
    let W = sp.width
    let H = sp.height
    let u = m.geomScale

    let st = fwResolveStyle(ctx: ctx)
    if st.dotMix <= 0.0019 {
        reactiveFX.ambientPhase = 0.0
    } else if reactiveFX.didSnap {
        reactiveFX.ambientPhase = sp.floatingKeepout != nil ? 0.06 : 0.34
    } else {
        // The LED band covers only part of the display radius. Scale the
        // cadence to this shorter run, and use the host's filtered inputs.
        let load = smoothstep((reactiveFX.loadOutFrac - fwHighOutput) / (1.0 - fwHighOutput))
        let speed = reactiveFX.speedFrac
        let drive = 1.22 + 0.56 * load + 0.36 * speed
        let boost = 2.02 + 0.22 * speed + 0.30 * dClamp(s.nitro.intensity, 0.0, 1.0)
        let rate = dLerp(drive, boost, reactiveFX.nitroMix)
        reactiveFX.ambientPhase = dRem(previousPhase + reactiveFX.dt * rate, 1.0)
    }
    let pal = fwMakePalette(st: st)
    let breath = 0.93 + 0.07 * dSin(fwPeriodicRad(now: ctx.now, periodSec: 6.5))

    let hasFloatingKeepout = sp.floatingAnchor != KeepoutAnchor.none && sp.floatingKeepout != nil
    let workX0 = sp.leftInset
    let workX1 = dMax(workX0 + 160.0, W - sp.rightInset)
    let axis = fwAxis(sp, workX1 - workX0)
    let workY0 = sp.topInset
    let workY1 = dMax(workY0 + 120.0, fwWorkBottom(sp))
    let workH = workY1 - workY0

    // Clean frameless outer padding (reclaimed after removing side light bars!)
    let edgeGutter = dClamp(W * 0.018, 10.0 * u, 22.0 * u)
    let compactEdgeGutter = dClamp(W * 0.012, 6.0 * u, 14.0 * u)

    let stage = resolveResponsiveStage(ctx: ctx, policy: UpperLayoutPolicy.expandHeroWhenNoNav)
    let navEase = smoothstep(dClamp(ctx.fx.navMix, 0.0, 1.0))

    let hasWallpaper = canvas.hasCustomWallpaper
    canvas.fillRect(rect: DashRect(x: 0.0, y: 0.0, width: W, height: H), color: pal.bgPrimary)
    canvas.save()
    canvas.clipOutKeepouts()
    canvas.clipRect(rect: DashRect(x: workX0, y: workY0, width: workX1 - workX0, height: workH))
    if hasWallpaper {
        let painted = drawThemeBackdrop(canvas: canvas, ctx: ctx, fallbackOuterColor: pal.bgPrimary)
        if painted && sp.id == "5inch" {
            canvas.fillRect(rect: DashRect(x: 616.0, y: 404.0, width: 229.0, height: 65.0), color: pal.bgPrimary)
        }
    }

    // Compact single-row bottom telemetry bar (lowered close to the bottom edge across all screen profiles)
    let botBarH = hasFloatingKeepout
        ? fwDockBarHeight(sp, m, workH)
        : dClamp(workH * 0.082, 26.0 * u, 40.0 * u)
    let botLineY = workY1 - botBarH

    var horizonCeilingY = workY0
    if sp.floatingAnchor == KeepoutAnchor.topRight || sp.floatingAnchor == KeepoutAnchor.topLeft {
        if let fk = sp.floatingKeepout {
            horizonCeilingY = fk.maxY + 2.0
        }
    }

    if navEase < 0.24 {
        let dockRim = sp.floatingAnchor == KeepoutAnchor.bottomRight ? stage.midLoadSlot.rect.minY : horizonCeilingY
        let rim = hasFloatingKeepout ? dockRim : botLineY - workH * 0.245
        fwDrawGearShiftLayer(canvas, axis, workX1 - workX0, rim, botLineY, st, breath, u, hasWallpaper, fwLoad(ctx, true))
    }

    if hasFloatingKeepout {
        fwDrawKeepoutAwareCockpit(
            canvas: canvas,
            heroMidX: axis,
            stage: stage,
            pillarGutter: edgeGutter,
            compactEdgeGutter: compactEdgeGutter,
            botLineY: botLineY,
            botBarH: botBarH,
            ctx: ctx,
            pal: pal,
            st: st,
            hasWallpaper: hasWallpaper
        )
    } else {
        let stageX = workX0 + edgeGutter
        let stageRight = workX1 - edgeGutter
        let stageW = dMax(240.0, stageRight - stageX)
        let topBarY = workY0 + dMax(4.0, workH * 0.022)
        let topBarH = dClamp(workH * 0.108, 36.0 * u, 58.0 * u)
        let stageTop = topBarY + topBarH + 4.0 * m.heightScale
        let stageH = dMax(130.0, botLineY - stageTop)

        fwDrawFullScreenCockpit(
            canvas: canvas,
            midX: axis,
            stageX: stageX,
            stageTop: stageTop,
            stageW: stageW,
            stageH: stageH,
            workY0: workY0,
            workY1: workY1,
            topBarY: topBarY,
            topBarH: topBarH,
            botLineY: botLineY,
            botBarH: botBarH,
            ctx: ctx,
            pal: pal,
            st: st,
            hasWallpaper: hasWallpaper
        )
    }

    canvas.restore()
    if sp.id == "4.3inch" {
        canvas.fillRect(rect: DashRect(x: 0.0, y: workY1, width: W, height: H - workY1), color: pal.bgPrimary)
    }
}

// Nitro runs after the host restores the physical ZEEHO viewport.
public func drawMiSportUltraNitro(canvas: DashCanvas, ctx: NitroEffectContext) {
    let a = dClamp(ctx.reactiveFX.nitroMix, 0.0, 1.0)
    if a < 0.0019 || ctx.reactiveFX.navMix > 0.08 || isNavigationSessionActive(ctx.s.navigation) || (ctx.s.vehicleBatteryPercent ?? 100) <= 18 || (ctx.s.vehiclePowerWatts ?? 0.0) < 0.0 {
        return
    }
    let sp = ctx.screen
    let zeeho = sp.id == "zeeho_6.2inch"
    let fit = zeeho ? dMin(sp.width / 848.0, sp.height / 432.0) : 1.0
    let w = zeeho ? 848.0 : sp.width - sp.leftInset - sp.rightInset
    let u = zeeho ? 1.0 : ctx.metrics.geomScale
    let top = zeeho ? 48.0 : sp.topInset
    let h = zeeho ? 432.0 : sp.height - sp.bottomInset - top
    let gutter = dClamp((zeeho ? w : sp.width) * 0.018, 10.0 * u, 22.0 * u)
    let mid = fwAxis(sp, w)
    var cy = top
    var sc = 1.0
    var dotBottom = top + h
    if let fk = sp.floatingKeepout {
        let lower = sp.floatingAnchor == KeepoutAnchor.bottomRight || sp.floatingAnchor == KeepoutAnchor.bottomLeft
        let free = dMax(64.0, lower ? h * 0.509 : dClamp(fk.maxY - top, h * 0.42, h * 0.62))
        let half = fwDialRoom(sp, mid, gutter)
        let workH = fwWorkBottom(sp) - top
        dotBottom = sp.id == "4.3inch" ? fwWorkBottom(sp) : top + workH - fwDockBarHeight(sp, ctx.metrics, workH)
        sc = fwBracketScale(free, half, u)
        cy = top + free * 0.5
    } else {
        let stageW = w - 2.0 * gutter
        let header = dMax(4.0, h * 0.022) + dClamp(h * 0.108, 36.0 * u, 58.0 * u) + 4.0 * (zeeho ? 1.0 : ctx.metrics.heightScale)
        let stageH = dMax(130.0, h - dClamp(h * 0.082, 26.0 * u, 40.0 * u) - header)
        dotBottom = top + header + stageH
        cy = top + header + stageH * 0.48
        sc = fwFullScale(stageW, stageH)
    }
    canvas.save()
    canvas.clipOutKeepouts()
    if zeeho {
        canvas.translate(dx: (sp.width - w * fit) * 0.5, dy: (sp.height - h * fit) * 0.5 - top * fit)
        canvas.scale(sx: fit, sy: fit)
    }
    // The base pass owns the clock. The immediate (zero-delay) overlay can
    // have activeMix == 1 on its first frame while nitroMix is still easing.
    let phase = ctx.reactiveFX.ambientPhase * 2.0 * DASH_PI
    let pulse = 0.76 + 0.24 * dSin(phase)
    let glow = mixColor(rgba(255.0, 181.0, 20.0), ctx.scheme.speedGlow, 0.32)
    fwDrawLEDWave(canvas, sp, mid, cy, w, top, dotBottom, sc, a, glow, phase)
    canvas.translate(dx: mid, dy: cy)
    canvas.scale(sx: sc, sy: sc)
    fwArcPair(canvas, 112.0, 323.0, -22.5, 22.5, withAlpha(glow, a * pulse * 0.21), 5.0)
    canvas.restore()
}
