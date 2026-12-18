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
// version: 1.4.19
// name: MiSport Ultra
// shortTag: 亮金双弧仪表
// subtitle: SU7 Ultra 风格 · 高能金色点阵 · 氮气加速光浪
// description: 基于 @Fancy 的 MiSport 1.1.1 改制的非官方主题。极核 6.2 寸和 AE3 采用居中码表，左侧为电量，右侧为功率与挡位，底栏记录本次行程、胎压、续航和电压。九号按屏蔽区布局，功率在码表下方，4.3 寸底栏避开原车指示灯。高功率或氮气触发时，金色光浪从车速数字向外展开，双弧变暗，挡位和横线隐去。极核保留两侧读数，九号隐藏功率行。时钟、胎压和天气保持常亮。支持导航分屏与自定义壁纸。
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

private func fwZeeho(_ sp: DashScreenProfile) -> Bool {
    return sp.id == "zeeho_6.2inch" || sp.id == "zeeho_ae3"
}

private func fwFullBarHeight(_ sp: DashScreenProfile, _ h: Double, _ u: Double) -> Double {
    return fwZeeho(sp) ? h * 0.12 : dClamp(h * 0.082, 26.0 * u, 40.0 * u)
}

private func fwFieldTop(_ sp: DashScreenProfile, _ top: Double, _ h: Double) -> Double {
    return fwZeeho(sp) ? top + 0.092 * h : top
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
    if fwZeeho(sp) {
        // Centre the speed in the whole active field. No power row is
        // needed on either of the two unobstructed ZEEHO displays.
        let center = top + h * 0.5
        return MiSportDial(y: center, scale: dMin(span / 864.0, h / 352.0),
            row: center, unit: unit, waveBottom: bottom - 1.0)
    }
    // The 4.3-inch instrument is the scale reference on every screen.
    // Only the readout reservation depends on the one- or two-line layout.
    let compact = sp.id == "4.3inch"
    let row = bottom - (compact ? 23.0 : 30.0) * unit
    var floor = row - (compact ? 7.0 : 21.0) * unit
    if sp.floatingAnchor == KeepoutAnchor.bottomRight || sp.floatingAnchor == KeepoutAnchor.bottomLeft {
        if let card = sp.floatingKeepout { floor = dMin(floor, card.minY - 2.0 * unit) }
    }
    // A two-line panel leaves 207 - 30 - 21 units for the dial.
    // Keep the same proportion if a bottom card shortens that field.
    let dialUnit = dMin(unit, dMax(0.1, (floor - top) / 156.0))
    let scale = 0.47 * dialUnit
    return MiSportDial(y: top + (floor - top) * (90.0 / 177.0), scale: scale,
        row: row, unit: unit, waveBottom: bottom - 1.0)
}

private let fwHighOutput = 0.72

// These animation channels belong to the renderer. Capture them
// before beginReactiveThemeFrame advances the host's generic effects.
private struct MiSportWave {
    let phase: Double
    let strength: Double
    let remaining: Double
    let dim: Double
}

// The last quarter-cycle is reserved for bringing the dial back.
private let fwDialRecovery = 0.25
private let fwLead = 0.26

private func fwCrestGain(_ t: Double) -> Double {
    return smoothstep((t + fwLead) / 0.170) * smoothstep((0.979 - t) / 0.096)
}

