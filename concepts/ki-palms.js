// Coordinates are local to the 418 × 471 release pose. Keep the wrists fixed
// and bend each phalanx around its own joint as the energy leaves the palms.
function drawKamePalms(ctx, curl = 1) {
  const t = Math.max(0, Math.min(1, curl));
  const ink = '#190e12';
  const skin = '#ffc59b';
  const lit = '#ffe3bf';
  const mid = '#eb986c';
  const dark = '#bc6648';
  function paint(d, fill, line = null, width = 1.3) {
    const p = new Path2D(d);
    if (fill) {
      ctx.fillStyle = fill;
      ctx.fill(p);
    }
    if (line) {
      ctx.lineWidth = width;
      ctx.strokeStyle = line;
      ctx.stroke(p);
    }
  }

  function finger(x, y, lengths, angles, width, underside) {
    const a = angles.map(([angle, delta]) => (angle + t * delta - (underside ? 3 : 0)) * Math.PI / 180);
    const p = [[x, y]];
    lengths.forEach((length, i) => p.push([
      p[i][0] + length * Math.sin(a[i]), p[i][1] - length * Math.cos(a[i]),
    ]));
    const normals = [a[0], (a[0] + a[1]) / 2, (a[1] + a[2]) / 2, a[2]];
    const section = (i, across, along = 0) => {
      const r = width * [1.06, 1, 0.88, 0.78][i] * across;
      const c = Math.cos(normals[i]), s = Math.sin(normals[i]);
      return [p[i][0] + r * c + along * s, p[i][1] + r * s - along * c];
    };
    const path = `M${section(0,-1)}
      L${section(1,-1,-2)} Q${section(1,-1.13)} ${section(1,-0.97,2)}
      L${section(2,-1,-2)} Q${section(2,-1.18)} ${section(2,-0.98,2)} L${section(3,-1)}
      C${section(3,-1,5)} ${section(3,1,5)} ${section(3,1)}
      L${section(2,1,2)} Q${section(2,1.02)} ${section(2,0.98,-2)}
      L${section(1,1,2)} Q${section(1,0.96)} ${section(1,1,-2)} L${section(0,1)}`;
    paint(path, skin);
    ctx.save();
    ctx.clip(new Path2D(path));
    paint(`M${section(0,-0.98)} L${section(1,-1)} L${section(2,-0.95)}
      L${section(3,-0.85)} L${section(2,-0.63)} L${section(1,-0.45)}
      L${section(1,-0.55,-5)} Z`, mid);
    paint(`M${section(0,0.5)} L${section(1,0.4)} L${section(2,0.52)}
      L${section(3,0.35,2)} L${section(3,1)} L${section(2,1)}
      L${section(1,1)} L${section(0,1)} Z`, lit);
    ctx.restore();
    paint(path, null, ink, 1.2);
    paint(`M${section(1,0.91)} Q${section(1,0.55,-0.8)} ${section(1,-0.12,0.7)}
      Q${section(1,0.39,-1.65)} ${section(1,0.91,-1.55)} Z`, '#8c472d');
    if (!underside) {
      paint(`M${section(2,-0.71,1)}
        Q${section(2,-0.25,-1.5)} ${section(2,0.1,2)}
        L${section(3,0.05)} Q${section(3,-0.2,2)} ${section(3,-0.73,1)}Z`,
        '#ffdbb8', '#813f2b', 0.7);
    } else {
      paint(`M${section(2,0.92,0.2)} L${section(2,-0.54,-0.1)}
        L${section(2,0.35,-1.15)} Z`, '#a15d3f');
    }
  }

  function fan(lower) {
    // Each finger fans out at the base, then curls inward towards the beam.
    const rise = lower ? 3 : 0;
    finger(357, 171 + rise, [25, 17, 10], [[-10,6],[13,14],[29,35]], 5.3, lower);
    finger(366, 169 + rise, [24, 17, 10], [[1,6],[28,24],[47,44]], 5.4, lower);
    finger(375, 172 + rise, [21, 15, 9], [[9,9],[39,32],[58,48]], 5, lower);
    finger(383, 177 + rise, [15, 12, 8], [[18,10],[53,31],[78,42]], 4.5, lower);
  }

  ctx.save();
  ctx.lineCap = ctx.lineJoin = 'round';
  // The near arm presents the back of the hand. The thumb reaches past
  // the index metacarpal on the far side, catching the light of the blast.
  ctx.save();
  ctx.translate(382, 195);
  ctx.rotate(-0.16 + 0.22 * t);
  ctx.translate(-382, -195);
  paint('M371 212 Q378 191 387 183 L396 178 Q400 176 403 180 L411 188 Q413 193 409 195 Q405 197 401 193 L398 191 Q390 204 378 214 Z', mid, ink);
  paint('M380 204 L389 184 L398 179 Q400 179 402 181 L411 190 Q407 189 403 187 L398 185 Z', skin);
  paint('M395 187 L398 191 Q390 203 378 213 Z', dark);
  paint('M402 189 Q403 186 406 186 L410 190 Q410 193 407 193 Z', lit, '#773f2c', 0.75);
  ctx.restore();

  paint('M349 190 Q353 185 352 172 L353 166 L366 164 L378 168 L387 175 Q388 188 384 201 Q383 217 373 221 Q367 224 352 222 Z', skin);
  fan(false);
  paint('M349 190 Q353 184 352 172 L352 168 M387 175 Q388 188 384 201 Q383 217 373 221 Q367 224 352 222', null, ink, 1.6);
  paint('M353 174 L357 167 L356 178 L352 188 Z M361 175 L361 166 L364 171 L363 178 Z M369 178 L372 170 L374 177 Z M377 182 L379 172 L381 179 Z', mid);
  paint('M361 168 L363 173 L361 172 L360 178 Z M370 171 L372 176 L371 175 L369 180Z M379 176 L380 180 L378 182Z', '#813c2a');
  paint('M353 204 Q360 221 378 215 Q372 224 353 221 Z', dark);
  paint('M385 179 Q389 193 380 211 L377 215 L380 200 L379 189 Z', lit);
  paint('M348 187 Q353 197 352 220 L349 221', '#102861', '#040920', 1.3);

  // Wrist contact at y=223. Rotate the far hand to reveal the thenar pad
  // and the folds where its fingers meet the palm.
  ctx.translate(0, 446);
  ctx.scale(1, -1);
  paint('M349 188 Q350 182 353 172 L355 169 L368 165 L386 176 L388 188 L386 203 Q385 216 376 220 Q369 224 355 222 L348 218 Z', skin);
  fan(true);
  paint('M349 188 Q350 182 353 172 M387 178 L388 188 L386 203 Q385 216 376 220 Q369 224 355 222 L348 218', null, ink, 1.6);
  paint('M350 188 L354 175 Q350 202 361 219 Q353 216 349 208 Z', dark);
  paint('M353 173 L360 175 L362 172 L368 175 L371 174 L376 179 L379 177 L386 182 L376 183 L366 178 L356 179Z', mid);
  paint('M354 173 Q357 174 361 172 Q366 175 371 174 Q374 178 379 177 L385 182 L378 179 L374 180 L370 176 L366 177 L360 174Z', '#663322');
  paint('M355 184 Q364 181 372 189 L364 186 Z M372 185 L367 192 L368 187Z', dark);
  const flex = 6 * t;
  paint(`M360 220 Q380 229 388 207 L397 199 L409 ${192+flex}
    C415 ${188+flex} 412 ${182+flex} 407 ${182+flex} L395 186
    Q385 187 378 194`, skin, ink, 1.45);
  paint('M366 220 Q380 222 383 208 Q384 198 395 192 Q389 195 386 195 L389 190 Q373 196 374 209 Z', mid);
  paint('M373 197 Q375 193 378 192 L375 198 L376 210 L374 204 L373 199 L368 196Z', ink);
  paint(`M379 218 Q385 212 387 204 L396 196 L409 ${188+flex}
    Q412 ${187+flex} 410 ${184+flex} Q414 ${188+flex} 405 ${193+flex*.83}
    L396 199 L389 207 Q386 216 379 218Z`, lit);
  paint('M398 197 L396 192 L399 194 Z', dark);
  paint('M348 188 Q347 202 349 217 L351 219 Q348 205 350 189', '#06122d', '#040920', 1);
  ctx.restore();
}
