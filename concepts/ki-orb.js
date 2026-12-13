// Coordinates use the 1024 × 600 dashboard. The ball never translates on impact.
const orb = {x: 705, y: 226, r: 198};

function gradientStops(gradient, stops) {
  for (const [offset, color] of stops) gradient.addColorStop(offset, color);
  return gradient;
}

function disk(ctx, x, y, r, fill) {
  ctx.beginPath();
  ctx.arc(x, y, r, 0, turn);
  ctx.fillStyle = fill;
  ctx.fill();
}

function glint(ctx, x, y, size, color) {
  ctx.save();
  ctx.translate(x, y);
  ctx.rotate(-0.24);
  ctx.scale(size, size);
  ctx.beginPath();
  ctx.moveTo(-1, 0);
  ctx.quadraticCurveTo(-0.05, -0.04, 0, -1.36);
  ctx.quadraticCurveTo(0.06, -0.05, 1, 0);
  ctx.quadraticCurveTo(0.05, 0.06, 0, 1.36);
  ctx.quadraticCurveTo(-0.06, 0.04, -1, 0);
  ctx.fillStyle = color;
  ctx.fill();
  ctx.restore();
}

// Backlit glass, amber core, reflected sky, rim caustics and two key lights.
// Render once per dashboard. The four stars and the cyan reflections are live.
function paintGlass(ctx) {
  const {x, y, r} = orb;
  ctx.save();
  ctx.translate(x, y);
  const radial = (cx, cy, start, end, stops) =>
    gradientStops(ctx.createRadialGradient(cx, cy, start, 0, 0, end), stops);
  const path = (shape, fill) => {
    ctx.fillStyle = fill;
    ctx.fill(new Path2D(shape));
  };
  const oval = (x, y, w, h, angle, fill) => {
    ctx.beginPath();
    ctx.ellipse(x, y, w, h, angle, 0, turn);
    ctx.fillStyle = fill;
    ctx.fill();
  };

  disk(ctx, 0, 0, r + 75, radial(0, 0, r - 7, r + 75, [
    [0, '#ffae4085'], [0.29, '#ff891a35'], [1, '#ff5f0000'],
  ]));
  disk(ctx, 0, 0, r + 1.5, '#3d170e');
  disk(ctx, 0, 0, r, radial(-38, -116, 8, r, [
    [0, '#fff088'], [0.24, '#ffca34'], [0.54, '#ff8c08'], [0.8, '#e44603'],
    [0.9, '#a12807'], [0.955, '#fd6715'], [0.987, '#ffb632'], [1, '#ffed93'],
  ]));
  ctx.save();
  ctx.beginPath();
  ctx.arc(0, 0, r - 3, 0, turn);
  ctx.clip();
  const core = gradientStops(ctx.createRadialGradient(5, 26, 0, 0, 15, 181), [
    [0, '#7b1e09ce'], [0.52, '#991d079e'], [1, '#b33f0000'],
  ]);
  disk(ctx, 0, 0, r, core);
  // Convex reflection along the lip.
  path('M-187 -34 C-179 -168 -25 -238 98 -158 C35 -175 -116 -116 -187 -34Z',
    gradientStops(ctx.createLinearGradient(-32,-194,-14,-51), [[0,'#fffbd9a6'],[1,'#ffef8b00']]));
  path('M-185 11 C-165 177 60 229 166 57 C125 157 -22 219 -133 124 Q-183 77 -185 11Z', '#ffb42b80');
  path('M-137 102 Q-32 211 118 94 Q74 158 -14 159 Q-90 159 -137 102Z', '#ffdd6040');
  path('M175 -67 Q209 52 112 138 Q178 63 175 -67Z', '#ffe3838c');
  path('M106 -146 Q167 -112 177 -48 Q158 -101 106 -146Z', '#fff4bd96');
  path('M-181 8 Q-174 90 -95 151 Q-173 108 -181 8Z', '#ff922fa3');
  path('M-178 -53 C-139 -173 -16 -197 54 -175 C-65 -185 -138 -116 -178 -53Z', '#fff8ba90');
  oval(-110, -125, 51, 15.5, -0.61, '#fffdec');
  oval(-156, -76, 14, 6.2, -1.04, '#fffbcc');
  oval(97, 137, 36, 6.3, -0.61, '#ffe388c4');
  oval(139, 100, 9, 4, -0.89, '#ffeaa9');
  for (let i = 0; i < 69; i++) {
    const a = i * 2.39996;
    const distance = 147 + 35 * Math.sin(i * 4.15);
    disk(ctx, Math.cos(a) * distance, Math.sin(a) * distance, i % 7 === 0 ? 1.85 : 0.85, '#fff0a966');
  }
  ctx.restore();
  ctx.restore();
}