private func fwWaveRate(_ ctx: DashThemeContext) -> Double {
    // Use the selected scale even on hosts that floor speedFrac at 40 km/h.
    let scale = ctx.s.maxScaleKmh > 0.0 ? ctx.s.maxScaleKmh : 80.0
    let speed = dClamp(ctx.s.speedKmh / scale, 0.0, 1.0)
    let load = ctx.fx.loadOutFrac
    let high = smoothstep((load - fwHighOutput) / (1.0 - fwHighOutput))
    // At full power the 30 fps reference progresses from roughly 12
    // frames per sweep to a little over eight near the end of the scale.
    let drive = 1.82 + 1.16 * speed + 0.36 * load + 0.29 * high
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
    // At low frame rates a real-time step can jump from the digits
    // straight to the rim. Limit travel per presented frame while keeping
    // speed and power in control. Resync after a pause or a scrub.
    let elapsed = fx.dt >= 0.20 ? fx.dt : dMin(0.048, fx.dt)
    let advance = elapsed * fwWaveRate(ctx)
    if requested > 0.0019 {
        // A quick re-open can arrive while the filtered load is still low.
        // Ease down from the visible level so the gear cannot flash through.
        let carry = previous.remaining > 0.0
            ? previous.strength * smoothstep(previous.remaining / fwDialRecovery) : previous.strength
        // Enter on the small inner crest, even when a slow preview skips
        // most of its rise. A negative phase has no preceding outer wave.
        fx.ambientPhase = previous.strength <= 0.0019 ? -0.148 : dRem(previous.phase + advance, 1.0)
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
    fx.ambientPhase = t < 0.0 && previous.phase >= 0.0 ? t + 1.0 : dMin(t, 1.0)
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
    let dialFade: Double
    let showReadings: Bool
    let lowPulse: Double
}

private func fwPeriodicRad(now: Double, periodSec: Double) -> Double {
    let cyc = dRem(dAbs(now), periodSec)
    return (cyc / periodSec) * DASH_PI * 2.0
}

private func fwSpeedGlow(_ ctx: DashThemeContext, _ st: MiSportStyle) -> DashColor? {
    let a = 0.16 * (1.0 - st.dialFade) * smoothstep((fwLoad(ctx, true) - 0.68) / 0.15)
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
    // Both ZEEHO readouts sit over the travelling LEDs. Composite the
    // entire wave once beneath them, including during a Nitro handoff.
    let hpDotMix = fwZeeho(ctx.screen) ? dotMix : dMax(0.0, dotMix - nitroMix)
    // Keep the veil steady between crests, through the last coasting wave.
    let target = dotMix / dMax(0.20, ctx.fx.warpSurge)
    let dim = ctx.fx.didSnap ? target : dClamp(target, previous.dim - 6.0 * ctx.fx.dt, previous.dim + 8.0 * ctx.fx.dt)
    let dialFade = allowed ? dim : 0.0
    ctx.fx.warpPhase = dialFade
    // Keep the entire row out of both light passes, including the dim
    // gap between crests. Only the time strip stays lit below the dial.
    let showReadings = ctx.fx.warpSurge <= 0.0019 || ctx.fx.ambientPhase >= 1.0
    return MiSportStyle(horizonGlow: horizon, coreColor: core, scaleColor: scale,
        fire: fire, accentColor: accent,
        shiftRaw: progress, shiftDir: ctx.fx.gearShiftDirection, modeColor: low ? accent : current.accent,
        isLowSoc: low, isRegen: regen, hpDotMix: hpDotMix, dialFade: dialFade, showReadings: showReadings, lowPulse: pulse)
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
    let gain = st.lowPulse * (1.0 - st.dialFade)
    let glow = st.horizonGlow
    let clear = withAlpha(glow, 0.0)
    c.save()
    c.translate(dx: mid, dy: bottom + 12.0 * u)
    c.scale(sx: w * 0.42, sy: bottom - top + 12.0 * u)
    c.drawRadialGlow(cx: 0.0, cy: 0.0, radius: 1.0,
        innerColor: withAlpha(glow, 0.41 * gain * breath), outerColor: clear)
    c.scale(sx: 0.72, sy: 0.63)
    c.drawRadialGlow(cx: 0.0, cy: 0.0, radius: 1.0,
        innerColor: withAlpha(glow, (0.17 + 0.24 * load) * gain), outerColor: clear)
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
        let fade = dSin(st.shiftRaw * DASH_PI) * (1.0 - st.dialFade * 0.94)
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
                         _ sc: Double, _ ink: DashColor, _ a: Double, _ panel: Bool, _ markerAlpha: Double, _ marker: DashColor) {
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

    // The center marks share the data row's visibility, including
    // wave troughs and the last coast after releasing the throttle.
    if markerAlpha > 0.001 {
        let inner = 127.0
        let edge = 206.5
        let rod = DashPath()
        rod.moveTo(inner, 0.0)
        rod.lineTo(edge, 0.0)
        rod.moveTo(-inner, 0.0)
        rod.lineTo(-edge, 0.0)
        let lw = panel ? 1.1 / sc : dMax(1.8 / sc, 3.0)
        if !panel {
            c.strokePath(path: rod, color: withAlpha(marker, 0.24 * a * markerAlpha), lineWidth: lw * 2.2, cap: DashLineCap.butt, join: DashLineJoin.miter)
        }
        c.strokePath(path: rod, color: withAlpha(marker, 0.98 * a * markerAlpha), lineWidth: lw, cap: DashLineCap.butt, join: DashLineJoin.miter)
    }
    let number = lightenColor(ink, 0.20)
    for j in 0...3 {
        let k = base + (j - 1) * step
        let y = offset - toDouble(j - 1) * 74.0
        if k >= 0 && dAbs(y) <= 87.0 {
            let size = panel ? (k >= 100 ? 6.7 : 7.65) / sc : k >= 100 ? dMin(17.0, dMax(14.0, 8.0 / sc)) : dMax(16.0, 9.0 / sc)
            let col = withAlpha(number, a * (1.0 - 0.62 * y * y / 7569.0))
            let near = dAbs(y) < size * 0.68
            if near && markerAlpha > 0.001 {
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

// Cache just one quadrant of resting coordinates. The moving crest
// displaces each annulus independently before reflecting its emitters.
private struct MiSportPoint {
    let x: Double
    let y: Double
    let r: Double
    let wideGap: Bool
    let next: Int
}

private struct MiSportBand {
    let resting: DashPath
    let trails: DashPath
    let roots: DashPath
    let tips: DashPath
}

private struct MiSportLattice {
    let first: [Int]
    let points: [MiSportPoint]
    let rings: [MiSportBand]
    let triples: [MiSportBand]
    let dust: DashPath
    let outer: [DashPath]
}

private func fwLength(_ x: Double, _ y: Double) -> Double {
    let sq = x * x + y * y
    var d = dMax(x, y)
    for _ in 0..<4 { d = 0.5 * (d + sq / d) }
    return d
}

private func fwEmitter(_ band: MiSportBand, _ x: Double, _ y: Double, _ r: Double, _ spread: Double) {
    band.resting.addRoundedRect(DashRect(x: x - r, y: y - r, width: r + r, height: r + r), r)
    if spread > 0.0 {
        let dx = x * spread
        let dy = y * spread
        band.trails.moveTo(x, y)
        band.trails.lineTo(x + dx, y + dy)
        band.roots.moveTo(x, y)
        band.roots.lineTo(x + 0.63 * dx, y + 0.63 * dy)
        band.tips.moveTo(x, y)
        band.tips.lineTo(x + 0.31 * dx, y + 0.31 * dy)
    }
}

private func fwLattice() -> MiSportLattice {
    var first: [Int] = []
    var points: [MiSportPoint] = []
    for _ in 0..<96 { first.append(-1) }
    var rings: [MiSportBand] = []
    var triples: [MiSportBand] = []
    let dust = DashPath()
    // Only the crowded outer annuli need precomputed shifts. Share
    // them across screens and both passes. One step is under 0.04 pitch.
    var outer: [DashPath] = []
    for _ in 0..<(48 * 12) { outer.append(DashPath()) }
    for _ in 0..<96 { rings.append(MiSportBand(resting: DashPath(), trails: DashPath(), roots: DashPath(), tips: DashPath())) }
    for _ in 0..<24 { triples.append(MiSportBand(resting: DashPath(), trails: DashPath(), roots: DashPath(), tips: DashPath())) }
    // Prepend in reverse row order so the renderer can stop at the field edge.
    for i in 0..<13 {
        let row = 12 - i
        let y = toDouble(row)
        for col in 0..<30 {
            let x = toDouble(col)
            // Preserve the two shoulder rows and the points just beside
            // the digits. They carry the first rise before the ring opens.
            if col < 4 && row < 2 { continue }
            let radius = fwLength(x, y)
            let index = floorInt(radius * 3.0)
            let r = col < 2 && row == 3 ? 0.082 : 0.102
            let previous = first[index]
            first[index] = points.count
            points.append(MiSportPoint(x: x, y: y, r: r, wideGap: col < 5 && row < 2, next: previous))
            // The outer dots extend into a short radial streak. The first
            // few rows around the digits remain points throughout launch.
            let spread = dClamp(0.130 - 0.396 / radius, 0.0, 1.32 / radius)
            for k in 0..<(row == 0 || col == 0 ? 2 : 4) {
                let xx = k == 0 || k == 2 ? -x : x
                let yy = (col == 0 ? k == 0 : k < 2) ? -y : y
                fwEmitter(rings[index], xx, yy, r, spread)
                if index < 24 && (col >= 5 || row >= 2) {
                    fwEmitter(triples[index], xx, yy, r, spread)
                }
                if index >= 24 && index < 72 {
                    let stride = dMin(0.0378, 0.47 / (radius + 0.17)) / 12.0
                    let base = (index - 24) * 12
                    for j in 0..<12 {
                        let scale = 1.0 + stride * toDouble(j + 1)
                        outer[base + j].addRoundedRect(DashRect(x: xx * scale - r, y: yy * scale - r, width: r + r, height: r + r), r)
                    }
                }
                if index >= 21 {
                    dust.moveTo(xx, yy)
                    dust.lineTo(xx + 0.004, yy)
                }
            }
        }
    }
    return MiSportLattice(first: first, points: points, rings: rings, triples: triples, dust: dust, outer: outer)
}

private let fwRings = fwLattice()

private func fwDrawLEDWave(
    _ c: DashCanvas, _ sp: DashScreenProfile, _ cx: Double, _ cy: Double, _ width: Double,
    _ top: Double, _ bottom: Double, _ sc: Double, _ wide: Bool, _ mix: Double, _ glow: DashColor, _ fx: ReactiveThemeState
) {
    let phase = fx.ambientPhase
    if phase >= 1.0 || mix <= 0.0019 || bottom - top < 32.0 || width < 64.0 { return }
    let left = cx - sp.leftInset
    let near = dMin(left, width - left)
    let far = dMax(left, width - left)
    let depth = dMax(cy - top, bottom - cy)
    let pitch = dMax(20.56 * sc, (bottom - top) / 18.6)
    let step = dMax(pitch, dMax(near / 17.0, dMax(far / 29.0, depth / 12.0)))
    let rim = near / step
    let rows = dMax(8.0, depth / step + 0.4)
    let origin = wide ? 5.86 : 5.56
    let overlap = fx.railPulsePhase == 0.0 || fx.railPulsePhase > 1.0 + fwDialRecovery
    let batches = [DashPath(), DashPath(), DashPath(), DashPath(), DashPath(), DashPath(), DashPath(), DashPath()]
    let tails = [DashPath(), DashPath(), DashPath(), DashPath()]
    let roots = [DashPath(), DashPath(), DashPath(), DashPath()]
    let tips = [DashPath(), DashPath(), DashPath(), DashPath()]
    // Apply the exposure curve to the combined strength. Share it
    // between the two passes so the crest keeps its size at handoff.
    let exposure = 0.23 + 0.77 * fx.warpSurge
    let level = mix / exposure
    let a = level * (1.0 + 0.46 * (1.0 - level))
    let bloom = fx.warpSurge / exposure
    let gold = mixColor(glow, rgba(255.0, 186.0, 42.0), 0.69)
    let colors = [rgba(182.0, 113.0, 23.0, 0.21 * a), rgba(219.0, 140.0, 28.0, 0.39 * a),
        rgba(236.0, 157.0, 36.0, 0.62 * a), withAlpha(gold, 0.76 * a),
        withAlpha(mixColor(gold, rgba(255.0, 201.0, 58.0), 0.63), 0.87 * a),
        rgba(255.0, 203.0, 65.0, 0.94 * a), rgba(255.0, 215.0, 80.0, 0.98 * a),
        rgba(255.0, 223.0, 99.0, a)]
    c.save()
    let field = DashRect(x: sp.leftInset, y: top, width: width, height: bottom - top)
    // Protect the actual glyph height in both passes, including the
    // overlay that the host composites after the white speed readout.
    let window = DashPath()
    window.addRect(field)
    let halfW = (wide ? 107.0 : 94.0) * sc
    let halfH = (wide ? 38.5 : 49.5) * sc
    window.addRoundedRect(DashRect(x: cx - halfW, y: cy - halfH, width: halfW * 2.0, height: halfH * 2.0), sc * 12.0)
    let unitY = cy + (wide ? 104.0 : 135.0) * sc * 0.515
    let font = sp.id == "4.3inch" ? 10.0 : dMax(11.5, sc * 17.5)
    window.addRoundedRect(DashRect(x: cx - font * 1.41, y: unitY - font * 0.50, width: 2.82 * font, height: font), 0.28 * font)
    c.clipPath(path: window, evenOdd: true)
    // The 5-inch popup lies below the field. Extend the dock to the
    // screen edge to avoid a sliver of light beside the native icons.
    if let card = sp.floatingKeepout {
        let mask = DashPath()
        mask.addRect(field)
        if sp.floatingAnchor == KeepoutAnchor.topRight {
            mask.addRect(DashRect(x: card.minX, y: top, width: field.maxX - card.minX, height: card.maxY - top))
        } else if sp.floatingAnchor == KeepoutAnchor.topLeft {
            mask.addRect(DashRect(x: field.minX, y: top, width: card.maxX - field.minX, height: card.maxY - top))
        }
        c.clipPath(path: mask, evenOdd: true)
    }
    // Keep the two narrow telemetry tracks in the gap between LED rows.
    let rowOffset = fwZeeho(sp) ? 0.49 * step : 0.0
    c.translate(dx: cx, dy: cy + rowOffset)
    c.scale(sx: step, sy: step)
    c.strokePath(path: fwRings.dust, color: rgba(139.0, 99.0, 61.0, 0.27 * a), lineWidth: 0.068,
        cap: DashLineCap.round, join: DashLineJoin.round)
    // Start close to the digits, open up as the inner shoulder clears,
    // then let the crest coast through the rim. Both passes share t.
    let span = 1.02 * rim + 0.76
    for n in 0..<(overlap && phase > 1.0 - fwLead ? 2 : 1) {
        let t = phase - toDouble(n)
        let gain = fwCrestGain(t)
        if gain < 0.065 { continue }
        let launch = smoothstep((t + 0.17) / 0.20)
        let run = smoothstep((t - 0.015) / 0.435) * smoothstep((0.825 - t) / 0.4)
        // The shoulders pick up speed as they clear the brackets.
        // Carry the wave beyond the last column instead of parking it there.
        let opening = smoothstep((t - 0.245) / 0.415)
        let start = origin + t * (t < 0.0 ? 15.60 : span)
        let front = start + 1.34 * run + 1.22 * opening + 0.68 * smoothstep((-0.14 - t) / 0.12)
        let wing = smoothstep((front - 5.0) / 9.0)
        // A faint tail bridges the handoff on clipped screens. Only
        // the rear shoulder widens, so the bright crest keeps travelling.
        let back = 2.84 + 1.66 * launch + 1.15 * wing + 1.26 * smoothstep((t - 0.59) / 0.18)
        let lead = 2.02 + 1.03 * launch - 0.42 * wing
        let lo = iMin(96, iMax(0, floorInt((front - back) * 3.0)))
        let hi = iMin(96, floorInt((front + lead) * 3.0) + 1)
        for j in lo..<hi {
            let radius = (toDouble(j) + 0.5) / 3.0
            let d = radius - front
            let z = d / (d < 0.0 ? back : lead)
            let bell = 1.0 - z * z
            let e = bell * bell * gain
            if e < 0.041 { continue }
            let slot = floorInt(e * 7.66)
            let p = batches[slot]
            let band = wide && j < 24 ? fwRings.triples[j] : fwRings.rings[j]
            // Pass motion through the rim. Relax the trailing shoulder
            // after the peak, independent of where the screen cuts it off.
            let push = smoothstep((e - 0.168) * 1.98)
            let u = (d + 1.12) / 4.75
            let lift = dMax(0.0, 1.0 - u * u)
            let swell = lift * lift * gain * push
            // Reuse the static batch below one hundredth of a pitch.
            if swell < 0.021 {
                p.addPath(band.resting)
            } else if j >= 24 && j < 72 {
                let offset = floorInt(12.0 * swell + 0.5)
                if offset == 0 { p.addPath(band.resting) }
                else { p.addPath(fwRings.outer[(j - 24) * 12 + offset - 1]) }
            } else {
                // Peak displacement follows the bright leading edge by a
                // little over one pitch. The stretched lattice relaxes behind
                // it. Keep even the furthest dots within half a cell of home.
                let stretch = 1.0 + dMin(0.0378, 0.47 / (radius + 0.17)) * swell
                var k = fwRings.first[j]
                while k >= 0 {
                    let cell = fwRings.points[k]
                    if cell.y > rows { break }
                    k = cell.next
                    if wide && cell.wideGap { continue }
                    let x = cell.x * stretch
                    let y = cell.y * stretch
                    let r = cell.r
                    let w = r + r
                    let leftX = -x - r
                    let topY = -y - r
                    p.addRoundedRect(DashRect(x: leftX, y: topY, width: w, height: w), r)
                    if x > 0.0 { p.addRoundedRect(DashRect(x: x - r, y: topY, width: w, height: w), r) }
                    if y > 0.0 {
                        p.addRoundedRect(DashRect(x: leftX, y: y - r, width: w, height: w), r)
                        if x > 0.0 { p.addRoundedRect(DashRect(x: x - r, y: y - r, width: w, height: w), r) }
                    }
                }
            }
            // The trailing shoulder is the most streaked part of the
            // travelling band. Fade it into warm pinpoints at the front.
            if j >= 11 && d < 1.1 {
                let strength = e * smoothstep((1.1 - d) * 0.61)
                let row = iMin(3, floorInt(strength * 4.0))
                if strength > 0.062 {
                    tails[row].addPath(band.trails)
                    roots[row].addPath(band.roots)
                    tips[row].addPath(band.tips)
                }
            }
        }
    }
    // Keep each diffuse trail attached to its displaced head, while
    // retaining four stroke batches instead of redrawing every ray.
    var previous = 1.0
    for i in 0..<4 {
        let fit = 1.010 + 0.008 * toDouble(i)
        c.scale(sx: fit / previous, sy: fit / previous)
        previous = fit
        let light = (toDouble(i) + 1.0) * a
        c.strokePath(path: tails[i], color: rgba(245.0, 102.0, 11.0, 0.018 * light),
            lineWidth: 0.28 + 0.088 * toDouble(i), cap: DashLineCap.round, join: DashLineJoin.round)
        c.strokePath(path: tails[i], color: rgba(255.0, 126.0, 26.0, 0.043 * light),
            lineWidth: 0.10 + 0.044 * toDouble(i), cap: DashLineCap.round, join: DashLineJoin.round)
        c.strokePath(path: roots[i], color: rgba(255.0, 123.0, 26.0, 0.091 * light),
            lineWidth: 0.118 + 0.05 * toDouble(i), cap: DashLineCap.round, join: DashLineJoin.round)
        c.strokePath(path: tips[i], color: rgba(255.0, 147.0, 29.0, 0.140 * light),
            lineWidth: 0.105 + 0.044 * toDouble(i), cap: DashLineCap.round, join: DashLineJoin.round)
    }
    c.scale(sx: 1.0 / previous, sy: 1.0 / previous)
    let expansion = smoothstep((phase + 0.06) / 0.45) * smoothstep((0.827 - phase) / 0.17)
    let head = (0.153 + 0.126 * expansion) * bloom
    for i in 0..<8 {
        let p = batches[i]
        let light = toDouble(i) / 7.0
        if i >= 4 {
            c.strokePath(path: p, color: rgba(255.0, 162.0, 30.0, 0.062 * light * light * a),
                lineWidth: 0.20 + 0.22 * light, cap: DashLineCap.round, join: DashLineJoin.round)
        }
        if i > 0 {
            c.strokePath(path: p, color: colors[i], lineWidth: head * light,
                cap: DashLineCap.round, join: DashLineJoin.round)
        }
        c.fillPath(path: p, color: colors[i])
    }
    c.restore()
    let soft = 0.44 * step
    let shade = rgba(0.0, 0.0, 0.0, fx.warpPhase)
    let horizontal = 0.96 * step / width
    let clear = rgba(0.0, 0.0, 0.0, 0.0)
    c.fillLinearGradient(rect: field, x1: 0.0, y1: top, x2: 0.0, y2: bottom,
        colors: [shade, clear, clear, shade], locations: [0.0, soft / field.height, 1.0 - soft / field.height, 1.0])
    c.fillLinearGradient(rect: field, x1: field.minX, y1: top, x2: field.maxX, y2: top,
        colors: [shade, clear, clear, shade], locations: [0.0, horizontal, 1.0 - horizontal, 1.0])
    if let card = sp.floatingKeepout {
        let right = sp.floatingAnchor == KeepoutAnchor.topRight
        if right || sp.floatingAnchor == KeepoutAnchor.topLeft {
            let run = step * 1.20
            let edge = right ? card.minX : card.maxX
            let start = right ? edge - run : edge + run
            let band = DashRect(x: dMin(edge, start), y: top, width: run, height: card.maxY - top)
            c.fillLinearGradient(rect: band, x1: edge, y1: top, x2: start, y2: top,
                colors: [shade, clear], locations: [0.0, 1.0])
            let under = DashRect(x: right ? edge : field.minX, y: card.maxY, width: right ? field.maxX - edge : edge - field.minX,
                height: bottom - card.maxY)
            if under.height > 0.0 {
                c.fillLinearGradient(rect: under, x1: edge, y1: under.minY, x2: edge, y2: under.maxY,
                    colors: [shade, rgba(0.0, 0.0, 0.0, 0.64 * fx.warpPhase)], locations: [0.0, 1.0])
            }
        }
    }
}

private func fwDrawScrollingSpeedBrackets(
    canvas: DashCanvas, ctx: DashThemeContext, midX: Double, dial: MiSportDial,
    speedVal: Double, style: MiSportStyle, limit: Double,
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
    let wide = fwZeeho(ctx.screen)
    let arc = wide ? titanium : style.accentColor
    let focus = 1.0 - style.dialFade
    let recovery = smoothstep(regF / 0.54)
    let hot = mixColor(mixColor(arc, trackCrimson, style.fire * focus), kineticEmerald, recovery)
    let core = mixColor(style.coreColor, rgba(255.0, 210.0, 213.0), style.fire * focus)
    let tint = down ? kineticEmerald : hot
    canvas.save()
    canvas.translate(dx: midX, dy: midY)
    canvas.scale(sx: sc, sy: sc)
    let master = ctx.signals.hasVehicleGear && ctx.effectiveGear.label == "X1"
    let wasMaster = ctx.fx.previousGearLabel == "X1"
    let shift = smoothstep(style.shiftRaw)
    let wings = master ? (wasMaster ? 0.0 : 1.0 - shift) : (wasMaster ? shift : 1.0)
    let wingAlpha = a * focus * focus * wings
    fwWingPair(canvas, v, v + (limit / sc - v) * 0.96, sc, mixColor(hot, style.horizonGlow, 0.17 * (1.0 - recovery)), core, wingAlpha)
    if !wide { fwInnerGlow(canvas, v, r, down ? mixColor(arc, tint, 0.31) : arc, (0.26 + 0.09 * load) * a * focus) }
    let line = a * (1.0 - 0.965 * style.dialFade)
    let outline = mixColor(arc, titanium, style.dialFade)
    let width = dMax(1.85 / sc, 1.85 / 0.47)
    fwArcPair(canvas, cx, r, -22.5, 22.5, withAlpha(arc, (panel ? 0.105 : 0.22) * a * focus), width * 2.0)
    fwArcPair(canvas, cx, r, -22.5, 22.5, withAlpha(outline, a * (0.94 - 0.705 * style.dialFade)), width)
    fwArcPair(canvas, cx, r, -8.0, 8.0, withAlpha(style.coreColor, 0.72 * line), 1.4)
    if load > 0.0 {
        let deg = 22.5 * load
        let start = down ? -deg : 0.0
        let end = down ? 0.0 : deg
        let strength = (down ? 1.0 : style.fire) * focus
        if strength > 0.002 {
            // Keep the recovery segment on the underlying arc, with
            // only a narrow halo. The drive sweep has its own bloom.
            let halo = down ? 0.20 : 0.48
            fwArcPair(canvas, cx, r, start, end, withAlpha(tint, a * strength * halo * focus), width * (down ? 1.18 : 2.0))
            fwArcPair(canvas, cx, r, start, end, withAlpha(tint, a * strength), width * (down ? 1.0 : 1.28))
        }
        let stroke = panel ? 1.25 / sc : dMax(1.8 / sc, 2.6)
        fwArcPair(canvas, cx, r, start, end, withAlpha(down ? rgba(200.0, 255.0, 232.0) : core, line), down ? stroke * 0.58 : stroke)
        fwArcTip(canvas, cx, r, down ? start : end, down ? 3.2 : 4.8, withAlpha(whiteCore, line), dMax(1.1 / sc, 1.4))
    }
    if peak > 0.0 { fwArcTip(canvas, cx, r, peak * 22.5, 5.5, withAlpha(whiteCore, line), dMax(1.0 / sc, 1.2)) }
    fwDrawScale(canvas, speedVal, ctx.s.maxScaleKmh <= 35.0, sc, wide ? titanium : mixColor(style.scaleColor, titanium, style.dialFade),
        alpha * (1.0 - 0.76 * style.dialFade), panel, style.showReadings ? focus : 0.0, wide ? trackCrimson : whiteCore)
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
    let contrast = cockpit ? 0.60 * (1.0 - smoothstep(st.dialFade / 0.25)) : 1.0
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
            color: withAlpha(lightenColor(st.modeColor, 0.54), 0.40 * gMix * (1.0 - st.dialFade)),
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
    let size = dMin(13.0, 65.0 / toDouble(strLen(label)))
    c.drawText(text: label, x: x, y: temp == nil ? y : y - 6.5, size: size,
        weight: DashFontWeight.bold, color: withAlpha(color, alpha), align: DashTextAlign.center, monoDigits: true)
    if let degrees = temp {
        let value = "\(roundInt(degrees))°C"
        c.drawText(text: value, x: x, y: y + 6.9, size: dMin(11.8, 60.0 / toDouble(strLen(value))),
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
    c.drawText(text: snapshotClockText(ctx.s), x: 40.0, y: y, size: 16.5,
        weight: DashFontWeight.bold, color: pal.textPrimary, align: DashTextAlign.center, monoDigits: true)
    if showTires {
        fwPanelWheel(c, "F", tires.frontPressureBar, tires.frontTemperatureC, 116.0, y, ctx.fx.tireMix, pal)
    } else {
        let deg = iMax(0, roundInt(ctx.s.headingDegrees)) % 360
        c.drawText(text: "\(ctx.s.compassLabel)  \(fmtDeg3(toDouble(deg)))°",
            x: 116.0, y: y, size: 13.5, weight: DashFontWeight.bold,
            color: pal.textSecondary, align: DashTextAlign.center, monoDigits: true)
    }
    c.restore()
    if showTires {
        c.save()
        c.clipRect(rect: DashRect(x: 222.0, y: 237.0, width: 46.0, height: 34.0))
        fwPanelWheel(c, "R", tires.rearPressureBar, tires.rearTemperatureC, 245.0, y, ctx.fx.tireMix, pal)
        c.restore()
    }
    c.save()
    c.clipRect(rect: DashRect(x: 302.0, y: 237.0, width: 73.0, height: 34.0))
    fwWeather(c, ctx, 303.5, y, 16.0, 70.0, false)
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
    let panel = ctx.screen.id == "4.3inch"
    let half = (panel ? 0.32 : 0.344) * toDouble(strLen(value))
    let pt = dMin(size * (watts ? 1.0 : 0.90), room / (half + 1.03))
    let x = half * pt
    if watts { fwPowerMark(c, mid - x - 0.56 * pt, row, 0.88 * pt, reverse) }
    fwDrawWideText(canvas: c, text: value, x: mid, y: row, stretchX: panel ? 0.965 : 1.035, size: pt,
        weight: panel ? DashFontWeight.bold : DashFontWeight.heavy,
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
        fwCenteredPower(c, ctx, st, mid, y, 12.6, 32.5)
        if let km = range { fwRange(c, km, 275.0, y, 9.94, 58.0, true) }
        if battery {
            fwDivider(c, 347.0, y - 7.0, y + 7.0, titanium)
            fwBatteryStack(c, ctx, st, 413.0, y, 0.525)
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

// A ZEEHO screen has two clear side columns. The small central bars
// share the speed axis, but their values follow the live vehicle data.
private func fwZeehoSides(_ c: DashCanvas, _ ctx: DashThemeContext, _ st: MiSportStyle,
                          _ mid: Double, _ y: Double, _ width: Double) {
    let u = width / 848.0
    let left = mid - 392.0 * u
    let right = mid + 392.0 * u
    let track = 124.0 * u
    let titleY = y - 25.0 * u
    let valueY = y + 25.0 * u
    let label = 20.5 * u
    let charge = ctx.battery.percent != nil
    // Contrast follows the glyphs only. There is no cutout or dimming
    // in the moving field behind either column.
    let edge = rgba(0.0, 0.0, 0.0, 0.88 * st.dialFade)
    let outline = -1.3 * st.dialFade
    let active = mixColor(titanium, whiteCore, st.dialFade)
    let leftTitle = charge ? "剩余电量" : "当前航向"
    c.drawText(text: leftTitle, x: left, y: titleY, size: label, weight: DashFontWeight.semibold,
        color: active, align: DashTextAlign.left)
    fwTrack(c, left, y, track, 3.3 * u, 1.0)
    if let pct = ctx.battery.percent {
        let tint = st.isLowSoc ? rgba(255.0, 76.0, 70.0, st.lowPulse) : kineticEmerald
        let energy = dClamp(ctx.fx.batFrac, 0.0, 1.0)
        if energy > 0.0 {
            c.fillRect(rect: DashRect(x: left, y: y - 1.65 * u, width: track * energy, height: 3.3 * u), color: tint)
        }
        let percent = "\(pct)"
        c.drawText(text: percent, x: left, y: valueY, size: 32.0 * u,
            weight: DashFontWeight.bold, color: st.isLowSoc ? tint : whiteCore, align: DashTextAlign.left, monoDigits: true,
            strokeColor: edge, strokeWidthPercent: outline)
        c.drawText(text: "%", x: left + (3.0 + toDouble(strLen(percent)) * 21.0) * u, y: valueY + 3.0 * u,
            size: 20.0 * u, weight: DashFontWeight.semibold, color: active, align: DashTextAlign.left)
    } else {
        c.drawText(text: ctx.s.compassLabel, x: left, y: valueY, size: 26.0 * u, weight: DashFontWeight.bold,
            color: whiteCore, align: DashTextAlign.left,
            strokeColor: edge, strokeWidthPercent: outline)
    }

    let watts = ctx.signals.hasPower
    let reverse = watts ? st.isRegen : ctx.s.longitudinalG < -0.04
    let value = watts ? "\(roundInt(ctx.s.vehiclePowerWatts ?? 0.0))" : fmtSigned2(ctx.s.longitudinalG)
    let intensity = 1.0 - 0.035 * st.dialFade
    let ink = withAlpha(reverse ? kineticEmerald : whiteCore, intensity)
    c.drawText(text: watts ? "瞬时功率" : "纵向加速度", x: right, y: titleY, size: label,
        weight: DashFontWeight.semibold, color: active, align: DashTextAlign.right)
    // Drive extends toward the dial. Regeneration fills the shorter
    // outer segment. Keep the zero marker visible between the two.
    let zero = right - 42.0 * u
    let length = reverse ? 38.0 * u : 78.0 * u
    let amount = length * fwLoad(ctx, !reverse)
    fwTrack(c, right - track, y, 78.0 * u, 3.0 * u, 1.0)
    fwTrack(c, zero + 4.0 * u, y, 38.0 * u, 3.0 * u, 1.0)
    if amount > 0.0 {
        let start = reverse ? zero + 4.0 * u : zero - 4.0 * u - amount
        c.fillRect(rect: DashRect(x: start, y: y - 1.5 * u, width: amount, height: 3.0 * u),
            color: reverse ? kineticEmerald : st.accentColor)
    }
    c.fillCircle(cx: zero, cy: y, radius: 1.75 * u, color: titanium)
    let pt = dMin(31.0, 119.0 / (0.69 * toDouble(strLen(value)) + 0.83)) * u
    c.drawText(text: value, x: right - pt * 0.73, y: valueY, size: pt, weight: DashFontWeight.bold,
        color: ink, align: DashTextAlign.right, monoDigits: true,
            strokeColor: edge, strokeWidthPercent: outline)
    c.drawText(text: watts ? "W" : "G", x: right, y: valueY + pt * 0.105, size: pt * 0.59,
        weight: DashFontWeight.semibold, color: reverse ? kineticEmerald : active, align: DashTextAlign.right)

    let mix = st.showReadings ? 0.60 * ctx.fx.gearMix * (1.0 - smoothstep(st.dialFade / 0.25)) : 0.0
    if ctx.signals.hasVehicleGear && mix > 0.02 {
        let gear = ctx.effectiveGear.label
        let badge = mid + 238.0 * u
        c.drawArc(cx: badge, cy: y, radius: 19.0 * u, startDeg: 0.0, endDeg: 360.0,
            color: withAlpha(titanium, 0.87 * mix), lineWidth: 1.65 * u, cap: DashLineCap.butt)
        c.drawText(text: gear, x: badge, y: y, size: (strLen(gear) > 1 ? 16.5 : 23.0) * u,
            weight: DashFontWeight.semibold, color: withAlpha(whiteCore, mix),
            align: DashTextAlign.center, monoDigits: true)
    }
}

// Only the two ZEEHO panels have an uninterrupted status strip and footer.
private func fwZeehoWheel(_ c: DashCanvas, _ tag: String, _ bar: Double?, _ temp: Double?,
                          _ x: Double, _ y: Double, _ u: Double, _ alpha: Double, _ pal: DashThemePalette) {
    if bar == nil && temp == nil { return }
    let p = bar ?? 2.4
    let t = temp ?? 25.0
    let danger = p < 1.55 || p > 3.35 || t >= 62.0
    let warn = p < 1.85 || p > 3.10 || t >= 52.0
    let color = danger ? pal.accentDanger : (warn ? pal.accentWarn : whiteCore)
    c.drawText(text: tag, x: x - 68.0 * u, y: y, size: 13.0 * u, weight: DashFontWeight.bold,
        color: withAlpha(titanium, alpha), align: DashTextAlign.left)
    if let pressure = bar {
        c.drawText(text: fmt1(pressure), x: x - 52.0 * u, y: y, size: 22.0 * u, weight: DashFontWeight.bold,
            color: withAlpha(color, alpha), align: DashTextAlign.left, monoDigits: true)
        c.drawText(text: "bar", x: x - 12.0 * u, y: y + 2.5 * u, size: 12.0 * u, weight: DashFontWeight.semibold,
            color: withAlpha(titanium, alpha), align: DashTextAlign.left)
    }
    if let degrees = temp {
        let value = "\(roundInt(degrees))°C"
        c.drawText(text: value, x: x + 69.0 * u, y: y, size: (strLen(value) > 4 ? 16.0 : 19.0) * u,
            weight: DashFontWeight.semibold, color: withAlpha(warn ? color : titanium, alpha),
            align: DashTextAlign.right, monoDigits: true)
    }
}

private func fwZeehoBars(_ c: DashCanvas, _ ctx: DashThemeContext, _ st: MiSportStyle,
                         _ pal: DashThemePalette, _ mid: Double, _ width: Double,
                         _ top: Double, _ bottom: Double, _ footer: Double) {
    let u = width / 848.0
    let y = bottom + footer * 0.5
    let header = (ctx.screen.topInset + top) * 0.5
    let left = mid - 394.0 * u
    let right = mid + 394.0 * u
    let degrees = iMax(0, roundInt(ctx.s.headingDegrees)) % 360
    let heading = ctx.battery.percent == nil ? "\(fmtDeg3(toDouble(degrees)))°" : "\(ctx.s.compassLabel)  \(fmtDeg3(toDouble(degrees)))°"
    c.drawText(text: heading, x: left, y: header, size: 18.0 * u,
        weight: DashFontWeight.bold, color: kineticEmerald, align: DashTextAlign.left, monoDigits: true)
    fwWeather(c, ctx, right - 82.0 * u, header, 17.5 * u, 109.0 * u, true)
    c.drawText(text: snapshotClockText(ctx.s), x: right, y: header, size: 20.0 * u,
        weight: DashFontWeight.bold, color: whiteCore, align: DashTextAlign.right, monoDigits: true)

    fwBeam(c, mid - 409.0 * u, bottom, 818.0 * u, 1.1 * u, withAlpha(whiteCore, 0.24))
    let tiresVisible = hasPriorityTirePressure(ctx)
    for i in 0..<(tiresVisible ? 4 : 0) {
        let dx = i < 2 ? 281.0 : 120.0
        let x = mid + (i % 2 == 0 ? -dx : dx) * u
        fwDivider(c, x, bottom + 3.0 * u, bottom + footer - 3.0 * u, titanium)
    }
    let trip = fmt1(dMax(0.0, ctx.s.displayedTripDistanceKm))
    let pt = dMin(24.0, 111.0 / (0.67 * toDouble(strLen(trip)) + 1.12)) * u
    c.drawText(text: trip, x: left, y: y, size: pt, weight: DashFontWeight.bold,
        color: whiteCore, align: DashTextAlign.left, monoDigits: true)
    c.drawText(text: "km", x: left + (toDouble(strLen(trip)) * 0.67 - 0.12) * pt, y: y + pt * 0.105,
        size: pt * 0.59, weight: DashFontWeight.semibold, color: titanium, align: DashTextAlign.left)
    if tiresVisible {
        let tires = ctx.effectiveTires
        fwZeehoWheel(c, "F", tires.frontPressureBar, tires.frontTemperatureC, mid - 201.0 * u, y, u, ctx.fx.tireMix, pal)
        fwZeehoWheel(c, "R", tires.rearPressureBar, tires.rearTemperatureC, mid + 201.0 * u, y, u, ctx.fx.tireMix, pal)
    }
    if let range = ctx.s.vehicleRangeKm {
        fwRange(c, range, mid - (ctx.battery.voltageText != nil ? 94.0 : 37.0) * u, y, 18.0 * u, 88.0 * u, true)
    }
    if let voltage = ctx.battery.voltageText {
        let x = ctx.s.vehicleRangeKm == nil ? mid : mid + 55.0 * u
        c.drawText(text: voltage, x: x, y: y, size: 18.0 * u, weight: DashFontWeight.semibold,
            color: titanium, align: DashTextAlign.center, monoDigits: true)
    }
    if ctx.signals.hasVehicleGear && ctx.fx.gearMix > 0.02 {
        let gear = ctx.effectiveGear.label
        let mode = gear == "S" ? "运动" : (gear == "D" ? "舒适" : (gear == "E" ? "经济" : (gear == "X1" || gear == "X2" ? "大师" : "")))
        if !mode.isEmpty {
            c.drawText(text: mode, x: mid + 343.0 * u, y: y, size: 20.0 * u, weight: DashFontWeight.bold,
                color: st.modeColor, align: DashTextAlign.center)
        }
    }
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
    let sideLayout = fwZeeho(sp)
    // The data row stays off even during the trough between two crests.
    // Fade it back in only once the last travelling front has cleared.
    var left = sp.leftInset + gutter
    var right = sp.leftInset + width - gutter
    if let card = sp.floatingKeepout {
        if sp.floatingAnchor == KeepoutAnchor.bottomLeft { left = card.maxX + gutter }
        if sp.floatingAnchor == KeepoutAnchor.bottomRight { right = card.minX - gutter }
    }
    if st.showReadings && !sideLayout {
        let inset = 3.0 * dial.unit
        fwCruiseReadings(c, ctx, st, mid, dial, left + inset, right - inset)
        if st.dialFade > 0.0 {
            c.fillRect(rect: DashRect(x: sp.leftInset, y: top, width: width, height: bottom - top),
                color: withAlpha(pal.bgPrimary, smoothstep(st.dialFade)))
        }
    }
    if st.hpDotMix > 0.0019 {
        var glow = rgba(255.0, 181.0, 20.0)
        if sideLayout && ctx.fx.nitroMix > 0.0019 {
            let scheme = resolveNitroColorScheme(colorId: ctx.s.nitro.colorId)
            glow = mixColor(glow, scheme.speedGlow, 0.32 * ctx.fx.nitroMix)
        }
        fwDrawLEDWave(c, sp, mid, y, width, top, dial.waveBottom, sc, three, st.hpDotMix, glow, ctx.fx)
    }
    if sideLayout {
        fwZeehoSides(c, ctx, st, mid, y, width)
        fwZeehoBars(c, ctx, st, pal, mid, width, top, bottom, footer)
    } else {
        let edge = fwPopupEdge(sp, right)
        fwDrawBottomHairlineBar(canvas: c, axis: mid, x: left, lineY: bottom, w: edge - left, h: footer,
            ctx: ctx, pal: pal, hasWallpaper: wallpaper)
    }
    if wallpaper { c.setShadow(blur: 12.0 * sc, color: rgba(0.0, 0.0, 0.0, 0.90)) }
    fwDrawWideText(canvas: c, text: speed, x: mid, y: y, stretchX: three ? 1.03 : 1.08,
        size: pt, weight: DashFontWeight.heavy, color: whiteCore, align: DashTextAlign.center,
        monoDigits: true, glowColor: fwSpeedGlow(ctx, st))
    if wallpaper { c.clearShadow() }
    c.drawText(text: "km/h", x: mid, y: y + pt * 0.515, size: sp.id == "4.3inch" ? 10.0 : dMax(11.5, sc * 17.5),
        weight: DashFontWeight.semibold, color: rgba(226.0, 236.0, 248.0, 0.61 - 0.28 * st.dialFade),
        align: DashTextAlign.center, kern: 0.8 * sc)
    if !sideLayout && ctx.signals.hasVehicleGear && ctx.fx.gearMix > 0.02 {
        let gearPt = dClamp(sc * 34.0, 13.0, 30.0)
        let ring = sp.id != "4.3inch" && sp.id != "5inch"
        let gearY = y + 122.5 * sc - gearPt * (ring ? 0.33 : 0.12)
        fwDrawGearGlyphText(canvas: c, cx: mid, cy: gearY, fontSize: gearPt, ctx: ctx, st: st, alpha: 1.0)
    }
    fwDrawScrollingSpeedBrackets(canvas: c, ctx: ctx, midX: mid, dial: dial,
        speedVal: dMax(0.0, ctx.s.speedKmh), style: st, limit: sideLayout ? 208.0 * sc : (span * 0.5 - gutter) * 0.85,
        alpha: 1.0)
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
        remaining: reactiveFX.railPulsePhase, dim: reactiveFX.warpPhase)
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
    if hasWallpaper && st.showReadings {
        let painted = drawThemeBackdrop(canvas: canvas, ctx: ctx, fallbackOuterColor: pal.bgPrimary)
        if painted && sp.id == "5inch" {
            canvas.fillRect(rect: DashRect(x: 616.0, y: 404.0, width: 229.0, height: 65.0), color: pal.bgPrimary)
        }
    }

    // The cockpit retains its cruising layout even while the wave covers it.
    let botBarH = hasFloatingKeepout
        ? fwDockBarHeight(sp, m, workH)
        : (navEase < 0.24 ? fwFullBarHeight(sp, workH, u) : dClamp(workH * 0.082, 26.0 * u, 40.0 * u))
    let botLineY = workY1 - botBarH

    if navEase < 0.24 {
        let width = workX1 - workX0
        let fieldTop = fwFieldTop(sp, workY0, workH)
        let dial = fwDial(sp, width, fieldTop, botLineY)
        let rim = dial.y + 42.0 * dial.scale
        if st.showReadings {
            fwDrawGearShiftLayer(canvas, axis, fwInstrumentWidth(sp, width), rim, botLineY, st,
                breath, u, hasWallpaper, fwLoad(ctx, true))
        }
        fwCruise(canvas, ctx, st, pal, axis, width, fieldTop, botLineY, botBarH, edgeGutter, dial)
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
        let strip = DashRect(x: 0.0, y: workY1, width: W, height: H - workY1)
        canvas.fillRect(rect: strip, color: pal.bgPrimary)
        fwPanelFooter(canvas, ctx, pal)
    }
}

// The host composites this layer last. ZEEHO already drew its Nitro
// field under the side readings in the main pass.
public func drawMiSportUltraNitro(canvas: DashCanvas, ctx: NitroEffectContext) {
    let a = dMin(ctx.reactiveFX.warpSurge, ctx.reactiveFX.nitroMix)
    if a < 0.0019 || ctx.reactiveFX.navMix > 0.08 || isNavigationSessionActive(ctx.s.navigation) || (ctx.s.vehicleBatteryPercent ?? 100) <= 18 || (ctx.s.vehiclePowerWatts ?? 0.0) < 0.0 {
        return
    }
    let sp = ctx.screen
    if fwZeeho(sp) { return }
    let w = sp.width - sp.leftInset - sp.rightInset
    let u = ctx.metrics.geomScale
    let top = sp.topInset
    let mid = fwAxis(sp, w)
    let workH = fwWorkBottom(sp) - top
    let footer = sp.floatingKeepout != nil
        ? fwDockBarHeight(sp, ctx.metrics, workH)
        : fwFullBarHeight(sp, workH, u)
    let fieldTop = fwFieldTop(sp, top, workH)
    let dial = fwDial(sp, w, fieldTop, top + workH - footer)
    let cy = dial.y
    let sc = dial.scale
    canvas.save()
    canvas.clipOutKeepouts()
    // The base pass owns the clock. The immediate (zero-delay) overlay can
    // have activeMix == 1 on its first frame while nitroMix is still easing.
    let glow = mixColor(rgba(255.0, 181.0, 20.0), ctx.scheme.speedGlow, 0.32)
    fwDrawLEDWave(canvas, sp, mid, cy, w, fieldTop, dial.waveBottom, sc, strLen(dashboardSpeedText(ctx.s)) >= 3, a, glow, ctx.reactiveFX)
    canvas.restore()
}
