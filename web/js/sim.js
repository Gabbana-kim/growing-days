// 마을 경제·생산 시뮬레이션 — scripts/core/village_sim.gd 를 같은 규칙으로 옮긴 것.
// 화면과 완전히 독립적이라 브라우저와 Node(테스트) 양쪽에서 쓴다.
(function (root) {
  'use strict';

  const sum = d => Object.values(d).reduce((a, b) => a + b, 0);
  const clone = o => JSON.parse(JSON.stringify(o));

  // ------------------------------------------------------------ 데이터
  class GameData {
    constructor(raw) {
      this.raw = raw;
      this.buildings = {}; this.order = [];
      for (const b of raw.buildings.buildings) { this.buildings[b.building_id] = b; this.order.push(b.building_id); }
      this.items = {}; for (const i of raw.items.items) this.items[i.item_id] = i;
      this.recipes = {}; this.prod = {}; this.sale = {};
      for (const r of raw.recipes.recipes) {
        this.recipes[r.recipe_id] = r;
        const t = r.slot === 'sale' ? this.sale : this.prod;
        (t[r.building_id] = t[r.building_id] || []).push(r);
      }
      this.routes = raw.logistics.routes;
      this.economy = raw.economy;
      this.zones = {}; for (const z of raw.zones.zones) this.zones[z.zone_id] = z;
      this.plots = raw.zones.plots; this.terrain = raw.zones.terrain;
      this.residents = raw.residents.residents;
      this.tutorial = raw.tutorial;
      this.nameRules = raw.characters.name_rules;
    }
    bname(id) { return (this.buildings[id] || {}).name_ko || id; }
    iname(id) { return (this.items[id] || {}).name_ko || id; }
    plot(id) { return this.plots.find(p => p.plot_id === id); }
    plotsFor(bid) { return this.plots.filter(p => p.allowed_building_id === bid); }
    zoneOf(bid) { const p = this.plotsFor(bid); return p.length ? p[0].zone_id : this.buildings[bid].zone_id; }
    levelEffect(lv) { return this.economy.level_effects.find(e => e.level === lv) || { time_multiplier: 1, storage_multiplier: 1 }; }
  }

  // 재고 증감. 음수 재고는 만들지 않는다.
  function add(store, item, n) {
    const next = Math.max(0, (store[item] || 0) + n);
    if (next === 0) delete store[item]; else store[item] = next;
  }

  // ------------------------------------------------------------ 시뮬레이션
  class VillageSim {
    // opts.villageLevel(sim) : 웹 테스트용 마을 레벨 규칙. 없으면 원본처럼 고정값.
    constructor(data, opts) { this.data = data; this.opts = opts || {}; this._reset(); }

    _reset() {
      this.player_name = ''; this.gold = 0; this.buildings = []; this.unlocked = {};
      this.stats = { produced: {}, sold: {} }; this.sim_time_ms = 0; this.last_processed_utc = 0;
      this.tutorial_step = 0; this.tutorial_skipped = false; this._next = 1;
    }

    newGame(name, now) {
      this._reset();
      this.player_name = name; this.gold = this.data.economy.starting_gold; this.last_processed_utc = now;
      for (const id of this.data.order) {
        const def = this.data.buildings[id];
        if (!def.starting_building) continue;
        this.unlocked[id] = true;
        const b = this._place(id, this._freePlot(id));
        for (const [k, n] of Object.entries(def.inventory.starting_input || {})) add(b.input, k, n);
      }
      this.refreshUnlocks(); this._settle();
    }

    // ---- 시간 진행: 다음 완료 이벤트 단위로 건너뛴다. 실시간·오프라인 공용.
    advance(ms) {
      this._settle();
      let left = Math.max(0, Math.floor(ms));
      while (left > 0) {
        const step = this._nextEvent();
        if (step < 0 || step > left) { this._tick(left); this.sim_time_ms += left; left = 0; }
        else { this._tick(step); this.sim_time_ms += step; left -= step; this._complete(); this._settle(); }
      }
      this.refreshUnlocks();
    }

    catchUp(now) {
      const cap = this.data.economy.offline.max_elapsed_sec;
      const real = now - this.last_processed_utc;
      const credited = Math.min(Math.max(real, 0), cap);
      const g = this.gold, p = this.totals('produced'), s = this.totals('sold');
      this.advance(credited * 1000);
      this.last_processed_utc = Math.max(this.last_processed_utc, now);
      const diff = (a, b) => { const r = {}; for (const k in a) if (a[k] - (b[k] || 0)) r[k] = a[k] - (b[k] || 0); return r; };
      return { real_sec: Math.max(real, 0), credited_sec: credited, gold_delta: this.gold - g,
        produced: diff(this.totals('produced'), p), sold: diff(this.totals('sold'), s), bottlenecks: this.bottlenecks() };
    }

    // ---- 건설·업그레이드
    buildCost(id) { return this.data.buildings[id].build_cost_gold || 0; }
    buildCheck(id) {
      if (!this.data.buildings[id]) return '알 수 없는 시설';
      if (!this.unlocked[id]) return '아직 잠겨 있어요';
      if (!this._freePlot(id)) return '빈 부지가 없어요';
      if (this.gold < this.buildCost(id)) return '골드가 부족해요';
      return '';
    }
    build(id) {
      const why = this.buildCheck(id); if (why) return why;
      this.gold -= this.buildCost(id);
      this._place(id, this._freePlot(id));
      this.refreshUnlocks(); this._settle();
      return '';
    }
    maxLevel(b) { return this.data.buildings[b.building_id].max_level || 1; }
    upgradeCost(b) {
      const m = this.data.economy.upgrade_cost_multipliers[b.level - 1];
      return m === undefined ? -1 : Math.round((this.data.buildings[b.building_id].upgrade_base_cost_gold || 0) * m);
    }
    upgradeCheck(b) {
      if (b.level >= this.maxLevel(b)) return '최대 레벨이에요';
      const c = this.upgradeCost(b);
      if (c < 0) return '업그레이드 정보 없음';
      return this.gold < c ? '골드가 부족해요' : '';
    }
    upgrade(b) {
      const why = this.upgradeCheck(b); if (why) return why;
      this.gold -= this.upgradeCost(b); b.level += 1; this._settle();
      return '';
    }

    // ---- 조회
    find(bid) { return this.buildings.find(b => b.building_id === bid); }
    instance(iid) { return this.buildings.find(b => b.instance_id === iid); }
    _inv(b) { return this.data.buildings[b.building_id].inventory; }
    _smult(b) { return this.data.levelEffect(b.level).storage_multiplier; }
    inCap(b) { return Math.floor((this._inv(b).input_capacity || 0) * this._smult(b)); }
    outCap(b) { return Math.floor((this._inv(b).output_capacity || 0) * this._smult(b)); }
    inFree(b, item) {
      let free = this.inCap(b) - sum(b.input);
      const lim = (this._inv(b).input_item_limits || {})[item];
      if (lim !== undefined) free = Math.min(free, Math.floor(lim * this._smult(b)) - (b.input[item] || 0));
      return Math.max(free, 0);
    }
    outFree(b) { return Math.max(this.outCap(b) - sum(b.output) - (b.job ? sum(b.job.reserved_out) : 0), 0); }
    stat(kind, bid, item) { return ((this.stats[kind][bid] || {})[item]) || 0; }
    statTotal(kind, bid) { return sum(this.stats[kind][bid] || {}); }
    totals(kind) {
      const r = {};
      for (const per of Object.values(this.stats[kind])) for (const k in per) r[k] = (r[k] || 0) + per[k];
      return r;
    }
    villageLevel() { return this.opts.villageLevel ? this.opts.villageLevel(this) : this.data.economy.village_level.current_default; }
    residents() {
      return this.data.residents.filter(r => (r.availability || {}).enabled)
        .map(r => ({ resident: r, instance: this.find((r.occupation || {}).workplace_building_id) })).filter(e => e.instance);
    }
    population() { return this.residents().length; }
    bottlenecks() { return this.buildings.filter(b => ['NO_INPUT', 'OUTPUT_FULL', 'NO_GOLD'].includes(b.state)).map(b => ({ building_id: b.building_id, state: b.state })); }
    findNegative() {
      if (this.gold < 0) return 'gold=' + this.gold;
      for (const b of this.buildings) for (const s of [b.input, b.output]) for (const k in s) if (s[k] < 0) return b.instance_id + k;
      return '';
    }

    // ---- 해금
    conditionMet(c) {
      const need = c.count !== undefined ? c.count : c.level;
      switch (c.type) {
        case 'item_sold': return this.stat('sold', c.building_id, c.item_id) >= need;
        case 'item_produced': return this.stat('produced', c.building_id, c.item_id) >= need;
        case 'building_constructed': return !!this.find(c.building_id);
        case 'shop_items_sold': return this.statTotal('sold', c.building_id) >= need;
        case 'building_items_produced': return this.statTotal('produced', c.building_id) >= need;
        case 'village_level': return this.villageLevel() >= need;
      }
      return false;
    }
    refreshUnlocks() {
      for (const id of this.data.order)
        if (!this.unlocked[id] && this.data.buildings[id].unlock.all_of.every(c => this.conditionMet(c))) this.unlocked[id] = true;
    }
    unlockInfo(id) {
      return this.data.buildings[id].unlock.all_of.map(c => {
        const bn = this.data.bname(c.building_id), inn = this.data.iname(c.item_id);
        const need = c.count !== undefined ? c.count : (c.level || 1);
        let text = '', cur = this.conditionMet(c) ? need : 0;
        switch (c.type) {
          case 'item_sold': cur = this.stat('sold', c.building_id, c.item_id); text = `${bn}에서 ${inn} ${need}개 판매`; break;
          case 'item_produced': cur = this.stat('produced', c.building_id, c.item_id); text = `${bn}에서 ${inn} ${need}개 생산`; break;
          case 'building_constructed': text = `${bn} 건설`; break;
          case 'shop_items_sold': cur = this.statTotal('sold', c.building_id); text = `${bn} 상품 ${need}개 판매`; break;
          case 'building_items_produced': cur = this.statTotal('produced', c.building_id); text = `${bn}에서 ${need}개 생산`; break;
          case 'village_level': cur = this.villageLevel(); text = `마을 레벨 ${need}`; break;
        }
        return { text, need, cur: Math.min(cur, need), done: this.conditionMet(c) };
      });
    }

    // ---- 내부: 배치
    _freePlot(bid) {
      const used = new Set(this.buildings.map(b => b.plot_id));
      const p = this.data.plotsFor(bid).find(q => !used.has(q.plot_id));
      return p ? p.plot_id : '';
    }
    _place(bid, plotId) {
      const p = this.data.plot(plotId);
      const b = { instance_id: bid + '_' + String(this._next++).padStart(3, '0'), building_id: bid, plot_id: plotId,
        zone_id: p ? p.zone_id : this.data.zoneOf(bid), level: 1, input: {}, output: {}, job: null, sale_job: null, state: 'IDLE', rr_index: 0 };
      this.buildings.push(b);
      return b;
    }

    // ---- 내부: 진행
    _settle() {
      for (let i = 0; i < 8; i++) { const m = this._logistics(), s = this._startAll(); if (!m && !s) break; }
    }
    _startAll() {
      let any = false;
      for (const b of this.buildings) {
        if (!b.job && this._startProduction(b)) any = true;
        if (!b.sale_job && this._startSale(b)) any = true;
      }
      return any;
    }
    _startProduction(b) {
      const list = this.data.prod[b.building_id] || [];
      if (!list.length) { b.state = 'IDLE'; return false; }
      let full = false, poor = false;
      for (let i = 0; i < list.length; i++) {
        const idx = (b.rr_index + i) % list.length, r = list[idx];
        if (sum(r.outputs) > this.outFree(b)) { full = true; continue; }
        if (Object.entries(r.inputs).some(([k, n]) => (b.input[k] || 0) < n)) continue;
        if ((r.cost_gold || 0) > this.gold) { poor = true; continue; }
        for (const [k, n] of Object.entries(r.inputs)) add(b.input, k, -n);
        this.gold -= r.cost_gold || 0;
        const total = Math.max(1, Math.round(r.duration_ms * this.data.levelEffect(b.level).time_multiplier));
        b.job = { recipe_id: r.recipe_id, remaining_ms: total, total_ms: total, in_process: clone(r.inputs), reserved_out: clone(r.outputs) };
        b.rr_index = (idx + 1) % list.length; b.state = 'PRODUCING';
        return true;
      }
      b.state = full ? 'OUTPUT_FULL' : poor ? 'NO_GOLD' : 'NO_INPUT';
      return false;
    }
    _startSale(b) {
      for (const r of this.data.sale[b.building_id] || []) {
        const ins = Object.entries(r.inputs);
        if (ins.some(([k, n]) => (b.output[k] || 0) + (b.input[k] || 0) < n)) continue;
        for (const [k, n] of ins) { const o = Math.min(n, b.output[k] || 0); add(b.output, k, -o); add(b.input, k, -(n - o)); }
        // 판매 주기는 레벨 효과를 받지 않는다 (경제 설계서 7.2)
        b.sale_job = { recipe_id: r.recipe_id, remaining_ms: r.duration_ms, total_ms: r.duration_ms, in_process: clone(r.inputs), reserved_out: {} };
        return true;
      }
      return false;
    }
    _nextEvent() {
      let best = -1;
      for (const b of this.buildings) for (const j of [b.job, b.sale_job]) if (j && (best < 0 || j.remaining_ms < best)) best = j.remaining_ms;
      return best;
    }
    _tick(ms) { for (const b of this.buildings) { if (b.job) b.job.remaining_ms -= ms; if (b.sale_job) b.sale_job.remaining_ms -= ms; } }
    _complete() {
      for (const b of this.buildings) {
        if (b.job && b.job.remaining_ms <= 0) {
          for (const [k, n] of Object.entries(b.job.reserved_out)) { add(b.output, k, n); this._stat('produced', b.building_id, k, n); }
          b.job = null; b.state = 'IDLE';
        }
        if (b.sale_job && b.sale_job.remaining_ms <= 0) {
          this.gold += this.data.recipes[b.sale_job.recipe_id].gold_reward || 0;
          for (const [k, n] of Object.entries(b.sale_job.in_process)) this._stat('sold', b.building_id, k, n);
          b.sale_job = null;
        }
      }
    }
    _logistics() {
      let moved = false;
      for (const rt of this.data.routes) {
        for (const src of this.buildings) {
          if (src.building_id !== rt.source_building_id) continue;
          for (const dst of this.buildings) {
            if (dst.building_id !== rt.target_building_id) continue;
            const avail = src.output[rt.item_id] || 0; if (!avail) break;
            const want = Math.floor(rt.target_stock * this._smult(dst)) - (dst.input[rt.item_id] || 0);
            const n = Math.min(avail, this.inFree(dst, rt.item_id), want);
            if (n > 0) { add(src.output, rt.item_id, -n); add(dst.input, rt.item_id, n); moved = true; }
          }
        }
      }
      return moved;
    }
    _stat(kind, bid, item, n) { const s = this.stats[kind]; s[bid] = s[bid] || {}; s[bid][item] = (s[bid][item] || 0) + n; }

    // ---- 저장
    toDict() {
      return clone({ save_version: 1, player: { character_id: 'protagonist', name: this.player_name }, gold: this.gold, buildings: this.buildings,
        unlocked: Object.keys(this.unlocked).sort(), stats: this.stats, sim_time_ms: this.sim_time_ms, last_processed_utc: this.last_processed_utc,
        next_instance: this._next, tutorial: { step: this.tutorial_step, skipped: this.tutorial_skipped } });
    }
    fromDict(src) {
      const d = clone(src); this._reset();
      this.player_name = d.player.name; this.gold = d.gold; this.stats = d.stats; this.sim_time_ms = d.sim_time_ms;
      this.last_processed_utc = d.last_processed_utc; this._next = d.next_instance;
      const t = d.tutorial || {}; this.tutorial_step = t.step || 0; this.tutorial_skipped = !!t.skipped;
      for (const id of d.unlocked) this.unlocked[id] = true;
      this.buildings = d.buildings.filter(b => this.data.buildings[b.building_id]);
      for (const b of this.buildings) {
        const p = this.data.plot(b.plot_id); if (p) b.zone_id = p.zone_id;
        // 데이터에서 사라진 레시피의 작업은 재료를 돌려주고 취소
        if (b.job && !this.data.recipes[b.job.recipe_id]) { for (const k in b.job.in_process) add(b.input, k, b.job.in_process[k]); b.job = null; }
        if (b.sale_job && !this.data.recipes[b.sale_job.recipe_id]) { for (const k in b.sale_job.in_process) add(b.output, k, b.sale_job.in_process[k]); b.sale_job = null; }
      }
      this.refreshUnlocks(); this._settle();
    }
  }

  // ------------------------------------------------------------ 튜토리얼·이름 규칙
  function batchim(word) {
    if (!word) return -1;
    const c = word.charCodeAt(word.length - 1);
    if (c >= 0xAC00 && c <= 0xD7A3) return (c - 0xAC00) % 28 ? 1 : 0;
    if (c >= 48 && c <= 57) return [1, 1, 0, 1, 0, 0, 1, 1, 1, 0][c - 48];
    return -1;
  }
  function josa(word, kind) {
    if (!kind) return '';
    const h = batchim(word);
    if (kind === '이에요') return h === 1 ? '이에요' : h === 0 ? '예요' : '(이)에요';
    if (kind.length !== 2) return kind;
    return h === 1 ? kind[0] : h === 0 ? kind[1] : `${kind[0]}(${kind[1]})`;
  }
  const Tutorial = {
    readyStep(data, sim) {
      const s = data.tutorial.steps[sim.tutorial_step];
      return !sim.tutorial_skipped && s && (s.trigger || []).every(c => sim.conditionMet(c)) ? s : null;
    },
    hint(data, sim) {
      const s = data.tutorial.steps[sim.tutorial_step - 1];
      return !sim.tutorial_skipped && s ? s.hint || '' : '';
    },
    format: (text, name) => text.replace(/\{name(?::([^}]+))?\}/g, (_, k) => name + josa(name, k)),
    lines(data, lines, name) {
      return lines.map(l => {
        const r = data.residents.find(x => x.id === l.speaker);
        return { id: l.speaker, name: l.speaker === 'narration' ? '' : l.speaker === 'protagonist' ? name : r ? r.name.ko : l.speaker, text: Tutorial.format(l.text, name) };
      });
    }
  };
  function validateName(rules, raw) {
    const m = rules.error_messages_ko, name = raw.trim(), n = [...name].length;
    if (!n) return m.required;
    if (n > rules.max_length) return m.too_long;
    return new RegExp(rules.allowed_pattern.replace('\\A', '^').replace('\\z', '$'), 'u').test(name) ? '' : m.invalid_characters;
  }

  const api = { GameData, VillageSim, Tutorial, validateName, josa, sum };
  if (typeof module !== 'undefined' && module.exports) module.exports = api; else root.GD = api;
})(this);