function paintStars(ctx, energy) {
  const lit = energy.stars;
  ctx.save();
  ctx.translate(orb.x, orb.y);
  for (let i = 0; i < 4; i++) {
    const angle = (i - 1.5) * 0.349;
    const power = ease(i * 0.245 + 0.06, (i + 1) * 0.245, lit);
    ctx.save();
    ctx.translate(145 * Math.sin(angle), -137 * Math.cos(angle));
    ctx.rotate(angle * 0.42);
    if (power > 0) glow(ctx, 0, 0, 38, '#ffe099', power * 0.95);
    const size = 20 + 1.6 * power;
    ctx.scale(size, size);
    ctx.lineWidth = 0.11;
    ctx.lineJoin = 'round';
    ctx.strokeStyle = mixColor('#ac1806', '#ff4c06', power);
    ctx.stroke(star);
    ctx.fillStyle = gradientStops(ctx.createLinearGradient(0, -1, 0, 0.9), [
      [0, mixColor('#ff4210', '#ffffff', power)],
      [0.56, mixColor('#e60000', '#fff8c7', power)],
      [1, mixColor('#b31001', '#ffcb4e', power)],
    ]);
    ctx.fill(star);
    ctx.restore();
  }
  ctx.restore();
}

function drawSpeed(ctx, speed) {
  const value = String(speed);
  const width = value.length === 1 ? 88 : 187;
  ctx.save();
  ctx.translate(orb.x - 1, orb.y + 2);
  ctx.scale(1.42, 1.56);
  ctx.transform(1, 0, -0.185, 1, 0, 0);
  ctx.translate(-width / 2, -50);
  const face = gradientStops(ctx.createLinearGradient(0, 0, 0, 100),
    [[0, white], [0.66, '#fffaf0'], [1, '#ffe190']]);
  const number = new Path2D();
  for (let i = 0; i < value.length; i++) {
    number.addPath(digits[value[i]], new DOMMatrix().translate(i * 99, 0));
  }
  ctx.lineJoin = 'round';
  ctx.save();
  ctx.translate(0, 3.7);
  ctx.strokeStyle = '#451501';
  ctx.lineWidth = 7;
  ctx.stroke(number);
  ctx.restore();
  ctx.lineWidth = 6.25;
  ctx.strokeStyle = '#211113';
  ctx.stroke(number);
  ctx.fillStyle = face;
  ctx.fill(number, 'evenodd');
  ctx.restore();
  ctx.save();
  ctx.translate(orb.x, orb.y + 126);
  ctx.transform(1, 0, -0.16, 1, 0, 0);
  ctx.textAlign = 'center';
  ctx.font = '800 31px "Avenir Next", "Arial Black", sans-serif';
  ctx.lineJoin = 'round';
  ctx.strokeStyle = '#541e0a';
  ctx.lineWidth = 5;
  ctx.strokeText('km/h', 0, 0);
  ctx.fillStyle = '#fff6db';
  ctx.fillText('km/h', 0, 0);
  ctx.restore();
}

// Keep the watt scale on the slipstream beneath the sphere. It shows the
// current reading even while stored energy is decaying or has just fired.
const powerStream = new Path2D('M-14 415 C117 543 255 441 376 437 C513 425 620 478 754 447 C895 414 964 321 1044 183');
const powerScale = (() => {
  const guide = document.createElementNS('http://www.w3.org/2000/svg', 'path');
  guide.setAttribute('d', 'M376 437 C513 425 620 478 754 447 C895 414 964 321 1044 183');
  const length = guide.getTotalLength() - 86;
  return Array.from({length: 25}, (_, i) => {
    const t = i / 24;
    const p = guide.getPointAtLength(length * t);
    const next = guide.getPointAtLength(length * t + 1);
    const angle = Math.atan2(next.y - p.y, next.x - p.x);
    return {x: p.x, y: p.y, angle};
  });
})();

