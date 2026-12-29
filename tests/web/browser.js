// 실제 크롬(화면 없음)으로 웹판을 눌러 보는 검사. 실행: node tests/web/browser.js <new|late|phone> <스크린샷 폴더>  (Node 22 이상)
const { spawn } = require('child_process'), fs = require('fs'), path = require('path'), os = require('os');
const [, , sc, out] = process.argv, sleep = ms => new Promise(r => setTimeout(r, ms));
const exe = ['C:/Program Files/Google/Chrome/Application/chrome.exe', 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe'].find(fs.existsSync);
const prof = fs.mkdtempSync(path.join(os.tmpdir(), 'gdweb-')), [W, H] = sc === 'phone' ? [390, 844] : [1280, 900];
const url = 'file:///' + path.resolve(__dirname, '../../web/index.html').replace(/\\/g, '/');
const p = spawn(exe, ['--headless=new', '--remote-debugging-port=0', '--user-data-dir=' + prof, '--no-first-run', '--mute-audio', '--autoplay-policy=no-user-gesture-required', `--window-size=${W},${H}`, 'about:blank'], { stdio: 'ignore' });
let bad = 0; const ck = (n, ok, d) => { if (!ok) bad++; console.log(`[${sc}]`, ok ? '통과' : '실패', n, ok ? '' : JSON.stringify(d)); };
(async () => {
  const pf = path.join(prof, 'DevToolsActivePort'); for (let i = 0; i < 80 && !fs.existsSync(pf); i++) await sleep(100); await sleep(200);
  const port = fs.readFileSync(pf, 'utf8').split('\n')[0], tabs = await (await fetch(`http://127.0.0.1:${port}/json`)).json();
  const ws = new WebSocket(tabs.find(t => t.type === 'page').webSocketDebuggerUrl); await new Promise(r => ws.onopen = r);
  let id = 0; const wait = {}, errs = [];
  ws.onmessage = m => { const d = JSON.parse(m.data); if (d.id) wait[d.id](d); else if (d.method === 'Runtime.exceptionThrown') errs.push(d.params.exceptionDetails.exception?.description || d.params.exceptionDetails.text); else if (d.method === 'Log.entryAdded' && d.params.entry.level === 'error') errs.push(d.params.entry.text + ' ' + (d.params.entry.url || '')); };
  const cmd = (method, params = {}) => new Promise(r => { wait[++id] = r; ws.send(JSON.stringify({ id, method, params })); });
  const ev = async x => { const r = await cmd('Runtime.evaluate', { expression: x, returnByValue: true, awaitPromise: true }); if (r.result.exceptionDetails) throw Error(x + ' → ' + r.result.exceptionDetails.exception.description); return r.result.result.value; };
  const until = async (x, ms = 15000) => { for (let t = 0; t < ms; t += 100) { if (await ev(x)) return true; await sleep(100); } return false; };
  const at = async (x, y) => { for (const type of ['mousePressed', 'mouseReleased']) await cmd('Input.dispatchMouseEvent', { type, x, y, button: 'left', clickCount: 1 }); await sleep(120); };
  // 실제 좌표를 눌러 가려진 버튼도 잡아낸다
  const click = async (sel, text) => { const r = await ev(`(()=>{const e=[...document.querySelectorAll(${JSON.stringify(sel)})].find(e=>e.offsetParent&&(!${JSON.stringify(text || '')}||e.textContent.includes(${JSON.stringify(text || '')})));if(!e)return null;e.scrollIntoView({block:'nearest'});const b=e.getBoundingClientRect(),x=b.x+b.width/2,y=b.y+b.height/2,h=document.elementFromPoint(x,y);return{x,y,ok:e===h||e.contains(h),h:h&&h.outerHTML.slice(0,80)}})()`); if (!r || !r.ok) { ck('누르기 ' + sel + ' ' + (text || ''), false, r); return; } await at(r.x, r.y); };
  const tapW = async (x, y) => { const q = await ev(`(()=>{const w=GAME.world;w.focus(${x},${y});const c=w.cam[w.zone],k=c.z*w.unit,r=w.cv.getBoundingClientRect();return[r.left+w.w/2+(${x}-c.x)*k,r.top+w.h/2+(${y}-c.y)*k]})()`); await at(...q); };
  const shot = async n => { const r = await cmd('Page.captureScreenshot', { format: 'png' }); fs.writeFileSync(path.join(out, `${sc}_${n}.png`), Buffer.from(r.result.data, 'base64')); };
  const talk = async () => { for (let i = 0; i < 40 && !(await ev(`document.querySelector('#dialogue').hidden`)); i++) { await cmd('Input.dispatchKeyEvent', { type: 'keyDown', key: 'Enter', code: 'Enter' }); await sleep(40); } };
  await cmd('Runtime.enable'); await cmd('Log.enable'); await cmd('Page.enable');
  await cmd('Emulation.setDeviceMetricsOverride', { width: W, height: H, deviceScaleFactor: sc === 'phone' ? 2 : 1, mobile: sc === 'phone' });
  await cmd('Page.navigate', { url }); ck('그림 모두 불러옴', await until(`!!document.querySelector('.start')&&!document.querySelector('.start').hidden`));
  if (sc === 'new') await shot('1title');
  await click('.start'); await click('form.name .btn'); ck('빈 이름 안내', (await ev(`document.querySelector('.err').textContent`)) === '이름을 입력해 주세요.');
  await ev(`document.querySelector('#pname').focus()`); await cmd('Input.insertText', { text: '보리' }); if (sc === 'new') await shot('2name'); await click('form.name .btn');
  ck('프롤로그 시작', await until(`!document.querySelector('#dialogue').hidden`));
  if (sc === 'new') {
    await sleep(300); for (let i = 0; i < 8; i++) { await cmd('Input.dispatchKeyEvent', { type: 'keyDown', key: 'Enter' }); await sleep(40); } await sleep(700); await shot('3prologue'); await talk();
    ck('게임 진입', await until(`!document.querySelector('#hud').hidden`)); ck('토담 안내', await until(`!document.querySelector('#dialogue').hidden`)); await sleep(500); await shot('4village'); await talk();
    await click('[data-speed]', '20배'); ck('20배속: 첫 판매 안내', await until(`GAME.sim.unlocked.wheat_farm&&!document.querySelector('#dialogue').hidden`)); await talk(); await click('[data-speed]', '5배');
    await click('[data-menu=build]'); await sleep(300); await shot('5build'); await click('#panel .card', '밀밭'); ck('밀밭 건설', await ev(`!!GAME.sim.find('wheat_farm')`)); await sleep(500); await shot('6construct');
    ck('황보리 대화', await until(`!document.querySelector('#dialogue').hidden`)); await sleep(900); await shot('7hwangbori'); await talk();
    ck('첫 밀 안내', await until(`!document.querySelector('#dialogue').hidden&&GAME.sim.tutorial_step===3`)); await talk(); ck('밀밭은 재배시설에', await ev(`GAME.world.zone==='cultivation'`)); await click('[data-menu=map]'); await sleep(150); await click('#panel .actions button', '제분소'); await tapW(11 * 32, 8 * 32); await click('#panel .actions button', '건설'); ck('부지 눌러 제분소 건설', await ev(`!!GAME.sim.find('flour_mill')`)); await until(`!document.querySelector('#dialogue').hidden`); await talk();
    ck('제분소 뒤에는 제한 풀림', await ev(`WEB.reserve(GAME.sim,99999)===''`)); ck('튜토리얼 완료', await until(`GAME.sim.tutorial_step===5`)); await click('[data-menu=map]'); await sleep(150); await click('#panel .actions button', '빵집'); await tapW(23.5 * 32, 11 * 32); await sleep(200); await shot('8bakery'); const g = await ev(`GAME.sim.gold`); await click('#panel .actions button', '업그레이드'); ck('빵집 업그레이드', await ev(`GAME.sim.find('bakery').level===2&&GAME.sim.gold<=${g}-300+60`));
    await click('#panel-x'); await click('[data-mood]', '😊'); await click('[data-side=record]'); await sleep(200); await shot('9record'); ck('기분 기록', await ev(`document.querySelector('#panel').textContent.includes('재밌다')`));
    await click('#panel-x'); await click('[data-menu=map]'); await sleep(150); await click('#panel .actions button', '밀밭'); await tapW(13 * 32, 9 * 32); await sleep(200); await click('#panel .actions button', '씨앗 심기'); await sleep(500); ck('씨앗 심기 → 퀘스트 4개 완료', await ev(`GAME.quests.s.planted===1&&GAME.quests.s.done.length>=4`), await ev(`GAME.quests.s`)); await shot('10sow'); await click('#panel-x'); await click('[data-side=quest]'); await sleep(200); await shot('11quest');
    await click('#panel-x'); await ev(`(WEB.quest.rare.forEach(r=>r.chance=1),GAME.sim.advance(10000))`); await sleep(900); await shot('12rare'); ck('황금 밀 → 황보리 영입', await ev(`GAME.quests.s.recruited.includes('npc_farmer')`)); await ev(`WEB.quest.rare.forEach(r=>r.chance=0)`);
    const s0 = await ev(`(GAME.world.focus(800,450),JSON.stringify([GAME.sim.gold,GAME.sim.buildings.length]))`);
    await cmd('Page.reload'); await until(`!!document.querySelector('.start')&&!document.querySelector('.start').hidden`); await click('.start'); ck('새로고침 뒤 이어하기', await ev(`GAME.sim.player_name==='보리'&&GAME.sim.buildings.length===${JSON.parse(s0)[1]}&&GAME.sim.gold>=${JSON.parse(s0)[0]}&&GAME.quests.s.recruited.includes('npc_farmer')`), s0);
  } else {
    await click('.skip'); await until(`!document.querySelector('#hud').hidden`); await until(`!document.querySelector('#dialogue').hidden`); await sleep(900);
    ck('초상화는 패널 위, 글과 안 겹침', await ev(`(()=>{const q=s=>document.querySelector('#dialogue '+s).getBoundingClientRect(),o=q('.portrait'),b=q('.box'),n=document.querySelector('#dialogue .name'),t=n.textContent;n.textContent='가나다라마바사아자차카타';const w=q('.name');n.textContent=t;return o.top<b.top-o.height/2&&o.bottom<=q('p').top&&w.left>=o.right&&w.right<=b.right})()`)); await shot('0talk'); await click('.skip'); await ev(`GAME.sim.tutorial_skipped`);
    if (sc === 'late') {
      // 검사용으로 골드를 넣고 시간을 돌려 모든 시설을 정상 해금 경로로 짓는다
      await ev(`(()=>{const s=GAME.sim;for(let i=0;i<4000&&s.buildings.length<13;i++){s.gold=Math.max(s.gold,20000);for(const id of s.data.order)s.build(id);s.advance(10000)}for(const b of s.buildings)for(let l=b.level;l<(b.building_id==='house'?2:3);l++){s.gold+=9999;s.upgrade(b)}s.advance(60000)})()`);
      ck('시설 13곳 모두 건설(주택 2곳 포함)', await ev(`GAME.sim.buildings.length===13&&!GAME.sim.findNegative()`), await ev(`GAME.sim.buildings.map(b=>b.building_id)`));
      await ev(`(()=>{const w=GAME.world;w.cam.village.z=0;w.clamp()})()`); await sleep(1800); await shot('1all'); await ev(`GAME.world.focus(0,0)`); await sleep(200); await shot('2left'); await ev(`GAME.world.focus(1700,900)`); await sleep(200); await shot('3right');
      await click('[data-menu=map]'); await sleep(200); await shot('4map'); await click('#panel-x');
      for (const [z, name] of [['production', '생산시설'], ['cultivation', '재배시설']]) { await click('[data-menu=map]'); await sleep(150); await click('#panel .actions button', name); ck('구역 이동: ' + name, await ev(`GAME.world.zone==='${z}'`)); await ev(`(GAME.world.cam.${z}.z=0,GAME.world.clamp())`); await sleep(1700); await shot('4' + z); }
      await click('[data-menu=map]'); await click('#panel .actions button', '빵집'); await ev(`(GAME.world.cam.village.z=1.6,GAME.world.focus(700,220))`);
      await click('[data-menu=deco]'); await sleep(200); await shot('5deco'); const g = await ev(`GAME.sim.gold`); await click('#panel .card', '벚꽃나무'); await sleep(200); await shot('6placing'); await click('#placing button', '놓기'); ck('장식 놓기', await ev(`GAME.decos.length===1`)); await click('#placing button', '그만');
      const o = await ev(`GAME.decos[0]`); await tapW((o.x + 1) * 32, (o.y + 1) * 32); await click('#panel .actions button', '치우기'); ck('장식 치우기', await ev(`GAME.decos.length===0`));
      await click('[data-menu=trade]'); await sleep(200); await shot('7trade');
    } else {
      await sleep(400); await shot('1village'); await tapW(23.5 * 32, 11 * 32); await click('#panel .actions button'); await click('#panel .actions button'); ck('밀밭·제분소 비용 남기기', await ev(`GAME.sim.find('bakery').level===2&&GAME.sim.gold>=500`)); await shot('1reserve'); await click('#panel-x'); await click('[data-menu=build]'); await sleep(200); await shot('2build'); await click('#panel-x'); await click('[data-menu=map]'); await sleep(200); await shot('5map'); await click('#panel-x'); await click('[data-side=settings]'); await click('#panel .actions button', '+10분'); await sleep(200); await shot('3settings'); await click('#panel-x');
      await ev(`GAME.sim.last_processed_utc-=20*3600`); ck('복귀 정산 패널', await until(`!document.querySelector('#panel').hidden&&document.querySelector('#panel h2').textContent.includes('다녀오셨')`)); ck('12시간 상한', await ev(`document.querySelector('#panel').textContent.includes('12시간 0분')`)); await sleep(200); await shot('4offline'); await click('#panel .actions button', '확인');
      const fps = await ev(`new Promise(r=>{let n=0,t=performance.now();(function f(){n++;performance.now()-t<2000?requestAnimationFrame(f):r(n/2)})()})`); console.log('[phone] 초당 프레임', fps);
      ck('넘치는 글자 없음', !(await ev(`[...document.querySelectorAll('#hud .pill,#test,#menu button')].some(e=>e.scrollWidth>e.clientWidth+1||e.getBoundingClientRect().right>innerWidth+1)`)));
    }
  }
  ck('브라우저 오류 없음', !errs.length, errs.slice(0, 5));
  await Promise.race([cmd('Browser.close'), sleep(2000)]);
})().catch(e => { bad++; console.log(`[${sc}] 중단`, e.message); }).finally(async () => { p.kill(); await sleep(500); try { fs.rmSync(prof, { recursive: true, force: true, maxRetries: 5 }); } catch (e) { /* 임시 폴더 */ } process.exit(bad ? 1 : 0); });
