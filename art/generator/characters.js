// Os quatro exploradores: mesmo esqueleto, mesma altura (28 unidades sem chapéu), mesmas animações.
// Os blocos têm sufixo _mesh porque a Godot exige nomes únicos e o nome limpo é do pivô.
const rig = () => { const root=group('root',[0,0,0]), body=group('body',[0,7,0],root), head=group('head',[0,16,0],body), arm_l=group('arm_l',[-5.5,15,0],body), arm_r=group('arm_r',[5.5,15,0],body), leg_l=group('leg_l',[-2.6,7,0],root), leg_r=group('leg_r',[2.6,7,0],root); group('hold',[0,12,-8],body); return {root,body,head,arm_l,arm_r,leg_l,leg_r}; };
const legs = (R,p) => [cube(R.leg_l,'leg_l_mesh',[-4.6,0,-2],[4,7,4],p), cube(R.leg_r,'leg_r_mesh',[.6,0,-2],[4,7,4],p)];
const arms = (R,p) => [cube(R.arm_l,'arm_l_mesh',[-8.5,7,-2],[3,9,4],p), cube(R.arm_r,'arm_r_mesh',[5.5,7,-2],[3,9,4],p)];
const torso = (R,p) => cube(R.body,'torso',[-5,7,-3],[10,9,6],p);
const headCube = (R,p) => cube(R.head,'head_mesh',[-5.5,16,-5],[11,12,10],p);
const face = hair => (f,x,y,w,h)=>{ if(f==='south'||f==='up')return mul(hair,1+(x%3===0?.12:0)); if(f==='east'||f==='west'){ const back=f==='east'?x>w-6:x<5; return back||y<4?hair:P.pele; }
  if(f==='down')return mul(P.pele,.7); if(y<4||((x===0||x===w-1)&&y<9))return hair; if((x===2||x===3||x===w-4||x===w-3)&&y>=5&&y<=7)return P.tinta; if(y===8&&(x===1||x===w-2))return P.rosa; if(y===10&&x>=5&&x<=6)return mul(P.pele,.65); return P.pele; };
const trousers = (cloth,boot) => (f,x,y,w,h)=> y>=h-3?boot:mul(cloth,f==='down'?.7:1);
const sleeve = (cloth,cuff,hand) => (f,x,y,w,h)=> y>=h-2||f==='down'?hand:y===h-3?cuff:shade(cloth)(f,x,y,w,h);