function drawPower(ctx, watts, color) {
  const load = watts / 1200;
  ctx.save();
  ctx.shadowColor = color;
  for (const [width, opacity] of [[10, 0.2], [4, 0.68], [1.55, 1]]) {
    ctx.globalAlpha = opacity * (0.66 + load * 0.34);
    ctx.strokeStyle = width < 2 ? white : color;
    ctx.lineWidth = width;
    ctx.shadowBlur = 12 + 22 * load;
    ctx.stroke(powerStream);
  }
  ctx.globalAlpha = 0.72;
  ctx.strokeStyle = color;
  ctx.lineWidth = 1.4;
  ctx.stroke(new Path2D('M-14 464 Q115 501 304 447 Q389 427 508 443 M-10 396 Q94 509 277 454'));
  ctx.globalAlpha = 1;
  ctx.shadowBlur = 0;
  let tip;
  for (let i = 0; i < 24; i++) {
    const a = powerScale[i], b = powerScale[i + 1];
    const height = 18 + i * 0.74;
    const point = (t, h) => {
      const angle = a.angle + t * (b.angle - a.angle);
      const x = a.x + (b.x - a.x) * t;
      const y = a.y + (b.y - a.y) * t;
      return [x - h * (Math.sin(angle) + 0.38 * Math.cos(angle)), y + h * (Math.cos(angle) - 0.38 * Math.sin(angle))];
    };
    const block = (length, color) => {
      ctx.beginPath();
      ctx.moveTo(...point(0.08, 5));
      ctx.lineTo(...point(length, 5));
      ctx.lineTo(...point(length, height));
      ctx.lineTo(...point(0.08, height));
      ctx.closePath();
      ctx.strokeStyle = ink;
      ctx.lineWidth = 2;
      ctx.stroke();
      ctx.fillStyle = color;
      ctx.fill();
    };
    block(0.96, '#12213ad6');
    const amount = Math.min(1, 24 * load - i);
    if (amount > 0) {
      block(0.08 + amount * 0.88, color);
      tip = point(amount, 0);
    }
  }
  if (tip) {
    ctx.globalCompositeOperation = 'lighter';
    glow(ctx, ...tip, 33, color, 1);
    glint(ctx, ...tip, 13, white);
  }
  ctx.restore();
  lettering(ctx, String(watts), 940, 497, 48, white, 'right');
  lettering(ctx, 'W', 971, 497, 29, color);
}

// Grow at the hip, compress through the turn, then expand at the palms.
function gather(ctx, palm, energy, time) {
  const {charge, beam, cast} = energy;
  const power = Math.max(charge, 0.9 * beam);
  if (power <= 0 || !palm) return;
  ctx.save();
  ctx.translate(palm.x, palm.y);
  ctx.globalCompositeOperation = 'lighter';
  ctx.globalAlpha = palm.opacity * ease(0, 0.25, power) * (1 - beam);
  const turnIn = ease(0.04, 0.89, cast);
  const radius = 22 + (78 - 66 * turnIn) * power + 2 * Math.sin(13 * time);
  glow(ctx, 0, 0, (181 - 107 * turnIn) * power + 24, '#008cff', power * 0.8);
  for (let i = 0; i < 28; i++) {
    const phase = i * 2.39996 + time * (i % 2 ? -0.39 : 0.46);
    const progress = (i * 0.67 + time * (0.78 + i % 5 * 0.09)) % 1;
    const distance = radius * 0.84 + 128 * (1 - progress);
    const trail = 3 + Math.pow(progress, 1.5) * 28;
    ctx.save();
    ctx.globalAlpha *= charge * Math.sin(progress * Math.PI);
    ctx.rotate(phase);
    const gradient = gradientStops(ctx.createLinearGradient(distance, 0, distance + trail, 0),
      [[0, '#e4ffff'], [1, '#16dcff00']]);
    strokePath(ctx, gradient, i % 3 ? 1.35 : 2.45, () => {
      ctx.moveTo(distance, 0);
      ctx.lineTo(distance + trail, 0);
    });
    ctx.restore();
  }
  glow(ctx, 0, 0, radius * 1.55, '#19ceff', 0.78);
  disk(ctx, 0, 0, radius * 0.89, gradientStops(ctx.createRadialGradient(0, 0, 0, 0, 0, radius * 0.89), [
    [0, '#ffffff'], [0.81, '#f6ffff'], [0.9, '#96feff'], [1, '#00cdff00'],
  ]));
  ctx.globalAlpha *= (1 - ease(0.25, 0.95, cast)) * (1 - beam);
  for (let i = 0; i < 4; i++) {
    const angle = time * 4.5 * (i % 2 ? 1 : -1) + 1.58 * i;
    arcOfLight(ctx, 0, 0, radius * (1.14 + 0.165 * i), radius * 0.81,
      angle * 0.48, angle, 1.4 + power, i % 2 ? '#8dedff' : '#28aaff');
  }
  ctx.restore();
}

