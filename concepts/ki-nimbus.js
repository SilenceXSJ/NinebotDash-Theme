// Track the cloud, not the rider's head. The trail samples this same path at
// earlier times so it stays in the valley as the cloud gets closer or farther.
function nimbusPath(t, leaving, seconds) {
  function cubic(a, b, c, d, u) {
    const v = 1 - u;
    return v * v * v * a + 3 * v * v * u * b + 3 * v * u * u * c + u * u * u * d;
  }
  let x, y, zoom;
  if (leaving) {
    // Integrate a smooth velocity ramp. Keep travelling right through the
    // frame edge, trading horizontal speed for altitude on the last bend.
    function rampDistance(s, ramp) {
      if (s <= 0) return 0;
      if (s >= ramp) return s - ramp / 2;
      const u = s / ramp;
      return ramp * u ** 3 * (1 - u / 2);
    }
    const distance = 1340 * rampDistance(t, 0.2);
    x = 231 + distance - 0.378 * rampDistance(distance - 480, 175);
    // Dip below the four-star ball, in the gap between its rim (y=424)
    // and the power scale. Climb as soon as the cloud clears the glass.
    const climb = Math.max(0, x - 735);
    y = 389 - 36 * ease(231, 428, x) + 84 * ease(428, 735, x)
      - 1.45 * (Math.hypot(climb, 142) - 142);
    zoom = 1 - 0.722 * ease(249, 622, x) + 0.092 * ease(764, 1050, x);
  } else {
    // Rise from the horizon, bank past the left ridge, then sweep towards
    // the viewer. Both curves share their tangent at the turn.
    x = t < 0.5 ? cubic(411, 325, 129, 129, 2 * t) : cubic(129, 129, 231, 231, 2 * t - 1);
    y = t < 0.5 ? cubic(368, 363, 97, 187, 2 * t) : cubic(187, 277, 389, 389, 2 * t - 1);
    zoom = 0.094 + 0.906 * ease(0.08, 0.96, t) ** 1.3;
  }
  const drift = leaving ? 1 - ease(0, 0.22, t) : ease(0.74, 1, t);
  y += drift * 4 * Math.sin(seconds * 1.8);
  return {x, y, zoom};
}

function nimbusWake(ctx, t, leaving, seconds, now) {
  const fade = leaving ? ease(0.12, 0.32, t) * (1 - ease(0.83, 1, t))
    : ease(0, 0.11, t) * (1 - ease(0.59, 0.9, t));
  if (!fade) return;
  const samples = [];
  // After the rider has left the frame, pull the tail through the same bend.
  const span = leaving ? Math.min(t, 0.61) - 0.51 * ease(0.8, 1, t) : Math.min(t, 0.41);
  const duration = leaving ? 1.64 : 1.52;
  const count = leaving ? 56 : 32;
  function visibility(p) {
    // The actor uses lighten compositing. Mask both silhouettes here so that
    // the gold trace cannot shine through the rider on a tight turn.
    const x = (p.x - now.x) / now.zoom;
    const y = (p.y - now.y) / now.zoom;
    const rider = Math.hypot((x + 18) / 137, (y + 164) / 156);
    const cloud = Math.hypot((x - 8) / 148, (y - 3) / 88);
    return ease(0.9, 1.14, Math.min(rider, cloud));
  }
  for (let i = 0; i <= count; i++) {
    const age = span * (1 - i / count);
    const p = nimbusPath(t - age, leaving, seconds - duration * age);
    const radius = leaving ? 6.5 + 12 * p.zoom : 2.6 + 13 * p.zoom;
    p.width = radius * Math.sin(Math.PI * i / (2 * count)) * visibility(p);
    samples.push(p);
  }
  ctx.save();
  ctx.globalAlpha *= fade;
  ctx.globalCompositeOperation = 'lighter';
  for (let i = 0; i < samples.length; i++) {
    const p = samples[i];
    const before = samples[i - 1] || p;
    const after = samples[i + 1] || p;
    const dx = after.x - before.x;
    const dy = after.y - before.y;
    const w = p.width / Math.max(0.1, Math.hypot(dx, dy));
    p.nx = -dy * w;
    p.ny = dx * w;
  }
  // Three tapered ribbons give the stroke a hot center and a soft gold edge.
  for (const [scale, color] of [[2.35, '#ff95122b'], [1, '#ffab24aa'], [0.41, '#ffe473']]) {
    ctx.beginPath();
    for (const p of samples) ctx.lineTo(p.x + scale * p.nx, p.y + scale * p.ny);
    for (let i = samples.length - 1; i >= 0; i--) {
      const p = samples[i];
      ctx.lineTo(p.x - scale * p.nx, p.y - scale * p.ny);
    }
    ctx.closePath();
    ctx.fillStyle = color;
    ctx.fill();
  }
  // Little tufts break away from the path at fixed points, then rise and fade.
  for (let i = Math.ceil((t - span) * 42); i <= t * 42; i++) {
    const age = t - i / 42;
    const p = nimbusPath(i / 42, leaving, seconds - duration * age);
    const u = age / span;
    const size = (3 + 15 * p.zoom) * Math.sin(u * Math.PI) * visibility(p);
    if (size < 0.3) continue;
    glow(ctx, p.x + 1.8 * size * Math.sin(i * 4.7), p.y - u * size * 2.2,
      size, '#ffbc38', 0.62 * (1 - u));
  }
  ctx.restore();
}

function flightCue(a, d, seconds) {
  const leaving = d > 0;
  const t = leaving ? d : a;
  const p = nimbusPath(t, leaving, seconds);
  return {
    // Time both changes of drawing for when the rider's face is behind the
    // glass. The cloud stays registered and re-emerges already in profile.
    opacity: ease(0, 0.065, a),
    cel: leaving ? ease(530, 566, p.x) + ease(601, 641, p.x)
      : 2 - ease(0.4, 0.47, a) - ease(0.65, 0.71, a),
    bankLeft: a < 0.47,
    // The cloud center sits 21 px right and 116 px below the sprite origin.
    x: p.x - 210 - 21 * p.zoom,
    y: p.y - 273 - 116 * p.zoom,
    zoom: p.zoom,
    tilt: 0,
    action: 0,
    trail(ctx) { nimbusWake(ctx, t, leaving, seconds, p); },
  };
}
