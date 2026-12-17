// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).

// Unofficial derivative by SilenceXSJ, modified 2026-12-18.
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
// version: 1.4.12
// name: MiSport Ultra
// shortTag: 亮金双弧仪表
// subtitle: SU7 Ultra 风格 · 高能金色点阵 · 氮气加速光浪
// description: 基于 @Fancy 的 MiSport 1.1.1 改制的非官方主题。高功率或氮气触发时，双弧和刻度淡出，金色点阵从车速中心向外扩散。功率在码表下方居中，回收时转为绿色，电量和电压在右侧显示。4.3 寸采用细弧与单行读数，时钟、胎压和天气避开原车指示灯。支持导航分屏与自定义壁纸。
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
    // The 4.3" footer occupies gaps in the native strip below fwWorkBottom.
    if sp.id == "4.3inch" { return 0.0 }
    if sp.id == "5inch" { return 78.0 }
    return dClamp(workH * 0.123, mHy(m, 40.0), mHy(m, 60.0))
}

private func fwPopupEdge(_ sp: DashScreenProfile, _ right: Double) -> Double {
    return sp.id == "5inch" ? dMin(608.0, right) : right
}

// Use the unobstructed upper span for the dial and both light passes.
// A lower card only constrains the readouts. No card keeps the logical
// canvas width, including ZEEHO's pre-transform coordinates.
private func fwInstrumentWidth(_ sp: DashScreenProfile, _ width: Double) -> Double {
    if let card = sp.floatingKeepout {
        if sp.floatingAnchor == KeepoutAnchor.topRight { return card.minX - sp.leftInset }
        if sp.floatingAnchor == KeepoutAnchor.topLeft { return sp.leftInset + width - card.maxX }
    }
    return width
}

private func fwAxis(_ sp: DashScreenProfile, _ width: Double) -> Double {
    let half = fwInstrumentWidth(sp, width) * 0.5
    return sp.leftInset + (sp.floatingAnchor == KeepoutAnchor.topLeft ? width - half : half)
}

// The two rendering passes must use identical bounds. Reserve the readouts
// and native footer first, then give the remaining height to the instrument.
private struct MiSportDial {
    let y: Double
    let scale: Double
    let row: Double
    let unit: Double
    let waveBottom: Double
}

private func fwDial(_ sp: DashScreenProfile, _ width: Double, _ top: Double, _ bottom: Double) -> MiSportDial {
    let span = fwInstrumentWidth(sp, width)
    let h = bottom - top
    let unit = dMin(span / 348.0, h / 207.0)
    // The 480 × 272 panel fits voltage beside charge on one line.
    // Centre the smaller instrument lower, retaining the dock's axis.
    if sp.id == "4.3inch" {
        return MiSportDial(y: top + 90.0 * unit, scale: 0.47 * unit,
            row: bottom - 16.0 * unit, unit: unit, waveBottom: bottom - 31.0 * unit)
    }
    let row = bottom - 30.0 * unit
    // Leave room above the readouts for the gear, and outside each
    // 208-unit arc for the outward travelling wave.
    var floor = bottom - 51.0 * unit
    if sp.floatingAnchor == KeepoutAnchor.bottomRight || sp.floatingAnchor == KeepoutAnchor.bottomLeft {
        if let card = sp.floatingKeepout { floor = dMin(floor, card.minY - 2.0 * unit) }
    }
    // Fit the arc tips while preserving room for the unit and gear.
    let field = dMax(0.1, dMin(span / 592.0, (floor - top - 12.0 * unit) / 245.0))
    return MiSportDial(y: (floor + top) * 0.5, scale: 0.94 * field,
        row: row, unit: unit, waveBottom: floor)
}

private let fwHighOutput = 0.72

// These three animation channels belong to the renderer. Capture them
// before beginReactiveThemeFrame advances the host's generic effects.
private struct MiSportWave {
    let phase: Double
    let strength: Double
    let remaining: Double
}

// The last quarter-cycle is reserved for bringing the dial back.
private let fwDialRecovery = 0.25
private let fwLead = 0.206

private func fwCrestGain(_ t: Double) -> Double {
    return smoothstep((t + fwLead) / 0.148) * smoothstep((0.979 - t) / 0.096)
}

private func fwWaveRate(_ ctx: DashThemeContext) -> Double {
    // Use the selected scale even on hosts that floor speedFrac at 40 km/h.
    let scale = ctx.s.maxScaleKmh > 0.0 ? ctx.s.maxScaleKmh : 80.0
    let speed = dClamp(ctx.s.speedKmh / scale, 0.0, 1.0)
    let load = ctx.fx.loadOutFrac
    let high = smoothstep((load - fwHighOutput) / (1.0 - fwHighOutput))
    let drive = 1.05 + 0.90 * speed + 0.20 * load + 0.35 * high
    let boost = 0.08 + 0.12 * dClamp(ctx.s.nitro.intensity, 0.0, 1.0)
    return drive + boost * ctx.fx.nitroMix
}

private func fwStepWave(_ ctx: DashThemeContext, _ previous: MiSportWave,
                        _ requested: Double, _ allowed: Bool) -> Double {
    let fx = ctx.fx
    fx.railPulsePhase = 0.0
    fx.warpSurge = 0.0
    fx.ambientPhase = 0.0
    if !allowed { return 0.0 }
    if fx.didSnap {
        if requested > 0.0019 {
            fx.ambientPhase = 0.054
            fx.warpSurge = requested
        }
        return fx.warpSurge
    }
    if requested <= 0.0019 && previous.strength <= 0.0019 { return 0.0 }
    let advance = fx.dt * fwWaveRate(ctx)
    if requested > 0.0019 {
        // A quick re-open can arrive while the filtered load is still low.
        // Ease down from the visible level so the gear cannot flash through.
        let carry = previous.remaining > 0.0
            ? previous.strength * smoothstep(previous.remaining / fwDialRecovery) : previous.strength
        fx.ambientPhase = dRem(previous.phase + advance, 1.0)
        fx.warpSurge = dMax(requested, carry - 3.0 * fx.dt)
        return fx.warpSurge
    }

    // Stop emitting immediately. If the next crest was already visible
    // during the overlap, it too must reach the rim. Never wrap again.
    var left = previous.remaining
    if left <= 0.0 {
        let incoming = fwCrestGain(previous.phase - 1.0) >= 0.065
        left = (incoming ? 2.0 : 1.0) - previous.phase + fwDialRecovery
    }
    left = left - advance
    if left <= 0.0 { return 0.0 }
    fx.railPulsePhase = left
    fx.warpSurge = previous.strength
    let t = 1.0 + fwDialRecovery - left
    fx.ambientPhase = t < 0.0 ? t + 1.0 : dMin(t, 1.0)
    return previous.strength * smoothstep(left / fwDialRecovery)
}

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
    let accent: DashColor
}

