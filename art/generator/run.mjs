// Junta os .js, executa no Blockbench pelo protocolo de depuração e grava os arquivos pedidos.
import fs from 'fs';
const [, , art, assets, port, ...only] = process.argv;
const here = new URL('.', import.meta.url);
const source = ['lib.js', 'characters.js', 'props.js'].map(f => fs.readFileSync(new URL(f, here), 'utf8')).join('\n');
let page;
for (let i = 0; i < 60 && !page; i++) {
  try { page = (await (await fetch(`http://127.0.0.1:${port}/json`)).json()).find(t => t.type === 'page'); } catch {}
  if (!page) await new Promise(r => setTimeout(r, 500));
}
const fail = why => { console.error(why); process.exit(1); };
if (!page) fail('o Blockbench não abriu em 30 s');
const ws = new WebSocket(page.webSocketDebuggerUrl);
ws.onclose = ws.onerror = () => fail('o Blockbench fechou no meio');
await new Promise(r => (ws.onopen = r));
let id = 0;
const pending = {};
ws.onmessage = e => { const m = JSON.parse(e.data); pending[m.id]?.(m); };
const evaluate = expression => new Promise(r => { pending[++id] = r; ws.send(JSON.stringify({ id, method: 'Runtime.evaluate', params: { expression, awaitPromise: true, returnByValue: true } })); });
for (let i = 0; ; i++) {
  if (i === 40) fail('o Blockbench não terminou de carregar');
  const r = await evaluate("typeof Codecs!=='undefined'&&!!Codecs.gltf&&!!Formats.free&&Blockbench.setup_successful!==false");
  if (r.result?.result?.value) break;
  await new Promise(r => setTimeout(r, 500));
}
await new Promise(r => setTimeout(r, 1500));
const r = await evaluate(`(async () => {\n${source}\nreturn JSON.stringify(out);\n})()`);
if (!r.result?.result?.value) { console.error(JSON.stringify(r).slice(0, 2000)); process.exit(1); }
const out = JSON.parse(r.result.result.value);
const unknown = only.filter(n => !(n in out));
if (unknown.length) { console.error(`modelo desconhecido: ${unknown.join(', ')}. Existem: ${Object.keys(out).join(', ')}`); process.exit(1); }
for (const name in out) {
  if (only.length && !only.includes(name)) continue;
  fs.writeFileSync(`${art}/${name}.bbmodel`, out[name].bb);
  fs.writeFileSync(`${assets}/${name}.glb`, Buffer.from(out[name].glb, 'base64'));
  console.log(name, out[name].bb.length, out[name].glb.length);
}
process.exit(0);
