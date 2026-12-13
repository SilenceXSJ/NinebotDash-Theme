// Positions are local to each 680 × 765 cell of the original eight-pose sheet.
// Each hand is driven by its elbow pivot. The torso carries the neck and arms.
const GOLD = 2, BLUE = 3, INSTINCT = 4;
const poses = [
  { // 筋斗云
    neck: [348, 360], waist: 454, period: 2.8, cue: flightCue,
    hands: [[428, 307, 499, 269, 120, 0.22]], tail: [269, 422, 170, 365, 119, 0.17],
    eyes: [[329, 298], [381, 288]],
  },
  { // 常态
    neck: [355, 344], waist: 550, period: 3.05, cue: fighterCue,
    hands: [[173, 493, 139, 392, 178, 0.14], [446, 490, 524, 502, 121, -0.11]],
    eyes: [[320, 274, 350, 294, 299], [395, 276, 359, 294, 299]],
  },
  { // 超赛
    neck: [345, 325], waist: 557, period: 2.58, cue: superCue,
    hands: [[189, 514, 132, 424, 146, 0.16], [502, 540, 477, 690, 173, -0.07]],
    eyes: [[297, 273, 320, 287, 290], [366, 271, 335, 286, 288]],
  },
  { // 超蓝
    neck: [356, 362], waist: 565, period: 2.32, cue: blueCue,
    hands: [[212, 311, 172, 402, 137, 0.1], [371, 543, 218, 516, 167, -0.08]],
    jaw: [356, 339],
  },
  { // 自在极意功
    neck: [359, 295], waist: 542, period: 3.42, cue: instinctCue,
    hands: [[191, 503, 216, 681, 197, 0.06], [472, 503, 496, 670, 184, -0.06]],
    eyes: [[343, 232, 373, 249, 250], [409, 234, 391, 249, 250]],
  },
];

function ease(start, end, x) {
  const t = Math.max(0, Math.min(1, (x - start) / (end - start)));
  return t * t * (3 - 2 * t);
}

function mixColor(a, b, t) {
  if (a === b) return a;
  const from = parseInt(a.slice(1), 16);
  const to = parseInt(b.slice(1), 16);
  const parts = [16, 8, 0].map(shift => {
    const x = (from >> shift) & 255;
    const y = (to >> shift) & 255;
    return Math.round(x + (y - x) * t).toString(16).padStart(2, '0');
  });
  return '#' + parts.join('');
}

function surface(width, height) {
  const canvas = document.createElement('canvas');
  canvas.width = width;
  canvas.height = height;
  return canvas.getContext('2d');
}

const [sheet, breakdown, actionSheet, goldCharge, goldShift, blueSheet] = Array.from({length: 6}, () => new Image());
const artworkReady = Promise.all([sheet, breakdown, actionSheet, goldCharge, goldShift, blueSheet].map((image, i) =>
  new Promise((resolve, reject) => {
    image.onload = resolve;
    image.onerror = reject;
    image.src = 'assets/' + ['goku-stages-original', 'ki-breakdown', 'ki-action', 'ki-gold-charge', 'ki-gold-shift', 'ki-blue-rig'][i] + '.png';
  })
));
const turn = 2 * Math.PI;

function drawLids(ctx, eyes, closed) {
  if (!eyes || closed < 0.01) return;
  ctx.save();
  ctx.fillStyle = '#fbcdad';
  ctx.strokeStyle = '#291720';
  ctx.lineWidth = 2.8;
  ctx.lineCap = 'round';
  for (const [x, y, endX, endY, lower] of eyes) {
    if (endX === undefined) {
      ctx.save();
      ctx.globalAlpha = closed;
      ctx.translate(x, y);
      ctx.rotate(-0.2);
      ctx.fillStyle = '#ffddbb';
      ctx.beginPath();
      ctx.ellipse(0, 0, 20, 21, 0, 0, turn);
      ctx.fill();
      ctx.beginPath();
      ctx.moveTo(-13, 3);
      ctx.quadraticCurveTo(0, -9, 13, 3);
      ctx.stroke();
      ctx.restore();
      continue;
    }
    const center = (x + endX) / 2;
    const top = (y + endY) / 2;
    const leftY = y + (lower - y) * closed;
    const rightY = endY + (lower - endY) * closed;
    const middleY = top + (lower + 3 - top) * closed;
    ctx.beginPath();
    ctx.moveTo(x, y);
    ctx.quadraticCurveTo(center, top, endX, endY);
    ctx.lineTo(endX, rightY);
    ctx.quadraticCurveTo(center, middleY, x, leftY);
    ctx.fill();
    ctx.beginPath();
    ctx.moveTo(x, leftY);
    ctx.quadraticCurveTo(center, middleY, endX, rightY);
    ctx.stroke();
  }
  ctx.restore();
}