private struct MiSportStyle {
    let horizonGlow: DashColor
    let coreColor: DashColor
    let scaleColor: DashColor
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
            scale: rgba(98.0, 180.0, 255.0), accent: rgba(58.0, 156.0, 255.0))
    }
    if label == "A" {
        return MiSportGearDomain(horizon: rgba(46.0, 136.0, 200.0), core: rgba(220.0, 244.0, 255.0),
            scale: rgba(132.0, 212.0, 255.0), accent: rgba(100.0, 198.0, 255.0))
    }
    if label == "E" {
        return MiSportGearDomain(horizon: rgba(18.0, 154.0, 110.0), core: rgba(200.0, 255.0, 232.0),
            scale: rgba(60.0, 232.0, 166.0), accent: kineticEmerald)
    }
    if label == "X1" {
        return MiSportGearDomain(horizon: rgba(184.0, 24.0, 38.0), core: rgba(255.0, 210.0, 213.0),
            scale: rgba(255.0, 70.0, 80.0), accent: trackCrimson)
    }
    if label == "X2" {
        return MiSportGearDomain(horizon: rgba(200.0, 30.0, 46.0), core: rgba(255.0, 232.0, 120.0),
            scale: rgba(255.0, 94.0, 66.0), accent: rgba(255.0, 42.0, 60.0))
    }
    if label == "R" {
        return MiSportGearDomain(horizon: rgba(184.0, 116.0, 16.0), core: rgba(255.0, 230.0, 176.0),
            scale: rgba(255.0, 184.0, 69.0), accent: rgba(245.0, 166.0, 35.0))
    }
    return MiSportGearDomain(horizon: rgba(200.0, 155.0, 8.0), core: ultraGoldCore,
        scale: rgba(255.0, 217.0, 46.0), accent: ultraYellow)
}

