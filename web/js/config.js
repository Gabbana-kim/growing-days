// 웹 테스트판에서만 쓰는 임시 값. 원본(data/*.json)에 아직 정해지지 않은 부분을 여기서 채운다.
var WEB = {
  // 마을 레벨: 기획서의 '누적 골드' 제안을 따른 임시 기준(누적 판매액). 원본은 항상 Lv1 이라 주민 주택을 지을 수 없다.
  villageLevelGold: [0, 1000, 4000, 10000, 20000],
  // 걷기 시트(64px × 4프레임)의 줄 순서. 1번 칸이 서 있는 자세.
  walkRow: { down: 0, right: 1, left: 2, up: 3 },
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
  noDeco: { village: [[2, 0, 5, 27]], production: [[46, 0, 6, 29]], cultivation: [[1, 3, 5, 26], [3, 20, 5, 8], [5, 2, 34, 3]] },   // 개울
  // 전용 그림이 아직 없는 시설의 임시 표현
  standIn: {
    coffee_farm: { field: '🫘' }, flower_farm: { field: '🌷🌹' },
    coffee_roastery: { base: 'warehouse', tone: 'saturate(.55) brightness(.8)', sign: '🔥' },
    general_store: { base: 'cafe', tone: 'hue-rotate(-62deg) saturate(.8)', sign: '📦' }
  },
  emoji: { coffee_cherry: '🍒', coffee_beans: '🫘', milk: '🥛', egg: '🥚', americano: '☕', latte: '🥤', tulip: '🌷', rose: '🌹', bouquet: '💐', wooden_box: '📦' },
  // 퀘스트(data/quest.json)에 필요하지만 items.json 에 아직 없는 아이템
  items: {
    wheat_seed: { item_id: 'wheat_seed', name_ko: '밀 씨앗', icon_path: 'web', sale: null },
    golden_wheat: { item_id: 'golden_wheat', name_ko: '황금 밀', icon_path: 'web', sale: null },
    premium_flour: { item_id: 'premium_flour', name_ko: '우수한 밀가루', icon_path: 'web', sale: null, web_icon: 'item_flour_quality' }
  },
  quest: {
    // 발생 확률은 원본 미정. 1개 생산할 때마다의 임시값 (0.01 = 1%)
    rare: [{ building_id: 'wheat_farm', from: 'wheat', item_id: 'golden_wheat', chance: .01 }, { building_id: 'flour_mill', from: 'flour', item_id: 'premium_flour', chance: .01 }],
    deliver: { wheat: 'flour_mill', flour: 'bakery' }   // 보상으로 받은 재료를 자리가 나는 대로 보낼 시설
  },
  // 구역 3곳(마을·생산시설·재배시설)과 배경 그림에 맞춘 배치. 원본 zones.json 은 옛 2구역이라 웹판에서만 덮어쓴다.
  zones: {
    production: {
      zone: { zone_id: 'production', name_ko: '생산시설', width_tiles: 52, height_tiles: 29, initial_camera_tile: [18, 11], background: { path: 'res://assets/maps/map_production.png', scale: 1 } },
      roads: [[4, 12, 14, 1], [34, 12, 13, 1], [15, 10, 23, 6], [18, 2, 1, 8], [33, 2, 1, 8], [3, 14, 12, 2], [38, 14, 9, 2], [17, 16, 1, 8], [32, 16, 1, 8], [3, 24, 44, 1]]
    },
    cultivation: {
      zone: { zone_id: 'cultivation', name_ko: '재배시설', width_tiles: 52, height_tiles: 29, initial_camera_tile: [18, 13], background: { path: 'res://assets/maps/map_cultivation.png', scale: 1 } },
      roads: [[6, 5, 43, 1], [5, 13, 44, 1], [5, 22, 44, 1], [5, 5, 1, 18], [19, 5, 1, 18], [34, 5, 1, 18], [49, 6, 1, 17]]
    }
  },
  plots: {
    v_flower_shop: { zone_id: 'village', tile_origin: [22, 18], footprint_tiles: [8, 6], interaction_tiles: [[25, 17]] },
    v_general_store: { zone_id: 'village', tile_origin: [36, 18], footprint_tiles: [8, 6], interaction_tiles: [[39, 16]] },
    v_house_b: { zone_id: 'village', tile_origin: [9, 18], footprint_tiles: [7, 6], interaction_tiles: [[12, 17]] },
    p_mill: { zone_id: 'production', tile_origin: [7, 5], footprint_tiles: [8, 6], interaction_tiles: [[11, 12]] },
    p_warehouse: { zone_id: 'production', tile_origin: [22, 3], footprint_tiles: [8, 6], interaction_tiles: [[25, 10]] },
    p_roastery: { zone_id: 'production', tile_origin: [38, 5], footprint_tiles: [8, 6], interaction_tiles: [[41, 12]] },
    p_wheat: { zone_id: 'cultivation', tile_origin: [7, 6], footprint_tiles: [12, 7], interaction_tiles: [[12, 13]] },
    p_coffee_farm: { zone_id: 'cultivation', tile_origin: [21, 6], footprint_tiles: [12, 7], interaction_tiles: [[26, 13]] },
    p_flower_farm: { zone_id: 'cultivation', tile_origin: [36, 6], footprint_tiles: [12, 7], interaction_tiles: [[41, 13]] },
    p_ranch: { zone_id: 'cultivation', tile_origin: [21, 15], footprint_tiles: [12, 7], interaction_tiles: [[26, 22]] }
  },
  zoneName: { village: '마을', production: '생산시설', cultivation: '재배시설' },
  music: ['Bakery_Morning_in_Sun-Drenched_Fields', 'Cottage_Lullaby', 'Baking_Bread_and_Harvest_Gold', 'Lanterns_in_the_Valley', 'Pixel_Crafting', 'Pixel_Sandbox']
};
WEB.patch = raw => {
  const z = raw.zones;
  for (const [id, w] of Object.entries(WEB.zones)) {
    const old = z.zones.find(q => q.zone_id === id);
    if (old) Object.assign(old, w.zone); else z.zones.push(Object.assign({}, w.zone));
    z.terrain[id] = Object.assign({ road_style: 'dirt', water: [] }, z.terrain[id], { roads: w.roads });
  }
  for (const q of z.plots) Object.assign(q, WEB.plots[q.plot_id]);
  for (const s of raw.tutorial.steps) for (const l of s.lines) l.text = l.text.replace('생산 구역에 밀밭', '재배시설에 밀밭');
  for (const id in WEB.items) if (!raw.items.items.some(i => i.item_id === id)) raw.items.items.push(WEB.items[id]);
  return raw;
};
WEB.salesGold = sim => { let g = 0; for (const per of Object.values(sim.stats.sold)) for (const k in per) g += per[k] * ((sim.data.items[k].sale || {}).unit_price_gold || 0); return g; };
WEB.villageLevel = sim => { const g = WEB.salesGold(sim); return WEB.villageLevelGold.filter(x => g >= x).length; };
WEB.reserve = (sim, cost) => { const need = WEB.mustBuild.filter(id => !sim.find(id)).reduce((a, id) => a + sim.buildCost(id), 0); return need && sim.gold - cost < need ? `밀밭·제분소 지을 ${need}G는 남겨 두세요` : ''; };
