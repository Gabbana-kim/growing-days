// 웹 테스트판에서만 쓰는 임시 값. 원본(data/*.json)에 아직 정해지지 않은 부분을 여기서 채운다.
var WEB = {
  // 마을 레벨: 기획서의 '누적 골드' 제안을 따른 임시 기준(누적 판매액). 원본은 항상 Lv1 이라 주민 주택을 지을 수 없다.
  villageLevelGold: [0, 1000, 4000, 10000, 20000],
  // 실제 시트 배열은 [정면, 왼쪽 / 오른쪽, 뒤]. residents.json 의 direction_cells 와 다르다.
  cells: { down: [0, 0], left: [1, 0], right: [0, 1], up: [1, 1] },
  // 진행 불가 방지: 밀밭·제분소를 짓기 전에는 그 건설비를 남겨 두게 한다. (원본에는 없는 보호 장치, 경제 설계서 7.1 의 제안)
  mustBuild: ['wheat_farm', 'flour_mill'],
  // 꾸미기: w,h = 화면 크기(px), t = 차지하는 칸. 가격은 경제 설계서 7.3 예시 + 임시값.
  decos: [
    { id: 'deco_bush_small', name: '작은 수풀', price: 30, w: 32, t: [1, 1] },
    { id: 'deco_bush_flower', name: '꽃 수풀', price: 30, w: 34, t: [1, 1] },
    { id: 'deco_flowerpot', name: '화분', price: 30, w: 24, t: [1, 1] },
    { id: 'deco_wood_fence', name: '울타리', price: 20, w: 32, t: [1, 1] },
    { id: 'deco_bush_large', name: '큰 수풀', price: 60, w: 64, t: [2, 1] },
    { id: 'deco_flowerbed', name: '꽃밭 화단', price: 60, w: 62, t: [2, 2] },
    { id: 'deco_streetlamp', name: '가로등', price: 80, w: 18, t: [1, 1] },
    { id: 'deco_bench', name: '벤치', price: 100, w: 62, t: [2, 1] },
    { id: 'deco_tree', name: '나무', price: 150, w: 64, t: [1, 1] },
    { id: 'deco_cherry_tree', name: '벚꽃나무', price: 250, w: 96, t: [2, 2] }
  ],
  noDeco: { village: [[2, 0, 5, 27]] },   // 개울
  // 전용 그림이 아직 없는 시설의 임시 표현
  standIn: {
    coffee_farm: { field: '🫘' }, flower_farm: { field: '🌷🌹' }, ranch: { ranch: '🐄🐔' },
    coffee_roastery: { base: 'warehouse', tone: 'saturate(.55) brightness(.8)', sign: '🔥' },
    flower_shop: { base: 'house', tone: 'hue-rotate(-28deg) saturate(.75) brightness(1.08)', sign: '💐' },
    general_store: { base: 'cafe', tone: 'hue-rotate(-62deg) saturate(.8)', sign: '📦' }
  },
  emoji: { coffee_cherry: '🍒', coffee_beans: '🫘', milk: '🥛', egg: '🥚', americano: '☕', latte: '🥤', tulip: '🌷', rose: '🌹', bouquet: '💐', wooden_box: '📦' },
  zoneName: { village: '마을', production: '새 터' },
  music: ['Bakery_Morning_in_Sun-Drenched_Fields', 'Cottage_Lullaby', 'Baking_Bread_and_Harvest_Gold', 'Lanterns_in_the_Valley', 'Pixel_Crafting', 'Pixel_Sandbox']
};
WEB.salesGold = sim => { let g = 0; for (const per of Object.values(sim.stats.sold)) for (const k in per) g += per[k] * ((sim.data.items[k].sale || {}).unit_price_gold || 0); return g; };
WEB.villageLevel = sim => { const g = WEB.salesGold(sim); return WEB.villageLevelGold.filter(x => g >= x).length; };
WEB.reserve = (sim, cost) => { const need = WEB.mustBuild.filter(id => !sim.find(id)).reduce((a, id) => a + sim.buildCost(id), 0); return need && sim.gold - cost < need ? `밀밭·제분소 지을 ${need}G는 남겨 두세요` : ''; };
