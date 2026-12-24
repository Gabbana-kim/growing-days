// 원본 수치 그대로, 쉬지 않고 지켜보며 바로바로 짓는 플레이어의 진행 속도 측정.
// 실행: node tests/web/pacing.js [upgrade|noupgrade]
const { data, newSim } = require('./load.js');
const mode = process.argv[2] || 'upgrade', s = newSim();
const fmt = ms => { const m = Math.round(ms / 6000) / 10; return m < 60 ? m + '분' : Math.floor(m / 60) + '시간 ' + Math.round(m % 60) + '분'; };
const order = data.order.filter(id => !['bakery','house','warehouse'].includes(id));
let last = 0, gaps = [], actions = 0;
const log = t => { actions++; gaps.push([s.sim_time_ms - last, t]); console.log(`${fmt(s.sim_time_ms).padStart(10)}  (대기 ${fmt(s.sim_time_ms - last)})  ${t}`); last = s.sim_time_ms; };
while (s.sim_time_ms < 48 * 36e5) {
  const next = order.find(id => !s.find(id));
  if (next && !s.buildCheck(next)) { s.build(next); log(data.bname(next) + ' 건설'); continue; }
  if (mode === 'upgrade') {
    // 지금 체인의 병목(생산 시간이 가장 긴 가게)만 올리되 다음 건설비는 남긴다
    const b = ['bakery','cafe','flower_shop'].map(i => s.find(i)).find(x => x && !s.upgradeCheck(x) && s.gold - s.upgradeCost(x) >= (next ? s.buildCost(next) * (next === 'wheat_farm' || next === 'flour_mill' ? 1 : 0) : 0) && s.find('flour_mill'));
    if (b) { s.upgrade(b); log(data.bname(b.building_id) + ' Lv' + b.level); continue; }
  }
  if (!next) break;
  s.advance(1000);
}
console.log(`\n[${mode}] 잡화점까지 ${fmt(s.sim_time_ms)}, 누른 행동 ${actions}번, 가장 긴 기다림: ${gaps.sort((a, b) => b[0] - a[0]).slice(0, 3).map(g => fmt(g[0]) + '(' + g[1] + ')').join(', ')}`);
const g = s.gold; s.advance(36e5); console.log('잡화점 완성 뒤 시간당 순수익 ' + (s.gold - g) + 'G');