// Distances are along the axis from the palms to the centre of the gauge.
// The front touches the glass first, then grows around it while the jet widens.
function fire(ctx, palm, energy, time) {
  const {beam, flight, impact, travel} = energy;
  if (!palm || beam <= 0) return;
  const angle = Math.atan2(orb.y - palm.y, orb.x - palm.x);
  const distance = Math.hypot(orb.x - palm.x, orb.y - palm.y);
  const spread = Math.max(impact, travel);
  const width = Math.sqrt(beam) * (1 + 0.012 * Math.sin(time * 27));
  const radius = width * (84 + 43 * flight + 109 * spread);
  const tip = (distance - orb.r - 13) * flight;
  const length = (1 - spread) * Math.max(0, tip - radius) + spread * (distance - 13);
  ctx.save();
  ctx.translate(palm.x, palm.y);
  ctx.rotate(angle);
  // Leave the splayed fingers silhouetted on the near side of the blast.
  ctx.translate(13 * flight, 0);
  ctx.globalAlpha = beam * palm.opacity;

  // A continuous flared silhouette, from a rounded heel at the wrists to
  // the far side of the wave. Keep ink-blue edges even over the amber glass.
  function plume(scale, fill) {
    const h = radius * scale;
    const root = 93 * width * scale;
    const shoulder = 0.47 * length;
    ctx.fillStyle = fill;
    ctx.beginPath();
    ctx.moveTo(0, -root);
    ctx.bezierCurveTo(shoulder * 0.45, -root, shoulder * 0.76, -h, length, -h);
    ctx.arc(length, 0, h, -Math.PI / 2, Math.PI / 2);
    ctx.bezierCurveTo(shoulder * 0.76, h, shoulder * 0.45, root, 0, root);
    ctx.ellipse(0, 0, root * 0.11, root, 0, Math.PI / 2, 1.5 * Math.PI);
    ctx.fill();
  }
  glow(ctx, length, 0, radius * 1.54, '#0089ff', 0.92);
  glow(ctx, 0, 0, 61 * width, '#00caff', 0.39);
  plume(1.19, '#006aff44');
  plume(1.085, '#0088ff9e');
  plume(1.02, '#00caff');
  plume(0.985, '#99ffff');
  plume(0.96, '#0bacef');
  plume(0.92, '#32eeff');
  plume(0.87, '#c8ffff');
  plume(0.80, gradientStops(ctx.createLinearGradient(0, 0, length + radius, 0), [
    [0, '#ffffff'], [0.38, '#e4ffff'], [0.79, '#9dfaff'], [1, '#e8ffff'],
  ]));

  // The first pressure ring lifts away from the gloves as the column opens.
  const root = width * 92;
  for (const side of [-1, 1]) {
    ctx.save();
    ctx.scale(1, side);
    for (let i = 0; i < 8; i++) {
      const t = (time * 2.4 + i * 0.381) % 1;
      ctx.globalAlpha = beam * palm.opacity * Math.sin(Math.PI * t);
      const x = (i - 3) * 13;
      const reach = (1.16 + t * 0.8 + 0.2 * Math.sin(i * 3)) * root;
      ctx.fillStyle = i % 3 ? '#e9ffff' : '#5effff';
      ctx.beginPath();
      ctx.moveTo(x * 0.1, root * 0.53);
      ctx.lineTo(Math.max(-8, x * 2.35 - 14), reach);
      ctx.lineTo(x * 0.14 + 11, root * 0.67);
      ctx.fill();
    }
    ctx.restore();
  }

  // Tapered streaks run down both edges. They follow the same opening as
  // the core instead of moving the whole beam or shaking the character.
  for (const side of [-1, 1]) {
    ctx.save();
    ctx.scale(1, side);
    for (let i = 0; i < 19; i++) {
      const t = (time * (1.5 + i % 4 * 0.32) + i * 0.618 + side * 0.19) % 1;
      const x = t * length;
      const y = 93 * width + (radius - 93 * width) * (1 - (1 - t) ** 2);
      const offset = 0.43 + (i * 0.377 % 0.79);
      const lean = (radius - 93 * width) * (1 - t);
      const span = length * (0.24 + 0.12 * Math.sin(i * 13.6));
      ctx.globalAlpha = palm.opacity * beam * Math.sin(t * Math.PI) * ease(0, 72, length);
      ctx.fillStyle = ['#ffffff', '#25dfffb3', '#ffffff', '#008af0'][i % 4];
      ctx.beginPath();
      ctx.moveTo(x - span, y * offset - lean * 0.49);
      ctx.quadraticCurveTo(x, y * offset + 7 + i % 8, x + span, y * offset + lean * 0.22);
      ctx.quadraticCurveTo(x, y * offset - 4, x - span, y * offset - lean * 0.49);
      ctx.fill();
    }
    ctx.restore();
  }
  for (let i = 0; i < 3; i++) {
    const t = (time * 1.65 + i / 3) % 1;
    const h = (92 * width + (radius - 92 * width) * (1 - (1 - t) ** 2)) * 1.12;
    ctx.save();
    ctx.globalAlpha *= Math.sin(t * Math.PI) * ease(0, 88, length);
    arcOfLight(ctx, t * length, 0, h * 0.24, h, 0, 1.25, 3.79, '#edffff');
    ctx.restore();
  }
  // The light spilling behind the palms lights the wrists without masking them.
  glow(ctx, 3, 0, root * 0.7, '#38e9ff', 0.19);
  arcOfLight(ctx, 29, 0, root * 0.38, root * 1.16, 0.12, 1.19, 3.9, '#ccffff');
  ctx.restore();
}

