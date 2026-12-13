// Choreography in the original 680 × 765 artwork coordinates. The entrance
// clock a stays at 1 after arrival. The departure clock d stays at 0 until exit.
// Each cue returns body movement plus optional layers behind and over the pose.
function pulse(t, start, peak, end) {
  return ease(start, peak, t) * (1 - ease(peak, end, t));
}

function strokePath(ctx, color, width, trace) {
  ctx.beginPath();
  trace();
  ctx.strokeStyle = color;
  ctx.lineWidth = width;
  ctx.lineCap = 'round';
  ctx.stroke();
}

function arcOfLight(ctx, x, y, rx, ry, rotation, angle, length, color) {
  const curve = () => ctx.ellipse(x, y, rx, ry, rotation, angle, angle + length);
  strokePath(ctx, color + '36', 8, curve);
  strokePath(ctx, color, 2.1, curve);
}

function pulseHold(t, start, rise, fall, end) {
  return ease(start, rise, t) * (1 - ease(fall, end, t));
}

// Instant Transmission. A held two-finger seal bracketed by a short vertical
// smear; the silhouette vanishes before the streaks have died away.
function transmissionCue(a, d) {
  const warp = 1 - ease(0.21, 0.38, a) + ease(0.57, 0.74, d);
  const trace = pulse(a, 0, 0.24, 0.58) + pulse(d, 0.4, 0.7, 1);
  return {
    x: 0, y: 0, zoom: 1, action: 0,
    opacity: ease(0.2, 0.32, a) * (1 - ease(0.65, 0.77, d)),
    warp,
    front(ctx) {
      if (!trace) return;
      ctx.globalAlpha *= trace;
      const sweep = d ? -d : a;
      for (let i = 1; i <= 43; i++) {
        const x = 340 + 224 * Math.sin(11.71 * i);
        const phase = ((2 + i * 0.618 + 1.92 * sweep) % 1);
        const y = -124 + phase * 1050;
        const h = 64 + 113 * Math.cos(i * 7.39) ** 2;
        const streak = ctx.createLinearGradient(0, y - h, 0, y + h);
        streak.addColorStop(0, '#ff970000');
        streak.addColorStop(0.46, i % 3 ? '#ffed8a94' : '#fffdda');
        streak.addColorStop(1, '#ffd00000');
        ctx.fillStyle = streak;
        ctx.fillRect(x, y - h, i % 5 ? 1.2 : 3.1, h * 2);
      }
      glow(ctx, 270, 239, 103, '#ffce27', 0.54);
    },
  };
}

function spark(ctx, x1, y1, x2, y2, seed, time) {
  const trace = () => {
    ctx.moveTo(x1, y1);
    for (let i = 1; i <= 12; i++) {
      const t = i / 12;
      const jag = Math.sin(t * Math.PI) * 27;
      ctx.lineTo(x1 + t * (x2 - x1) + jag * Math.sin(i * 2.7 + seed + time * 24),
        y1 + t * (y2 - y1) + jag * Math.cos(i * 3.2 + seed + time * 17));
    }
  };
  strokePath(ctx, '#2388fc56', 14, trace);
  strokePath(ctx, '#61d9ffcc', 5.5, trace);
  strokePath(ctx, '#f1ffff', 2.5, trace);
}

// 自在极意功缓慢落定，银发先显形，离开时从腰际向上逐渐消散。
function instinctCue(a, d, seconds) {
  const descend = 1 - ease(0, 1, a);
  const rise = ease(0, 1, d);
  const mist = pulse(a, 0, 0.29, 0.96) + pulse(d, 0, 0.51, 1);
  return {
    x: 0,
    y: -83 * descend - 69 * rise,
    zoom: 1 - 0.063 * descend - 0.073 * rise,
    opacity: ease(0.025, 0.57, a) * (1 - ease(0.41, 0.97, d)),
    action: 0,
    ghost: 23 * mist,
    dissolve: d ? 1 - ease(0.06, 0.97, d) : ease(0, 0.67, a),
    front(ctx) {
      if (!mist) return;
      ctx.globalAlpha *= mist;
      const top = -65 + 865 * (d ? 1 - ease(0, 1, d) : ease(0, 0.68, a));
      for (let i = 0; i < 54; i++) {
        const t = (seconds * 0.68 + i * 0.618) % 1;
        const x = 340 + (i % 2 ? 1 : -1) * (37 + 213 * Math.sin(i * 3.45 + t * 0.6));
        const y = top + 173 - 382 * t;
        glow(ctx, x, y, 5 + 14 * Math.sin(i * 8) ** 2, '#bccfff', Math.sin(t * Math.PI));
      }
    },
  };
}