// Attach vertex weights once. Head, shoulders, fists and locks of hair have
// independent pivots, with joint influence fading before the next body part.
function bindPose(pose) {
  const joints = pose.tail ? [...pose.hands, pose.tail] : pose.hands;
  const [neckX, neckY] = pose.neck;
  const points = [];
  for (let row = 0; row <= meshSize; row++) {
    const y = row * 765 / meshSize;
    for (let col = 0; col <= meshSize; col++) {
      const x = col * 680 / meshSize;
      const head = (1 - ease(neckY - 32, neckY + 19, y)) *
        (1 - ease(100, 165, Math.abs(x - neckX)));
      const hair = 1 - ease(neckY - 208, neckY - 80, y);
      const jaw = pose.jaw ? 1 - ease(0, 60, Math.hypot(x - pose.jaw[0], y - pose.jaw[1] - 12)) : 0;
      const weights = joints.map(([, , hx, hy, radius]) => 1 - ease(radius * 0.48, radius, Math.hypot(x - hx, y - hy)));
      const spine = 1 - ease(neckY + 8, pose.waist + 20, y);
      points.push({x, y, head, hair, jaw, weights, spine});
    }
  }
  return {points, joints};
}

const meshSize = 13;
const rigs = poses.map(bindPose);

function poseVertices(index, seconds, load, cue) {
  const {action} = cue;
  const rig = rigs[index];
  const pose = poses[index];
  const [neckX] = pose.neck;
  const phase = seconds * turn / pose.period;
  const breath = Math.sin(phase);
  const reach = action + (cue.reach || 0);
  const joints = rig.joints.map(([x, y, hx, hy, radius, angle], i) => {
    const swing = i === pose.hands.length ? Math.sin(phase * 1.9) : reach;
    return {x, y, sin: Math.sin(angle * swing), cos: Math.cos(angle * swing) - 1};
  });
  for (const point of rig.points) {
    const {x, y, head, hair, spine, jaw, weights} = point;
    // Anchor the face. Breathing affects the gi and forearms only.
    let dx = (x - neckX) * breath * 0.005 * spine * (1 - head);
    let dy = -spine * (1 - head) * (breath * 2 + action * 8);
    dy += jaw * action * 3;
    for (let i = 0; i < weights.length; i++) {
      if (!weights[i]) continue;
      const joint = joints[i];
      dx += weights[i] * ((x - joint.x) * joint.cos - (y - joint.y) * joint.sin);
      dy += weights[i] * ((x - joint.x) * joint.sin + (y - joint.y) * joint.cos);
    }
    const wind = Math.sin(phase * 1.75 - x * 0.018 - y * 0.007);
    dx += hair * wind * (3 + load * 3);
    dy += hair * Math.sin(phase * 2 - x / 72) * 3;
    if (index === 0) dy += ease(452, 602, y) * 3 * Math.sin(phase * 1.8 - x / 89);
    point.u = x + dx;
    point.v = y + dy;
  }
  return rig.points;
}

// Each triangle starts at the right-angle vertex. Overlap the clip by a pixel
// so the two halves of a cell share a solid, anti-aliased edge.
function paintTriangle(ctx, texture, a, b, c) {
  const sx = b.x - a.x;
  const sy = c.y - a.y;
  const xx = (b.u - a.u) / sx;
  const xy = (b.v - a.v) / sx;
  const yx = (c.u - a.u) / sy;
  const yy = (c.v - a.v) / sy;
  ctx.save();
  ctx.setTransform(xx, xy, yx, yy, a.u, a.v);
  const pad = Math.sign(sx) * 1.55;
  ctx.beginPath();
  ctx.moveTo(-pad, -pad);
  ctx.lineTo(sx + pad * 2.5, -pad);
  ctx.lineTo(-pad, sy + pad * 2.5);
  ctx.closePath();
  ctx.clip();
  const left = Math.min(0, sx) - 4;
  const top = Math.min(0, sy) - 4;
  const w = Math.abs(sx) + 8;
  const h = Math.abs(sy) + 8;
  ctx.drawImage(texture, a.x + left, a.y + top, w, h, left, top, w, h);
  ctx.restore();
}

function skin(ctx, texture, points) {
  ctx.clearRect(0, 0, 680, 765);
  const stride = meshSize + 1;
  for (let row = 0; row < meshSize; row++) {
    for (let col = 0; col < meshSize; col++) {
      const k = row * stride + col;
      paintTriangle(ctx, texture, points[k], points[k + 1], points[k + stride]);
      paintTriangle(ctx, texture, points[k + stride + 1], points[k + stride], points[k + 1]);
    }
  }
}

// Arrival and departure beats have independent clocks. A blink can be much
// faster than the cloud's long flight. Do not queue stale telemetry.
const beats = [
  [1.52, 1.64], [1.15, 1.09], [1.12, 1.12], [1.09, 0.98], [0.94, 0.94],
];

