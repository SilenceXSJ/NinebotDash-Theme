// One tracker per dashboard. All times are in seconds and all visual channels
// are normalized. Gate the buildup on the settled blue pose, not the raw gear.
function createChargeTrack() {
  let previous = null;
  let ready = false;
  let stored = 0;
  let firedAt = -Infinity;
  let latched = false;
  let releasedAt = null;

  function ramp(start, end, t) {
    const u = Math.max(0, Math.min(1, (t - start) / (end - start)));
    return u * u * (3 - 2 * u);
  }

  return (index, watts, seconds, stable = true) => {
    if (previous === null || seconds < previous) {
      previous = seconds;
      ready = false;
      stored = 0;
      firedAt = -Infinity;
      latched = false;
      releasedAt = null;
    }
    const dt = seconds - previous;
    previous = seconds;
    const blue = index === BLUE;
    const settled = blue && stable;
    const canBuild = settled && ready;
    ready = settled;

    // One shot per sustained pull. A momentary dip must not rearm the shot.
    if (!blue || watts < 650) {
      if (releasedAt === null) releasedAt = seconds;
      if (seconds - releasedAt >= 0.35) latched = false;
    } else {
      releasedAt = null;
    }

    const duration = 2.68;
    if (!latched && seconds - firedAt >= duration) {
      // Full charge at 1800 watt-seconds. Ease in the gain around the
      // threshold and let unspent energy dissipate on throttle release.
      const gain = canBuild ? ramp(650, 820, watts) : 0;
      const rate = gain * watts / 1800 - (1 - gain) * 0.92;
      const elapsed = Math.min(dt, seconds - firedAt - duration);
      stored = Math.max(0, stored + rate * elapsed);
      if (stored >= 1 - 1e-9 && rate > 0) {
        // Preserve sub-frame launch time even with a slow renderer.
        firedAt = seconds - Math.max(0, stored - 1) / rate;
        stored = 0;
        latched = true;
      }
    }

    const age = seconds - firedAt;
    const active = age < duration;
    // The arms thrust before the first light leaves the palms.
    const cast = ramp(0, 0.46, age) * (1 - ramp(2.04, 2.59, age));
    const charge = active ? 1 - ramp(0.5, 0.78, age) : stored;
    const recoil = ramp(0.48, 0.72, age) * (1 - ramp(0.72, 1.97, age));
    const beam = ramp(0.52, 0.69, age) * (1 - ramp(1.62, 1.88, age));
    const flight = active ? Math.max(0, Math.min(1, (age - 0.52) / 0.19)) : 0;
    // Keep the wave around the glass while the hands are feeding it.
    const impact = ramp(0.71, 0.92, age) * (1 - ramp(1.62, duration, age));
    const travel = active ? ramp(0.71, 1.69, age) : 0;
    const stars = active ? 1 - ramp(1.63, 2.50, age) : stored;
    return {cast, charge, beam, impact, recoil, flight, travel, stars, active, level: Math.max(charge, beam, impact, stars)};
  };
}