// Animações. Braço: X positivo leva para a frente; Z negativo abre
// o esquerdo para fora e Z positivo abre o direito. Nada move o root:
// quem anda e pula é o jogo.
function animations(R){
  const an=(name,len,loop,keys)=>{ const a=new Animation({name,length:len,loop:loop?'loop':'once',snapping:24}).add(false);
    for(const k in keys){ const [g,ch]=k.split('.'); for(const [t,x,y,z] of keys[k]) a.getBoneAnimator(R[g]).addKeyframe({channel:ch,time:t,interpolation:'linear',data_points:[{x,y,z}]}); } };
  const sw=(A,L)=>[[0,A,0,0],[L/4,0,0,0],[L/2,-A,0,0],[L*.75,0,0,0],[L,A,0,0]]; const bob=(b,L)=>[[0,0,0,0],[L/4,0,b,0],[L/2,0,0,0],[L*.75,0,b,0],[L,0,0,0]];
  const hold=(L,x,y,z)=>[[0,x,y,z],[L,x,y,z]]; const UP=[80,0,0];
  an('idle',1.6,true,{'body.position':[[0,0,0,0],[.8,0,-.5,0],[1.6,0,0,0]],'head.rotation':[[0,0,0,0],[.8,2,0,0],[1.6,0,0,0]],'arm_l.rotation':[[0,0,0,3],[.8,0,0,6],[1.6,0,0,3]],'arm_r.rotation':[[0,0,0,-3],[.8,0,0,-6],[1.6,0,0,-3]]});
  an('walk',.6,true,{'leg_l.rotation':sw(38,.6),'leg_r.rotation':sw(-38,.6),'arm_l.rotation':sw(-32,.6),'arm_r.rotation':sw(32,.6),'body.position':bob(1.2,.6),'body.rotation':[[0,-5,4,0],[.3,-5,-4,0],[.6,-5,4,0]]});
  an('pick',.8,false,{'body.rotation':[[0,0,0,0],[.3,-42,0,0],[.4,-42,0,0],[.8,5,0,0]],'body.position':[[0,0,0,0],[.3,0,-2,2],[.4,0,-2,2],[.8,0,0,0]],'arm_l.rotation':[[0,0,0,0],[.3,70,0,0],[.8,...UP]],'arm_r.rotation':[[0,0,0,0],[.3,70,0,0],[.8,...UP]],'head.rotation':[[0,0,0,0],[.3,18,0,0],[.8,-5,0,0]]});
  an('carry',.7,true,{'leg_l.rotation':sw(26,.7),'leg_r.rotation':sw(-26,.7),'arm_l.rotation':hold(.7,...UP),'arm_r.rotation':hold(.7,...UP),'body.position':bob(.8,.7),'body.rotation':[[0,6,0,2],[.35,6,0,-2],[.7,6,0,2]]});
  // Braço erguido ou aberto atravessaria a cabeça: o ombro sai para fora e para baixo.
  const reach=(side,t,k=1)=>[t,side*1.8*k,-1.7*k,0];
  const wide=(a,b)=>({'arm_l.position':[reach(-1,a),reach(-1,b)],'arm_r.position':[reach(1,a),reach(1,b)]});
  an('jump',.5,false,{'arm_l.position':[reach(-1,0,0),reach(-1,.2),reach(-1,.5)],'arm_r.position':[reach(1,0,0),reach(1,.2),reach(1,.5)],'body.position':[[0,0,-1.5,0],[.15,0,0,0],[.5,0,0,0]],'leg_l.position':[[0,0,0,0],[.15,0,1,0],[.5,0,1,0]],'leg_r.position':[[0,0,0,0],[.15,0,.5,0],[.5,0,.5,0]],
    'leg_l.rotation':[[0,0,0,0],[.2,35,0,0],[.5,30,0,0]],'leg_r.rotation':[[0,0,0,0],[.2,-28,0,0],[.5,-22,0,0]],'arm_l.rotation':[[0,0,0,-10],[.2,25,0,-95],[.5,20,0,-80]],'arm_r.rotation':[[0,0,0,10],[.2,25,0,95],[.5,20,0,80]],'head.rotation':[[0,0,0,0],[.2,8,0,0],[.5,6,0,0]]});
  an('fall',.4,true,{...wide(0,.4),'body.rotation':hold(.4,8,0,0),'head.rotation':hold(.4,-8,0,0),'arm_l.rotation':[[0,20,0,-105],[.2,-20,0,-130],[.4,20,0,-105]],'arm_r.rotation':[[0,-20,0,130],[.2,20,0,105],[.4,-20,0,130]],'leg_l.rotation':sw(30,.4),'leg_r.rotation':sw(-30,.4)});
  // Sem joelho: agachar é encurtar a perna.
  const low=y=>[[0,0,y,0],[.8,0,y-.3,0],[1.6,0,y,0]];
  an('crouch',1.6,true,{'body.position':low(-3.85),'body.rotation':hold(1.6,-8,0,0),'head.rotation':hold(1.6,6,0,0),'leg_l.position':hold(1.6,-.5,-3.85,0),'leg_r.position':hold(1.6,.5,-3.85,0),'leg_l.scale':hold(1.6,1.15,.45,1.15),'leg_r.scale':hold(1.6,1.15,.45,1.15),
    'arm_l.rotation':hold(1.6,25,0,-16),'arm_r.rotation':hold(1.6,25,0,16)});
  an('drop',.5,false,{'arm_l.rotation':[[0,...UP],[.22,45,0,-8],[.5,0,0,3]],'arm_r.rotation':[[0,...UP],[.22,45,0,8],[.5,0,0,-3]],'body.rotation':[[0,6,0,0],[.22,-30,0,0],[.5,0,0,0]],'body.position':[[0,0,0,0],[.22,0,-1.5,1.5],[.5,0,0,0]],'head.rotation':[[0,0,0,0],[.22,15,0,0],[.5,0,0,0]]});
  an('push',.8,true,{'body.rotation':hold(.8,-20,0,0),'body.position':bob(.6,.8),'head.rotation':hold(.8,14,0,0),'arm_l.rotation':hold(.8,108,0,0),'arm_r.rotation':hold(.8,108,0,0),'leg_l.rotation':sw(30,.8),'leg_r.rotation':sw(-30,.8)});
  const skid=[[0,0,-1.2,0],[.2,0,-1.6,0],[.4,0,-1.2,0]];
  an('slide',.4,true,{...wide(0,.4),'body.rotation':[[0,20,0,4],[.2,20,0,-4],[.4,20,0,4]],'body.position':skid,'leg_l.position':hold(.4,0,-.4,0),'leg_r.position':hold(.4,0,.3,0),'leg_l.rotation':hold(.4,42,0,0),'leg_r.rotation':hold(.4,20,0,0),'head.rotation':hold(.4,-12,0,0),
    'arm_l.rotation':[[0,30,0,-65],[.2,10,0,-95],[.4,30,0,-65]],'arm_r.rotation':[[0,10,0,95],[.2,30,0,65],[.4,10,0,95]]});
  const hop=[[0,0,0,0],[.15,0,2.2,0],[.3,0,0,0],[.45,0,2.2,0],[.6,0,0,0]];
  an('cheer',.6,true,{...wide(0,.6),'body.position':hop,'leg_l.position':hop,'leg_r.position':hop,'head.rotation':hold(.6,8,0,0),'arm_l.rotation':[[0,0,0,-125],[.15,0,0,-140],[.3,0,0,-125],[.45,0,0,-140],[.6,0,0,-125]],'arm_r.rotation':[[0,0,0,125],[.15,0,0,140],[.3,0,0,125],[.45,0,0,140],[.6,0,0,125]]});
}
async function character(name,build){ await start(name); const R=rig(); skin(name,build(R)); animations(R); await save(name); }