function transition(from, to, elapsed) {
  const exit = from < 0 ? 0 : beats[from][1];
  const enter = to < 0 ? 0 : beats[to][0];
  const overlap = Math.min(exit * 0.31, enter * 0.33, 0.32);
  const arrival = enter ? Math.max(0, Math.min(1, (elapsed - exit + overlap) / enter)) : 0;
  const departure = exit ? Math.min(1, elapsed / exit) : 1;
  if (to >= 0 && arrival >= 1) return {from: to, to, arrival: 1, departure: 0, progress: 1};
  return {from, to, arrival, departure, progress: 0.5 * (departure + arrival)};
}

function createFormTrack() {
  let from = -1, to = -1, pending = -1;
  let requestedAt = 0, start = 0, lastTime = -1;
  return (index, time) => {
    if (lastTime < 0 || time < lastTime) {
      from = -1;
      to = index;
      start = time;
    }
    lastTime = time;
    if (pending !== index) {
      pending = index;
      requestedAt = time;
    }
    const frame = transition(from, to, time - start);
    const held = time - requestedAt >= (pending > to ? 0.105 : 0.19);
    if (frame.progress < 1 || !held || pending === to) return frame;
    from = to;
    to = pending;
    start = time;
    return transition(from, to, 0);
  };
}

function formStyle({from, to, progress}) {
  const a = forms[from < 0 ? to : from].color;
  const b = forms[to < 0 ? from : to].color;
  const color = mixColor(a, b, ease(0.17, 0.83, progress));
  const surge = from < 0 || to < 0 ? 0 : pulse(progress, 0.31, 0.5, 0.73);
  return {color, surge};
}

function softenEdges(ctx, blue) {
  const across = ctx.createLinearGradient(0, 0, 680, 0);
  const vertical = ctx.createLinearGradient(0, 0, 0, 765);
  for (const [gradient, low, high] of [[across, 0.08, 0.91], [vertical, 0.055, blue ? 0.76 : 0.83]]) {
    gradient.addColorStop(0, '#0000');
    gradient.addColorStop(low, '#000');
    gradient.addColorStop(high, '#000');
    gradient.addColorStop(blue && gradient === vertical ? 0.9 : 1, '#0000');
    ctx.fillStyle = gradient;
    ctx.fillRect(0, 0, 680, 765);
  }
}

function glow(ctx, x, y, radius, color, opacity) {
  const disk = ctx.createRadialGradient(x, y, 0, x, y, radius);
  disk.addColorStop(0, '#ffffff');
  disk.addColorStop(0.35, color);
  disk.addColorStop(1, color + '00');
  ctx.save();
  ctx.globalAlpha *= opacity;
  ctx.fillStyle = disk;
  ctx.fillRect(x - radius, y - radius, radius * 2, radius * 2);
  ctx.restore();
}

function drawSignature(ctx, index, seconds, palm) {
  ctx.save();
  ctx.globalCompositeOperation = 'lighter';
  if (palm) {
    glow(ctx, palm.x, palm.y, 41 + 4 * Math.sin(seconds * 5), '#25dcff', 0.8);
  } else if (index === INSTINCT) {
    for (let i = 0; i < 12; i++) {
      const t = (i * 0.37 + seconds * 0.2) % 1;
      const x = 345 + (i % 2 ? 1 : -1) * (143 + 74 * Math.sin(t * 3 + i));
      glow(ctx, x, 702 - 670 * t, 7 + 6 * Math.sin(9 * t + i), forms[index].color, Math.sin(t * Math.PI));
    }
  }
  ctx.restore();
}

// Paint authored cels in the same coordinate system as the original rig.
// Switch on the action beat. Do not cross-fade incompatible faces or limbs.
function drawCel(ctx, image, index, reverse, alpha) {
  const width = image.naturalWidth / 4;
  const height = Math.floor(image.naturalHeight / 2);
  ctx.save();
  ctx.globalAlpha = alpha;
  if (reverse) {
    ctx.translate(680, 0);
    ctx.scale(-1, 1);
  }
  ctx.drawImage(image, index % 4 * width, Math.floor(index / 4) * height, width, height, 0, 0, 680, 765);
  ctx.restore();
}

// Track the same point on the cloud even as the rider banks.
function registerCel(index, cue) {
  if (index !== 0) { cue.cel = 0; return; }
  cue.cel = Math.round(cue.cel);
  const [x, y] = [[0, 0], [-22, 50], [-34, 2]][cue.cel];
  const scale = 498 / 765 * cue.zoom;
  cue.x -= x * scale;
  cue.y -= y * scale;
}

