// Native coordinates in the 418 x 470 drawings. The charge centre follows a
// continuous arc between wrist positions throughout the turn and retraction.
const blueKeys = [
  [0,    57, 319], [0.12, 77, 308], [0.27, 146, 301], [0.38, 147, 267],
  [0.60, 286, 234], [0.73, 325, 229], [0.86, 376, 223], [1, 414, 223],
];

function blueCue(a, d, seconds, energy = {}) {
  const {charge = 0, cast = 0, recoil = 0, beam = 0} = energy;
  const enter = 1 - ease(0, 0.95, a);
  const retreat = ease(0.17, 1, d);
  const crouch = pulse(a, 0.1, 0.4, 0.98);
  const brace = charge * (1 - cast);
  const load = Math.sin(seconds * 2.7) * (1 - cast);
  const launch = pulse(cast, 0.25, 0.87, 1);
  let upper = blueKeys.findIndex(([t]) => t >= cast);
  upper = Math.max(1, upper);
  const [from, x0, y0] = blueKeys[upper - 1];
  const [to, x1, y1] = blueKeys[upper];
  const t = (cast - from) / (to - from);
  const key = t < 0.5 ? upper - 1 : upper;
  const grip = [x0 + (x1 - x0) * t, y0 + (y1 - y0) * t];
  const opacity = ease(0, 0.42, a) * (1 - ease(0.44, 0.95, d));
  return {
    key, grip, cast, curl: 0.52 + 0.45 * recoil + 0.18 * beam,
    x: 18 + 23 * brace + 10 * cast - 12 * recoil - 93 * enter - 99 * retreat + 6 * launch,
    y: 14 * crouch + 9 * brace - 4 * cast + 2 * load + 18 * enter - 34 * retreat,
    zoom: 1 - 0.08 * (enter + retreat) - 0.06 * cast,
    opacity, action: 0,
    behind(ctx) {
      ctx.globalAlpha = opacity;
      glow(ctx, 335, 408, 360, '#058cff', 0.24 + 0.08 * charge);
      for (let i = 0; i < 15; i++) {
        const phase = (seconds * (0.56 + (i % 3) * 0.13) + i * 0.618) % 1;
        const x = 311 + (i % 2 ? 1 : -1) * (173 + Math.sin(i * 3.72 + phase) * 66);
        glow(ctx, x, 654 - 548 * phase, 26 + 63 * phase, '#06cbff', 0.18 * Math.sin(Math.PI * phase));
      }
    },
  };
}

function drawBluePose(ctx, sheet, cue) {
  const {key, cast, grip, curl} = cue;
  const [, u, v] = blueKeys[key];
  const s = 1.405;
  const crossing = cast >= 0.38 && cast <= 0.60;
  const x = 46 + (crossing ? 0 : s * (grip[0] - u) * 0.18);
  const y = 47 + (crossing ? 0 : s * (grip[1] - v) * 0.32);
  ctx.save();
  ctx.fillStyle = '#04060b';
  ctx.fillRect(0, 0, 680, 765);
  ctx.translate(x, y);
  ctx.scale(s, s);
  const sx = key % 4 * 418, sy = key < 4 ? 0 : 470;
  // Reuse the same articulated pair of hands through elbow extension.
  if (crossing) {
    drawCrossingArms(ctx, sheet, key, grip[0] - u, grip[1] - v);
  } else if (key >= 6) {
    const dx = key === 6 ? -26 : 0;
    ctx.drawImage(sheet, sx, sy + 2, 350 + dx, 468, 0, 2, 350 + dx, 468);
    // Continue the rear thigh's contour past the drawing boundary.
    if (key === 7) {
      ctx.fillStyle = '#f96c19';
      ctx.fill(new Path2D('M22 366 Q-15 378 -45 435 L-48 472 L4 472 L11 394Z'));
      ctx.fillStyle = '#a32b0e';
      ctx.fill(new Path2D('M-2 401 Q23 377 60 373 Q23 374 8 385Z'));
    }
    ctx.translate(dx, 0);
    drawKamePalms(ctx, curl);
  } else {
    ctx.drawImage(sheet, sx, sy + 2, 418, 468, 0, 2, 418, 468);
  }
  ctx.restore();
  return {x: 46 + s * grip[0], y: 47 + s * grip[1]};
}

