// Relíquias e peças do templo. Origem no chão (y = 0); em ponte_tabua o chão é o topo da tábua.
async function prop(name,build){ await start(name); const g=group(name,[0,0,0]); const cs=[]; await build(g,cs); skin(name,cs); await save(name); }
const stone = c => (f,x,y,w,h)=>{ const v=shade(c)(f,x,y,w,h); const n=rnd(Math.floor(x/2),Math.floor(y/2),w+h); return n>.86?mul(v,1.12):n<.12?mul(v,.86):v; };
const wood = c => (f,x,y,w,h)=>{ const v=shade(c)(f,x,y,w,h); const long=(f==='up'||f==='down')?x:(w>h?y:x); return long%3===0&&rnd(long,Math.floor((w>h?x:y)/7),2)>.4?mul(v,.82):v; };

await prop('vaso', (g,cs) => { const band=(f,x,y,w,h)=>f==='up'||f==='down'?shade(P.teal)(f,x,y,w,h):(y===3||y===4)?P.creme:x===1?P.teal2:P.teal;
  octagon(cs,g,'pe',3.5,0,1.5,shade(P.couro)); octagon(cs,g,'barriga',6,1.5,8,band); octagon(cs,g,'ombro',4.5,9.5,1.5,()=>P.teal); octagon(cs,g,'gargalo',2.6,11,2.5,()=>mul(P.teal,.8)); octagon(cs,g,'boca',4,13.5,1.5,(f,x,y,w,h)=>f==='up'&&x>1&&y>1&&x<w-2&&y<h-2?P.tinta:P.teal2); });

await prop('mascara', (g,cs) => {
  const gold=(f,x,y,w,h)=>f==='up'?mul(P.ouro,1.1):f==='down'?mul(P.ouro,.6):x===1&&y<h-2?'#FFF3A0':y===h-1?mul(P.ouro,.72):P.ouro;
  const EYES=['.............','.oooo...oooo.','.............','.ooo.....ooo.','.oxo.....oxo.','.ooo..g..ooo.','......g......','......g......','.....ggg.....','.............'];
  const face=(f,x,y,w,h)=>(f==='north'&&stamp(EYES,{o:P.base,x:P.ouro,g:mul(P.ouro,.7)},x,y,0,0))||gold(f,x,y,w,h);
  const chin=(f,x,y,w,h)=>(f==='north'&&stamp(['.........','.ooooooo.','..o.o.o..'],{o:P.base},x,y,0,0))||gold(f,x,y,w,h);
  cs.push(cube(g,'base',[-7,0,-4],[14,2.5,8],(f,x,y,w,h)=>y===0&&f!=='up'&&f!=='down'?P.ouro:shade(P.base)(f,x,y,w,h)),
    cube(g,'queixo',[-4.5,2.5,-3],[9,3.5,4],chin), cube(g,'rosto',[-6.5,6,-3],[13,9,4],face),
    cube(g,'orelha_l',[-8,8,-1.5],[1.5,5,2.5],gold), cube(g,'orelha_r',[6.5,8,-1.5],[1.5,5,2.5],gold),
    cube(g,'testa',[-7.5,14,-3.5],[15,1.6,5],gold), cube(g,'pluma_c',[-1.5,15.6,-1],[3,2,2],shade(P.accent)),
    cube(g,'pluma_l',[-6,15.6,-1],[3,1.4,2],gold), cube(g,'pluma_r',[3,15.6,-1],[3,1.4,2],gold),
    cube(g,'costas',[-7.4,2.5,1],[14.8,12,3],shade(P.base))); });

