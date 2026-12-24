// 웹판 시뮬레이션이 원본(tests/run_tests.gd)과 같은 규칙인지 확인. 실행: node tests/web/run_tests.js
const { GD, data, newSim } = require('./load.js');
const { VillageSim, Tutorial, validateName } = GD;
let pass = 0, fail = 0;
const ck = (n, ok, d) => { ok ? pass++ : fail++; console.log(ok ? '  [통과]' : '  [실패]', n, ok ? '' : '→ ' + JSON.stringify(d)); };
const force = (s, id) => { s.unlocked[id] = true; s.gold += s.buildCost(id); const r = s.build(id); if (r) throw Error(r); return s.find(id); };
const empty = () => { const s = newSim(); s.buildings = []; return s; };
const chain = () => { const s = newSim(); force(s, 'wheat_farm'); force(s, 'flour_mill'); return s; };
let s, b, m, g;
s = empty(); b = force(s, 'wheat_farm'); s.advance(10000); ck('밀 10초 → 1', b.output.wheat === 1, b);
s = empty(); b = force(s, 'flour_mill'); b.input.wheat = 1; s.advance(10000); ck('밀 1 → 밀가루 1', !b.input.wheat && b.output.flour === 1, b);
// 원본 테스트처럼 이미 예약된 첫 식빵(15초)부터 확인
s = newSim(); b = s.find('bakery'); b.input = { flour: 1 }; s.advance(15000); ck('15초 → 식빵 1, 판매 시작', s.stat('produced','bakery','bread') === 1 && b.sale_job, b);
g = s.gold; s.advance(5000); ck('5초 → +10G', s.gold - g === 10, s.gold);
s = empty(); b = force(s, 'wheat_farm'); s.advance(700000); ck('출력 포화 60/60', b.output.wheat === 60 && b.state === 'OUTPUT_FULL', b);
g = s.gold; s.advance(3 * 864e5); ck('3일 뒤 재고·골드 동일', b.output.wheat === 60 && s.gold === g);
m = force(s, 'flour_mill'); ck('제분소 설치 시 생산 재개', b.output.wheat < 60 && b.job && m.input.wheat > 0, b);
s = empty(); b = force(s, 'wheat_farm'); m = force(s, 'flour_mill'); b.output = { wheat: 8 }; m.input = { wheat: 29 }; s._logistics(); ck('29/30 → 1개만 운송', b.output.wheat === 7 && m.input.wheat === 30);
s = empty(); b = force(s, 'flour_mill'); b.input.wheat = 1; s.advance(5000); let t = new VillageSim(data); t.fromDict(JSON.parse(JSON.stringify(s.toDict())));
ck('저장 복구: 남은 5초', t.find('flour_mill').job.remaining_ms === 5000); t.advance(5000); ck('저장 복구: 5초 뒤 완료', t.find('flour_mill').output.flour === 1 && !t.findNegative());
let a = chain(), c = chain(); for (let i = 0; i < 3600; i++) a.advance(1000); c.advance(3600000); ck('1초씩 1시간 = 한 번에 1시간', JSON.stringify(a.toDict()) === JSON.stringify(c.toDict()), [a.gold, c.gold]);
s = chain(); s.last_processed_utc = 1000; let r = s.catchUp(1000 + 86400); ck('12시간 상한', r.credited_sec === 43200 && r.gold_delta > 0, r);
g = s.gold; r = s.catchUp(1000 + 86400); ck('재정산 중복 없음', r.credited_sec === 0 && s.gold === g);
r = s.catchUp(100); ck('시각 역행: 경과 0, 기준 유지', r.credited_sec === 0 && s.last_processed_utc === 87400);
s = empty(); b = force(s, 'cafe'); b.input = { coffee_beans: 5 }; s.advance(60000); ck('우유 없음 → 아메리카노만', s.stat('produced','cafe','americano') > 0 && !s.stat('produced','cafe','latte'));
b.input.milk = 2; s.advance(120000); ck('우유 공급 → 라테', s.stat('produced','cafe','latte') > 0);
s = empty(); b = force(s, 'general_store'); s.gold = 0; b.job = null; b.output = { wooden_box: 3 }; s.advance(0); ck('잡화점 골드 부족 정지', b.state === 'NO_GOLD' && !b.job, b.state);
s.advance(5000); ck('잡화점 기존 재고 판매', s.stat('sold','general_store','wooden_box') >= 1 && s.gold >= 0);
s = newSim(); ck('밀밭 잠김', !s.unlocked.wheat_farm); ck('주민 1', s.population() === 1); s.advance(20000); ck('20초 뒤 밀밭 해금', s.unlocked.wheat_farm); ck('밀밭 건설', s.build('wheat_farm') === ''); ck('주민 2', s.population() === 2);
s.advance(10000); ck('제분소 해금·건설', s.build('flour_mill') === ''); ck('창고 해금', s.unlocked.warehouse); ck('주택은 잠김(원본 규칙)', !s.unlocked.house);
g = s.gold; s.advance(600000); ck('10분: 분당 ≤ 40G', s.gold > g && (s.gold - g) / 10 <= 40 && !s.findNegative(), s.gold - g);
s = newSim(); b = s.find('bakery'); ck('업그레이드 비용 300', s.upgradeCost(b) === 300); ck('Lv2, 용량 45', s.upgrade(b) === '' && s.inCap(b) === 45 && s.outCap(b) === 45); ck('2→3 = 600', s.upgradeCost(b) === 600);
s.advance(20000); ck('다음 생산 12초', b.job.total_ms === 12000, b.job); s.advance(7000); ck('판매는 5초 유지', b.sale_job.total_ms === 5000); s.gold = 0; ck('골드 부족 거절', s.upgrade(b) === '골드가 부족해요');
s = newSim(); ck('잠긴 시설 거절', s.build('flour_mill') === '아직 잠겨 있어요'); s.unlocked.wheat_farm = true; s.gold = 100; ck('골드 부족', s.build('wheat_farm') === '골드가 부족해요' && s.gold === 100); s.gold = 1000; s.build('wheat_farm'); ck('중복 설치 거절', s.build('wheat_farm') === '빈 부지가 없어요');
for (const [x, k] of [['보리',''],['  고양이  ',''],['Kim 2',''],['','required'],['   ','required'],['가나다라마바사아자차카타파','too_long'],['가나다라마바사아자차카타',''],['a  b','invalid_characters'],['빵!','invalid_characters'],['빵😀','invalid_characters']])
  ck('이름 "' + x + '"', validateName(data.nameRules, x) === (k ? data.nameRules.error_messages_ko[k] : ''));
