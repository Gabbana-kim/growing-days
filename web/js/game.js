// 화면 흐름: 타이틀 → 이름 → 프롤로그 → 게임. 저장·정산·패널·튜토리얼·테스트 기록을 연결한다.
(function () {
  'use strict';
  const { GameData, VillageSim, Tutorial, validateName, sum } = GD;
  const $ = s => document.querySelector(s), data = new GameData(WEB.patch(GD_DATA)), KEY = 'growing_days_web_v1', now = () => Date.now() / 1000, F = n => n.toLocaleString('ko-KR');
  const freshLog = () => ({ play: 0, taps: 0, acts: 0, events: [] });
  let sim, quests, world, decos = [], log = freshLog(), set = { bgm: true, sfx: true, speed: 1 }, running = false, img = {};
  const newSim = () => new VillageSim(data, { villageLevel: WEB.villageLevel });

  // ============================================================ 저장
  const clear = () => { try { localStorage.removeItem(KEY); localStorage.removeItem(KEY + '.bak'); } catch (e) { /* 저장 불가 환경 */ } };
  const newQuests = saved => new Quests(GD_DATA.quest.quests, WEB.quest).load(saved, sim);
  let saveWarned = false;
  function save() {
    try { const old = localStorage.getItem(KEY); if (old) localStorage.setItem(KEY + '.bak', old); localStorage.setItem(KEY, JSON.stringify({ sim: sim.toDict(), quest: quests.toDict(), decos, log, set })); }
    catch (e) { if (!saveWarned) { saveWarned = true; toast('이 브라우저에서는 저장이 되지 않아요', 5); } }
  }
  function load() {
    for (const k of [KEY, KEY + '.bak']) try {
      const d = JSON.parse(localStorage.getItem(k)); if (!d || !d.sim) continue;
      const s = newSim(); s.fromDict(d.sim); sim = s; quests = newQuests(d.quest); decos = (d.decos || []).filter(o => WEB.decos.some(q => q.id === o.id)); log = Object.assign(freshLog(), d.log); Object.assign(set, d.set); return true;
    } catch (e) { /* 다음 후보 시도 */ }
    return false;
  }
  const dur = s => s < 60 ? Math.floor(s) + '초' : s < 3600 ? Math.floor(s / 60) + '분 ' + Math.floor(s % 60) + '초' : Math.floor(s / 3600) + '시간 ' + Math.floor(s / 60 % 60) + '분';
  const mark = (text, act) => { log.events.push({ text, play: Math.round(log.play), sim: Math.round(sim.sim_time_ms / 1000), speed: set.speed }); if (act) log.acts++; };

  // ============================================================ 소리
  let ac; const bgm = new Audio(); let track = 0; bgm.volume = .35;
  const playTrack = () => { bgm.src = `assets/music/${WEB.music[track]}.m4a`; bgm.play().catch(() => {}); };
  bgm.addEventListener('ended', () => { track = (track + 1) % WEB.music.length; playTrack(); });
  const music = () => { if (!set.bgm) bgm.pause(); else if (bgm.src) bgm.play().catch(() => {}); else playTrack(); };
  function beep(notes, vol) {
    if (!set.sfx) return;
    try { ac = ac || new (window.AudioContext || window.webkitAudioContext)(); ac.resume();
      notes.forEach((f, i) => { const o = ac.createOscillator(), g = ac.createGain(), t = ac.currentTime + i * .08; o.type = 'triangle'; o.frequency.value = f; g.gain.setValueAtTime(vol || .08, t); g.gain.exponentialRampToValueAtTime(.0001, t + .22); o.connect(g).connect(ac.destination); o.start(t); o.stop(t + .24); }); } catch (e) { /* 소리 없이 진행 */ }
  }
  const sfx = { tap: () => beep([660], .04), coin: () => beep([988, 1319], .03), build: () => beep([392, 523, 659, 784]), up: () => beep([523, 784, 1047]), no: () => beep([220], .05) };

  // ============================================================ 알림·HUD
  let toastT = 0;
  function toast(t, sec) { $('#toast').textContent = t; toastT = sec || 2.5; }
  function goal() {
    const q = quests.active(); if (q && quests.canSow(sim) && q.completion_condition.all_of.some(c => c.type === 'item_planted')) return world.zone === 'cultivation' ? '밀밭을 눌러 씨앗을 심어 보세요' : '[지도] → 재배시설에서 씨앗 심기';
    const h = Tutorial.hint(data, sim); if (h) return h;
    const id = data.order.find(i => !data.buildings[i].optional && !sim.find(i)); if (!id) return '';
    if (sim.unlocked[id]) { const need = sim.buildCost(id) - sim.gold; return need > 0 ? `${data.bname(id)}까지 ${F(need)}G 남았어요` : `[건설] → ${data.bname(id)} 짓기`; }
    const c = sim.unlockInfo(id).find(q => !q.done); return c ? `다음 ${data.bname(id)}: ${c.text} (${c.cur}/${c.need})` : '';
  }
  const setText = (el, t) => { if (el.textContent !== t) el.textContent = t; };
  function hud() {
    setText($('#h-gold'), F(sim.gold)); setText($('#h-level'), '마을 Lv ' + sim.villageLevel()); setText($('#h-pop'), '주민 ' + sim.population());
    const g = goal(); setText($('#hint'), g && '▶ ' + g);
    document.querySelectorAll('[data-speed]').forEach(b => b.classList.toggle('on', +b.dataset.speed === set.speed));
  }

  // ============================================================ 패널 (본문은 계속 갱신, 버튼은 제자리에서 글자만 갱신)
  const panel = $('#panel'), pBody = panel.querySelector('.body'), pAct = panel.querySelector('.actions'); let bodyFn = null, acts = [];
  function open(title, body, actions, cls) {
    panel.querySelector('h2').textContent = title; bodyFn = body; acts = []; pAct.innerHTML = ''; pAct.className = 'actions ' + (cls || ''); pBody.dataset.h = '';
    for (const a of actions || []) { const el = document.createElement('button'); if (a.cls) el.className = a.cls; el.onclick = a.go; pAct.append(el); acts.push(Object.assign({ el, h: '' }, a)); }
    pAct.hidden = !acts.length; panel.hidden = false; pBody.scrollTop = pAct.scrollTop = 0; refresh();
  }
  function close() { panel.hidden = true; bodyFn = null; acts = []; }
  let lastBody = '';
  function refresh() {
    if (!bodyFn) return;
    const h = bodyFn(); if (h !== lastBody || !pBody.innerHTML) pBody.innerHTML = lastBody = h;
    for (const a of acts) { const t = typeof a.text === 'function' ? a.text() : a.text; if (t !== a.h) a.el.innerHTML = a.h = t; const why = a.check ? a.check() : ''; a.el.disabled = !!why; a.el.title = why; if (a.cls === 'card') a.el.classList.toggle('can', !!a.check && !why); }
  }
  const icon = k => data.items[k] && data.items[k].icon_path ? `<img src="assets/${data.items[k].web_icon || 'item_' + k}.png" alt="">` : `<span>${WEB.emoji[k] || '📦'}</span>`;
  const items = d => Object.keys(d).length ? `<div class="stock">${Object.entries(d).map(([k, n]) => `<div class="item">${icon(k)}${data.iname(k)} ${F(n)}</div>`).join('')}</div>` : '<span class="sub">비어 있음</span>';
  function thumb(id, lv) {
    if (img[`${id}_lv0${lv}.png`]) return `<div class="thumb"><img src="assets/${id}_lv0${lv}.png" alt=""></div>`;
    const s = WEB.standIn[id] || {}; return `<div class="thumb">${[...(s.field || s.ranch || s.sign || '🏠')][0]}</div>`;
  }
  function recipe(r, lv) {
    const li = o => Object.entries(o).map(([k, n]) => `${data.iname(k)} ${n}`);
    const a = li(r.inputs), b = li(r.outputs); if (r.cost_gold) a.push(r.cost_gold + 'G'); if (r.gold_reward) b.push(r.gold_reward + 'G');
    const s = r.duration_ms / 1000 * (r.slot === 'sale' ? 1 : data.levelEffect(lv).time_multiplier);
    return `${a.join(' + ') || '시간'} → ${b.join(' + ')} · ${Math.round(s * 10) / 10}초`;
  }
  const recipes = id => [...(data.prod[id] || []), ...(data.sale[id] || [])];
  const STATE = { IDLE: '운영 중', PRODUCING: '생산 중', NO_INPUT: '재료 부족 — 공급을 기다리는 중', OUTPUT_FULL: '저장 공간 부족 — 판매·운송되면 다시 생산', NO_GOLD: '골드 부족 — 도매 입고 대기' };
  const NOTE = { warehouse: '창고 보관 기능은 원본에도 아직 없어서, 지금은 외형만 생겨요.', house: '주택 효과(새 주민)는 원본에도 아직 없어서, 지금은 외형만 생겨요.' };

  function showBuilding(iid) {
    const b = sim.instance(iid), id = b.building_id;
    open(data.bname(id), () => {
      const who = sim.residents().filter(e => e.instance === b).map(e => e.resident.name.ko).join(', ');
      const bar = (j, c) => { const p = Math.floor((1 - j.remaining_ms / j.total_ms) * 100); return `<p>${c ? '판매' : '생산'} 중 · ${recipe(data.recipes[j.recipe_id], b.level)}</p><div class="meter ${c}"><i style="width:${p}%"></i></div>`; };
      let h = `<div class="head">${thumb(id, b.level)}<div><p><b>Lv${b.level}</b> · ${STATE[b.state]}</p>${who ? `<p>담당: ${who}</p>` : ''}${NOTE[id] ? `<p class="sub">${NOTE[id]}</p>` : ''}${WEB.standIn[id] ? '<p class="sub">전용 그림이 아직 없어 임시 그림을 썼어요.</p>' : ''}</div></div>`;
      if (b.job) h += bar(b.job, ''); if (b.sale_job) h += bar(b.sale_job, 'sale');
      if (sim.inCap(b)) h += `<p>들어온 재료 ${sum(b.input)}/${sim.inCap(b)}</p>${items(b.input)}`;
      if (sim.outCap(b)) h += `<p>만든 물건 ${sum(b.output)}/${sim.outCap(b)}</p>${items(b.output)}`;
      return h;
    }, [{ text: () => { const c = sim.upgradeCost(b); return c < 0 || b.level >= sim.maxLevel(b) ? '최대 레벨' : `업그레이드 Lv${b.level} → Lv${b.level + 1} (${F(c)}G)${!sim.upgradeCheck(b) && WEB.reserve(sim, c) ? `<br><small>${WEB.reserve(sim, c)}</small>` : ''}`; }, check: () => sim.upgradeCheck(b) || WEB.reserve(sim, sim.upgradeCost(b)),
      go: () => { const e = sim.upgrade(b); if (e) return toast(e); sfx.up(); world.born[iid] = world.t - 1.3; mark(`${data.bname(id)} Lv${b.level}`, true); save(); hud(); refresh(); toast('업그레이드 완료!'); } },
    ...(id === 'wheat_farm' ? [{ text: () => `밀 씨앗 심기 (보유 ${quests.s.bag.wheat_seed || 0}개)<br><small>다음 수확 때 밀 +1</small>`, check: () => quests.canSow(sim) ? '' : '씨앗이 없어요',
      go: () => { if (!quests.sow(sim)) return; sfx.build(); mark('밀 씨앗 심기', true); toast('씨앗을 심었어요', 1.2); questTick(); save(); hud(); refresh(); } }] : [])]);
  }
  function doBuild(id) {
    const e = sim.build(id); if (e) { sfx.no(); return toast(e); }
    const b = sim.buildings[sim.buildings.length - 1]; sfx.build(); mark(data.bname(id) + ' 건설', true); save(); close(); goZone(b.zone_id);
    world.born[b.instance_id] = world.t; const bx = world.box(b); world.focus(bx.x, bx.y - bx.h / 2); toast(data.bname(id) + ' 건설 완료!'); hud();
  }
  const condText = id => sim.unlockInfo(id).map(c => `${c.done ? '✔ ' : ''}${c.text} (${F(c.cur)}/${F(c.need)})`).join(', ');
  function showPlot(pid) {
    const id = data.plot(pid).allowed_building_id;
    open('빈 부지 · ' + data.bname(id), () => `<div class="head">${thumb(id, 1)}<div>${sim.unlocked[id] ? `<p>${recipes(id).map(r => recipe(r, 1)).join('<br>') || NOTE[id] || ''}</p>` : `<p><b>아직 잠겨 있어요.</b></p><p>${condText(id)}</p>`}</div></div>`,
      [{ text: () => sim.unlocked[id] ? `건설 (${F(sim.buildCost(id))}G)` : '잠겨 있어요', check: () => sim.buildCheck(id), go: () => doBuild(id) }]);
  }
  function showBuild() {
    const list = data.order.filter(id => sim.buildCheck(id) !== '빈 부지가 없어요'), rank = id => sim.unlocked[id] ? 0 : 1;
    open('건설', () => list.length ? `<p>보유 골드 <b>${F(sim.gold)}G</b></p>` : '<p>모든 시설을 지었어요!</p>', list.sort((a, b) => rank(a) - rank(b)).map(id => ({ cls: 'card', check: () => sim.buildCheck(id), go: () => doBuild(id),
      text: () => `${thumb(id, 1)}<div class="grow">${data.bname(id)}<div class="sub">${sim.unlocked[id] ? recipes(id).slice(0, 1).map(r => recipe(r, 1)).join('') || '선택 시설' : condText(id)}</div></div><div class="price">${sim.unlocked[id] ? F(sim.buildCost(id)) + 'G' : '🔒'}</div>` })));
  }
  function showTrade() {
    open('거래 · 창고', () => `<p>누적 판매액 <b>${F(WEB.salesGold(sim))}G</b></p><p>판매한 상품</p>${items(sim.totals('sold'))}<table><tr><th>시설</th><th>지금 재고</th></tr>${sim.buildings.map(b => { const s = Object.assign({}, b.input); for (const k in b.output) s[k] = (s[k] || 0) + b.output[k]; return `<tr><td>${data.bname(b.building_id)}</td><td>${Object.entries(s).map(([k, n]) => data.iname(k) + ' ' + n).join(', ') || '-'}</td></tr>`; }).join('')}</table>`);
  }
  function showMap() {
    open('지도', () => '<p>어디로 가 볼까요?</p>', Object.values(data.zones).map(z => ({ cls: 'card zone', go: () => { close(); goZone(z.zone_id); },
      text: () => {
        const id = z.zone_id, bs = sim.buildings.filter(b => b.zone_id === id), bad = bs.filter(b => ['NO_INPUT', 'OUTPUT_FULL', 'NO_GOLD'].includes(b.state)).length, names = [...new Set(data.plots.filter(p => p.zone_id === id).map(p => data.bname(p.allowed_building_id)))];
        return `<div class="thumb"><img src="assets/${z.background.path.split('/').pop().replace('.png', '.jpg')}" alt=""></div><div class="grow">${WEB.zoneName[id]}${id === world.zone ? ' <small>(현재 위치)</small>' : ''}<div class="sub">${names.join(' · ')}</div><div class="sub">지은 시설 ${bs.length}곳${bad ? ` · 확인 필요 ${bad}곳` : ''}</div></div>`;
      } })));
  }
  function goZone(z) { if (world.zone === z) return; if (world.placing) endPlace(); world.zone = z; world.clamp(); toast('— ' + WEB.zoneName[z] + ' —', 1.5); }

  // ---- 꾸미기
  function showDeco() {
    open('꾸미기', () => `<p>보유 골드 <b>${F(sim.gold)}G</b> <span class="sub">가격은 임시값이고, 치우면 전액 돌려받아요.</span></p>`, WEB.decos.map(d => ({ cls: 'card', check: () => sim.gold < d.price ? '골드가 부족해요' : WEB.reserve(sim, d.price), go: () => startPlace(d), text: `<div class="thumb"><img src="assets/${d.id}.png" alt=""></div><div>${d.name}</div><div class="price">${d.price}G</div>` })), 'grid');
  }
  function startPlace(d) {
    close(); const c = world.cam[world.zone], cx = Math.floor(c.x / 32), cy = Math.floor(c.y / 32); let at = [cx, cy];
    search: for (let r = 0; r < 14; r++) for (let x = -r; x <= r; x++) for (let y = -r; y <= r; y++) if (world.decoOk(decos, d.id, cx + x, cy + y, world.zone)) { at = [cx + x, cy + y]; break search; }
    world.placing = { id: d.id, zone: world.zone, x: at[0], y: at[1] }; $('#test').hidden = $('#menu').hidden = true;
    const el = $('#placing'); el.hidden = false; el.innerHTML = `<span>놓을 곳을 누르세요</span><button>놓기</button><button>그만하기</button>`;
    const [ok, no] = el.querySelectorAll('button'); no.onclick = endPlace;
    ok.onclick = () => {
      const o = world.placing; if (!world.decoOk(decos, o.id, o.x, o.y, o.zone)) { sfx.no(); return toast('여기에는 놓을 수 없어요'); }
      const poor = sim.gold < d.price ? '골드가 부족해요' : WEB.reserve(sim, d.price); if (poor) return toast(poor);
      sim.gold -= d.price; decos.push(Object.assign({}, o)); sfx.build(); mark(d.name + ' 놓기', true); save(); hud(); toast(`${d.name}을(를) 놓았어요`, 1.2);
      for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) if (world.decoOk(decos, o.id, o.x + dx * d.t[0], o.y + dy * d.t[1], o.zone)) { o.x += dx * d.t[0]; o.y += dy * d.t[1]; break; }
    };
  }
  function endPlace() { world.placing = null; $('#placing').hidden = true; $('#test').hidden = $('#menu').hidden = false; }
  function showDecoItem(i) {
    const o = decos[i], d = WEB.decos.find(q => q.id === o.id);
    open(d.name, () => `<div class="head"><div class="thumb"><img src="assets/${d.id}.png" alt=""></div><p>마을을 예쁘게 해 주는 장식이에요.</p></div>`, [{ text: `치우기 (+${d.price}G)`, go: () => { const k = decos.indexOf(o); if (k >= 0) { decos.splice(k, 1); sim.gold += d.price; } save(); hud(); close(); } }]);
  }

  // ---- 퀘스트·가방
  const rewardText = q => q.rewards.map(w => w.type === 'item' ? `${data.iname(w.item_id)} ${w.count}개` : `${data.residents.find(r => r.id === w.resident_id).name.ko} 영입`).join(', ');
  let notice = '';   // 시작 직후 한 번 보여 줄 안내
  function questTick() {
    const ev = quests.update(sim), msg = []; if (notice) { msg.push(notice); notice = ''; } world.regular = quests.s.recruited;
    for (const [k, n] of Object.entries(ev.rare)) {
      const r = WEB.quest.rare.find(q => q.item_id === k); world.rare(sim.find(r.building_id), (data.items[k].web_icon || 'item_' + k) + '.png', `${data.iname(k)} 획득! +${n}`); mark(`${data.iname(k)} ${n}개 획득`);
    }
    for (const q of ev.quests) { msg.push(`${q.hidden ? '히든 ' : ''}퀘스트 완료: ${q.name_ko} (보상: ${rewardText(q)})`); mark('퀘스트 완료: ' + q.name_ko); }
    if (msg.length) { toast(msg.join('\n'), 5); sfx.up(); save(); } else if (Object.keys(ev.rare).length) sfx.coin();
  }
  function showQuest() {
    open('퀘스트 · 가방', () => {
      const a = quests.active(), done = quests.defs.filter(q => quests.isDone(q)), who = quests.s.recruited.map(id => data.residents.find(r => r.id === id).name.ko);
      return `${a ? `<div class="quest"><b>▶ ${a.name_ko}</b><p>${a.description_ko}</p><p class="sub">보상: ${rewardText(a)}</p></div>` : '<p>지금 있는 메인 퀘스트를 모두 끝냈어요!</p>'}
        ${done.map(q => `<div class="quest done">✔ ${q.hidden ? '[히든] ' : ''}${q.name_ko} <span class="sub">${rewardText(q)}</span></div>`).join('')}
        <p>가방</p>${items(quests.s.bag)}${who.length ? `<p>영입한 주민: ★ ${who.join(', ')}</p>` : ''}<p class="sub">밀과 밀가루는 자리가 나면 제분소와 빵집으로 저절로 옮겨져요.</p>`;
    });
  }

  // ---- 설정·기록·복귀
  function showSettings() {
    let armed = false;
    open('설정 · 테스트 도구', () => '<p class="sub">시간 건너뛰기는 원본의 [개발] 버튼과 같은 기능이에요.</p>', [
      { text: () => '음악 ' + (set.bgm ? '켜짐' : '꺼짐'), go: () => { set.bgm = !set.bgm; music(); refresh(); } }, { text: () => '효과음 ' + (set.sfx ? '켜짐' : '꺼짐'), go: () => { set.sfx = !set.sfx; refresh(); } },
      { text: '시간 +10분', go: () => jump(600) }, { text: '시간 +1시간', go: () => jump(3600) },
      { text: () => armed ? '정말 지울까요? 한 번 더 누르면 새 게임' : '새 게임 (모두 지움)', go: () => { if (!armed) { armed = true; return refresh(); } running = false; clear(); location.reload(); } }]);
  }
  function jump(sec) { const g = sim.gold; sim.advance(sec * 1000); world.checkPops(sim, true); mark(`시간 +${sec / 60}분 건너뜀`); save(); hud(); toast(`${sec / 60}분이 흘렀어요 (${sim.gold - g >= 0 ? '+' : ''}${F(sim.gold - g)}G)`); }
  const logRows = () => log.events.map(e => [e.text, dur(e.play), dur(e.sim), e.speed + '배']);
  function showRecord() {
    open('재미 기록', () => `<p>플레이 ${dur(log.play)} · 게임 속 ${dur(sim.sim_time_ms / 1000)} · 화면 누름 ${F(log.taps)}번 · 의미 있는 행동 ${F(log.acts)}번</p>${log.events.length ? `<table><tr><th>일어난 일</th><th>플레이</th><th>게임 시간</th><th>속도</th></tr>${logRows().reverse().slice(0, 60).map(r => '<tr>' + r.map(c => `<td>${c}</td>`).join('') + '</tr>').join('')}</table>` : '<p class="sub">아직 기록이 없어요. 하단의 표정 버튼으로 그때그때 기분을 남겨 보세요.</p>'}`,
      [{ text: '기록 복사하기', go: () => { const t = `플레이 ${dur(log.play)} / 게임 속 ${dur(sim.sim_time_ms / 1000)} / 누름 ${log.taps} / 행동 ${log.acts}\n` + ['일어난 일\t플레이\t게임 시간\t속도', ...logRows().map(r => r.join('\t'))].join('\n');
        const old = () => { const a = document.createElement('textarea'); a.value = t; document.body.append(a); a.select(); const ok = document.execCommand('copy'); a.remove(); toast(ok ? '복사했어요' : '복사하지 못했어요'); };
        if (navigator.clipboard) navigator.clipboard.writeText(t).then(() => toast('복사했어요'), old); else old(); } }]);
  }
  function showOffline(s) {
    open('다녀오셨어요!', () => `<p><b>${dur(s.credited_sec)}</b> 동안 마을이 일했어요.${s.real_sec > s.credited_sec + 1 ? ' <span class="sub">(최대 12시간까지 정산돼요)</span>' : ''}</p><p>골드 <b>${s.gold_delta >= 0 ? '+' : ''}${F(s.gold_delta)}G</b></p><p>만든 것</p>${items(s.produced)}<p>판 것</p>${items(s.sold)}${s.bottlenecks.length ? `<p class="sub">확인 필요: ${s.bottlenecks.map(b => `${data.bname(b.building_id)}(${STATE[b.state].split(' —')[0]})`).join(', ')}</p>` : ''}`, [{ text: '확인', go: close }]);
  }

  // ============================================================ 대화
  const dl = $('#dialogue'); let talk = null;
  function play(lines, done, skip) { talk = { lines, i: 0, pos: 0, done, skip }; dl.hidden = false; line(); }
  function line() {
    const l = talk.lines[talk.i], po = dl.querySelector('.portrait'); talk.pos = 0; talk.chars = [...l.text]; dl.querySelector('.name').textContent = l.name; po.hidden = l.id === 'narration';
    const p = `portrait_${l.id}.png`; if (!po.hidden) po.innerHTML = img[p] ? `<img src="assets/${p}" alt="">` : `<div class="px" style="background-image:url(assets/${l.id}.png)"></div>`;
  }
  function typeTick(dt) { if (!talk) return; talk.pos += dt * 38; setText(dl.querySelector('p'), talk.chars.slice(0, talk.pos).join('')); dl.querySelector('i').style.visibility = talk.pos >= talk.chars.length ? '' : 'hidden'; }
  function nextLine() { if (!talk) return; if (talk.pos < talk.chars.length) { talk.pos = 1e9; return; } sfx.tap(); if (++talk.i < talk.lines.length) return line(); end('done'); }
  function end(k) { const t = talk; talk = null; dl.hidden = true; t[k](); }
  dl.addEventListener('click', e => e.target.closest('.skip') ? end('skip') : nextLine());
  addEventListener('keydown', e => { if (e.repeat) return; if (talk && (e.key === 'Enter' || e.key === ' ')) { e.preventDefault(); nextLine(); } else if (e.key === 'Escape') close(); });
  let tutWait = .6;
  function tutorial(dt) {
    if ((tutWait -= dt) > 0 || talk || world.placing || !panel.hidden) return;
    const s = Tutorial.readyStep(data, sim); if (!s) return;
    play(Tutorial.lines(data, s.lines, sim.player_name), () => { sim.tutorial_step++; tutWait = .8; save(); hud(); }, () => { sim.tutorial_skipped = true; save(); hud(); toast('안내를 건너뛰었어요'); });
  }

  // ============================================================ 매 프레임
  let prev = 0, tick = 0, saveT = 0, coinT = 0, carry = 0, lastLv = 1;
  function frame(ts) {
    requestAnimationFrame(frame);
    const dt = Math.min((ts - prev) / 1000, .1); prev = ts; typeTick(dt);
    if (!running) return;
    const t = now(), gap = t - sim.last_processed_utc;
    if (gap >= 60) { const s = sim.catchUp(t); world.checkPops(sim, true); save(); if (!talk) showOffline(s); }
    else if (gap > 0) { log.play += gap; carry += gap * 1000 * set.speed; const ms = Math.floor(carry); carry -= ms; sim.advance(ms); sim.last_processed_utc = t; }
    if (toastT > 0 && (toastT -= dt) <= 0) $('#toast').textContent = '';
    coinT -= dt; tick += dt; saveT += dt;
    if (tick >= .2) {
      tick = 0; if (world.checkPops(sim) && coinT <= 0) { sfx.coin(); coinT = .6; }
      questTick(); hud(); refresh(); const lv = sim.villageLevel(); if (lv > lastLv) { mark('마을 Lv ' + lv); toast(`마을이 Lv ${lv}로 자랐어요!`, 4); sfx.up(); } lastLv = lv;
    }
    tutorial(dt); if (saveT >= data.economy.autosave_interval_sec) { saveT = 0; save(); }
    world.draw(sim, decos, dt);
  }
  document.addEventListener('visibilitychange', () => { if (!running) return; if (document.hidden) { save(); bgm.pause(); } else music(); });
  addEventListener('pagehide', () => { if (running) save(); });

  // ============================================================ 입력
  $('#app').addEventListener('click', () => { if (running) log.taps++; }, true);
  $('#panel-x').onclick = close;
  $('#menu').onclick = e => { const b = e.target.closest('[data-menu]'); if (b) { sfx.tap(); ({ build: showBuild, trade: showTrade, deco: showDeco, map: showMap })[b.dataset.menu](); } };
  $('#side').onclick = e => { const b = e.target.closest('[data-side]'); if (b) { sfx.tap(); ({ settings: showSettings, quest: showQuest, record: showRecord })[b.dataset.side](); } };
  $('#test').onclick = e => { const b = e.target.closest('button'); if (!b) return; if (b.dataset.speed) { set.speed = +b.dataset.speed; hud(); } else { mark('기분: ' + b.textContent + ' ' + b.dataset.mood); save(); toast('기분을 기록했어요', 1.2); } };
  function tapWorld(x, y) {
    if (world.placing) { const d = WEB.decos.find(q => q.id === world.placing.id); world.placing.x = Math.round(x / 32 - d.t[0] / 2); world.placing.y = Math.round(y / 32 - d.t[1] / 2); return; }
    const h = world.pick(sim, decos, x, y); if (!h) return close(); sfx.tap();
    if (h.kind === 'building') showBuilding(h.id); else if (h.kind === 'plot') showPlot(h.id); else if (h.kind === 'deco') showDecoItem(h.id);
    else { close(); const p = world.people[h.id], ls = p.lines.filter(l => l !== p.say); p.say = ls[Math.floor(Math.random() * ls.length)]; p.sayT = 4; }
  }

  // ============================================================ 시작
  const title = $('#title'), start = title.querySelector('.start'), again = title.querySelector('.again'), form = title.querySelector('form'), loading = title.querySelector('.loading'), TIPS = ['토담이 오븐을 데우는 중…', '황보리가 밀밭에 물을 주는 중…', '곰두리가 물레방아를 살피는 중…', '창을 닫아 두어도 마을은 최대 12시간 동안 일해요.'];
  function enter() {
    title.classList.add('out'); setTimeout(() => title.hidden = true, 500); $('#hud').hidden = false; music();
    const away = now() - sim.last_processed_utc; let s = null; if (away >= 60) s = sim.catchUp(now()); else sim.last_processed_utc = now();
    lastLv = sim.villageLevel(); world.checkPops(sim, true); running = true; hud(); save(); if (s) showOffline(s);
  }
  const askName = () => { start.hidden = again.hidden = true; form.hidden = false; $('#pname').focus(); };
  start.onclick = () => { music(); sim.player_name ? enter() : askName(); };
  let armed = false; again.onclick = () => { if (!armed) { armed = true; again.textContent = '정말요? 저장이 지워져요 (한 번 더 누르기)'; return; } clear(); fresh(); music(); askName(); };
  form.onsubmit = e => {
    e.preventDefault(); const v = $('#pname').value, err = validateName(data.nameRules, v); form.querySelector('.err').textContent = err; if (err) return;
    sim.player_name = v.trim(); form.hidden = true; title.classList.add('load'); title.querySelector('.logo').hidden = true;
    const go = () => { sim.last_processed_utc = now(); mark('게임 시작'); enter(); }; play(Tutorial.lines(data, data.tutorial.prologue, sim.player_name), go, go);
  };
  function fresh() { sim = newSim(); sim.newGame('', now()); quests = newQuests(); decos = []; log = freshLog(); }
  if (!load() || !sim.player_name) fresh();

  loading.querySelector('p').textContent = TIPS[Math.floor(Math.random() * TIPS.length)];
  let n = 0; const bad = [];
  Promise.all(GD_ASSETS.map(f => new Promise(res => { const i = new Image(), ok = () => { loading.querySelector('.bar div').style.width = ++n / GD_ASSETS.length * 100 + '%'; res(); }; i.onload = () => { img[f] = i; ok(); }; i.onerror = () => { bad.push(f); ok(); }; i.src = 'assets/' + f; }))).then(() => {
    if (bad.length) { loading.querySelector('p').textContent = '그림을 불러오지 못했어요: ' + bad.join(', '); return; }
    world = new World($('#world'), img, data); world.onTap = tapWorld;
    // 지도 배치가 바뀌어 길·부지와 겹치게 된 장식은 치우고 전액 돌려준다
    const keep = []; for (const o of decos) if (world.decoOk(keep, o.id, o.x, o.y, o.zone)) keep.push(o); else sim.gold += WEB.decos.find(q => q.id === o.id).price;
    if (keep.length < decos.length) notice = `새 지도와 겹치는 장식 ${decos.length - keep.length}개를 치우고 골드로 돌려드렸어요`; decos = keep;
    loading.hidden = true; start.hidden = false; again.hidden = !sim.player_name; requestAnimationFrame(t => { prev = t; frame(t); });
  });
  window.GAME = { get sim() { return sim; }, get quests() { return quests; }, get world() { return world; }, get decos() { return decos; }, get log() { return log; } };   // 검사용
})();