// The incoming wave fills the ball with blue light. Leave a shaded centre
// under the numerals and four stars, even when the jet is pure white.
function chargedGlass(ctx, impact, travel, time) {
  const {x, y, r} = orb;
  ctx.save();
  ctx.translate(x, y);
  ctx.globalAlpha = impact;
  const glass = gradientStops(ctx.createRadialGradient(26, 8, 0, 0, 0, r), [
    [0, '#101a61'], [0.48, '#0239aa'], [0.74, '#007dea'], [0.87, '#00cfff'],
    [0.96, '#adffff'], [1, '#ffffff'],
  ]);
  disk(ctx, 0, 0, r, glass);
  const reflection = gradientStops(ctx.createLinearGradient(-r, 0, r * 0.42, 0), [
    [0, '#ffffff'], [0.19, '#72fbff80'], [0.56, '#1e98ff00'],
  ]);
  disk(ctx, 0, 0, r, reflection);
  ctx.fillStyle = '#ddffffa3';
  ctx.fill(new Path2D('M-162 -60 Q-110 -197 27 -171 Q-71 -162 -162 -60 M32 174 Q149 134 179 22 Q176 139 32 174'));
  ctx.fillStyle = '#ffffff';
  ctx.beginPath();
  ctx.ellipse(121, -115, 37, 8.5, 0.8, 0, turn);
  ctx.fill();
  // Long spits of light carry the wave past the speedometer's far edge.
  for (let i = 0; i < 24; i++) {
    const age = (i * 0.618 + time * (1.45 + (i % 4) * 0.27)) % 1;
    const angle = (i - 11.5) * 0.105;
    ctx.save();
    ctx.rotate(angle);
    ctx.globalAlpha *= Math.sin(age * Math.PI) * ease(0, 0.22, travel);
    ctx.fillStyle = i % 3 ? '#c2ffff' : '#22baff';
    const start = r + 2 + age * 56;
    ctx.beginPath();
    ctx.moveTo(start, -4);
    ctx.lineTo(start + 42 + i % 5 * 17, 0);
    ctx.lineTo(start, 3);
    ctx.fill();
    ctx.restore();
  }
  ctx.restore();
}