private func fwResolveStyle(ctx: DashThemeContext, previous: MiSportWave) -> MiSportStyle {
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
    let allowed = !low && !isNavigationSessionActive(ctx.s.navigation) && navEase < 0.08
    let nitroMix = !regen && ctx.fx.navMix <= 0.08 ? dClamp(ctx.fx.nitroMix, 0.0, 1.0) : 0.0
    // A smoothed power or Nitro reading can outlive the throttle input.
    // It controls brightness, but cannot launch a new wave on its own.
    let high = ctx.signals.hasPower && !regen && ctx.power.outputFrac > fwHighOutput && outF >= fwHighOutput
    let hp = high ? smoothstep((outF - fwHighOutput) / 0.24) : 0.0
    let emitting = high || (ctx.signals.isNitroActive && !regen && ctx.fx.navMix <= 0.08)
    let requested = emitting ? hp * (1.0 - nitroMix) + nitroMix : 0.0
    let dotMix = fwStepWave(ctx, previous, requested, allowed)
    let hpDotMix = dMax(0.0, dotMix - nitroMix)
    return MiSportStyle(horizonGlow: horizon, coreColor: core, scaleColor: scale,
        fire: fire, accentColor: accent,
        shiftRaw: progress, shiftDir: ctx.fx.gearShiftDirection, modeColor: low ? accent : current.accent,
        isLowSoc: low, isRegen: regen, hpDotMix: hpDotMix, dotMix: dotMix, lowPulse: pulse)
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

private func fwInnerGlow(_ c: DashCanvas, _ v: Double, _ r: Double, _ tint: DashColor, _ opacity: Double) {
    if opacity < 0.004 { return }
    c.save()
    c.clipPath(path: fwLargeGlow, evenOdd: false)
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

private func fwDrawScale(_ c: DashCanvas, _ speed: Double, _ low: Bool,
                         _ sc: Double, _ ink: DashColor, _ a: Double, _ panel: Bool) {
    if a <= 0.02 { return }
    let step = low ? 5 : 10
    let pitch = low ? 14.8 : 7.4
    let base = floorInt(speed / toDouble(step)) * step
    let offset = (speed - toDouble(base)) * pitch
    let grid = low ? fwFive : fwTen
    let clear = withAlpha(ink, 0.0)
    let bright = withAlpha(ink, a)
    let span = 104.0
    c.save()
    c.translate(dx: 0.0, dy: offset)
    c.clipStrokedPath(path: grid, lineWidth: panel ? 0.88 / sc : dMax(1.1 / sc, 1.75), cap: DashLineCap.butt, join: DashLineJoin.miter)
    c.fillLinearGradient(rect: DashRect(x: -154.0, y: -span - offset, width: 308.0,
        height: span + dMin(span, speed * pitch + 3.0)), x1: 0.0, y1: -span - offset, x2: 0.0, y2: span - offset,
        colors: [clear, bright, bright, clear], locations: [0.0, 0.16, 0.84, 1.0])
    c.restore()

    let inner = 127.0
    let edge = 206.5
    let rod = DashPath()
    rod.moveTo(inner, 0.0)
    rod.lineTo(edge, 0.0)
    rod.moveTo(-inner, 0.0)
    rod.lineTo(-edge, 0.0)
    let lw = panel ? 1.1 / sc : dMax(1.8 / sc, 3.0)
    if !panel {
        c.strokePath(path: rod, color: withAlpha(whiteCore, 0.24 * a), lineWidth: lw * 2.2, cap: DashLineCap.butt, join: DashLineJoin.miter)
    }
    c.strokePath(path: rod, color: withAlpha(whiteCore, 0.98 * a), lineWidth: lw, cap: DashLineCap.butt, join: DashLineJoin.miter)
    let number = lightenColor(ink, 0.20)
    for j in 0...3 {
        let k = base + (j - 1) * step
        let y = offset - toDouble(j - 1) * 74.0
        if k >= 0 && dAbs(y) <= 87.0 {
            let size = panel ? (k >= 100 ? 6.7 : 7.65) / sc : k >= 100 ? dMin(17.0, dMax(14.0, 8.0 / sc)) : dMax(16.0, 9.0 / sc)
            let col = withAlpha(number, a * (1.0 - 0.62 * y * y / 7569.0))
            let near = dAbs(y) < size * 0.68
            if near {
                let black = rgba(0.0, 0.0, 0.0, 0.98 * a)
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

// Fixed square grid about the speed readout, in LED pitches. Cache the
// quadrant once. Each row indexes the first column at each radius so the
// VM only traverses the narrow annulus lit by the current wavefront.
private struct MiSportCell {
    let x: Double
    let radius: Double
    let clear: Double
    let wide: Double
}

private struct MiSportRow {
    let cells: [MiSportCell]
    let cuts: [Int]
    let first: Int
    let wideFirst: Int
}

private func fwLength(_ x: Double, _ y: Double) -> Double {
    let sq = x * x + y * y
    var d = dMax(x, dAbs(y))
    for _ in 0..<4 { d = 0.5 * (d + sq / d) }
    return d
}

private func fwLattice() -> [MiSportRow] {
    var rows: [MiSportRow] = []
    for j in 0..<13 {
        var cells: [MiSportCell] = []
        var cuts: [Int] = []
        var first = 0
        var wideFirst = 0
        let y = toDouble(j) + 0.5
        for i in 0..<36 {
            let x = toDouble(i) + 0.5
            let radius = fwLength(x, y)
            // The three-digit speed is wider and shorter. Soften the
            // corners of both glyph boxes inside the circular aperture.
            let digit = smoothstep(dMax(x - 6.84, y - 4.12) * 1.4)
            let triple = smoothstep(dMax(x - 7.90, y - 3.16) * 1.55)
            let clear = digit * smoothstep((fwLength(x, y * 1.19) - 7.15) * 0.94)
            let wide = triple * smoothstep((fwLength(x, y * 1.41) - 8.25) * 0.95)
            if clear < 0.065 { first = i + 1 }
            if wide < 0.065 { wideFirst = i + 1 }
            cells.append(MiSportCell(x: x, radius: radius, clear: clear, wide: wide))
            for _ in cuts.count..<(floorInt(radius * 2.0) + 1) { cuts.append(i) }
        }
        for _ in cuts.count..<88 { cuts.append(36) }
        rows.append(MiSportRow(cells: cells, cuts: cuts, first: first, wideFirst: wideFirst))
    }
    return rows
}

private let fwRings = fwLattice()

// The envelope is a compact bell. Its radius varies continuously inside
// each colour band. Every sample lights four reflected dots, including
// those at the bottom of the ring where the gear normally sits.
private func fwDrawLEDWave(
    _ c: DashCanvas, _ sp: DashScreenProfile, _ cx: Double, _ cy: Double, _ width: Double,
    _ top: Double, _ bottom: Double, _ sc: Double, _ wide: Bool, _ mix: Double, _ glow: DashColor, _ fx: ReactiveThemeState
) {
    let phase = fx.ambientPhase
    if phase >= 1.0 || mix <= 0.0019 || bottom - top < 32.0 || width < 64.0 { return }
    let spanW = fwInstrumentWidth(sp, width)
    let reach = spanW * 0.5
    let step = dMax(14.16 * sc, reach / 36.0)
    let height = dMin(13.0, dMin(cy - top, bottom - cy) / step)
    let edge = reach / step
    let rows = floorInt(height + 0.15)
    // A wide feather on a short panel would erase the top and bottom
    // rows of the first ring before it reached the edge.
    let edgeFade = dLerp(1.45, 0.67, (height - 10.5) / 1.5)
    let columns = floorInt(edge + 0.5)
    let batches = [DashPath(), DashPath(), DashPath(), DashPath(), DashPath(), DashPath(), DashPath(), DashPath()]
    // Start with a closed circle even on shallow screens, then accelerate
    // into the wings. The incoming ring starts before the old one exits.
    let origin = dMin(wide ? 9.76 : 9.02, height - (wide ? 0.72 : 1.18))
    let travel = edge - 0.92 - origin
    let overlap = fx.railPulsePhase == 0.0 || fx.railPulsePhase > 1.0 + fwDialRecovery
    for n in 0..<(overlap && phase > 1.0 - fwLead ? 2 : 1) {
        let t = phase - toDouble(n)
        let front = origin + t * dLerp(5.4, travel, smoothstep(t / 0.32))
        let gain = fwCrestGain(t)
        if gain < 0.065 { continue }
        let half = t < 0.0 ? 3.36 + 11.0 * t : 3.36 - 1.54 * smoothstep((t - 0.785) / 0.132)
        // The row index is in half-pitches. Bound the lookup before
        // squaring the bell so its negative tail cannot light up again.
        let window = dMin(half - 0.34, half * (0.865 - 0.28 * (1.0 - gain) * (1.0 - gain)))
        let low = iMax(0, floorInt((front - window) * 2.0))
        let high = floorInt((front + window) * 2.0) + 1
        let inv = 1.0 / half
        let sizeGain = 0.282 + 0.052 * smoothstep((3.36 - half) * 0.95)
        for j in 0..<iMin(rows, floorInt(front + half + 0.6)) {
            let y = toDouble(j) + 0.5
            let taper = gain * smoothstep((height - y) * edgeFade)
            let row = fwRings[j]
            let stop = iMin(columns, row.cuts[high])
            let start = iMin(stop, iMax(row.cuts[low], wide ? row.wideFirst : row.first))
            let cells = row.cells
            for i in start..<stop {
                let cell = cells[i]
                let x = cell.x
                let z = (cell.radius - front) * inv
                let bell = 1.0 - z * z
                var e = bell * bell * taper * (wide ? cell.wide : cell.clear)
                if x > edge - 2.57 { e = e * smoothstep((edge - x) * 0.39) }
                if e < 0.066 { continue }
                let bin = batches[floorInt(e * 7.49)]
                let r = 0.070 + e * sizeGain
                let size = r + r
                let lx = -x - r
                let rx = x - r
                let ty = -y - r
                bin.addRoundedRect(DashRect(x: lx, y: ty, width: size, height: size), r)
                bin.addRoundedRect(DashRect(x: rx, y: ty, width: size, height: size), r)
                let by = y - r
                bin.addRoundedRect(DashRect(x: lx, y: by, width: size, height: size), r)
                bin.addRoundedRect(DashRect(x: rx, y: by, width: size, height: size), r)
            }
        }
    }
    c.save()
    c.clipRect(rect: DashRect(x: cx - reach, y: top, width: spanW, height: bottom - top))
    c.translate(dx: cx, dy: cy)
    c.scale(sx: step, sy: step)
    // Compensate source-over attenuation during the HP / Nitro handoff.
    let a = mix * (1.0 + 0.46 * (1.0 - mix))
    let colors = [rgba(191.0, 136.0, 31.0, 0.12 * a), rgba(213.0, 160.0, 37.0, 0.24 * a),
        rgba(225.0, 180.0, 46.0, 0.39 * a), rgba(232.0, 197.0, 63.0, 0.53 * a),
        withAlpha(mixColor(glow, rgba(239.0, 212.0, 85.0), 0.76), 0.67 * a),
        withAlpha(mixColor(glow, rgba(246.0, 228.0, 113.0), 0.84), 0.78 * a),
        rgba(250.0, 237.0, 136.0, 0.90 * a), rgba(255.0, 250.0, 167.0, a)]
    for i in 0..<8 {
        let p = batches[i]
        if i >= 3 {
            let strength = toDouble(i) / 7.0
            c.strokePath(path: p, color: rgba(255.0, 228.0, 87.0, 0.095 * strength * strength * a),
                lineWidth: 0.10 + strength * 0.25, cap: DashLineCap.round, join: DashLineJoin.round)
        }
        c.fillPath(path: p, color: colors[i])
    }
    c.restore()
}

private func fwDrawScrollingSpeedBrackets(
    canvas: DashCanvas, ctx: DashThemeContext, midX: Double, dial: MiSportDial,
    speedVal: Double, style: MiSportStyle, limit: Double, dotTop: Double,
    alpha: Double
) {
    let midY = dial.y
    let sc = dial.scale
    let panel = ctx.screen.id == "4.3inch"
    let v = 208.0
    let r = 320.0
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
        fwDrawLEDWave(canvas, sp, midX, midY, sp.width - sp.leftInset - sp.rightInset,
            dotTop, dial.waveBottom, dial.scale, strLen(dashboardSpeedText(ctx.s)) >= 3, style.hpDotMix, rgba(255.0, 181.0, 20.0), ctx.fx)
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
    let line = a * (1.0 - 0.924 * style.dotMix)
    let width = panel ? 1.2 / sc : dMax(3.0 / sc, 4.8)
    fwArcPair(canvas, cx, r, -22.5, 22.5, withAlpha(arc, (panel ? 0.105 : 0.22) * a * focus), width * 2.0)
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
        fwArcPair(canvas, cx, r, start, end, withAlpha(down ? rgba(200.0, 255.0, 232.0) : core, line), panel ? 1.10 / sc : dMax(1.8 / sc, 2.6))
        fwArcTip(canvas, cx, r, down ? start : end, 4.8, withAlpha(whiteCore, line), dMax(1.1 / sc, 1.4))
    }
    if peak > 0.0 { fwArcTip(canvas, cx, r, peak * 22.5, 5.5, withAlpha(whiteCore, line), dMax(1.0 / sc, 1.2)) }
    fwDrawScale(canvas, speedVal, ctx.s.maxScaleKmh <= 35.0, sc, style.scaleColor, alpha * (1.0 - 0.982 * style.dotMix), panel)
    canvas.restore()
}

// The compact navigation panel has no power arcs and keeps its tracks.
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

// On the navigation panel the zero marker is fixed. Regeneration grows
// to the left, while drive power and its peak marker move to the right.
private func fwDrawUltraPowerBar(canvas: DashCanvas, x: Double, midY: Double, w: Double, h: Double,
                                 sc: Double, ctx: DashThemeContext, alpha: Double) {
    let a = dClamp(alpha, 0.0, 1.0)
    let regenWidth = w * 0.34
    let z = x + regenWidth
    let outF = fwLoad(ctx, true)
    let regF = fwLoad(ctx, false)
    let peak = fwHold(ctx, outF)
    let reach = w * 0.66
    fwTrack(canvas, x, midY, w, h, a)
    if outF > 0.0 {
        let fire = smoothstep(dClamp((outF - 0.78) / 0.22, 0.0, 1.0))
        let hot = mixColor(ultraYellow, trackCrimson, fire)
        fwFilament(canvas, z, z + reach * outF, midY, h, whiteCore, ultraYellow, hot, a)
    } else if regF > 0.0 {
        let end = z - regenWidth * regF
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
    // Fade once with the combined HP/Nitro envelope. Keep the gear and
    // its outline dark between successive rings until the effect subsides.
    let cockpit = smoothstep(ctx.fx.navMix) < 0.24
    let contrast = cockpit ? 0.60 * (1.0 - smoothstep(st.dotMix / 0.25)) : 1.0
    let gMix = dClamp(ctx.fx.gearMix, 0.0, 1.0) * dClamp(alpha, 0.0, 1.0) * contrast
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

    if cockpit && ctx.screen.id != "5inch" && ctx.screen.id != "4.3inch" {
        canvas.drawArc(cx: cx, cy: cy, radius: fontSize * 0.85, startDeg: 130.0, endDeg: 410.0,
            color: withAlpha(lightenColor(st.modeColor, 0.54), 0.40 * gMix * (1.0 - st.dotMix)),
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
        glowColor: cockpit ? nil : glowCol
    )
}

private func fwWeatherPath(_ kind: String) -> DashPath {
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
            p.moveTo(1.6, -6.8)
            p.quadTo(6.0, -12.5, 9.5, -3.6)
            p.moveTo(5.2, -10.0)
            p.lineTo(5.2, -11.3)
            p.moveTo(9.1, -8.4)
            p.lineTo(10.2, -9.4)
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
private let fwThunder = fwWeatherPath("雷")
private let fwSnow = fwWeatherPath("雪")
private let fwRain = fwWeatherPath("雨")
private let fwHaze = fwWeatherPath("雾")
private let fwPartlyCloudy = fwWeatherPath("多云")
private let fwCloud = fwWeatherPath("阴")
private let fwSun = fwWeatherPath("晴")
private let fwWind = fwWeatherPath("风")
private let fwThermometer = fwWeatherPath("气温")

private func fwWeatherIcon(_ text: String) -> DashPath {
    if text.contains("雷") {
        return fwThunder
    }
    if text.contains("雪") || text.contains("冰雹") || text.contains("冰粒") {
        return fwSnow
    }
    if text.contains("雨") {
        return fwRain
    }
    if text.contains("雾") || text.contains("霾") || text.contains("沙") || text.contains("尘") {
        return fwHaze
    }
    if text.contains("多云") || text.contains("少云") || text.contains("晴间云") {
        return fwPartlyCloudy
    }
    if text.contains("阴") || text.contains("云") {
        return fwCloud
    }
    if text.contains("晴") {
        return fwSun
    }
    if text.contains("风") || text.contains("飓") || text.contains("龙卷") {
        return fwWind
    }
    return fwThermometer
}

// Use only vector strokes so the optical weight is independent of the device font.
private func fwWeather(_ c: DashCanvas, _ ctx: DashThemeContext, _ edge: Double,
                       _ y: Double, _ size: Double, _ room: Double, _ right: Bool) {
    let w = ctx.s.weather
    var degrees = w.conditionText.isEmpty ? "—°" : ""
    if let temp = w.temperatureC { degrees = "\(roundInt(temp))°C" }
    let units = 1.28 + 0.69 * toDouble(strLen(degrees))
    let pt = dMin(size, room / units)
    if pt < 8.0 { return }
    var x = right ? edge - units * pt : edge
    if ctx.screen.id == "4.3inch" { x = edge + (room - units * pt) * 0.5 }
    let tint = w.hasData ? (w.conditionText.contains("晴") ? ultraYellow : rgba(164.0, 216.0, 255.0)) : titanium
    c.save()
    c.translate(dx: x + pt * 0.55, dy: y)
    c.scale(sx: pt / 18.0, sy: pt / 18.0)
    c.strokePath(path: fwWeatherIcon(w.conditionText), color: tint, lineWidth: 2.15,
                 cap: DashLineCap.round, join: DashLineJoin.round)
    c.restore()
    if !degrees.isEmpty {
        c.drawText(text: degrees, x: right ? edge : x + 1.33 * pt, y: y, size: pt,
            weight: DashFontWeight.bold, color: w.hasData ? whiteCore : titanium,
            align: right ? DashTextAlign.right : DashTextAlign.left, monoDigits: true)
    }
}

// Keep charge and voltage together. Missing BLE values do not imply zero.
private func fwBatteryStack(_ c: DashCanvas, _ ctx: DashThemeContext, _ st: MiSportStyle,
                            _ mid: Double, _ row: Double, _ unit: Double) {
    let voltage = ctx.battery.voltageText
    let panel = ctx.screen.id == "4.3inch"
    if let pct = ctx.battery.percent {
        let tint = st.isLowSoc ? rgba(255.0, 76.0, 70.0, st.lowPulse) : kineticEmerald
        let y = row - (panel || voltage == nil ? 0.0 : 11.0 * unit)
        let pt = (pct >= 100 ? 20.0 : 22.0) * unit
        let s = pt * 0.05
        let center = panel && voltage != nil ? mid - 23.0 : mid
        let x = center - pt * (1.22 + 0.33 * toDouble(strLen(ctx.battery.percentText) - 1))
        let frame = DashPath()
        frame.addRoundedRect(DashRect(x: x, y: y - 6.3 * s, width: 21.0 * s, height: 12.6 * s), 2.6 * s)
        frame.moveTo(x + 24.0 * s, y - 1.8 * s)
        frame.lineTo(x + 24.0 * s, y + 1.8 * s)
        c.strokePath(path: frame, color: tint, lineWidth: dMax(1.25, 1.8 * s), cap: DashLineCap.round, join: DashLineJoin.round)
        if pct > 0 {
            c.fillRect(rect: DashRect(x: x + 2.5 * s, y: y - 3.8 * s,
                width: dMax(1.0, 16.0 * s * ctx.fx.batFrac), height: 7.6 * s), color: tint)
        }
        c.drawText(text: ctx.battery.percentText, x: x + 1.55 * pt, y: y, size: pt,
            weight: panel ? DashFontWeight.bold : DashFontWeight.heavy, color: st.isLowSoc ? tint : whiteCore, align: DashTextAlign.left, monoDigits: true)
    }
    if let volts = voltage {
        let paired = panel && ctx.battery.percent != nil
        c.drawText(text: volts, x: paired ? mid + 27.0 : mid, y: row + (panel || ctx.battery.percent == nil ? 0.0 : 14.0 * unit),
            size: 19.0 * unit, weight: DashFontWeight.bold, color: titanium, align: DashTextAlign.center, monoDigits: true)
    }
}

private func fwRange(_ c: DashCanvas, _ km: Double, _ x: Double, _ y: Double, _ size: Double, _ room: Double, _ compact: Bool) {
    let value = "\(roundInt(dMax(0.0, km)))"
    let digits = 0.69 * toDouble(strLen(value))
    let pt = dMin(size, room / (2.54 + digits))
    let pin = DashPath()
    pin.moveTo(x + 0.40 * pt, y + 0.50 * pt)
    pin.quadTo(x, y + 0.10 * pt, x, y - 0.11 * pt)
    pin.quadTo(x, y - 0.50 * pt, x + 0.40 * pt, y - 0.50 * pt)
    pin.quadTo(x + 0.80 * pt, y - 0.50 * pt, x + 0.80 * pt, y - 0.11 * pt)
    pin.quadTo(x + 0.80 * pt, y + 0.10 * pt, x + 0.40 * pt, y + 0.50 * pt)
    pin.close()
    c.strokePath(path: pin, color: titanium, lineWidth: dMax(1.35, pt * 0.09), cap: DashLineCap.round, join: DashLineJoin.round)
    c.fillCircle(cx: x + 0.40 * pt, cy: y - 0.11 * pt, radius: 0.12 * pt, color: titanium)
    c.drawText(text: value, x: x + 1.12 * pt, y: y, size: pt, weight: compact ? DashFontWeight.bold : DashFontWeight.heavy,
        color: whiteCore, align: DashTextAlign.left, monoDigits: true)
    c.drawText(text: "km", x: x + (1.19 + digits) * pt, y: y + 0.11 * pt,
        size: 0.69 * pt, weight: DashFontWeight.bold, color: titanium, align: DashTextAlign.left)
}

private func fwTrip(_ c: DashCanvas, _ ctx: DashThemeContext, _ x: Double,
                    _ y: Double, _ size: Double, _ room: Double) {
    let value = fmt1(dMax(0.0, ctx.s.displayedTripDistanceKm))
    let pt = dMin(size, room / (2.85 + 0.70 * toDouble(strLen(value))))
    let r = pt * 0.5
    let road = DashPath()
    road.moveTo(x + r * 0.12, y + r * 0.82)
    road.lineTo(x + r * 0.59, y - r * 0.82)
    road.moveTo(x + r * 1.88, y + r * 0.82)
    road.lineTo(x + r * 1.41, y - r * 0.82)
    road.moveTo(x + r, y - r * 0.72)
    road.lineTo(x + r, y - r * 0.32)
    road.moveTo(x + r, y + r * 0.27)
    road.lineTo(x + r, y + r * 0.77)
    c.strokePath(path: road, color: titanium, lineWidth: dMax(1.4, r * 0.18), cap: DashLineCap.round, join: DashLineJoin.round)
    let left = x + 1.37 * pt
    c.drawText(text: value, x: left, y: y, size: pt,
               weight: ctx.screen.id == "4.3inch" ? DashFontWeight.bold : DashFontWeight.heavy, color: whiteCore, align: DashTextAlign.left, monoDigits: true)
    c.drawText(text: "km", x: left + (0.67 * toDouble(strLen(value)) - 0.16) * pt,
               y: y + pt * 0.11, size: 0.68 * pt, weight: DashFontWeight.bold,
               color: titanium, align: DashTextAlign.left)
}

private func fwPowerMark(_ c: DashCanvas, _ x: Double, _ y: Double, _ pt: Double, _ regen: Bool) {
    let r = pt * 0.48
    let p = DashPath()
    if regen {
        p.moveTo(x - r * 0.88, y - r * 0.33)
        p.quadTo(x - r * 0.16, y - r * 1.38, x + r * 0.58, y - r * 0.64)
        p.quadTo(x + r * 1.20, y + r * 0.13, x + r * 0.51, y + r * 0.67)
        p.quadTo(x - r * 0.17, y + r * 1.20, x - r * 0.80, y + r * 0.43)
        p.moveTo(x - r * 0.87, y - r * 0.96)
        p.lineTo(x - r * 0.87, y - r * 0.33)
        p.lineTo(x - r * 0.22, y - r * 0.33)
        c.strokePath(path: p, color: kineticEmerald, lineWidth: r * 0.24, cap: DashLineCap.round, join: DashLineJoin.round)
    } else {
        p.moveTo(x + r * 0.42, y - r)
        p.lineTo(x - r * 0.68, y + r * 0.12)
        p.lineTo(x - r * 0.09, y + r * 0.12)
        p.lineTo(x - r * 0.40, y + r)
        p.lineTo(x + r * 0.72, y - r * 0.16)
        p.lineTo(x + r * 0.13, y - r * 0.16)
        p.close()
        c.fillPath(path: p, color: ultraYellow)
    }
}


// A single unit per reading. Fit against the actual digit count so a
// five-digit regenerative value cannot collide with the trip or weather.
private func fwDrawPowerReadoutText(
    canvas: DashCanvas, rightX: Double, y: Double, numSize: Double, unitSize: Double,
    room: Double, ctx: DashThemeContext, st: MiSportStyle, alpha: Double
) {
    let watts = ctx.signals.hasPower
    let value = watts ? "\(roundInt(ctx.s.vehiclePowerWatts ?? 0.0))" : fmtSigned2(ctx.s.longitudinalG)
    let reverse = watts ? st.isRegen : ctx.s.longitudinalG < -0.04
    let hot = watts && fwLoad(ctx, true) >= fwHighOutput
    let color = reverse ? kineticEmerald : (hot ? rgba(255.0, 246.0, 192.0) : whiteCore)
    let units = watts ? "W" : "G"
    let weight = dClamp(ctx.fx.powerMix, 0.0, 1.0)
    let a = alpha * (watts ? 0.78 + 0.22 * weight : 1.0 - 0.22 * weight)
    let digits = 0.725 * toDouble(strLen(value))
    let allowed = room / (digits + (watts ? 1.86 : 0.89))
    let pt = dMin(watts ? numSize : numSize * 0.92, allowed)
    let unit = dMin(unitSize, pt * 0.69)
    let xx = rightX - unit * 1.18
    if watts {
        fwPowerMark(canvas, xx - (digits + 0.52) * pt, y, pt, reverse)
    }
    canvas.drawText(text: units, x: rightX, y: y + pt * 0.11, size: unit, weight: DashFontWeight.bold,
        color: withAlpha(reverse ? kineticEmerald : titanium, a), align: DashTextAlign.right)
    fwDrawWideText(canvas: canvas, text: value, x: xx, y: y, stretchX: 1.07, size: pt,
        weight: DashFontWeight.heavy, color: withAlpha(color, a), align: DashTextAlign.right, monoDigits: true)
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
    // The small panel has a separate weather and TPMS row below the map.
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
        let weatherW = small ? 0.0 : dMin(innerW * 0.38, 4.8 * labelSize)
        if !small { fwWeather(canvas, ctx, innerX, pwrY, labelSize, weatherW, false) }
        fwDrawPowerReadoutText(canvas: canvas, rightX: innerRight, y: pwrY, numSize: labelSize * 1.38,
            unitSize: labelSize, room: innerW - weatherW - 2.0, ctx: ctx, st: st, alpha: a)
        fwDrawUltraPowerBar(canvas: canvas, x: innerX, midY: rect.y + h * (small ? 0.685 : 0.725),
            w: innerW, h: fwLineHeight(ctx), sc: small ? 0.52 : 0.8, ctx: ctx, alpha: a)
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

    let weatherW = dMin(innerW * 0.38, 5.1 * pwrLblPt)
    fwWeather(canvas, ctx, innerX, pwrRowY, pwrLblPt, weatherW, false)
    fwDrawPowerReadoutText(
        canvas: canvas,
        rightX: innerRight,
        y: pwrRowY,
        numSize: pwrNumPt,
        unitSize: pwrUnitPt,
        room: innerW - weatherW - 4.0,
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
        alpha: a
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
        canvas.drawText(text: ctx.s.compassLabel, x: innerMidX, y: tpTop + tpH * 0.50,
            size: dClamp(h * 0.068, 10.0, 18.0), weight: DashFontWeight.bold,
            color: pal.textSecondary, align: DashTextAlign.center)
    }
}

// Same alert thresholds as the host's tire widget. Each wheel gets a
// separate column so one missing sensor cannot shift the other into a lamp.
private func fwPanelWheel(_ c: DashCanvas, _ tag: String, _ bar: Double?, _ temp: Double?,
                          _ x: Double, _ y: Double, _ alpha: Double, _ pal: DashThemePalette) {
    if bar == nil && temp == nil { return }
    let p = bar ?? 2.4
    let t = temp ?? 25.0
    let danger = p < 1.55 || p > 3.35 || t >= 62.0
    let warn = p < 1.85 || p > 3.10 || t >= 52.0
    let color = danger ? pal.accentDanger : (warn ? pal.accentWarn : whiteCore)
    let label = bar == nil ? tag : tag + " " + fmt1(p)
    let size = dMin(9.52, 64.0 / toDouble(strLen(label)))
    c.drawText(text: label, x: x, y: temp == nil ? y : y - 5.4, size: size,
        weight: DashFontWeight.bold, color: withAlpha(color, alpha), align: DashTextAlign.center, monoDigits: true)
    if let degrees = temp {
        let value = "\(roundInt(degrees))°C"
        c.drawText(text: value, x: x, y: y + 5.8, size: dMin(8.96, 63.0 / toDouble(strLen(value))),
            weight: DashFontWeight.bold, color: withAlpha(t >= 52.0 ? color : titanium, alpha),
            align: DashTextAlign.center, monoDigits: true)
    }
}

// 480 × 272 TFT. Below y=235 only these three windows are ours.
// ABS and parking x=165…217, TCS x=272…295 and lights x=379…479
// belong to the firmware, including during map transitions and Nitro.
private func fwPanelFooter(_ c: DashCanvas, _ ctx: DashThemeContext, _ pal: DashThemePalette) {
    let y = 253.0
    let tires = ctx.effectiveTires
    let showTires = hasPriorityTirePressure(ctx)
    c.save()
    c.clipRect(rect: DashRect(x: 8.0, y: 237.0, width: 154.0, height: 34.0))
    c.drawText(text: snapshotClockText(ctx.s), x: 35.0, y: y, size: 11.2,
        weight: DashFontWeight.bold, color: pal.textPrimary, align: DashTextAlign.center, monoDigits: true)
    if showTires {
        fwPanelWheel(c, "F", tires.frontPressureBar, tires.frontTemperatureC, 104.0, y, ctx.fx.tireMix, pal)
    } else {
        let deg = iMax(0, roundInt(ctx.s.headingDegrees)) % 360
        c.drawText(text: "\(ctx.s.compassLabel)  \(fmtDeg3(toDouble(deg)))°",
            x: 104.0, y: y, size: 9.52, weight: DashFontWeight.bold,
            color: pal.textSecondary, align: DashTextAlign.center, monoDigits: true)
    }
    c.restore()
    if showTires {
        c.save()
        c.clipRect(rect: DashRect(x: 222.0, y: 237.0, width: 46.0, height: 34.0))
        fwPanelWheel(c, "R", tires.rearPressureBar, tires.rearTemperatureC, 244.0, y, ctx.fx.tireMix, pal)
        c.restore()
    }
    c.save()
    c.clipRect(rect: DashRect(x: 302.0, y: 237.0, width: 73.0, height: 34.0))
    fwWeather(c, ctx, 303.5, y, 11.2, 70.0, false)
    c.restore()
}

// Keep the tires on the dial axis. Weather shares the clock side only
// where the native cruise popup leaves no room to the right of the tires.
private func fwDrawBottomHairlineBar(
    canvas: DashCanvas, axis: Double, x: Double, lineY: Double, w: Double, h: Double,
    ctx: DashThemeContext, pal: DashThemePalette, hasWallpaper: Bool
) {
    let m = ctx.metrics
    if ctx.screen.id == "4.3inch" {
        if !hasWallpaper { fwBeam(canvas, 10.0, lineY - 1.0, 460.0, 1.0, withAlpha(whiteCore, 0.24)) }
        return
    }
    let y = lineY + h * 0.5
    if !hasWallpaper {
        let anchor = ctx.screen.floatingAnchor
        let lineX = anchor == KeepoutAnchor.topLeft ? 2.0 * axis - x - w : x
        let lineW = anchor == KeepoutAnchor.topRight ? (axis - x) * 2.0 : x + w - lineX
        fwBeam(canvas, lineX, lineY, lineW, dMax(1.2, mLine(m, 1.2)), withAlpha(whiteCore, 0.24))
    }
    if h <= 0.0 { return }
    let pt = dMin(h * 0.58, dClamp(mSp(m, 20.0), 13.0, 25.0))
    canvas.drawText(text: snapshotClockText(ctx.s), x: x, y: y, size: pt,
        weight: DashFontWeight.heavy, color: pal.textPrimary, align: DashTextAlign.left, monoDigits: true)
    let weatherPt = pt * 0.96
    let afterClock = x + 4.15 * pt
    // Use the freed line height for the existing TPMS widget, retaining the
    // host's pressure, temperature and warning rules.
    let wheelHalf = mWx(m, 120.0)
    let preferred = 1.20
    let room = dMin(axis - afterClock, x + w - axis - mWx(m, 8.0))
    let zoom = dMin(preferred, dMin(h * 0.78 / mSp(m, 17.5), room / wheelHalf))
    let tireHalf = wheelHalf * zoom
    let onLeft = x + w - axis < tireHalf + 5.2 * weatherPt
    if onLeft {
        fwWeather(canvas, ctx, afterClock, y, weatherPt, axis - tireHalf - afterClock, false)
    } else {
        fwWeather(canvas, ctx, x + w, y, weatherPt, x + w - axis - tireHalf, true)
    }
    if hasPriorityTirePressure(ctx) && tireHalf > 55.0 {
        let tpH = dMin(h * 0.88 / zoom, mHy(m, 30.0))
        let tpRect = DashRect(x: -wheelHalf, y: -tpH * 0.5, width: wheelHalf * 2.0, height: tpH)
        canvas.save()
        canvas.translate(dx: axis, dy: y)
        canvas.scale(sx: zoom, sy: zoom)
        drawTirePressureWidget(canvas: canvas, rect: tpRect, ctx: ctx, pal: pal, showFrame: false)
        canvas.restore()
    } else if w > pt * 16.0 {
        let deg = iMax(0, roundInt(ctx.s.headingDegrees)) % 360
        canvas.drawText(text: "\(ctx.s.compassLabel)  \(fmtDeg3(toDouble(deg)))°",
            x: axis, y: y, size: pt * 0.90, weight: DashFontWeight.bold,
            color: pal.textSecondary, align: DashTextAlign.center, monoDigits: true)
    }
}

// Keep the numeric value on the dial axis regardless of its sign or digit
// count. The unit and the drive/regen glyph sit outside the digits.
private func fwCenteredPower(_ c: DashCanvas, _ ctx: DashThemeContext, _ st: MiSportStyle,
                             _ mid: Double, _ row: Double, _ size: Double, _ room: Double) {
    let watts = ctx.signals.hasPower
    let value = watts ? "\(roundInt(ctx.s.vehiclePowerWatts ?? 0.0))" : fmtSigned2(ctx.s.longitudinalG)
    let reverse = watts ? st.isRegen : ctx.s.longitudinalG < -0.04
    let half = 0.344 * toDouble(strLen(value))
    let pt = dMin(size * (watts ? 1.0 : 0.90), room / (half + 1.03))
    let x = half * pt
    if watts { fwPowerMark(c, mid - x - 0.56 * pt, row, 0.88 * pt, reverse) }
    fwDrawWideText(canvas: c, text: value, x: mid, y: row, stretchX: 1.035, size: pt,
        weight: ctx.screen.id == "4.3inch" ? DashFontWeight.bold : DashFontWeight.heavy,
        color: reverse ? kineticEmerald : whiteCore,
        align: DashTextAlign.center, monoDigits: true)
    c.drawText(text: watts ? "W" : "G", x: mid + x + 0.11 * pt, y: row + 0.10 * pt,
        size: 0.66 * pt, weight: DashFontWeight.bold, color: reverse ? kineticEmerald : titanium, align: DashTextAlign.left)
}

private func fwCruiseReadings(_ c: DashCanvas, _ ctx: DashThemeContext, _ st: MiSportStyle,
                              _ mid: Double, _ dial: MiSportDial, _ left: Double, _ right: Double) {
    let sp = ctx.screen
    let u = 0.93 * dial.unit
    let y = dial.row
    let side = 18.0 * u
    let range = ctx.s.vehicleRangeKm
    let battery = ctx.battery.percent != nil || ctx.battery.voltageText != nil
    if sp.id == "4.3inch" {
        fwTrip(c, ctx, 30.0, y, 9.2, 61.0)
        fwCenteredPower(c, ctx, st, mid, y, 15.47, 40.0)
        if let km = range { fwRange(c, km, 275.0, y, 9.94, 58.0, true) }
        if battery {
            fwDivider(c, 347.0, y - 10.0, y + 10.0, titanium)
            fwBatteryStack(c, ctx, st, 413.0, y, 0.555)
        }
        return
    }
    let e = dMin(mid - left, right - mid)
    let powerRoom = dMin(72.0 * u, 0.48 * e)
    fwCenteredPower(c, ctx, st, mid, y, 28.0 * u, powerRoom)
    let gap = 10.0 * u
    let before = mid - powerRoom - gap
    let after = mid + powerRoom + gap
    // Place the battery under a right-hand card. On a mirrored dock the
    // trip moves under the left card, keeping voltage on the right.
    if let card = sp.floatingKeepout {
        let rightDock = sp.floatingAnchor == KeepoutAnchor.topRight
        let leftDock = sp.floatingAnchor == KeepoutAnchor.topLeft
        let free = y - card.maxY
        if (rightDock || leftDock) && free >= 23.0 * u && card.width >= 90.0 * u {
            if rightDock {
                fwTrip(c, ctx, left, y, side, before - left)
                if let km = range { fwRange(c, km, after + 5.0 * u, y, side, card.minX - after - 10.0 * u, false) }
                if battery {
                    fwDivider(c, card.minX, y - 26.0 * u, y + 26.0 * u, titanium)
                    fwBatteryStack(c, ctx, st, card.midX, y, u)
                }
            } else {
                fwTrip(c, ctx, left, y, side, card.maxX - left - gap)
                fwDivider(c, card.maxX, y - 26.0 * u, y + 26.0 * u, titanium)
                if let km = range { fwRange(c, km, card.maxX + gap, y, side, before - card.maxX - gap, false) }
                fwBatteryStack(c, ctx, st, right - 46.0 * u, y, u)
            }
            return
        }
    }
    // Full displays and lower cards use two stacked side groups.
    let area = dMin(before - left, right - after)
    let fit = dMin(u, area / 96.0)
    let both = range != nil && battery
    fwTrip(c, ctx, left, y - (both ? 11.0 * u : 0.0), side, before - left)
    if let km = range {
        if battery {
            fwRange(c, km, left + 2.0 * u, y + 13.0 * u, 16.0 * u, before - left - gap, false)
        } else {
            fwRange(c, km, right - 78.0 * fit, y, side, 78.0 * fit, false)
        }
    }
    fwBatteryStack(c, ctx, st, right - 47.0 * fit, y, fit)
}

private func fwCruise(_ c: DashCanvas, _ ctx: DashThemeContext, _ st: MiSportStyle,
                      _ pal: DashThemePalette, _ mid: Double, _ width: Double,
                      _ top: Double, _ bottom: Double, _ footer: Double, _ gutter: Double,
                      _ dial: MiSportDial) {
    let sp = ctx.screen
    let sc = dial.scale
    let span = fwInstrumentWidth(sp, width)
    let y = dial.y
    let speed = dashboardSpeedText(ctx.s)
    let three = strLen(speed) >= 3
    let pt = sc * (three ? 104.0 : 135.0)
    let wallpaper = c.hasCustomWallpaper
    if wallpaper { c.setShadow(blur: 12.0 * sc, color: rgba(0.0, 0.0, 0.0, 0.90)) }
    fwDrawWideText(canvas: c, text: speed, x: mid, y: y, stretchX: three ? 1.03 : 1.08,
        size: pt, weight: DashFontWeight.heavy, color: whiteCore, align: DashTextAlign.center,
        monoDigits: true, glowColor: fwSpeedGlow(ctx, st))
    if wallpaper { c.clearShadow() }
    c.drawText(text: "km/h", x: mid, y: y + pt * 0.515, size: sp.id == "4.3inch" ? 10.0 : dMax(11.5, sc * 17.5),
        weight: DashFontWeight.semibold, color: rgba(226.0, 236.0, 248.0, 0.61 - 0.28 * st.dotMix),
        align: DashTextAlign.center, kern: 0.8 * sc)
    if ctx.signals.hasVehicleGear && ctx.fx.gearMix > 0.02 {
        let gearPt = dClamp(sc * 34.0, 13.0, 30.0)
        let ring = sp.id != "4.3inch" && sp.id != "5inch"
        let gearY = y + 122.5 * sc - gearPt * (ring ? 0.33 : 0.12)
        fwDrawGearGlyphText(canvas: c, cx: mid, cy: gearY, fontSize: gearPt, ctx: ctx, st: st, alpha: 1.0)
    }
    fwDrawScrollingSpeedBrackets(canvas: c, ctx: ctx, midX: mid, dial: dial,
        speedVal: dMax(0.0, ctx.s.speedKmh), style: st, limit: (span * 0.5 - gutter) * (sp.id == "4.3inch" ? 0.85 : 1.0),
        dotTop: top, alpha: 1.0)

    var left = sp.leftInset + gutter
    var right = sp.leftInset + width - gutter
    if let card = sp.floatingKeepout {
        if sp.floatingAnchor == KeepoutAnchor.bottomLeft { left = card.maxX + gutter }
        if sp.floatingAnchor == KeepoutAnchor.bottomRight { right = card.minX - gutter }
    }
    let inset = 3.0 * dial.unit
    fwCruiseReadings(c, ctx, st, mid, dial, left + inset, right - inset)
    let edge = fwPopupEdge(sp, right)
    fwDrawBottomHairlineBar(canvas: c, axis: mid, x: left, lineY: bottom, w: edge - left, h: footer,
        ctx: ctx, pal: pal, hasWallpaper: wallpaper)
}

// Navigation stays in its own slots. The slide starts at the same scale
// used by the map before the cruise dial expanded.
private func fwFullNavigation(canvas: DashCanvas, stageX: Double, stageW: Double,
                              workY0: Double, workY1: Double, sc: Double, navEase: Double,
                              ctx: DashThemeContext, pal: DashThemePalette, st: MiSportStyle) {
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

    // Keep the clock above the side panel, outside the map.
    let hiSc = dMax(1.0, ctx.metrics.geomScale)
    let headerH = dClamp(navH * 0.13, 30.0, 56.0 * hiSc)
    let hdrY = navY + headerH * 0.45
    let clkPt = dClamp(headerH * 0.44, 14.0, 24.0 * hiSc)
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

private func fwDockNavigation(canvas: DashCanvas, pillarGutter: Double, compactEdgeGutter: Double,
                              workY0: Double, workY1: Double, navEase: Double,
                              ctx: DashThemeContext, pal: DashThemePalette, st: MiSportStyle) {
    let m = ctx.metrics
    let sp = ctx.screen
    let W = sp.width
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

// ============================================================================
// 7. Public Main Theme Entry (`// entry: drawMiSportUltraTheme`)
// ============================================================================

public func drawMiSportUltraTheme(
    canvas: DashCanvas,
    powerFX: PowerFXState,
    reactiveFX: ReactiveThemeState,
    s: TelemetrySnapshot
) {
    let previous = MiSportWave(phase: reactiveFX.ambientPhase, strength: reactiveFX.warpSurge,
        remaining: reactiveFX.railPulsePhase)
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

    let st = fwResolveStyle(ctx: ctx, previous: previous)
    let pal = fwMakePalette(st: st)
    let breath = 0.93 + 0.07 * dSin(fwPeriodicRad(now: ctx.now, periodSec: 6.5))

    let hasFloatingKeepout = sp.floatingAnchor != KeepoutAnchor.none && sp.floatingKeepout != nil
    let workX0 = sp.leftInset
    let workX1 = dMax(workX0 + 160.0, W - sp.rightInset)
    let axis = fwAxis(sp, workX1 - workX0)
    let workY0 = sp.topInset
    let workY1 = dMax(workY0 + 120.0, fwWorkBottom(sp))
    let workH = workY1 - workY0

    let edgeGutter = dClamp(W * 0.018, 10.0 * u, 22.0 * u)
    let compactEdgeGutter = dClamp(W * 0.012, 6.0 * u, 14.0 * u)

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

    // The lighting and readouts stop above the native footer.
    let botBarH = hasFloatingKeepout
        ? fwDockBarHeight(sp, m, workH)
        : dClamp(workH * 0.082, 26.0 * u, 40.0 * u)
    let botLineY = workY1 - botBarH

    if navEase < 0.24 {
        let width = workX1 - workX0
        let dial = fwDial(sp, width, workY0, botLineY)
        let rim = dial.y + 42.0 * dial.scale
        fwDrawGearShiftLayer(canvas, axis, fwInstrumentWidth(sp, width), rim, botLineY, st,
            breath, u, hasWallpaper, fwLoad(ctx, true))
        fwCruise(canvas, ctx, st, pal, axis, width, workY0, botLineY, botBarH, edgeGutter, dial)
    } else if hasFloatingKeepout {
        fwDockNavigation(canvas: canvas, pillarGutter: edgeGutter, compactEdgeGutter: compactEdgeGutter,
            workY0: workY0, workY1: workY1, navEase: navEase, ctx: ctx, pal: pal, st: st)
    } else {
        let stageX = workX0 + edgeGutter
        let stageRight = workX1 - edgeGutter
        let stageW = dMax(240.0, stageRight - stageX)
        let topBarY = workY0 + dMax(4.0, workH * 0.022)
        let topBarH = dClamp(workH * 0.108, 36.0 * u, 58.0 * u)
        let stageTop = topBarY + topBarH + 4.0 * m.heightScale
        let stageH = dMax(130.0, botLineY - stageTop)

        fwFullNavigation(canvas: canvas, stageX: stageX, stageW: stageW, workY0: workY0, workY1: workY1,
            sc: dMin(stageH / 380.0, stageW / 930.0), navEase: navEase, ctx: ctx, pal: pal, st: st)
    }

    canvas.restore()
    if sp.id == "4.3inch" {
        canvas.fillRect(rect: DashRect(x: 0.0, y: workY1, width: W, height: H - workY1), color: pal.bgPrimary)
        fwPanelFooter(canvas, ctx, pal)
    }
}

// Nitro runs after the host restores the physical ZEEHO viewport.
public func drawMiSportUltraNitro(canvas: DashCanvas, ctx: NitroEffectContext) {
    let a = dMin(ctx.reactiveFX.warpSurge, ctx.reactiveFX.nitroMix)
    if a < 0.0019 || ctx.reactiveFX.navMix > 0.08 || isNavigationSessionActive(ctx.s.navigation) || (ctx.s.vehicleBatteryPercent ?? 100) <= 18 || (ctx.s.vehiclePowerWatts ?? 0.0) < 0.0 {
        return
    }
    let sp = ctx.screen
    let zeeho = sp.id == "zeeho_6.2inch"
    let fit = zeeho ? dMin(sp.width / 848.0, sp.height / 432.0) : 1.0
    let w = zeeho ? 848.0 : sp.width - sp.leftInset - sp.rightInset
    let u = zeeho ? 1.0 : ctx.metrics.geomScale
    let top = zeeho ? 48.0 : sp.topInset
    let mid = fwAxis(sp, w)
    let workH = zeeho ? 432.0 : fwWorkBottom(sp) - top
    let footer = sp.floatingKeepout != nil
        ? fwDockBarHeight(sp, ctx.metrics, workH)
        : dClamp(workH * 0.082, 26.0 * u, 40.0 * u)
    let dial = fwDial(sp, w, top, top + workH - footer)
    let cy = dial.y
    let sc = dial.scale
    let dotBottom = dial.waveBottom
    canvas.save()
    canvas.clipOutKeepouts()
    if zeeho {
        canvas.translate(dx: (sp.width - w * fit) * 0.5, dy: (sp.height - workH * fit) * 0.5 - top * fit)
        canvas.scale(sx: fit, sy: fit)
    }
    // The base pass owns the clock. The immediate (zero-delay) overlay can
    // have activeMix == 1 on its first frame while nitroMix is still easing.
    let glow = mixColor(rgba(255.0, 181.0, 20.0), ctx.scheme.speedGlow, 0.32)
    fwDrawLEDWave(canvas, sp, mid, cy, w, top, dotBottom, sc, strLen(dashboardSpeedText(ctx.s)) >= 3, a, glow, ctx.reactiveFX)
    canvas.restore()
}
