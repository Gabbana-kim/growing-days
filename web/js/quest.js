// 퀘스트·가방 — data/quest.json 을 실행한다. 경제 시뮬레이션(sim.js)과 따로 저장하고, 생산 누적량의 변화만 읽는다.
(function (root) {
  'use strict';
  const add = (o, k, n) => { o[k] = (o[k] || 0) + n; if (o[k] <= 0) delete o[k]; };
  class Quests {
    /** cfg.rare: [{ building_id, from, item_id, chance }] — 확률은 원본 미정이라 WEB 설정에서 받는다. */
    constructor(defs, cfg, rand) { this.defs = defs; this.cfg = cfg; this.rand = rand || Math.random; }
    /** saved 가 없으면(새 게임·옛 저장) 지금까지의 생산량은 희귀 아이템 추첨에서 뺀다. */
    load(saved, sim) {
      this.s = Object.assign({ done: [], bag: {}, got: {}, seen: null, planted: 0, sown: 0, recruited: [] }, saved && JSON.parse(JSON.stringify(saved)));
      if (!this.s.seen) { this.s.seen = {}; for (const r of this.cfg.rare) this.s.seen[r.from] = sim.stat('produced', r.building_id, r.from); }
      return this;
    }
    toDict() { return JSON.parse(JSON.stringify(this.s)); }
    isDone(q) { return this.s.done.includes(q.quest_id); }
    ready(q) { return !this.isDone(q) && q.prerequisite_quest_ids.every(id => this.s.done.includes(id)); }
    active() { return this.defs.find(q => !q.hidden && this.ready(q)) || null; }
    met(c, sim) {
      const need = c.count || 1;
      if (c.type === 'item_planted') return this.s.planted >= need;
      if (c.type === 'item_harvested' || c.type === 'item_produced') return (this.cfg.rare.some(r => r.item_id === c.item_id) ? this.s.got[c.item_id] || 0 : sim.stat('produced', c.building_id, c.item_id)) >= need;
      return sim.conditionMet(c);
    }
    canSow(sim) { return !!sim.find('wheat_farm') && (this.s.bag.wheat_seed || 0) > 0; }
    /** 씨앗 1개를 심는다. 다음 수확 때 밀 1개가 가방에 더 들어온다. */
    sow(sim) { if (!this.canSow(sim)) return false; add(this.s.bag, 'wheat_seed', -1); this.s.planted++; this.s.sown++; return true; }
    /** 생산량 변화 반영 → 달성 검사 → 보상 → 가방 재료 운송. 새로 일어난 일을 돌려준다. */
    update(sim) {
      const ev = { rare: {}, quests: [] };
      for (const r of this.cfg.rare) {
        const now = sim.stat('produced', r.building_id, r.from), n = now - (this.s.seen[r.from] || 0); this.s.seen[r.from] = now;
        if (r.from === 'wheat' && n > 0) { const m = Math.min(n, this.s.sown); if (m) { this.s.sown -= m; add(this.s.bag, 'wheat', m); } }
        for (let i = 0; i < n; i++) if (this.rand() < r.chance) { add(this.s.bag, r.item_id, 1); add(this.s.got, r.item_id, 1); add(ev.rare, r.item_id, 1); }
      }
      for (let again = true; again;) {
        again = false;
        for (const q of this.defs) if (this.ready(q) && q.completion_condition.all_of.every(c => this.met(c, sim))) {
          this.s.done.push(q.quest_id); ev.quests.push(q); again = true;
          for (const w of q.rewards) { if (w.type === 'item') add(this.s.bag, w.item_id, w.count); else if (w.type === 'recruit_resident' && !this.s.recruited.includes(w.resident_id)) this.s.recruited.push(w.resident_id); }
        }
      }
      for (const [item, to] of Object.entries(this.cfg.deliver)) {
        const b = sim.find(to), n = b ? Math.min(this.s.bag[item] || 0, sim.inFree(b, item)) : 0;
        if (n > 0) { add(this.s.bag, item, -n); add(b.input, item, n); }
      }
      return ev;
    }
  }
  if (typeof module !== 'undefined' && module.exports) module.exports = Quests; else root.Quests = Quests;
})(this);