await prop('coroa', (g,cs) => {
  const silver=(f,x,y,w,h)=>f==='up'?'#F6FAFF':f==='down'?mul(P.prata,.65):y===h-1?mul(P.prata,.7):x===1?'#FFFFFF':P.prata;
  const band=(f,x,y,w,h)=>(y>=1&&y<=2&&x%5>=2&&x%5<=3&&f!=='up'&&f!=='down')?P.rubi:silver(f,x,y,w,h);
  octagon(cs,g,'almofada',6.5,0,3,shade(P.veludo));
  cs.push(cube(g,'aro_n',[-5.5,3,-5.5],[11,4,1.5],band), cube(g,'aro_s',[-5.5,3,4],[11,4,1.5],band), cube(g,'aro_o',[-5.5,3,-4],[1.5,4,8],band), cube(g,'aro_l',[4,3,-4],[1.5,4,8],band),
    cube(g,'forro',[-4,3,-4],[8,3,8],shade(P.veludo)));
  let i=0; for(const [x,z] of [[-6,-6],[3.5,-6],[-6,3.5],[3.5,3.5],[-1.25,-6],[-1.25,3.5],[-6,-1.25],[3.5,-1.25]]){ const tall=i<4?3:4.5;
    cs.push(cube(g,'ponta'+i,[x,7,z],[2.5,tall,2.5],silver)); if(i>=4) cs.push(cube(g,'joia'+i,[x+.25,7+tall,z+.25],[2,1.5,2],shade(P.rubi))); i++; } });

await prop('estatua', (g,cs) => { const s=stone(P.estatua);
  const FACE=['..............','..oooo..oooo..','..oxxo..oxxo..','..oooo..oooo..','......ll......','......ll......','.....llll.....','..............','...oooooooo...','...l.l..l.l...','...oooooooo...'];
  const head=(f,x,y,w,h)=>(f==='north'&&stamp(FACE,{o:P.tinta,x:'#8FA0AC',l:mul(P.estatua,1.3)},x,y,0,0))||s(f,x,y,w,h);
  cs.push(cube(g,'base',[-8,0,-8],[16,4,16],(f,x,y,w,h)=>f!=='up'&&f!=='down'&&y>=h-2&&rnd(Math.floor(x/2),y,9)>.5?P.musgo:s(f,x,y,w,h)),
    cube(g,'corpo',[-5.5,4,-5],[11,13,10],s), cube(g,'braco_l',[-8,7,-4],[2.5,9,6],s), cube(g,'braco_r',[5.5,7,-4],[2.5,9,6],s),
    cube(g,'maos',[-5.4,8,-7],[10.8,3,3],s), cube(g,'cabeca',[-7,17,-6.5],[14,11,13],head), cube(g,'cocar',[-8,28,-5],[16,2.4,10],s)); });

// Pino de 1,4 m e 32 m, com a base em y = 0: a ponta de baixo não aparece nem em janela 4:3. O disco
// esconde o alto: as rachaduras ficam onde a câmera alcança (21 a 27 m, UP unidades acima do desenho),
// e cada estágio também perde um pedaço, para mudar a silhueta.
const UP=240;
const CRACKS=[[],[[[9,176],[13,160],[8,146],[12,128],[10,110]],[[13,160],[19,148]],[[8,146],[2,134]]],
  [[[9,176],[13,160],[8,146],[12,128],[6,112]],[[20,158],[12,148],[2,138]],[[13,160],[21,142],[17,126]]],
  [[[9,190],[13,160],[8,146],[12,128],[6,108],[10,92]],[[21,166],[12,148],[1,136]],[[13,160],[21,140],[15,118],[20,100]],[[8,146],[1,120],[7,100]],[[1,178],[9,166]],[[12,128],[20,110]]]];
