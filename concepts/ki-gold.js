// Charging is independent of the teleport clock. Preserve the attained form
// through a lift of the throttle and all the way through the exit salute.
function createGoldTrack() {
  let previous, stored = 0, pivot, release;
  return (frame, now, load) => {
    const arriving = frame.to === GOLD;
    const departing = frame.from === GOLD && frame.to !== GOLD;
    if ((!arriving && !departing) || now < previous || (arriving && frame.arrival < 0.7)) {
      stored = 0;
      pivot = release = undefined;
    }
    const dt = previous === undefined ? 0 : Math.max(0, now - previous);
    previous = now;
    if (arriving && frame.arrival >= 0.92 && release === undefined) {
      const rate = ease(0.015, 0.105, load) * (0.24 + 0.48 * load);
      stored += dt * rate;
      // Once the hips start turning, finish the step even if the load dips.
      if (stored >= 0.38 && pivot === undefined) pivot = now - (stored - 0.38) / rate;
      if (stored >= 1) {
        release = now - (stored - 1) / rate;
        stored = 1;
      }
    }
    return {stored, turnAge: pivot === undefined ? -1 : now - pivot, age: release === undefined ? -1 : now - release};
  };
}

// Super Saiyan 1 and 2 are the two untouched portraits from the user's
// first row. Other drawings only play while he moves between these poses.
const goldFrames = {
  ready: ['original', 2, 336, 558],
  charged: ['original', 3, 340, 564],
  windup: [
    [210, 340], [221, 341], [216, 349], [214, 345],
    [220, 350], [213, 356], [210, 328, 0.96], [208, 333, 0.976],
  ].map((mark, i) => ['charge', i, ...mark]),
  shift: [
    [209, 335, 0.99], [209, 335, 0.99], [209, 335, 0.99], [209, 335, 0.99],
    [212, 328, 0.97], [212, 328, 0.97], [212, 328, 0.97], [212, 328, 0.97],
  ].map((mark, i) => ['shift', i, ...mark]),
};

function goldDrawing(a, d, power) {
  const {ready, charged, windup, shift} = goldFrames;
  const {turnAge, age} = power;
  if (age >= 0) {
    // Extend through the same crouch before opening the arms. Finish the
    // upward strike even on an immediate request for the next form.
    if (age < 0.036) return windup[5];
    if (age < 0.078) return windup[4];
    if (age < 0.118) return windup[3];
    if (age < 0.221) return windup[6];
    if (age < 0.292) return windup[7];
    if (d < 0.18) return charged;
    if (d < 0.24) return shift[4];
    if (d < 0.32) return shift[5];
    if (d < 0.39) return shift[6];
    return shift[7];
  }
  if (turnAge >= 0 && d < 0.25) {
    const key = turnAge < 0.068 ? 1 : turnAge < 0.14 ? 2 : turnAge < 0.23 ? 3 :
      power.stored < 0.77 ? 4 : 5;
    // Release the current pose before reaching for the temple on a coast.
    const frame = Math.min(key, Math.ceil((0.25 - d) * 20));
    return windup[frame];
  }
  const hand = d ? 1 - ease(0.27, 0.57, d) : ease(0.43, 0.82, a);
  if (hand < 0.18) return shift[0];
  if (hand < 0.4) return shift[1];
  if (hand < 0.67) return shift[2];
  if (hand < 0.89) return shift[3];
  return ready;
}

function superCue(a, d, seconds, energy, load) {
  const {stored, age, turnAge} = energy.gold;
  const cue = transmissionCue(Math.min(1, a * 1.38), ease(0.17, 1, d));
  const teleport = cue.front;
  const brace = ease(0, 0.36, turnAge);
  const spring = ease(0.021, 0.185, age);
  const strike = pulse(age, 0.047, 0.141, 0.41);
  const relax = 1 - ease(0.006, 0.26, d);
  const charge = stored * (1 - spring) * relax;
  const drop = (brace * 14 + 21 * charge) * (1 - spring) * relax;
  const electric = ease(0.2, 0.4, age) * (1 - ease(0, 0.48, d));
  cue.drawing = goldDrawing(a, d, energy.gold);
  cue.warp *= 0.4;
  cue.x = 10 + 3 * ease(0.06, 0.46, turnAge);
  cue.y = drop - 5 * strike;
  cue.front = ctx => {
    ctx.save();
    teleport(ctx);
    ctx.restore();
    ctx.globalAlpha = cue.opacity;
    goldLight(ctx, seconds, load, charge, strike, electric);
  };
  return cue;
}