// Cartógrafa: a aparência foi aprovada no teste de arte; não mude blocos, cores nem a ordem (ela define o atlas).
await character('cartografa', R => {
  const coat=(f,x,y,w,h)=>{ if(f==='north'){ if(y===6)return x===4||x===5?P.creme:P.couro; if(x===4||x===5)return y<2?P.creme:mul(P.verde2,.8); } if((f==='south'||f==='east'||f==='west')&&y===6)return P.couro; return shade(P.verde2)(f,x,y,w,h); };
  const cs=[ ...legs(R,trousers('#6B5236',P.bota)), torso(R,coat), cube(R.body,'saia',[-5.5,5.5,-3.5],[11,2.5,7],shade(P.verde)), ...arms(R,sleeve(P.verde2,P.couro,P.pele)), headCube(R,face(P.cabelo)),
    cube(R.body,'mapa',[-2,3,3.2],[4,18,4],(f,x,y,w,h)=>f==='up'||f==='down'?((x+y)%2?P.couro:P.creme):(y<2||y>=h-2||y===8)?P.couro:shade(P.creme)(f,x,y,w,h),[0,0,40],[0,12,5]) ];
  const hat=group('hat',[0,26,0],R.head); hat.rotation=[10,0,0]; const brim=(f,x,y,w,h)=>f==='up'?P.verde2:P.verde;
  cs.push(cube(hat,'aba_a',[-9,26,-6],[18,1.5,12],brim),cube(hat,'aba_b',[-6,26.05,-9],[12,1.5,18],brim),cube(hat,'aba_c',[-7.7,26.1,-7.7],[15.4,1.5,15.4],brim),
    cube(hat,'copa',[-4.5,27.5,-4.5],[9,6,9],(f,x,y,w,h)=>f==='up'?mul(P.verde2,.9):f==='down'?P.verde: y>=h-2?P.creme:y<=4&&f==='north'&&Math.abs(x-4)+Math.abs(y-1.5)<2.6&&y<4?P.creme:P.verde2));
  return cs; });