// The wave splits at contact into two arcs travelling around the glass.
function receive(ctx, palm, energy, time) {
  const {impact} = energy;
  if (impact <= 0) return;
  const {x, y, r} = orb;
  const angle = Math.atan2((palm?.y ?? 330) - y, (palm?.x ?? 321) - x);
  // The rising flank is contact, the falling flank carries the afterglow.
  const travel = energy.travel;
  chargedGlass(ctx, impact, travel, time);
  ctx.save();
  ctx.translate(x, y);
  ctx.rotate(angle);
  ctx.globalCompositeOperation = 'lighter';
  ctx.globalAlpha = impact;
  const tint = mixColor('#47eeff', '#ffc44b', travel * (1 - impact));
  // A soft refraction moves across the glass. The readout is drawn afterward.
  ctx.save();
  ctx.beginPath();
  ctx.arc(0, 0, r - 3, 0, turn);
  ctx.clip();
  const center = r * (1.15 - travel * 2.3);
  const band = gradientStops(ctx.createLinearGradient(center - 112, 0, center + 96, 0),
    [[0, '#ffdf9100'], [0.34, '#ffbf351d'], [0.72, '#fff69054'], [1, '#ffe78700']]);
  ctx.fillStyle = band;
  ctx.fillRect(-r, -r, r * 2, r * 2);
  ctx.restore();
  for (const side of [-1, 1]) {
    ctx.save();
    ctx.scale(1, side);
    const head = Math.PI * travel;
    for (let i = 0; i < 3; i++) {
      const start = Math.max(0, head - 1.36 - i * 0.32);
      const end = Math.max(start, head - i * 0.058);
      const radius = r + i * 6.6;
      ctx.lineWidth = 5.8 - i * 2;
      ctx.strokeStyle = i ? tint : '#fffde6';
      ctx.shadowBlur = 23;
      ctx.shadowColor = tint;
      ctx.beginPath();
      ctx.arc(0, 0, radius, start, end);
      ctx.stroke();
    }
    const px = r * Math.cos(head), py = r * Math.sin(head);
    glow(ctx, px, py, 56, tint, 0.69);
    glint(ctx, px, py, 16, white);
    ctx.restore();
  }
  ctx.translate(r, 0);
  glow(ctx, 0, 0, 118, '#16a7ff', 0.8 - 0.58 * energy.beam);
  glow(ctx, 0, 0, 58, '#aeffff', 0.9 - 0.69 * energy.beam);
  for (let i = 0; i < 29; i++) {
    const age = (time * 1.86 + i * 0.37) % 1;
    const theta = (i % 2 ? 1 : -1) * (0.58 + 1.16 * Math.sin(i * 13.97) ** 2);
    const radius = 31 + 131 * age;
    ctx.save();
    ctx.rotate(theta);
    ctx.globalAlpha *= Math.sin(age * Math.PI);
    strokePath(ctx, i % 3 ? '#fff8a9' : '#62eaff', 2.1, () => {
      ctx.moveTo(radius, 0);
      ctx.lineTo(radius + 31 * (1 - age), 0);
    });
    ctx.restore();
  }
  ctx.restore();
}

function createInstrument(ctx) {
  const {width, height} = ctx.canvas;
  const base = surface(width, height);
  const digitsLayer = surface(width, height);
  const gauge = surface(width, height);
  for (const layer of [base, digitsLayer, gauge]) layer.scale(width / 1024, height / 600);
  paintGlass(base);
  let lastSpeed, lastPower, lastEnergy;
  return (speed, watts, color, palm, energy, time) => {
    const powerKey = color + watts;
    if (lastSpeed === speed && powerKey === lastPower && !energy.level && !lastEnergy) return;
    if (lastSpeed !== speed) {
      digitsLayer.clearRect(0, 0, 1024, 600);
      drawSpeed(digitsLayer, speed);
      lastSpeed = speed;
    }
    if (lastPower !== powerKey) {
      gauge.clearRect(0, 0, 1024, 600);
      drawFooter(gauge, 78);
      drawPower(gauge, watts, color);
      lastPower = powerKey;
    }
    lastEnergy = energy.level;
    ctx.clearRect(0, 0, 1024, 600);
    ctx.drawImage(base.canvas, 0, 0, 1024, 600);
    gather(ctx, palm, energy, time);
    fire(ctx, palm, energy, time);
    receive(ctx, palm, energy, time);
    paintStars(ctx, energy);
    ctx.drawImage(gauge.canvas, 0, 0, 1024, 600);
    ctx.drawImage(digitsLayer.canvas, 0, 0, 1024, 600);
  };
}
