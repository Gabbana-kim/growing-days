// 월드 그리기·카메라·터치. 시뮬레이션 상태는 읽기만 한다.
(function () {
  'use strict';
  const T = 32, MAX_ZOOM = 3;
  class World {
    constructor(canvas, img, data) {
      this.cv = canvas; this.ctx = canvas.getContext('2d'); this.img = img; this.data = data;
      this.zone = 'village'; this.cam = {}; this.pops = []; this.people = {}; this.born = {}; this.last = {}; this.fx = []; this.regular = []; this.tint = {}; this.ground = {};
      this.onTap = () => {}; this.placing = null; this.t = 0;
      for (const z of Object.values(data.zones)) this.cam[z.zone_id] = { x: (z.initial_camera_tile[0] + .5) * T, y: (z.initial_camera_tile[1] + .5) * T, z: 1.6 };
      this.resize(); addEventListener('resize', () => this.resize()); this.bindInput();
    }
    get size() { const z = this.data.zones[this.zone]; return [z.width_tiles * T, z.height_tiles * T]; }
    resize() {
      const w = this.cv.clientWidth, h = this.cv.clientHeight, d = Math.min(devicePixelRatio || 1, 2.5);
      document.documentElement.style.fontSize = w / 72 + 'px';
      this.unit = w / 720; this.dpr = d; this.w = w; this.h = h; this.cv.width = Math.round(w * d); this.cv.height = Math.round(h * d); this.clamp();
    }
    clamp() {
      const c = this.cam[this.zone], [mw, mh] = this.size, vw = this.w / this.unit, vh = this.h / this.unit;
      c.z = Math.min(Math.max(c.z, vw / mw, vh / mh), Math.max(MAX_ZOOM, vh / mh));
      const hx = vw / 2 / c.z, hy = vh / 2 / c.z;
      c.x = Math.min(Math.max(c.x, hx), mw - hx); c.y = Math.min(Math.max(c.y, hy), mh - hy);
    }
    toWorld(px, py) { const c = this.cam[this.zone], k = c.z * this.unit; return [c.x + (px - this.w / 2) / k, c.y + (py - this.h / 2) / k]; }
    zoomAt(px, py, z) { const c = this.cam[this.zone], a = this.toWorld(px, py); c.z = z; this.clamp(); const b = this.toWorld(px, py); c.x += a[0] - b[0]; c.y += a[1] - b[1]; this.clamp(); }
    focus(x, y) { const c = this.cam[this.zone]; c.x = x; c.y = y; this.clamp(); }
    bindInput() {
      const pts = new Map(); let dist = 0, multi = false, pinch = null;
      const pos = e => { const r = this.cv.getBoundingClientRect(); return [e.clientX - r.left, e.clientY - r.top]; };
      const startPinch = () => { const [a, b] = [...pts.values()]; pinch = { d: Math.hypot(a[0] - b[0], a[1] - b[1]) || 1, z: this.cam[this.zone].z }; };
      this.cv.addEventListener('pointerdown', e => { this.cv.setPointerCapture(e.pointerId); pts.set(e.pointerId, pos(e)); if (pts.size === 1) { dist = 0; multi = false; } else if (pts.size === 2) { multi = true; startPinch(); } });
      this.cv.addEventListener('pointermove', e => {
        if (!pts.has(e.pointerId)) return;
        const p = pos(e), o = pts.get(e.pointerId), c = this.cam[this.zone]; pts.set(e.pointerId, p);
        if (pts.size === 1) { dist += Math.hypot(p[0] - o[0], p[1] - o[1]); c.x -= (p[0] - o[0]) / c.z / this.unit; c.y -= (p[1] - o[1]) / c.z / this.unit; this.clamp(); }
        else if (pinch) { const [a, b] = [...pts.values()]; this.zoomAt((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, pinch.z * Math.hypot(a[0] - b[0], a[1] - b[1]) / pinch.d); }
      });
      const up = tap => e => { const was = pts.size === 1 && pts.has(e.pointerId); pts.delete(e.pointerId); if (tap && was && !multi && dist <= 10) this.onTap(...this.toWorld(...pos(e))); };
      this.cv.addEventListener('pointerup', up(true)); this.cv.addEventListener('pointercancel', up(false));
      this.cv.addEventListener('wheel', e => { e.preventDefault(); this.zoomAt(...pos(e), this.cam[this.zone].z * (e.deltaY < 0 ? 1.1 : 1 / 1.1)); }, { passive: false });
    }

    // ---------------------------------------------------------- 시설 모양
    sprite(bid, lv) {
      const im = this.img[`${bid}_lv0${lv}.png`]; if (im) return im;
      const s = WEB.standIn[bid]; if (!s || !s.base) return null;
      const key = bid + lv; if (this.tint[key]) return this.tint[key];
      const src = this.img[`${s.base}_lv0${lv}.png`], c = document.createElement('canvas'); c.width = src.width; c.height = src.height;
      const g = c.getContext('2d'); g.filter = s.tone; g.drawImage(src, 0, 0);
      return this.tint[key] = c;
    }
    plotRect(p) { return [p.tile_origin[0] * T, p.tile_origin[1] * T, p.footprint_tiles[0] * T, p.footprint_tiles[1] * T]; }
    box(b) {
      const [x, y, w, h] = this.plotRect(this.data.plot(b.plot_id)), im = this.sprite(b.building_id, b.level);
      if (!im) return { x: x + w / 2, y: y + h, w, h, im };
      const s = Math.min(w * .95 / im.width, h * 1.8 / im.height);
      return { x: x + w / 2, y: y + h - 4, w: im.width * s, h: im.height * s, im };
    }
    blit(im, x, y, w, h) { this.ctx.imageSmoothingEnabled = w < im.width; this.ctx.drawImage(im, x, y, w, h); }
    text(s, x, y, size, col, align) {
      const g = this.ctx; g.font = `700 ${size}px "Pretendard","Malgun Gothic","Apple SD Gothic Neo",sans-serif`; g.textAlign = align || 'center'; g.lineJoin = 'round';
      g.lineWidth = size / 3.2; g.strokeStyle = '#3b2414'; g.strokeText(s, x, y); g.fillStyle = col || '#fff6e0'; g.fillText(s, x, y);
    }
    round(x, y, w, h, r) { const g = this.ctx; g.beginPath(); g.roundRect ? g.roundRect(x, y, w, h, r) : g.rect(x, y, w, h); }
    shadow(x, y, rx, ry) { const g = this.ctx; g.fillStyle = 'rgba(26,18,8,.2)'; g.beginPath(); g.ellipse(x, y, rx, ry, 0, 0, 7); g.fill(); }
    // 밭·목장처럼 전용 그림이 없는 시설
    drawField(b, bx) {
      const g = this.ctx, s = WEB.standIn[b.building_id] || {}, x = bx.x - bx.w / 2 + 4, y = bx.y - bx.h + 4, w = bx.w - 8, h = bx.h - 8, cols = Math.floor(w / 40), rows = Math.floor(h / 44);
      const em = [...(s.field || s.ranch || '🏠')];
      g.imageSmoothingEnabled = false;
      if (s.field) for (let i = 0; i < w; i += T) for (let j = 0; j < h; j += T) { const cw = Math.min(T, w - i), ch = Math.min(T, h - j); g.drawImage(this.img['farmland_tileset.png'], 32, 32, cw, ch, x + i, y + j, cw, ch); }
      else { g.fillStyle = 'rgba(190,160,95,.45)'; this.round(x, y, w, h, 10); g.fill(); }
      const fence = this.img['deco_wood_fence.png'];
      const edge = yy => { for (let i = 0; i < Math.round(w / 48); i++) { const fw = w / Math.round(w / 48); this.blit(fence, x + i * fw, yy, fw, fw * .36); } };
      edge(y - 8);
      g.textAlign = 'center'; g.fillStyle = '#000';
      if (s.field) {
        const grow = b.job ? 1 - b.job.remaining_ms / b.job.total_ms : 1;
        for (let r = 0; r < rows; r++) for (let c = 0; c < cols; c++) { g.font = `${12 + 12 * grow + b.level * 2}px serif`; g.fillText(em[(r + c) % em.length], x + (c + .5) * w / cols, y + (r + 1) * h / rows - 6); }
      } else for (let i = 0; i < 2 + b.level * 2; i++) { g.font = (i % em.length ? 22 : 34) + 'px serif'; g.fillText(em[i % em.length], x + w * (.14 + .72 * ((i * .37 + .1) % 1)) + Math.sin(this.t * .5 + i * 2) * 10, y + h * (.35 + .5 * ((i * .53) % 1))); }
      edge(y + h - 14);
    }
    drawBuilding(b) {
      const bx = this.box(b), g = this.ctx, age = this.t - (this.born[b.instance_id] === undefined ? -9 : this.born[b.instance_id]);
      if (age < 1.3) { const im = this.img['construction_site.png'], w = Math.min(this.data.plot(b.plot_id).footprint_tiles[0] * T * .9, 260), h = w * im.height / im.width; this.blit(im, bx.x - w / 2, bx.y - h, w, h); this.text('뚝딱뚝딱…', bx.x, bx.y - h - 8, 15); return; }
      const k = age < 1.7 ? 1 + .12 * Math.sin((age - 1.3) / .4 * Math.PI) : 1;
      if (bx.im) {
        this.shadow(bx.x, bx.y - 3, bx.w * .48, 9);
        this.blit(bx.im, bx.x - bx.w * k / 2, bx.y - bx.h * k, bx.w * k, bx.h * k);
        const s = WEB.standIn[b.building_id]; if (s) { g.font = '34px serif'; g.textAlign = 'center'; g.fillStyle = '#000'; g.fillText(s.sign, bx.x, bx.y - bx.h * .52); }
      } else this.drawField(b, bx);
    }
    drawOverlay(b) {
      if (this.t - (this.born[b.instance_id] === undefined ? -9 : this.born[b.instance_id]) < 1.3) return;
      const bx = this.box(b), g = this.ctx, top = bx.y - bx.h, st = { NO_INPUT: '재료 부족', OUTPUT_FULL: '창고 가득', NO_GOLD: '골드 부족' }[b.state];
      if (b.job) {
        const p = 1 - b.job.remaining_ms / b.job.total_ms;
        g.fillStyle = 'rgba(59,36,20,.85)'; this.round(bx.x - 28, top - 8, 56, 8, 4); g.fill();
        g.fillStyle = '#f2c14e'; this.round(bx.x - 27, top - 7, 54 * p, 6, 3); g.fill();
        if (b.building_id === 'wheat_farm') { g.imageSmoothingEnabled = false; g.drawImage(this.img['crop_wheat.png'], Math.min(3, Math.floor(p * 4)) * 32, 0, 32, 32, bx.x - 62, top - 26, 32, 32); }
      }
      if (st) this.text(st, bx.x, top - 14, 13, '#ffd9b0');
      this.text('Lv' + b.level, bx.x + bx.w / 2 - 14, bx.y - 4, 12, '#ffe9a8');
    }

    // ---------------------------------------------------------- 땅
    drawGround() {
      const z = this.data.zones[this.zone], g = this.ctx;
      if (z.background) { g.imageSmoothingEnabled = true; g.drawImage(this.img[z.background.path.split('/').pop().replace('.png', '.jpg')], 0, 0); return; }
      if (!this.ground[this.zone]) {
        const c = document.createElement('canvas'); [c.width, c.height] = this.size; const q = c.getContext('2d');
        q.fillStyle = q.createPattern(this.img['grass_tileset.png'], 'repeat'); q.fillRect(0, 0, c.width, c.height);
        const roads = this.data.terrain[this.zone].roads.map(r => r.map(v => v * T));
        q.fillStyle = 'rgba(82,54,26,.55)'; for (const r of roads) { q.beginPath(); q.roundRect ? q.roundRect(r[0] - 2, r[1] - 2, r[2] + 4, r[3] + 4, 10) : q.rect(...r); q.fill(); }
        q.fillStyle = q.createPattern(this.img['dirt_tileset.png'], 'repeat'); for (const r of roads) { q.beginPath(); q.roundRect ? q.roundRect(...r, 8) : q.rect(...r); q.fill(); }
        this.ground[this.zone] = c;
      }
      g.imageSmoothingEnabled = false; g.drawImage(this.ground[this.zone], 0, 0);
    }
    drawPlots(sim) {
      const g = this.ctx, used = new Set(sim.buildings.map(b => b.plot_id));
      for (const p of this.data.plots) {
        if (p.zone_id !== this.zone || used.has(p.plot_id)) continue;
        const [x, y, w, h] = this.plotRect(p), id = p.allowed_building_id, open = sim.unlocked[id], can = open && sim.gold >= sim.buildCost(id);
        g.globalAlpha = open ? 1 : .6; g.fillStyle = can ? `rgba(255,236,150,${.25 + .12 * Math.sin(this.t * 3)})` : 'rgba(255,247,217,.16)'; g.strokeStyle = 'rgba(255,245,209,.85)'; g.lineWidth = 3;
        this.round(x + 2, y + 2, w - 4, h - 4, 18); g.fill(); g.stroke(); g.globalAlpha = 1;
        const im = this.img[open ? 'icon_add_building.png' : 'icon_locked.png']; this.blit(im, x + w / 2 - 17, y + h / 2 - 40, 34, 34);
        this.text(this.data.bname(id), x + w / 2, y + h / 2 + 12, 15);
        this.text(open ? `건설 가능 · ${sim.buildCost(id).toLocaleString()}G` : '잠김', x + w / 2, y + h / 2 + 31, 12, open ? '#ffe9a8' : '#e6d9c2');
      }
    }

    // ---------------------------------------------------------- 주민
    syncPeople(sim, dt) {
      const want = {};
      const spot = (b, off) => { const c = this.data.plot(b.plot_id).interaction_tiles[0]; return [(c[0] + off) * T + 16, c[1] * T + 30]; };
      for (const { resident: r, instance: b } of sim.residents()) want[r.id] = { name: r.name.ko, home: spot(b, 0), zone: b.zone_id, lines: r.dialogue.sample_lines_ko };
      const bk = sim.find('bakery'); if (bk) want.protagonist = { name: sim.player_name, home: spot(bk, 2), zone: bk.zone_id, lines: [] };
      for (const id in this.people) if (!want[id]) delete this.people[id];
      for (const id in want) {
        const p = this.people[id] = Object.assign(this.people[id] || { x: want[id].home[0], y: want[id].home[1], dir: 'down', wait: 2 + Math.random() * 2, say: '', sayT: 0 }, want[id]);
        p.sayT -= dt;
        if (p.to) {
          const dx = p.to[0] - p.x, dy = p.to[1] - p.y, d = Math.hypot(dx, dy), s = 26 * dt;
          if (d <= s) { [p.x, p.y] = p.to; p.to = null; if (Math.random() < .6) p.dir = 'down'; } else { p.x += dx / d * s; p.y += dy / d * s; }
        } else if ((p.wait -= dt) < 0) {
          p.wait = 2.5 + Math.random() * 3.5;
          const r = () => Math.floor(Math.random() * 3) - 1, to = [p.home[0] + r() * T, p.home[1] + r() * 8], dx = to[0] - p.x, dy = to[1] - p.y;
          if (Math.hypot(dx, dy) < 2) p.dir = ['down', 'left', 'right', 'down'][Math.floor(Math.random() * 4)];
          else { p.dir = Math.abs(dx) >= Math.abs(dy) ? (dx > 0 ? 'right' : 'left') : dy > 0 ? 'down' : 'up'; p.to = to; }
        }
      }
    }
    drawPerson(id, p) {
      const g = this.ctx, c = p.to ? Math.floor(this.t * 7) % 4 : 1, r = WEB.walkRow[p.dir];
      this.shadow(p.x, p.y - 1, 9, 3); g.imageSmoothingEnabled = true; g.drawImage(this.img[id + '_walk.png'], c * 64, r * 64, 64, 64, p.x - 20, p.y - 37, 40, 40);
      this.text((this.regular.includes(id) ? '★ ' : '') + p.name, p.x, p.y - 38, 10);
    }
    drawSay(p) {
      if (p.sayT <= 0) return;
      const g = this.ctx; g.font = '600 11px "Malgun Gothic",sans-serif';
      const rows = ['']; for (const w of p.say.split(' ')) { const l = rows[rows.length - 1]; if (l && g.measureText(l + ' ' + w).width > 150) rows.push(w); else rows[rows.length - 1] = l ? l + ' ' + w : w; }
      const w = Math.max(...rows.map(r => g.measureText(r).width)) + 18, h = rows.length * 15 + 10, y = p.y - 50 - h;
      g.fillStyle = '#fbf3e2'; g.strokeStyle = '#7a4a2a'; g.lineWidth = 2; this.round(p.x - w / 2, y, w, h, 8); g.fill(); g.stroke();
      g.fillStyle = '#3b2414'; g.textAlign = 'center'; rows.forEach((r, i) => g.fillText(r, p.x, y + 17 + i * 15));
    }

    // ---------------------------------------------------------- 꾸미기
    decoSize(id) { const d = WEB.decos.find(q => q.id === id), im = this.img[id + '.png']; return { d, im, w: d.w, h: d.w * im.height / im.width }; }
    decoOk(list, id, x, y, zone) {
      const [w, h] = WEB.decos.find(q => q.id === id).t, z = this.data.zones[zone];
      if (x < 0 || y < 0 || x + w > z.width_tiles || y + h > z.height_tiles) return false;
      const hit = r => x < r[0] + r[2] && x + w > r[0] && y < r[1] + r[3] && y + h > r[1];
      return ![...this.data.plots.filter(p => p.zone_id === zone).map(p => [...p.tile_origin, ...p.footprint_tiles]), ...this.data.terrain[zone].roads, ...(WEB.noDeco[zone] || []),
        ...list.filter(o => o.zone === zone).map(o => [o.x, o.y, ...WEB.decos.find(q => q.id === o.id).t])].some(hit);
    }
    drawDeco(o) { const { d, im, w, h } = this.decoSize(o.id), cx = (o.x + d.t[0] / 2) * T, by = (o.y + d.t[1]) * T - 3; this.shadow(cx, by - 1, w * .42, 4); this.blit(im, cx - w / 2, by - h, w, h); }

    pop(b, text, col) { const bx = this.box(b); this.pops.push({ zone: b.zone_id, x: bx.x + (Math.random() - .5) * 50, y: bx.y - bx.h - 24, text, col, t: 0 }); if (this.pops.length > 24) this.pops.shift(); }
    /** 희귀 아이템 획득 연출 (effect_rare_item_acquire: 64px × 8프레임) */
    rare(b, icon, text) { const bx = this.box(b); this.fx.push({ zone: b.zone_id, x: bx.x, y: bx.y - bx.h * .6, icon, text, t: 0 }); }
    drawFx(f) {
      const g = this.ctx, k = f.t / 1.8, y = f.y - 30 * k; g.imageSmoothingEnabled = false; g.globalAlpha = Math.min(1, (1 - k) * 3);
      g.drawImage(this.img['effect_rare_item_acquire.png'], Math.min(7, Math.floor(k * 8)) * 64, 0, 64, 64, f.x - 64, y - 64, 128, 128);
      g.drawImage(this.img[f.icon], f.x - 20, y - 20, 40, 40); this.text(f.text, f.x, y - 34, 15, '#ffd75e'); g.globalAlpha = 1;
    }
    /** 누적 생산·판매가 늘어난 만큼 건물 위에 글자를 띄운다. 판매가 있었으면 true. */
    checkPops(sim, quiet) {
      let sold = false;
      for (const b of sim.buildings) {
        const now = JSON.stringify([sim.stats.produced[b.building_id] || {}, sim.stats.sold[b.building_id] || {}]), old = this.last[b.instance_id]; this.last[b.instance_id] = now;
        if (quiet || !old || old === now) continue;
        const [p, s] = JSON.parse(now), [p0, s0] = JSON.parse(old);
        for (const k in p) if (p[k] > (p0[k] || 0)) this.pop(b, `+${this.data.iname(k)} ${p[k] - (p0[k] || 0)}`, '#fff6e0');
        let g = 0; for (const k in s) g += (s[k] - (s0[k] || 0)) * this.data.items[k].sale.unit_price_gold;
        if (g) { this.pop(b, `+${g}G`, '#ffd75e'); if (b.zone_id === this.zone) sold = true; }
      }
      return sold;
    }

    pick(sim, decos, x, y) {
      for (const [id, p] of Object.entries(this.people)) if (p.zone === this.zone && p.lines.length && Math.abs(x - p.x) < 14 && y < p.y + 2 && y > p.y - 34) return { kind: 'person', id };
      let best = null;
      for (const b of sim.buildings) {
        if (b.zone_id !== this.zone) continue;
        const bx = this.box(b), r = this.plotRect(this.data.plot(b.plot_id));
        if ((Math.abs(x - bx.x) < bx.w / 2 && y < bx.y && y > bx.y - bx.h) || (x > r[0] && x < r[0] + r[2] && y > r[1] && y < r[1] + r[3])) if (!best || bx.y > best.y) best = { kind: 'building', id: b.instance_id, y: bx.y };
      }
      if (best) return best;
      const di = decos.findIndex(o => { if (o.zone !== this.zone) return false; const { d, w, h } = this.decoSize(o.id), cx = (o.x + d.t[0] / 2) * T, by = (o.y + d.t[1]) * T; return Math.abs(x - cx) < Math.max(w, 28) / 2 && y < by && y > by - Math.max(h, 28); });
      if (di >= 0) return { kind: 'deco', id: di };
      const p = this.data.plots.find(q => { const r = this.plotRect(q); return q.zone_id === this.zone && x > r[0] && x < r[0] + r[2] && y > r[1] && y < r[1] + r[3]; });
      return p ? { kind: 'plot', id: p.plot_id } : null;
    }

    draw(sim, decos, dt) {
      this.t += dt; this.syncPeople(sim, dt);
      const g = this.ctx, c = this.cam[this.zone], k = c.z * this.unit * this.dpr;
      g.setTransform(1, 0, 0, 1, 0, 0); g.fillStyle = '#6f9e3f'; g.fillRect(0, 0, this.cv.width, this.cv.height);
      g.setTransform(k, 0, 0, k, this.cv.width / 2 - c.x * k, this.cv.height / 2 - c.y * k);
      this.drawGround(); this.drawPlots(sim);
      const objs = [], here = sim.buildings.filter(b => b.zone_id === this.zone);
      for (const b of here) objs.push([this.box(b).y, () => this.drawBuilding(b)]);
      for (const o of decos) if (o.zone === this.zone) objs.push([(o.y + WEB.decos.find(q => q.id === o.id).t[1]) * T, () => this.drawDeco(o)]);
      const folk = Object.entries(this.people).filter(([, p]) => p.zone === this.zone);
      for (const [id, p] of folk) objs.push([p.y, () => this.drawPerson(id, p)]);
      objs.sort((a, b) => a[0] - b[0]).forEach(o => o[1]());
      here.forEach(b => this.drawOverlay(b)); folk.forEach(([, p]) => this.drawSay(p));
      if (this.placing) {
        const o = this.placing, [w, h] = WEB.decos.find(q => q.id === o.id).t, im = this.img[this.decoOk(decos, o.id, o.x, o.y, this.zone) ? 'placement_valid.png' : 'placement_invalid.png'];
        g.globalAlpha = .75; this.drawDeco(o); g.imageSmoothingEnabled = false; g.globalAlpha = .6; for (let i = 0; i < w; i++) for (let j = 0; j < h; j++) g.drawImage(im, (o.x + i) * T, (o.y + j) * T); g.globalAlpha = 1;
      }
      this.fx = this.fx.filter(f => (f.t += dt) < 1.8); for (const f of this.fx) if (f.zone === this.zone) this.drawFx(f);
      this.pops = this.pops.filter(p => (p.t += dt) < 1.6);
      for (const p of this.pops) if (p.zone === this.zone) { g.globalAlpha = Math.min(1, (1.6 - p.t) * 1.4); this.text(p.text, p.x, p.y - 30 * (1 - (1 - p.t / 1.6) ** 2), 15, p.col); g.globalAlpha = 1; }
    }
  }
  window.World = World;
})();