const NOTCHES=[[],[],[[150,8,-1]],[[152,10,-1],[118,14,1]]];
const near=(px,py,a,b)=>{ const dx=b[0]-a[0],dy=b[1]-a[1]; const t=Math.max(0,Math.min(1,((px-a[0])*dx+(py-a[1])*dy)/(dx*dx+dy*dy))); return Math.hypot(px-a[0]-t*dx,py-a[1]-t*dy); };
for(let stage=0; stage<4; stage++) await prop('pino_'+stage, (g,cs) => {
  const s=stone(P.estatua);
  // (x, altura): a textura de cada face é lida na altura do mundo, para a rachadura atravessar os pedaços.
  const shaft=top=>(f,x,y,w,h)=>{ if(f==='up'||f==='down') return s(f,x,y,w,h); const px=x+.5+(f==='east'||f==='west'?5:0)+(f==='south'?2:0), py=top-y-.5-UP;
    let d=99; for(const line of CRACKS[stage]) for(let i=1;i<line.length;i++) d=Math.min(d,near(px%22,py,line[i-1],line[i]));
    if(d<1.1) return P.tinta; if(d<2.2) return mul(P.estatua,1.55); if((top-y)%32===0) return mul(P.estatua,.7); return s(f,x,y,w,h); };
  let y=0; const part=(to,n,from,size)=>cs.push(cube(g,n,[from[0],y,from[1]],[size[0],to-y,size[1]],shaft(to)));
  NOTCHES[stage].slice().reverse().forEach(([at,tall,side],i)=>{ part(UP+at,'fuste'+i,[-11,-11],[22,22]); y=UP+at; part(y+tall,'lasca'+i,[side<0?-4:-11,-7],[15,18]); y+=tall; });
  part(504,'topo',[-11,-11],[22,22]); cs.push(cube(g,'capitel',[-13,504,-13],[26,8,26],s)); });

// Vão de 3 m em Z, como a ponte da Arena: a passagem é no eixo X.
await prop('porta', (g,cs) => { const post=wood(P.madeira);
  cs.push(cube(g,'batente_n',[-3.2,0,-30.4],[6.4,51.2,6.4],post), cube(g,'batente_s',[-3.2,0,24],[6.4,51.2,6.4],post),
    cube(g,'sapata_n',[-4,0,-31.2],[8,4,8],stone(P.estatua)), cube(g,'sapata_s',[-4,0,23.2],[8,4,8],stone(P.estatua)),
    cube(g,'viga',[-4,51.2,-36.8],[8,6.4,73.6],(f,x,y,w,h)=>y===h-1&&f!=='up'&&f!=='down'?mul(P.accent,.6):shade(P.accent)(f,x,y,w,h))); });

await prop('ponte_tabua', (g,cs) => { const w0=wood(P.madeira);
  cs.push(cube(g,'tabua',[-3.6,-4.8,-28.8],[7.2,4.8,57.6],(f,x,y,w,h)=>f==='up'&&(x===0||x===w-1)?mul(P.madeira,.65):f==='up'&&(y===3||y===h-4)&&(x===3)?P.tinta:w0(f,x,y,w,h))); });

// Módulo de 2 m, correndo em X.
await prop('corrimao', (g,cs) => cs.push(cube(g,'poste',[-1.5,0,-1.5],[3,14,3],wood(P.madeira2)), cube(g,'topo',[-16,14,-2],[32,2.5,4],wood(P.madeira))));

// Disco baixo de 2 m no centro; o jogo move só o nó "bubble" sobre o vidro.
await prop('nivel_bolha', (g,cs) => {
  const rim=(f,x,y,w,h)=>f==='up'?P.latao:mul(P.latao,.75);
  const glass=(f,x,y,w,h)=>mul(P.teal,f==='up'?1:.7);
  // Três blocos em vez de dois: visto de cima, um disco grande de dois blocos parece uma cruz.
  const disc=(n,r,y,h,p)=>[[1,.45],[.45,1],[.78,.78]].forEach(([w,d],i)=>cs.push(cube(g,n+i,[-r*w,y+i*.02,-r*d],[2*r*w,h,2*r*d],p)));
  disc('aro',16,0,1.5,rim); disc('vidro',12,1.5,.8,glass);
  const b=group('bubble',[0,2.4,0],g); octagon(cs,b,'bubble',4.5,2.4,1.6,(f,x,y,w,h)=>f==='up'&&x>=1&&x<=3&&y>=1&&y<=2?'#FFFFFF':f==='up'?'#DDFBF2':'#63B7A8'); });

