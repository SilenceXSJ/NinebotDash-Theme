// A two-joint silhouette rig for the adult fighting stance. All masks trace
// the original 680 × 765 cell. The hands and face retain their proportions.
const guardRig = (() => {
  // Foreground hand, wrist wrap, forearm and elbow.
  const palm = new Path2D(`M129 468 Q119 456 121 450 L115 439
    Q112 448 104 443 L92 435 Q88 432 88 424 L87 415 Q86 408 94 403
    Q87 400 89 389 L90 378 Q92 367 100 369 L114 374 Q105 371 105 365
    L101 350 Q98 343 108 336 Q116 329 122 337 L134 354 Q143 364 140 344
    Q135 340 136 322 Q136 313 144 313 Q155 312 157 324 L161 350
    L170 375 Q173 382 179 384 Q181 378 188 379 L198 379 Q202 380 202 395
    Q202 400 192 405 L184 419 L190 434 Q213 443 206 480 Q204 505 177 521
    Q167 529 158 517 L148 510 Q129 503 129 468Z`);
  // Use only the foreshortened knuckles from the straight-punch key.
  // The same knuckles stay on the hand from the guard through the strike.
  const fist = new Path2D(`M25 414 Q22 401 34 391 Q39 385 39 376 Q39 357 58 350
    Q72 349 73 335 Q77 308 97 312 Q113 314 124 309 Q141 284 168 304
    Q197 319 208 344 Q222 373 242 406 Q260 445 219 479 L184 484
    Q146 503 144 482 Q113 495 91 483 Q58 493 41 461 Q31 446 25 414Z`);
  // Reuse the overlapping forearm and wrist wrap from the crossed guard.
  const forearm = new Path2D(`M225 477 Q231 475 241 450 Q246 435 269 427 L314 416
    L343 402 L346 399 L369 383 Q374 372 382 378 Q402 384 409 409 Q416 427 406 432
    L383 448 L373 454 L349 473 Q315 512 269 515 Q241 532 225 477Z`);
  let forearmArt;
  let punchArt;
  function cacheArms() {
    if (punchArt) return;
    forearmArt = surface(680, 765);
    punchArt = surface(680, 765);
    drawCel(forearmArt, actionSheet, 1, false, 1);
    drawCel(punchArt, breakdown, 1, false, 1);
  }

  function rearArm(ctx, {cross, wind, punch, settle, breath}) {
    cacheArms();
    const ex = 447 - 12 * cross + 7 * wind + 19 * punch;
    const ey = 493 - 16 * cross + 6 * wind - 48 * punch;
    const fx = 527 - 207 * cross + 6 * wind - 43 * punch - 21 * settle + 2 * breath;
    const fy = 496 - 128 * cross + 18 * wind - 132 * punch - 43 * settle - 3 * breath;
    const length = Math.hypot(fx - ex, fy - ey);
    const size = 0.386 + 0.037 * cross - 0.028 * wind + 0.597 * punch;

    // The forearm follows the line between elbow and wrist. The wrist wrap
    // disappears behind the approaching fist by perspective alone.
    ctx.save();
    ctx.strokeStyle = '#21131a';
    ctx.lineWidth = 2.5;
    const anchor = new Path2D(`M465 417 Q473 435 ${ex + 29} ${ey - 16}
      Q${ex + 35} ${ey + 23} ${ex - 10} ${ey + 19} L435 482 Q456 460 456 427Z`);
    const bicep = ctx.createLinearGradient(452, 429, 467, ey);
    bicep.addColorStop(0, '#fff1d3');
    bicep.addColorStop(0.56, '#f6bf8d');
    bicep.addColorStop(0.78, '#bf6843');
    bicep.addColorStop(1, '#9b472e');
    ctx.fillStyle = bicep;
    ctx.fill(anchor);
    ctx.stroke(anchor);
    ctx.translate(ex, ey);
    ctx.rotate(Math.atan2(fy - ey, fx - ex));
    const end = length - 20 * size;
    const reach = Math.max(0.28, end / 157);
    const elbow = new Path2D(`M-10 -27 Q4 -36 ${end} -22 L${end} 23 Q7 33 -9 30 Q-30 23 -30 2 Q-30 -22 -10 -27Z`);
    const shade = ctx.createLinearGradient(0, -33, 0, 33);
    shade.addColorStop(0, '#ffecd6');
    shade.addColorStop(0.38, '#f7c296');
    shade.addColorStop(0.82, '#d3865f');
    shade.addColorStop(1, '#f6be96');
    ctx.fillStyle = shade;
    ctx.fill(elbow);
    ctx.stroke(elbow);
    ctx.clip(elbow);
    ctx.save();
    ctx.scale(reach, -0.79);
    ctx.rotate(0.505);
    ctx.translate(-251, -484);
    part(ctx, forearmArt.canvas, forearm, 213, 367, 210, 166);
    ctx.restore();
    ctx.translate(end - 34, 0);
    ctx.fillStyle = '#1a2a59';
    ctx.beginPath();
    ctx.moveTo(0, -31);
    ctx.quadraticCurveTo(-11, -1, -1, 34);
    ctx.lineTo(39, 34);
    ctx.lineTo(39, -33);
    ctx.closePath();
    ctx.fill();
    ctx.stroke();
    ctx.fillStyle = '#31528a';
    ctx.fill(new Path2D('M2 -28 L26 -28 L32 -9 Q10 0 0 3Z'));
    ctx.restore();

    ctx.save();
    ctx.translate(fx, fy);
    ctx.rotate(0.87 - 0.8 * punch - 1.34 * cross + 0.17 * wind - 0.4 * settle);
    ctx.scale(-size, size);
    ctx.translate(-136, -396);
    part(ctx, punchArt.canvas, fist, 18, 287, 244, 215);
    ctx.restore();
  }

  function part(ctx, source, shape, x, y, w, h) {
    ctx.save();
    ctx.clip(shape);
    ctx.drawImage(source, x, y, w, h, x, y, w, h);
    ctx.restore();
  }

  function paint(ctx, source, motion) {
    ctx.clearRect(0, 0, 680, 765);
    ctx.drawImage(source, 0, 0);

    // Leave the built-in aura around the body, remove the ghost silhouette
    // that would otherwise remain after a hand has moved.
    ctx.save();
    ctx.globalCompositeOperation = 'destination-out';
    const hole = (edge, cx, cy, inner, outer) => {
      const removal = ctx.createRadialGradient(cx, cy, inner, cx, cy, outer);
      removal.addColorStop(0, '#000');
      removal.addColorStop(1, '#0000');
      ctx.fillStyle = removal;
      ctx.fill(new Path2D(edge));
    };
    hole(`M-100 245 L239 245 L243 323 Q218 325 209 357 L196 366 L197 381 L202 384 L202 397
      L184 418 L190 434 Q213 443 207 479 L210 500 L239 476 L244 490 L243 512 L258 522 L257 548 Q240 560 226 609 L-100 570Z`,
      135, 418, 126, 168);
    hole(`M680 266 L490 266 L486 374 Q484 404 469 414 L462 460 Q453 458 440 469 L424 515
      L416 523 L416 550 Q429 562 435 592 L472 610 L680 659Z`,
      506, 487, 91, 133);
    ctx.globalCompositeOperation = 'destination-over';
    for (const [x, y, left] of [[187, 435, 0], [463, 482 - 68 * motion.punch, 340]]) {
      const air = ctx.createRadialGradient(x, y, 12, x, y, 163);
      air.addColorStop(0, '#4c667a');
      air.addColorStop(0.42, '#21303e');
      air.addColorStop(1, '#080b12');
      ctx.fillStyle = air;
      ctx.fillRect(left, y - 200, 340, 400);
    }
    ctx.restore();

    // Reconstruct only the elbow that was hidden behind the palm.
    ctx.save();
    ctx.lineJoin = 'round';
    ctx.lineWidth = 2.6;
    ctx.strokeStyle = '#160d13';
    const fill = (path, color) => {
      ctx.fillStyle = color;
      ctx.fill(new Path2D(path));
    };
    fill('M200 396 Q183 414 157 449 Q137 485 155 506 Q171 526 211 498 L212 488 Q190 450 188 441Z', '#f6c8a3');
    fill('M160 453 Q136 494 168 511 Q147 481 174 447 L196 407Z', '#ffecd4');
    fill('M192 443 Q166 482 165 500 Q177 517 207 483 L206 462Z', '#ce825d');
    fill('M182 459 Q171 477 167 496 Q175 479 184 471Z', '#fbd5b3');
    ctx.stroke(new Path2D('M201 395 Q178 421 156 452 Q136 486 155 506 Q171 526 211 498'));

    const {lead, guard: block} = motion;
    rearArm(ctx, motion);

    // The palm crosses the chest to block, then sweeps out in a forward step.
    ctx.save();
    ctx.translate(174 - 3 * lead + 17 * block, 478 - 2 * lead - 6 * block);
    ctx.rotate(1.445 * block - 0.09 * lead + 0.03 * motion.breath);
    const scale = 1 - 0.025 * block + 0.19 * lead;
    ctx.scale(scale, scale);
    ctx.translate(-174, -478);
    part(ctx, source, palm, 83, 308, 132, 222);
    ctx.restore();
    ctx.restore();
  }
  // Hips absorb the landing while the knees stay planted. Rejoin the torso
  // and lower body at the belt, preserving one rigid head through the move.
  let torso;
  return (ctx, texture, motion) => {
    if (!torso) torso = surface(680, 765);
    paint(torso, texture, motion);
    const {shift, drop} = motion;
    const seam = 552;
    const height = 765 - seam;
    ctx.clearRect(0, 0, 680, 765);
    ctx.save();
    ctx.translate(shift, seam + drop);
    ctx.transform(1, 0, -shift / height, 1 - drop / height, 0, 0);
    ctx.drawImage(torso.canvas, 0, seam - 2, 680, height + 2, 0, -2, 680, height + 2);
    ctx.restore();
    ctx.drawImage(torso.canvas, 0, 0, 680, seam, shift, drop, 680, seam);
  };
})();