const BUBBLE=['.oooo.','oo..oo','o.o..o','o....o','oo..oo','.oooo.'];
const PAN=['.ooooo....','oooooooooo','ooooo.....','.ooo......'];
// Na tampa, vista de cima: disco com cabo, a forma que ainda se lê em poucos pixels.
const POT=['.oooo.....','oooooo....','oooooo....','oooooooooo','oooooooooo','oooooo....','oooooo....','.oooo.....'];
const ENVELOPE=['ooooooooo','xxoooooxx','ooxoooxoo','oooxxxooo','ooooooooo'];

// Na bolsa, onde o desenho grande não cabe.
const LETTER=['ooooo','xoxox','oxoxo','ooooo'];

// Mergulhador: capacete redondo com visor, aro de latão e dois cilindros nas costas.
await character('mergulhador', R => {
  const suit=(f,x,y,w,h)=>{ if(y===7)return P.latao; const s=f==='north'&&stamp(BUBBLE,{o:P.bolha},x,y,2,0); return s||shade(P.roxo)(f,x,y,w,h); };
  const helmet=(f,x,y,w,h)=>{ if((f==='east'||f==='west')&&x>=3&&x<w-3&&y>=3&&y<h-3) return (x+y)%5===0?P.bolha:P.latao; return f==='up'?mul(P.roxo,1.5):shade(P.roxo)(f,x,y,w,h); };
  const crown=(f,x,y,w,h)=>f==='up'?stamp(BUBBLE,{o:P.bolha},x,y,Math.floor((w-6)/2),Math.floor((h-6)/2))||mul(P.roxo,1.5):shade(P.roxo)(f,x,y,w,h);
  const brass=shade(P.latao), tank=(f,x,y,w,h)=>y<2||y===6?P.latao:shade('#8C9AA8')(f,x,y,w,h);
  return [ ...legs(R,trousers(P.roxo,'#8A6230')), torso(R,suit), ...arms(R,sleeve(P.roxo,P.latao,'#8A6230')), headCube(R,face('#2A1A12')),
    cube(R.head,'capacete_l',[-6.8,18,-5.5],[1.8,9,11],helmet), cube(R.head,'capacete_r',[5,18,-5.5],[1.8,9,11],helmet),
    cube(R.head,'queixo_l',[-6,16.5,-5.5],[1.5,1.5,10],helmet), cube(R.head,'queixo_r',[4.5,16.5,-5.5],[1.5,1.5,10],helmet),
    cube(R.head,'capacete_fundo',[-5.6,17,4.5],[11.2,11,2],helmet), cube(R.head,'capacete_teto',[-5.6,27,-5.5],[11.2,1.8,10.5],crown),
    cube(R.head,'capacete_topo',[-4,28.8,-4],[8,1.6,8],crown),
    cube(R.head,'aro_cima',[-3.5,26,-6.5],[7,1.5,2],brass), cube(R.head,'aro_baixo',[-3,15.5,-6.5],[6,1,2],brass),
    cube(R.head,'aro_l',[-5.8,19,-6.6],[1.3,6,2],brass), cube(R.head,'aro_r',[4.5,19,-6.6],[1.3,6,2],brass),
    cube(R.head,'canto_no',[-5,24.8,-6.55],[2,2,2],brass), cube(R.head,'canto_ne',[3,24.8,-6.55],[2,2,2],brass),
    cube(R.body,'cilindro_l',[-4.5,6,3],[4,11,3.5],tank), cube(R.body,'cilindro_r',[.5,6,3],[4,11,3.5],tank) ]; });