// The near and far arms exchange depth as the waist turns. Keep the
// elbows at their sockets and move both wrists with the cupped energy.
function drawCrossingArms(ctx, sheet, key, dx, dy) {
  const left = key === 3;
  const sx = left ? 1254 : 0, sy = left ? 0 : 470;
  const image = () => ctx.drawImage(sheet, sx, sy + 2, 418, 468, 0, 2, 418, 468);
  const ink = '#170e19';
  const fill = (d, color, line) => {
    const path = new Path2D(d);
    ctx.fillStyle = color;
    ctx.fill(path);
    if (line) {
      ctx.strokeStyle = ink;
      ctx.lineWidth = 1.28;
      ctx.stroke(path);
    }
  };
  const upper = left ?
    'M94 247 Q96 223 113 224 L130 227 Q135 218 147 224 L169 221 L187 232 Q190 246 169 236 L157 240 Q153 254 142 252 L136 257 Q144 264 133 267 L123 260 L125 268 Q136 284 122 285 L110 267 Q93 264 94 247Z' :
    'M218 220 L246 211 L278 180 L286 176 L297 167 L311 165 Q316 167 311 173 L320 174 Q326 177 320 181 Q330 186 320 189 L301 190 L293 196 Q325 196 321 205 Q320 211 305 205 L291 211 L277 232 L266 241 L248 250 L225 260 Q207 239 218 220Z';
  const lower = left ?
    'M144 298 L163 299 L172 291 L160 273 Q156 253 174 263 L193 277 L214 279 Q230 300 212 323 L183 318 L160 324 L137 319 L125 309 L120 288 Q123 282 133 291Z' :
    'M240 271 Q250 246 267 242 L292 233 L305 223 Q322 212 313 231 L304 237 L300 248 L309 253 L324 251 L335 243 Q344 237 340 252 L328 262 L334 264 Q337 273 312 281 Q303 290 291 287 L263 279 L252 291Z';
  image();
  if (Math.abs(dx) < 0.8) return;
  ctx.save();
  ctx.lineJoin = 'round';
  if (left) {
    // Far elbow leads, revealing the folds at the belt behind his fingers.
    fill('M113 227 L137 218 L165 222 L190 232 L180 250 L159 270 L185 284 L208 288 L184 330 L118 323 L110 262Z','#04060d');
    fill('M149 211 L195 226 L194 244 L167 233 L196 282 L207 303 L153 302 L140 275Z','#e56315');
    fill('M148 230 L193 291 L148 254 L151 278 L192 304 L149 302Z','#ab3517');
    fill('M147 293 Q174 311 218 309 L219 334 Q159 334 145 320Z','#0b2354',true);
    fill('M149 307 L201 317 L148 312Z','#254581');
    // The forearm turns toward the camera as the wrist advances.
    const x = 106 + dx, y = 246 + dy;
    fill(`M69 223 Q84 208 114 226 L${x + 4} ${y-19} L${x+3} ${y+21} Q67 272 64 250`,'#fac296',true);
    fill(`M67 246 Q89 259 ${x} ${y+6} L${x} ${y+19} Q69 271 67 246Z`, '#c87953');
    fill('M140 271 L166 280 L208 272 L236 274 L200 302 L151 293Z','#ed6915');
    fill('M144 275 L176 295 L211 291 L178 299 L150 293Z','#b3380e');
    fill('M146 304 Q161 326 220 327 L196 315 L158 312Z','#132e61');
    fill(`M${217+dx} ${284+dy} Q288 268 290 297 L281 317 Q272 326 ${207+dx} ${322+dy}Z`,'#f7bc8c');
    fill(`M${214+dx} ${311+dy} Q262 329 289 301 Q282 329 ${204+dx} ${321+dy}Z`,'#bd7450');
    fill(`M89 240 Q106 236 ${x-8} ${y+1} Q76 247 71 235Z`, '#ffe6c6');
  } else {
    fill('M256 209 L271 169 L336 153 L369 195 L376 281 L282 302 L253 276Z','#04060d');
    fill('M244 176 L259 187 L271 181 L282 200 L255 265 L248 290 L229 299 L222 270Z','#e86514');
    fill('M255 197 L271 179 L262 247 L237 273Z','#922511');
    fill('M231 251 Q248 265 262 270 L262 291 Q245 302 230 297Z','#923112',true);
    fill('M247 183 Q270 169 277 194 L261 223 L259 194Z','#a23511');
    const x = 231 + dx, y = 238 + dy;
    fill(`M116 231 Q130 209 ${x} ${y-19} L${x+10} ${y+20} Q154 278 126 270`,'#fac296');
    fill(`M129 250 Q145 248 ${x+9} ${y+4} L${x+1} ${y+23} Q164 282 129 250Z`,'#c67d5a');
    fill(`M144 247 Q161 248 ${x} ${y-5} Q156 253 144 247Z`,'#ffeace');
    fill(`M124 241 Q130 205 ${x-3} ${y-17} Q142 213 124 241Z`, ink);
  }
  ctx.translate(dx, dy);
  for (const d of [lower, upper]) {
    ctx.save();
    ctx.clip(new Path2D(d));
    image();
    ctx.restore();
  }
  ctx.restore();
}