function reveal(ctx, fraction) {
  if (fraction === 1) return;
  const y = -130 + 1025 * fraction;
  const mask = ctx.createLinearGradient(0, y - 130, 0, y + 130);
  mask.addColorStop(0, '#000');
  mask.addColorStop(1, '#0000');
  ctx.fillStyle = mask;
  ctx.fillRect(0, 0, 680, 765);
}

function composePose(posed, painted, index, time, load, blink, cue) {
  let palm = null;
  posed.clearRect(0, 0, 680, 765);
  if (index === BLUE) {
    palm = drawBluePose(posed, blueSheet, cue);
  } else if (index === GOLD) {
    drawGoldPose(posed, cue);
  } else if (cue.cel === 0) {
    drawCel(painted, sheet, index === INSTINCT ? 7 : index, false, 1);
    drawLids(painted, poses[index].eyes, blink);
    if (cue.paint) cue.paint(posed, painted.canvas);
    else skin(posed, painted.canvas, poseVertices(index, time, load, cue));
  } else {
    const final = cue.cel === 2;
    drawCel(posed, final ? actionSheet : breakdown, index, final && cue.bankLeft, 1);
  }
  drawSignature(posed, index, time, palm);
  posed.save();
  posed.globalCompositeOperation = 'destination-in';
  softenEdges(posed, index === BLUE);
  if (cue.dissolve !== undefined) reveal(posed, cue.dissolve);
  posed.restore();
  return palm;
}

function paintTransmission(ctx, image, warp) {
  // Keep the anatomy intact. The trailing exposures are much dimmer than
  // the single sharp drawing at the point of arrival.
  ctx.save();
  const opacity = ctx.globalAlpha;
  ctx.globalCompositeOperation = 'lighter';
  for (const side of [-1, 1]) {
    ctx.globalAlpha = opacity * warp * 0.14;
    ctx.drawImage(image, 0, side * 96 * warp);
    ctx.drawImage(image, 0, side * 48 * warp);
  }
  ctx.globalAlpha = opacity;
  ctx.drawImage(image, 0, 0);
  ctx.restore();
}

function createActor(canvas) {
  const ctx = canvas.getContext('2d');
  const painted = surface(680, 765);
  const posed = surface(680, 765);
  const scale = canvas.height / 600;
  const worldWidth = canvas.width / scale;
  const stepGold = createGoldTrack();
  ctx.scale(scale, scale);


  function drawPose(index, time, load, arrival, departure, energy) {
    if (index < 0 || departure >= 1 || arrival <= 0) return;
    const pose = poses[index];
    const cue = pose.cue(arrival, departure, time, energy, load);
    registerCel(index, cue);
    const opacity = cue.opacity;
    const now = (time + index * 0.46) % 3.89;
    const blink = ease(1.21, 1.31, now) * (1 - ease(1.35, 1.49, now));
    const palm = opacity > 0 && composePose(posed, painted, index, time, load, blink, cue);
    const cloud = index === 0;
    const x = 210 + cue.x;
    const y = (cloud ? 273 : 279) + cue.y;
    const zoom = (cloud ? 498 : 546) / 765 * cue.zoom;
    if (cue.trail) {
      ctx.save();
      ctx.globalAlpha = opacity;
      cue.trail(ctx);
      ctx.restore();
    }
    ctx.save();
    ctx.translate(x, y);
    ctx.scale(zoom, zoom);
    ctx.translate(-340, -382.5);
    const origin = palm && ctx.getTransform().transformPoint(palm);
    if (cue.behind) {
      ctx.save();
      ctx.globalCompositeOperation = 'lighter';
      cue.behind(ctx);
      ctx.restore();
    }
    if (opacity > 0) {
      if (cue.ghost) {
        ctx.globalAlpha = opacity * Math.min(0.3, Math.abs(cue.ghost) * 0.007);
        ctx.drawImage(posed.canvas, cue.ghost, -8);
      }
      ctx.globalAlpha = opacity;
      if (cue.trail) ctx.globalCompositeOperation = 'lighten';
      if (cue.warp) paintTransmission(ctx, posed.canvas, cue.warp);
      else ctx.drawImage(posed.canvas, 0, 0);
    }
    if (cue.front) {
      ctx.globalAlpha = 1;
      ctx.globalCompositeOperation = 'lighter';
      cue.front(ctx, palm);
    }
    ctx.restore();
    if (origin) return {x: origin.x / scale, y: origin.y / scale, opacity};
  }

  return (frame, seconds, load, energy) => {
    ctx.clearRect(0, 0, worldWidth, 600);
    energy = {...energy, gold: stepGold(frame, seconds, load)};
    const {from, to, progress: t} = frame;
    if (from === to || t >= 1) {
      return drawPose(to, seconds, load, 1, 0, energy);
    }
    const exiting = drawPose(from, seconds, load, 1, frame.departure, energy);
    const entering = drawPose(to, seconds, load, frame.arrival, 0, energy);
    return exiting || entering;
  };
}