for (const [x, n, w] of [['{name:은는} 왔다','보리','보리는 왔다'],['{name:은는} 왔다','곰','곰은 왔다'],['{name:이가}','토담','토담이'],['저는 {name:이에요}.','보리','저는 보리예요.'],['{name:은는}','Kim','Kim은(는)'],['{name:이가}','고양이3','고양이3이'],['안녕 {name}!','냥','안녕 냥!']])
  ck('조사 ' + w, Tutorial.format(x, n) === w, Tutorial.format(x, n));
s = newSim(); ck('튜토리얼 시작', Tutorial.readyStep(data, s).id === 'todam_welcome'); s.tutorial_step++; ck('판매 전 대기', !Tutorial.readyStep(data, s) && Tutorial.hint(data, s)); s.advance(20000); ck('첫 판매 안내', Tutorial.readyStep(data, s).id === 'first_sale'); s.tutorial_step++; s.build('wheat_farm'); ck('황보리 등장', Tutorial.readyStep(data, s).id === 'farm_built');
// 알려진 문제 재현: 시작하자마자 빵집만 Lv3 으로 올리면 하루가 지나도 제분소를 못 짓는다 (웹판은 WEB.reserve 로 막음)
s = newSim(); b = s.find('bakery'); s.upgrade(b); s.upgrade(b); for (let i = 0; i < 1440; i++) { s.advance(60000); s.build('wheat_farm'); s.build('flour_mill'); }
ck('원본 규칙의 진행 불가 함정 재현', b.level === 3 && !s.find('flour_mill') && s.gold < 300, s.gold); console.log('    하루 뒤 골드', s.gold);
console.log(`=== 통과 ${pass} / 실패 ${fail} ===`); process.exit(fail ? 1 : 0);
