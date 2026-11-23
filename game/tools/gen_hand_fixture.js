// 프로토타입 HTML의 evalHand/keyValue/roleOf를 그대로 실행해 정답 데이터(hand_fixture.json)를 만든다.
// 실행: node game/tools/gen_hand_fixture.js   (프로토타입이 바뀌었을 때만 다시 만든다)
const fs = require('fs'), path = require('path');
const html = fs.readFileSync(path.join(__dirname, '../../docs/prototype-v4-source.html'), 'utf8');
const js = html.slice(html.indexOf('<script>') + 8, html.indexOf('</script>'));
const cut = (from, to) => js.slice(js.indexOf(from), js.indexOf(to, js.indexOf(from)));
const code = cut('const SUITS', '// ================= 맵') +
  cut('function evalHand', '// ================= 정비') +
  cut('function keyValue', 'function makeUnit');
const P = new Function(code + '; return {SUITS, evalHand, keyValue, roleOf};')();

const deck = []; for (const s of P.SUITS) for (let v = 2; v <= 14; v++) deck.push({ v, s });
const randHand = () => { const d = deck.slice(); for (let i = d.length - 1; i > 0; i--) { const j = Math.random() * (i + 1) | 0; [d[i], d[j]] = [d[j], d[i]]; } return d.slice(0, 5); };
const byRank = Array.from({ length: 10 }, () => []);
const add = h => { const [r] = P.evalHand(h); if (byRank[r].length < 60) byRank[r].push(h); };
for (let n = 0; n < 3e6; n++) add(randHand());
// 드문 패는 직접 만든다: 스트레이트 플러시(휠 포함)·로열, 휠 스트레이트
for (const s of P.SUITS) for (let lo = 1; lo <= 10; lo++) {
  const vs = [0, 1, 2, 3, 4].map(k => lo + k === 1 ? 14 : lo + k);
  add(vs.map(v => ({ v, s })).reverse());
  add(vs.map((v, k) => ({ v, s: P.SUITS[(k + (lo % 4)) % 4] })));
}
const out = [];
for (const list of byRank) for (const h of list) {
  const [r, is] = P.evalHand(h), kv = P.keyValue(h, r, is);
  out.push({ hand: h.map(c => [c.v, c.s]), rank: r, is, kv, suits: [...new Set(is.filter(i => h[i].v === kv).map(i => h[i].s))].sort(), role: P.roleOf(kv) });
}
fs.writeFileSync(path.join(__dirname, 'hand_fixture.json'), JSON.stringify(out));
console.log('cases per rank:', byRank.map(l => l.length).join(' '), 'total', out.length);