// 架臂落地，格开推掌，收回守势。离场由髋带肩，后手前冲、收回，再撤步。
function fighterCue(a, d, seconds = 0) {
  const landing = pulse(a, 0.02, 0.28, 0.63);
  const step = 1 - ease(0.03, 0.54, a);
  const cross = 1 - ease(0.26, 0.61, a);
  const lead = pulse(a, 0.38, 0.64, 0.95);
  const wind = pulse(d, 0, 0.19, 0.35);
  const drive = pulse(d, 0.14, 0.32, 0.69);
  const punch = ease(0.197, 0.357, d) * (1 - ease(0.391, 0.641, d));
  const settle = ease(0.439, 0.70, d);
  const retreat = ease(0.58, 1, d);
  const guard = cross + pulse(d, 0, 0.316, 0.687) * 0.61 + 0.42 * settle;
  const motion = {
    lead, guard, cross, punch, settle, wind,
    breath: Math.sin(seconds * 2.08) * ease(0.69, 1, a) * (1 - ease(0, 0.17, d)),
    shift: 3 * landing - 10 * lead - 6 * wind + 26 * drive - 3 * settle,
    drop: 16 * landing + 10 * wind - 6 * drive + 7 * settle,
  };
  return {
    cel: 0,
    opacity: ease(0, 0.20, a) * (1 - ease(0.70, 1, d)),
    x: 46 * step - 4 * lead + 66 * retreat,
    y: -27 * step + 10 * retreat,
    zoom: 1 - 0.095 * step + 0.018 * lead + 0.03 * drive - 0.17 * retreat,
    tilt: 0, action: 0,
    paint(ctx, texture) { guardRig(ctx, texture, motion); },
  };
}