// Cozinheira: panela na cabeça, com o cabo para o lado, e avental claro.
await character('cozinheira', R => {
  const apron=(f,x,y,w,h)=>(f==='north'&&stamp(PAN,{o:P.tijolo},x,y,0,5))||shade(P.avental)(f,x,y,w,h);
  const pot=(f,x,y,w,h)=>f==='up'?mul(P.ferro,1.35):f==='down'?mul(P.ferro,.7):y>=h-2?P.borda:y===0?mul(P.ferro,1.4):P.ferro;
  const cs=[ ...legs(R,trousers('#4A231C',P.bota)), torso(R,shade(P.tijolo)), cube(R.body,'saia',[-6,4.5,-3.5],[12,4,7],shade(P.tijolo)), cube(R.body,'avental',[-5,5,-4.5],[10,10,1.2],apron),
    ...arms(R,sleeve(P.tijolo,P.avental,P.pele)), headCube(R,face('#3A2018')), cube(R.head,'coque',[-3,21,4.5],[6,6,3],shade('#3A2018')) ];
  const pan=group('panela',[0,27,0],R.head); pan.rotation=[8,0,0];
  octagon(cs,pan,'panela',7,26.5,6,pot);
  // O avental some sob a cabeça na câmera do jogo: o símbolo se repete na tampa, legível de frente.
  const lid=(f,x,y,w,h)=>f==='up'?stamp(POT,{o:P.creme},x,h-1-y,0,0)||mul(P.ferro,1.35):pot('side',x,y,w,h);
  cs.push(cube(pan,'tampa',[-5,32.5,-4],[10,.6,8],lid));
  cs.push(cube(pan,'cabo',[7,29.5,-1.2],[8,2,2.4],(f,x,y,w,h)=>x>=w-3&&(f==='north'||f==='south'||f==='up')?P.borda:shade(P.ferro)(f,x,y,w,h)));
  return cs; });

// Carteiro: boné com aba, bolsa de couro no quadril e alça atravessada.
await character('carteiro', R => {
  const coat=(f,x,y,w,h)=>{ if((f==='north'||f==='south')&&Math.abs((f==='north'?x:w-1-x)-y)<1.5)return P.couro; return (f==='north'&&y===2&&x===7)?P.creme:shade(P.azul)(f,x,y,w,h); };
  const bag=(f,x,y,w,h)=>(f==='north'||f==='south'||f==='east'||f==='west')?stamp(LETTER,{o:P.creme,x:P.tinta},x,y,Math.floor((w-5)/2),2)||(y===0?mul(P.couro,1.3):shade(P.couro)(f,x,y,w,h)):shade(P.couro)(f,x,y,w,h);
  const cap=(f,x,y,w,h)=>(f==='north'&&stamp(ENVELOPE,{o:P.creme,x:'#0F355E'},x,y,1,0))||(f==='up'?mul(P.azul,1.2):y===h-1?'#0F355E':shade(P.azul)(f,x,y,w,h));
  return [ ...legs(R,trousers('#123A66',P.bota)), torso(R,coat), ...arms(R,sleeve(P.azul,P.creme,P.pele)), headCube(R,face('#7A4A22')),
    cube(R.head,'bone',[-6,25.5,-5.5],[12,6,11],cap), cube(R.head,'bone_aba',[-4.5,25.5,-8.5],[9,1.2,3.5],shade('#0F355E')),
    cube(R.body,'bolsa',[5,4,2],[6,8,4.5],bag) ]; });