await prop('coluna', (g,cs) => { const s=stone(P.coluna);
  const shaft=(f,x,y,w,h)=>f!=='up'&&f!=='down'&&y%40<2?mul(P.coluna,.75):f!=='up'&&f!=='down'&&x%6===0?mul(P.coluna,.88):s(f,x,y,w,h);
  cs.push(cube(g,'base',[-15,0,-15],[30,12,30],s), cube(g,'fuste',[-11,12,-11],[22,996,22],shaft), cube(g,'colar',[-13,1008,-13],[26,6,26],s), cube(g,'capitel',[-16,1014,-16],[32,10,32],s)); });

// Fatia de 45 graus do disco: raio 160 unidades (10 m); oito cópias fecham o círculo.
await start('fatia_disco'); { const W=256,H=256,R=160,N=6; const t=applyTex('fatia_disco',W,H,put=>{ for(let y=0;y<H;y++)for(let x=0;x<W;x++){ let c=P.pedra2;
   if(y<116&&x<164){ const r=Math.hypot(x+.5,y+.5),a=Math.atan2(y+.5,x+.5)/(Math.PI/4); const rings=[0,30,62,92,122,149,161]; let k=rings.findIndex(v=>v>r)-1; if(k<0)k=5; const n=[1,1,2,3,3,4][k],s=a*n+(k%2?.5:0),i=Math.floor(s),fr=(s-i)*(Math.PI/4)*r/n,w=(Math.PI/4)*r/n;
     if(k===5){c=mul(P.borda,fr<1.2?.7:rnd(x,y)>.95?1.12:1); if(r<150.4)c=mul(P.borda,.65);} else { const v=rnd(i%n,k,3); c=mul(v>.5?P.pedra:P.pedra2,.97+v*.06); if(fr<1.1||r-rings[k]<1.1)c=P.junta; else if(fr>w-1.2||r-rings[k]<2.2)c=mul(c,1.06); if(rnd(x,y,1)>.988)c=mul(c,.86); if(k===4&&rnd(Math.floor(x/3),Math.floor(y/3),5)>.965)c=P.musgo; }
   } else if(y>=128&&y<160){ const v=y-128; c=v<13?mul(P.borda,v===0?1.12:v===12?.72:(x%31<1)?.7:.95):mul(P.junta,(x+(v>21?9:0))%19<1||v===21?.6:.8); } put(x,y,c);} });
 const m=new Mesh({name:'fatia',vertices:{}}); const V=(x,y,z)=>m.addVertices([x,y,z])[0]; const top=[],mid=[],low=[],q=[]; const inn=V(0,0,0), bot=V(0,-34,0);
 for(let i=0;i<=N;i++){const a=i/N*Math.PI/4,c=Math.cos(a),s=Math.sin(a); top.push(V(c*R,0,s*R)); mid.push(V(c*R,-13,s*R)); low.push(V(c*136,-13,s*136)); q.push([c,s]); }
 const F=(vs,uv)=>{ const f=new MeshFace(m,{vertices:vs,uv:Object.fromEntries(vs.map((v,i)=>[v,uv[i]])),texture:t.uuid}); m.addFaces(f); };
 const L=125.66/N; for(let i=0;i<N;i++){ const u0=i*L,u1=u0+L,[a,b]=[q[i],q[i+1]]; F([inn,top[i+1],top[i]],[[0,0],[b[0]*R,b[1]*R],[a[0]*R,a[1]*R]]); F([top[i],top[i+1],mid[i+1],mid[i]],[[u0,128],[u1,128],[u1,141],[u0,141]]); F([mid[i],mid[i+1],low[i+1],low[i]],[[u0,141],[u1,141],[u1,149],[u0,149]]); F([low[i],low[i+1],bot],[[u0,141],[u1,141],[(u0+u1)/2,160]]); }
 m.init(); await save('fatia_disco'); }