// Anchor entire drawings at the sash. All figures retain their proportions,
// including the real silhouette of each elbow, the face and both hands.
function drawGoldPose(ctx, cue) {
  const [name, index, beltX, beltY, scale = 1] = cue.drawing;
  const atlas = name === 'original' ? sheet : name === 'charge' ? goldCharge : goldShift;
  const w = atlas.naturalWidth / 4;
  const h = Math.floor(atlas.naturalHeight / 2);
  const unit = scale * 680 / w;
  const x = 340 - beltX * unit, y = 560 - beltY * unit;
  // Keep the same hand at his temple for all the departure drawings.
  ctx.save();
  if (name === 'shift' && (index === 5 || index === 6)) {
    ctx.translate(680, 0);
    ctx.scale(-1, 1);
  }
  ctx.drawImage(atlas, index % 4 * w, Math.floor(index / 4) * h + 1,
    w, h - 2, x, y + unit, 680 * scale, (h - 2) * unit);
  ctx.restore();

  // Feather the ends of registered cels which are shorter than the viewport.
  if (name !== 'original') {
    const bottom = y + (h - 1) * unit;
    const edge = ctx.createLinearGradient(0, y, 0, bottom);
    edge.addColorStop(0, '#0000');
    edge.addColorStop(name === 'charge' ? 0.052 : 0.016, '#000');
    edge.addColorStop(0.9, '#000');
    edge.addColorStop(1, '#0000');
    ctx.save();
    ctx.globalCompositeOperation = 'destination-in';
    ctx.fillStyle = edge;
    ctx.fillRect(0, 0, 680, 765);
    ctx.restore();
  }
}

// Energy is concentrated outside the face and the uniform. The gold in
// the artwork remains visible, even during the release.
function goldLight(ctx, t, load, charge, burst, electric) {
  const opacity = ctx.globalAlpha;
  const strength = (0.18 + charge * 0.66 + 0.23 * load) * (1 - electric);
  for (let i = 0; i < 42; i++) {
    const side = i % 2 ? -1 : 1;
    const f = (t * (0.71 + i % 7 * 0.065) + i * 0.618) % 1;
    const bend = Math.sin(i * 3.948 + f * 2.8);
    const x = 340 + side * (287 + 55 * bend - 155 * f ** 2 * charge);
    const y = 668 - f * (374 + 182 * Math.cos(i * 1.73));
    const streak = 5 + f * 16 * charge;
    ctx.globalAlpha = opacity * strength * Math.sin(f * Math.PI);
    strokePath(ctx, i % 4 ? '#ffbe38' : '#fffcec', 1.2 + i % 3, () => {
      ctx.moveTo(x, y);
      ctx.lineTo(x + side * streak * charge, y + streak);
    });
  }
  ctx.globalAlpha = opacity;
  if (charge > 0) {
    for (let i = 0; i < 2; i++) {
      const f = (t * 1.25 + 0.5 * i) % 1;
      ctx.globalAlpha = opacity * charge ** 2 * Math.sin(Math.PI * f) * 0.69;
      arcOfLight(ctx, 340, 588 - 181 * f, 292 - 129 * f, 53 - 24 * f,
        -0.13, 0.12 + 1.8 * f, 2.6, '#ffe783');
    }
  }
  for (const side of [-1, 1]) {
    ctx.globalAlpha = opacity;
    if (burst > 0) {
      glow(ctx, 340 + side * 228, 460, 218, '#ffab24', 0.5 * burst);
      ctx.globalAlpha *= burst * 0.8;
      for (let j = 0; j < 8; j++) {
        const x = 340 + side * (180 + 19 * j);
        const y = 490 - 168 * Math.cos(t * 14 + j * 3.875);
        strokePath(ctx, j % 2 ? '#ffd557' : '#ffffd0', j % 3 + 1.6, () => {
          ctx.moveTo(x, y);
          ctx.lineTo(x + (x - 340) * 0.17, y - 123 - 94 * burst);
        });
      }
    }
    if (electric > 0) {
      const a = t * 0.69 + side * 1.38;
      const x = 340 + side * 235;
      ctx.globalAlpha = opacity * electric * (0.4 + load * 0.31) * Math.sin(a * 5.5) ** 4;
      spark(ctx, x + side * 45, 471, x - side * 57, 197, side * 8.3, a);
      glow(ctx, x, 344, 97, '#69cdff', 0.47);
    }
  }
  ctx.globalAlpha = opacity;
}
