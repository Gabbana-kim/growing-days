// data/*.json 을 직접 읽어 웹 시뮬레이션을 준비한다.
const fs = require('fs'), path = require('path');
const GD = require('../../web/js/sim.js');
const raw = {};
for (const n of ['buildings','items','recipes','logistics','economy','zones','characters','residents','tutorial','quest'])
  raw[n] = JSON.parse(fs.readFileSync(path.join(__dirname, '../../data', n + '.json'), 'utf8'));
const data = new GD.GameData(raw);
exports.raw = raw; exports.GD = GD; exports.data = data;
exports.newSim = o => { const s = new GD.VillageSim(data, o); s.newGame('테스트', 0); return s; };
