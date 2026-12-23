// Ajudantes comuns. Roda dentro do Blockbench; run.mjs junta os .js em uma função só.
// Unidades: 16 por metro. A frente é o norte (-Z).
const wait = ms => new Promise(r => setTimeout(r, ms));
const hex = h => [1,3,5].map(i => parseInt(h.slice(i,i+2),16));
const mul = (h,f) => '#'+hex(h).map(v => Math.max(0,Math.min(255,Math.round(v*f))).toString(16).padStart(2,'0')).join('');
const rnd = (x,y,s=0) => { let n = Math.sin(x*127.1+y*311.7+s*74.7)*43758.5453; return n-Math.floor(n); };
const P = {verde:'#1C4A27',verde2:'#2C6A3A',bota:'#3A2A22',pele:'#E9A978',cabelo:'#5A2E1C',tinta:'#140F18',creme:'#F1E2BE',couro:'#7A4A2C',teal:'#0E7C7B',teal2:'#13A09A',pedra:'#E3C185',pedra2:'#D6AE6E',borda:'#B5713C',junta:'#A9824A',musgo:'#7F9A4A',rosa:'#D9826A',
  roxo:'#2C1A44',latao:'#C08A3E',bolha:'#CDEFF7',tijolo:'#7A2E22',avental:'#FBF7EE',ferro:'#4A2C28',azul:'#1B5796',ouro:'#FFD81A',base:'#2A1F2E',prata:'#DCE6F0',rubi:'#B03A8C',veludo:'#4B2A6B',
  estatua:'#56626B',madeira:'#8A5A3A',madeira2:'#7A4E31',accent:'#C4123F',coluna:'#A6BCAE',vidro:'#9FD9CF'};
const shade = c => (f,x,y,w,h) => f==='up'?mul(c,1.08):f==='down'?mul(c,.7): y===0&&h>3?mul(c,1.14): y===h-1&&h>3?mul(c,.82):c;
// Desenho de pixels: cada linha é um texto; '.' deixa a cor de baixo.
const stamp = (rows, colors, x, y, x0, y0) => { const c = (rows[y-y0]||'')[x-x0]; return c && c!=='.' ? colors[c] : null; };
const out = {};
async function start(name){ newProject(Formats.free); Project.name = name; await wait(300); }
function atlas(cubes, W=128){ let x=0,y=0,row=0,items=[];
  for(const c of cubes){ const s=c.size(); const d={north:[s[0],s[1]],south:[s[0],s[1]],east:[s[2],s[1]],west:[s[2],s[1]],up:[s[0],s[2]],down:[s[0],s[2]]};
    for(const f in d){ const w=Math.max(1,Math.round(d[f][0])),h=Math.max(1,Math.round(d[f][1])); if(x+w>W){x=0;y+=row;row=0;} items.push([c,f,x,y,w,h]); x+=w; row=Math.max(row,h);} }
  let H=16; while(H<y+row)H*=2; return {items,W,H}; }
function applyTex(name,W,H,draw){ const cv=document.createElement('canvas'); cv.width=W; cv.height=H; const g=cv.getContext('2d'); draw((x,y,c)=>{g.fillStyle=c;g.fillRect(x,y,1,1);});
  Project.texture_width=W; Project.texture_height=H; const t=new Texture({name:name+'.png'}).fromDataURL(cv.toDataURL()).add(false); t.uv_width=W; t.uv_height=H; return t; }
function skin(name,cubes){ const a=atlas(cubes); const t=applyTex(name,a.W,a.H,put=>{ for(const [c,f,x,y,w,h] of a.items) for(let j=0;j<h;j++)for(let i=0;i<w;i++) put(x+i,y+j,c._paint(f,i,j,w,h)); });
  for(const [c,f,x,y,w,h] of a.items){ c.faces[f].uv=[x,y,x+w,y+h]; c.faces[f].texture=t.uuid; } return t; }
const cube=(g,name,from,size,paint,rot,origin)=>{ const c=new Cube({name,from,to:from.map((v,i)=>v+size[i]),rotation:rot||[0,0,0],origin:origin||from.map((v,i)=>v+size[i]/2),box_uv:false,autouv:0}).addTo(g).init(); c._paint=paint; return c; };
const group=(name,origin,parent)=>{ const g=new Group({name,origin}).init(); if(parent) g.addTo(parent); return g; };
// Dois blocos cruzados fazem um octógono. O 0,02 evita que as tampas disputem o mesmo plano.
const octagon=(cs,g,n,r,y,h,p)=>{ const q=r*.62; cs.push(cube(g,n+'_a',[-r,y,-q],[2*r,h,2*q],p),cube(g,n+'_b',[-q,y+.02,-r],[2*q,h,2*r],p)); };
async function save(name){ Canvas.updateAll(); await wait(400); const glb=await Codecs.gltf.compile({encoding:'binary',scale:16,embed_textures:true,animations:true}); const b=new Uint8Array(glb); let s=''; for(let i=0;i<b.length;i+=8192)s+=String.fromCharCode(...b.subarray(i,i+8192)); out[name]={glb:btoa(s),bb:Codecs.project.compile()}; }
