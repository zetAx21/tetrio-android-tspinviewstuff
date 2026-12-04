cat << 'EOF' > patch_tspin.mjs
import fs from 'node:fs';
import path from 'node:path';

const gameScreenPath = path.resolve('screens/GameScreen.tsx');
const bundlePath = path.resolve('tspin/howToTSpinBundle.ts');

if (!fs.existsSync(gameScreenPath) || !fs.existsSync(bundlePath)) {
  console.error('Запустите скрипт из корня проекта (где лежат screens/ и tspin/).');
  process.exit(1);
}

fs.copyFileSync(gameScreenPath, gameScreenPath + '.bak');
fs.copyFileSync(bundlePath, bundlePath + '.bak');

// ==========================================
// 1. Патч screens/GameScreen.tsx
// ==========================================
let gs = fs.readFileSync(gameScreenPath, 'utf8');

if (!gs.includes('webviewZoomRef')) {
  gs = gs.replace(
    'const [webviewZoom, setWebviewZoom] = useState<number>(1);',
    'const [webviewZoom, setWebviewZoom] = useState<number>(1);\n  const webviewZoomRef = useRef<number>(1);'
  );
}

gs = gs.replace(
  /const applyZoom = \(zoomLevel: number\) => \{[\s\S]*?\n  \};/,
  `const applyZoom = (zoomLevel: number) => {
    webviewZoomRef.current = zoomLevel;
    webviewRef.current?.injectJavaScript(\`
      (function() {
        document.documentElement.style.zoom = '\${zoomLevel}';
        document.body.style.zoom = '';
        window.dispatchEvent(new Event('resize'));
      })();
      true;
    \`);
  };`
);

gs = gs.replace(
  `          setWebviewZoom(parsed);\n          applyZoom(parsed);`,
  `          webviewZoomRef.current = parsed;\n          setWebviewZoom(parsed);\n          applyZoom(parsed);`
);

gs = gs.replace(
  `  if (params?.viewReplay) {\n    webviewRef.current?.injectJavaScript(\`\n      function simulateDrop`,
  `  useEffect(() => {\n    if (!params?.viewReplay) return;\n    webviewRef.current?.injectJavaScript(\`\n      function simulateDrop`
);

gs = gs.replace(
  `        const dropZone = document.querySelector('menus');\n        dropZone.dispatchEvent(dropEvent);\n      }\n      true;\n    \`);\n  }`,
  `        const dropZone = document.querySelector('#menus');\n        dropZone?.dispatchEvent(dropEvent);\n      }\n      true;\n    \`);\n  }, [params?.viewReplay]);`
);

gs = gs.replace(
  `    const interval = setInterval(() => {\n      removeAds();\n    }, 100);`,
  `    const interval = setInterval(() => {\n      removeAds();\n    }, 2500);`
);

gs = gs.replace(
  `applyZoom(webviewZoom);`,
  `applyZoom(webviewZoomRef.current);`
);

fs.writeFileSync(gameScreenPath, gs, 'utf8');
console.log('[OK] screens/GameScreen.tsx обновлён');

// ==========================================
// 2. Новый движок солвера (SRS+ 180 + All-Mini+ B2B Bridge)
// ==========================================
const SOLVER_CORE = String.raw`(function(){
let e=['I','O','T','S','Z','J','L'],t=['auto','tss','tsd','tst','pc'],
n={I:4,O:2,T:3,S:3,Z:3,J:3,L:3},
r={
  I:[[0,1],[1,1],[2,1],[3,1]],
  O:[[0,0],[1,0],[0,1],[1,1]],
  T:[[1,0],[0,1],[1,1],[2,1]],
  S:[[1,0],[2,0],[0,1],[1,1]],
  Z:[[0,0],[1,0],[1,1],[2,1]],
  J:[[0,0],[0,1],[1,1],[2,1]],
  L:[[2,0],[0,1],[1,1],[2,1]]
};
function i(e,t){return e.map(([e,n])=>[t-1-n,e])}
function a(e){let t=n[e],a=[r[e].map(e=>[e[0],e[1]])];for(let e=1;e<4;e++)a.push(i(a[e-1],t));return a}
let o=Object.fromEntries(e.map(e=>[e,a(e)])),s=[0,1,2,3];
function c(e){return o[e.type][e.rotation].map(([t,n])=>({x:e.x+t,y:e.y-n}))}
function l(e){return{type:e,rotation:0,x:e==='O'?4:3,y:21}}
let p=Object.fromEntries(e.map(e=>[e,o[e].map(e=>{
  let t=Math.max(...e.map(([,e])=>e))+1,n=Array(t).fill(0);
  for(let[t,r]of e)n[r]|=1<<t;
  return{rows:n,minX:Math.min(...e.map(([e])=>e)),maxX:Math.max(...e.map(([e])=>e))}
})]));
function m(e,t,n,r,i){
  let a=p[t][n];
  if(r+a.minX<0||r+a.maxX>=10)return!1;
  for(let t=0;t<a.rows.length;t++){
    let n=a.rows[t];
    if(n===0)continue;
    let o=i-t;
    if(o<0||(!(o>=28)&&(e[o]&(r>=0?n<<r:n>>-r))!==0))return!1;
  }
  return!0;
}
function h(e,t,n){return t<0||t>=10||n<0?!0:n>=28?!1:!!(e[n]&1<<t)}
function isImmobile(e,t,r,x,y){
  return !m(e,t,r,x-1,y)&&!m(e,t,r,x+1,y)&&!m(e,t,r,x,y+1)&&!m(e,t,r,x,y-1);
}
function g(e,t,n,r,i){
  let a=e.slice(),o=p[t][n];
  for(let e=0;e<o.rows.length;e++){
    let t=o.rows[e],n=i-e;
    t!==0&&n>=0&&n<28&&(a[n]|=r>=0?t<<r:t>>-r);
  }
  let s=0,c=0;
  for(let e=0;e<28;e++)a[e]===1023?c++:a[s++]=a[e];
  for(;s<28;s++)a[s]=0;
  return{rows:a,cleared:c};
}
function _(e){let t=28;for(;t>0&&e[t-1]===0;)t--;let n='';for(let r=0;r<t;r++)n+=String.fromCharCode(48+(e[r]>>5),48+(e[r]&31));return n}
let v={
  '0>1':[[0,0],[-1,0],[-1,1],[0,-2],[-1,-2]],
  '1>0':[[0,0],[1,0],[1,-1],[0,2],[1,2]],
  '1>2':[[0,0],[1,0],[1,-1],[0,2],[1,2]],
  '2>1':[[0,0],[-1,0],[-1,1],[0,-2],[-1,-2]],
  '2>3':[[0,0],[1,0],[1,1],[0,-2],[1,-2]],
  '3>2':[[0,0],[-1,0],[-1,-1],[0,2],[-1,2]],
  '3>0':[[0,0],[-1,0],[-1,-1],[0,2],[-1,2]],
  '0>3':[[0,0],[1,0],[1,1],[0,-2],[1,-2]]
},
y={
  '0>1':[[0,0],[1,0],[-2,0],[-2,-1],[1,2]],
  '1>0':[[0,0],[-1,0],[2,0],[-1,-2],[2,1]],
  '1>2':[[0,0],[-1,0],[2,0],[-1,2],[2,-1]],
  '2>1':[[0,0],[-2,0],[1,0],[-2,1],[1,-2]],
  '2>3':[[0,0],[2,0],[-1,0],[2,1],[-1,-2]],
  '3>2':[[0,0],[1,0],[-2,0],[1,2],[-2,-1]],
  '3>0':[[0,0],[1,0],[-2,0],[1,-2],[-2,1]],
  '0>3':[[0,0],[-1,0],[2,0],[2,-1],[-1,2]]
},
k180_t={
  '0>2':[[0,0],[0,1],[1,1],[-1,1],[1,0],[-1,0]],
  '1>3':[[0,0],[1,0],[1,2],[1,1],[0,2],[0,1]],
  '2>0':[[0,0],[0,-1],[-1,-1],[1,-1],[-1,0],[1,0]],
  '3>1':[[0,0],[-1,0],[-1,2],[-1,1],[0,2],[0,1]]
},
k180_s={
  '0>2':[[0,0],[0,1]],
  '1>3':[[0,0],[1,0]],
  '2>0':[[0,0],[0,-1]],
  '3>1':[[0,0],[-1,0]]
};
function b(e,t){return(e+(t==='cw'?1:t==='ccw'?3:2))&3}
function ee(e,t,n){
  if(e==='O')return[[0,0]];
  let k=t+'>'+n;
  if(((t+2)&3)===n)return(e==='T'||e==='L'||e==='J'?k180_t:k180_s)[k]??[[0,0]];
  return(e==='I'?y:v)[k]??[[0,0]];
}
let x=['cw','ccw','180','left','right','drop','down'],S=8192,
C=Object.fromEntries(e.map(e=>[e,[0,1,2,3].map(t=>['cw','ccw','180'].map(n=>ee(e,t,b(t,n)).flatMap(([e,t])=>[e,t])))]));
function w(e,t,n,r){
  let i=t,a=n,o=r;
  return e==='O'?i=0:(e==='S'||e==='Z'||e==='I')&&(t===2?(i=0,o=r-1):t===3&&(i=1,a=n-1)),(i*32+(a+8)<<6)+(o+8);
}
let T=new Int8Array(S),E=new Int8Array(S),D=new Uint8Array(S),O=new Uint8Array(S),
k=new Uint8Array(S),A=new Uint8Array(S),j=new Int16Array(S),M=new Uint8Array(S);
function P(e,t,n,r,i,pt){
  if(i===0)return'none';
  if(pt==='T'){
    let a=t+1,o=n-1,s=h(e,a-1,o+1),c=h(e,a+1,o+1),l=h(e,a-1,o-1),u=h(e,a+1,o-1);
    if(Number(s)+Number(c)+Number(l)+Number(u)>=3){
      return(r===0?s&&c:r===1?c&&u:r===2?l&&u:s&&l)||i===2?'full':'mini';
    }
    return isImmobile(e,'T',r,t,n)?'mini':'none';
  }
  if(pt!=='O'&&isImmobile(e,pt,r,t,n))return'mini';
  return'none';
}
function F(e){let t=e.map(e=>e.y*10+e.x+20).sort((e,t)=>e-t);return((t[0]*300+t[1])*300+t[2])*300+t[3]}
let __VIS=new Uint32Array(24576),__GEN=1;
function I(e,t,n={}){
  let r='type'in n?{start:n,paths:!0}:n,i=r.start??l(t),a=r.paths??!0,wc=r.cells??!0;
  if(!m(e,t,i.rotation,i.x,i.y))return[];
  let mh=0;for(let q=27;q>=0;q--)if(e[q]!==0){mh=q+1;break}
  let sy=i.y;if(!a&&!('start'in r)&&mh+4<sy)sy=mh+4;
  if(++__GEN>=2147483640){__VIS.fill(0);__GEN=1}
  let gId=__GEN,u=0,isO=t==='O',
  d=(x0,y0,r0,k0,p0,a0,c0,t0)=>{
    let idx=((r0*3+(isO?0:k0))*64+(y0+8)<<5)+(x0+8);
    __VIS[idx]===gId||u>=S||(__VIS[idx]=gId,T[u]=x0,E[u]=y0,D[u]=r0,O[u]=k0,j[u]=p0,M[u]=a0,k[u]=c0,A[u]=t0,u++);
  };
  d(i.x,sy,i.rotation,0,-1,255,0,0);
  for(let n=0;n<u;n++){
    let rx=T[n],iy=E[n],qq=D[n],oo=k[n],ss=A[n];
    if(m(e,t,qq,rx-1,iy))d(rx-1,iy,qq,0,n,3,oo,oo);
    if(m(e,t,qq,rx+1,iy))d(rx+1,iy,qq,0,n,4,oo,oo);
    let dy=iy;for(;m(e,t,qq,rx,dy-1);)dy--;
    if(dy!==iy)d(rx,dy,qq,0,n,5,1,ss);
    if((a||iy<=mh+3)&&m(e,t,qq,rx,iy-1))d(rx,iy-1,qq,0,n,6,1,ss);
    if(!isO){
      let u1=(qq+1)&3,f1=C[t][qq][0];
      for(let q=0;q<f1.length;q+=2){let sx=rx+f1[q],ly=iy+f1[q+1];if(m(e,t,u1,sx,ly)){d(sx,ly,u1,q===8?2:1,n,0,oo,oo);break}}
      let u2=(qq+3)&3,f2=C[t][qq][1];
      for(let q=0;q<f2.length;q+=2){let sx=rx+f2[q],ly=iy+f2[q+1];if(m(e,t,u2,sx,ly)){d(sx,ly,u2,q===8?2:1,n,1,oo,oo);break}}
      let u3=(qq+2)&3,f3=C[t][qq][2];
      for(let q=0;q<f3.length;q+=2){let sx=rx+f3[q],ly=iy+f3[q+1];if(m(e,t,u3,sx,ly)){d(sx,ly,u3,1,n,2,oo,oo);break}}
    }
  }
  let f=new Set,pp=[];
  for(let n=0;n<u;n++){
    if(m(e,t,D[n],T[n],E[n]-1))continue;
    let sp=P(e,T[n],E[n],D[n],O[n],t),
        ii=w(t,D[n],T[n],E[n])*3+(sp==='none'?0:sp==='mini'?1:2);
    if(f.has(ii))continue;
    f.add(ii);
    let pose={type:t,rotation:D[n],x:T[n],y:E[n]},ll=wc?c(pose):null,uu=[];
    if(a){for(let e=n;j[e]!==-1;e=j[e])uu.push(x[M[e]]);uu=uu.reverse()}
    pp.push({pose,cells:ll,path:uu,spin:sp,tuck:A[n]===1});
  }
  return pp;
}
function I_turbo(e,t){
  let sp=l(t);
  if(!m(e,t,sp.rotation,sp.x,sp.y))return[];
  let mh=0;for(let q=27;q>=0;q--)if(e[q]!==0){mh=q+1;break}
  if(mh+4>=sp.y)return I(e,t,{paths:!1,cells:!1});
  if(mh<1&&t!=='T')return I_drop(e,t);
  let sy=mh+3;
  if(++__GEN>=2147483640){__VIS.fill(0);__GEN=1}
  let gId=__GEN,u=0,isO=t==='O',
  d=(x0,y0,r0,k0,c0,t0)=>{
    let idx=((r0*3+(isO?0:k0))*64+(y0+8)<<5)+(x0+8);
    __VIS[idx]===gId||u>=S||(__VIS[idx]=gId,T[u]=x0,E[u]=y0,D[u]=r0,O[u]=k0,k[u]=c0,A[u]=t0,u++);
  };
  let rots=isO?[0]:[0,1,2,3];
  for(let r0 of rots){
    let xMin=sp.x,xMax=sp.x;
    for(;m(e,t,r0,xMin-1,sy);)xMin--;
    for(;m(e,t,r0,xMax+1,sy);)xMax++;
    for(let xx=xMin;xx<=xMax;xx++){
      d(xx,sy,r0,0,0,0);
      let dy=sy;for(;m(e,t,r0,xx,dy-1);)dy--;
      if(dy!==sy)d(xx,dy,r0,0,1,0);
    }
  }
  for(let n=0;n<u;n++){
    let rx=T[n],iy=E[n],qq=D[n],oo=k[n],ss=A[n];
    if(iy>mh+3)continue;
    if(m(e,t,qq,rx-1,iy))d(rx-1,iy,qq,0,oo,oo);
    if(m(e,t,qq,rx+1,iy))d(rx+1,iy,qq,0,oo,oo);
    if(m(e,t,qq,rx,iy-1))d(rx,iy-1,qq,0,1,ss);
    let dy=iy;for(;m(e,t,qq,rx,dy-1);)dy--;
    if(dy!==iy)d(rx,dy,qq,0,1,ss);
    if(!isO){
      let u1=(qq+1)&3,f1=C[t][qq][0];
      for(let q=0;q<f1.length;q+=2){let sx=rx+f1[q],ly=iy+f1[q+1];if(m(e,t,u1,sx,ly)){d(sx,ly,u1,q===8?2:1,oo,oo);break}}
      let u2=(qq+3)&3,f2=C[t][qq][1];
      for(let q=0;q<f2.length;q+=2){let sx=rx+f2[q],ly=iy+f2[q+1];if(m(e,t,u2,sx,ly)){d(sx,ly,u2,q===8?2:1,oo,oo);break}}
      let u3=(qq+2)&3,f3=C[t][qq][2];
      for(let q=0;q<f3.length;q+=2){let sx=rx+f3[q],ly=iy+f3[q+1];if(m(e,t,u3,sx,ly)){d(sx,ly,u3,1,oo,oo);break}}
    }
  }
  let f=new Set,pp=[];
  for(let n=0;n<u;n++){
    if(m(e,t,D[n],T[n],E[n]-1))continue;
    let spn=P(e,T[n],E[n],D[n],O[n],t),
        ii=w(t,D[n],T[n],E[n])*3+(spn==='none'?0:spn==='mini'?1:2);
    if(f.has(ii))continue;
    f.add(ii);
    pp.push({pose:{type:t,rotation:D[n],x:T[n],y:E[n]},cells:null,path:null,spin:spn,tuck:A[n]===1});
  }
  return pp;
}
function te(e){
  let t=new Map;
  for(let n of e){
    let k=w(n.pose.type,n.pose.rotation,n.pose.x,n.pose.y),r=t.get(k);
    if(!r||(n.spin!=='none'&&r.spin==='none')||(n.spin==='full'&&r.spin!=='full'))t.set(k,n);
  }
  return[...t.values()];
}
function L(e,t,n,r){let i=F(n),a=I(e,t,{paths:!0}).find(e=>F(e.cells)===i&&e.spin===r);return a?a.path:null}
function I_drop(e,t){
  let sp=l(t);if(!m(e,t,sp.rotation,sp.x,sp.y))return[];
  let mh=0;for(let q=27;q>=0;q--)if(e[q]!==0){mh=q+1;break}
  if(mh+4>=sp.y)return te(I(e,t,{paths:!1,cells:!1}));
  let rots=t==='O'?[0]:t==='I'||t==='S'||t==='Z'?[0,1]:[0,1,2,3],sy=mh+4,res=[],seen=new Set;
  for(let r of rots){
    if(r!==0&&!m(e,t,r,sp.x,sp.y))continue;
    let xMin=sp.x,xMax=sp.x;
    for(;m(e,t,r,xMin-1,sy);)xMin--;
    for(;m(e,t,r,xMax+1,sy);)xMax++;
    for(let xx=xMin;xx<=xMax;xx++){
      let yy=sy;for(;m(e,t,r,xx,yy-1);)yy--;
      let kk=w(t,r,xx,yy);if(seen.has(kk))continue;
      seen.add(kk);
      res.push({pose:{type:t,rotation:r,x:xx,y:yy},cells:null,path:null,spin:'none',tuck:!1});
    }
  }
  return res;
}
let __PC=new Uint8Array(1024);for(let i=1;i<1024;i++)__PC[i]=__PC[i>>1]+(i&1);
let __H=new Int32Array(10);
function colHeightsInto(e,t,n){
  n.fill(0);let r=1023;
  for(let i=t-1;i>=0&&r!==0;i--){let t=e[i]&r;if(t===0)continue;for(let e=0;e<10;e++)t&1<<e&&(n[e]=i+1,r&=~(1<<e))}
}
function countHoles(e,r){
  let a=0,c=0;
  for(let t=r-1;t>=0;t--){let n=e[t]&1023,o=a&~n;o&&(c+=__PC[o]);a|=n}
  return c;
}
function findSmartSlot(e,t,n){
  let r=null,i=Math.min(18,t+1);i<1&&(i=1);
  for(let t=1;t<=i;t++){
    let i=e[t]&1023,a=e[t-1]&1023;if(a===0)continue;
    let o=t+1<24?e[t+1]&1023:0,s=t+2<24?e[t+2]&1023:0,c=t>=2?e[t-2]&1023:1023,
        l=10-__PC[i],u=10-__PC[a];
    for(let e=1;e<=8;e++){
      let d=1<<e;
      if((a&d)!==0||(i&7<<e-1)!==0||(o&d)!==0)continue;
      let f=1<<e-1,p=1<<e+1;
      if((a&f)===0||(a&p)===0||(c&d)===0)continue;
      let m=(o&f)!==0,h=(o&p)!==0;
      if(m&&h)continue;
      if((s&d)!==0&&!m&&!h)continue;
      let ready=(m||h?20:-8)+(__PC[i]>=7&&__PC[a]>=8?16:0);
      let g=76-(l-3+(u-1))*10.5+ready-t*2.4;
      (!r||g>r.score)&&(r={cx:e,cy:t,tst:0,score:g});
    }
    if(n==='tst'&&t>=2&&t<=15){
      let n=t>=3?e[t-3]&1023:1023;
      for(let e=1;e<=8;e++){
        let d=1<<e;
        if((a&d)!==0||(c&d)!==0||(n&d)===0||(i&d)!==0||(o&d)!==0)continue;
        for(let n of[-1,1]){
          let f=e+n,p=e-n;
          if(f<0||f>9||p<0||p>9)continue;
          if((i&1<<f)!==0||(a&1<<f)===0||(c&1<<f)===0||(a&1<<p)===0||(o&1<<p)===0)continue;
          let m=98-(l-2+(u-1)+(10-__PC[c]-1))*8-t*1.8;
          (!r||m>r.score)&&(r={cx:e,cy:t,tst:1,score:m});
        }
      }
    }
  }
  return r;
}
function smartEval(e,t,n){
  let r=0;for(let t=23;t>=0;t--)if(e[t]!==0){r=t+1;break}
  if(t==='pc'){
    let t=0,n=0,i=0;
    for(let a=r-1;a>=0;a--){let r=e[a]&1023;t+=__PC[r];let o=i&~r;o&&(n+=__PC[o]),i|=r}
    if(t===0)return 5e3;
    colHeightsInto(e,r,__H);
    let a=0;for(let e=0;e<9;e++)a+=Math.abs(__H[e]-__H[e+1]);
    return 120-t*4.5-n*55-a*2.5-r*10-(t&1?12:0);
  }
  let i=findSmartSlot(e,r,t);
  colHeightsInto(e,r,__H);
  let wCol=-1,wD=0;
  if(t==='auto'&&r>=3&&r<=12){
    let bw=0;
    for(let q of[0,9]){
      if(i&&Math.abs(q-i.cx)<=1)continue;
      let nh=q===0?__H[1]:__H[8],d=nh-__H[q];
      if(d>=2&&__H[q]<=4){
        let bit=1<<q,ok=1;
        for(let y=0;y<__H[q];y++)if((e[y]&bit)===0){ok=0;break}
        if(ok&&d>bw){bw=d;wCol=q;wD=Math.min(4,d)}
      }
    }
  }
  let a=0,o=0,s=0,c=0,l=0;
  for(let t=r-1;t>=0;t--){
    let n=e[t]&1023,r=a&~n;
    r&&(i&&(t===i.cy?r&=~(7<<i.cx-1):t===i.cy-1?r&=~(1<<i.cx):i.tst&&t===i.cy-2&&(r&=~(1<<i.cx))),r&&(c+=__PC[r],l+=__PC[r&o]+__PC[r&s])),
    s|=o&n,o|=a&n,a|=n;
  }
  let u=0,d=0;
  for(let e=0;e<10;e++){
    e<9&&(!i||e!==i.cx-1&&e!==i.cx)&&e!==wCol&&e+1!==wCol&&(u+=Math.abs(__H[e]-__H[e+1]));
    let t=e===0?24:__H[e-1],n=e===9?24:__H[e+1],wd=Math.min(t,n)-__H[e];
    wd>=3&&(!i||e!==i.cx)&&e!==wCol&&(d+=wd-2);
  }
  return(i?i.score:-35)+(n?65:0)+(wCol!==-1?wD*2.4:0)-c*40-l*11-d*17-u*2.2-(r>10?(r-10)*18+14:r*1.4);
}
function finishBonus(e,t,n){
  return t==='none'||e==='pc'?null:
    e==='tss'?t==='full'&&n===1?950:t==='mini'&&n===1?320:null:
    e==='tsd'?t==='full'&&n===2?1200:null:
    e==='tst'?t==='full'&&n===3?1450:t==='full'&&n===2?680:null:
    t==='full'?(n===2?1220:n===3?1400:n===1?780:null):null;
}
function B_smart(e,t={}){
  let n=t.beam??19,r=t.target??e.target??'auto',i=performance.now()+(t.timeMs??85),
      a=[e.current,...e.queue],o=new Map,isW=!!t.worker,
  s=(e,t,d)=>{
    let useT=d===0||t==='T'||(isW?d<=3:d<=2);
    let md=d===0?'x':useT?'t':'d',k=md+':'+t+':'+_(e),rr=o.get(k);
    if(!rr){
      rr=d===0?I(e,t,{paths:!1,cells:!1}):useT?I_turbo(e,t):I_drop(e,t);
      o.set(k,rr);
    }
    return rr;
  },
  c2=[{rows:e.rows,next:0,hold:e.hold,canHold:e.canHold,steps:[],penalty:0,b2b:!!e.b2b,value:smartEval(e.rows,r,!!e.b2b)}],
  l2=null,cleanStop=!1,u=null;
  for(let d=0;d<a.length+1&&c2.length>0;d++){
    let nxt=[];
    for(let stNode of c2){
      let acts=[];
      stNode.next<a.length&&acts.push({piece:a[stNode.next],hold:!1,next:stNode.next+1,holdAfter:stNode.hold});
      stNode.canHold&&stNode.next<a.length&&(
        stNode.hold===null
          ?(stNode.next+1<a.length&&acts.push({piece:a[stNode.next+1],hold:!0,next:stNode.next+2,holdAfter:a[stNode.next]}))
          :(stNode.hold!==a[stNode.next]&&acts.push({piece:stNode.hold,hold:!0,next:stNode.next+1,holdAfter:a[stNode.next]}))
      );
      let hasT=stNode.hold==='T';
      if(!hasT)for(let q=stNode.next;q<a.length;q++)if(a[q]==='T'){hasT=!0;break}
      let ch=0;for(let q=23;q>=0;q--)if(stNode.rows[q]!==0){ch=q+1;break}
      let curHoles=r!=='pc'?countHoles(stNode.rows,ch):0;
      for(let act of acts){
        for(let mv of s(stNode.rows,act.piece,d)){
          let{rows:sr,cleared:cl}=g(stNode.rows,act.piece,mv.pose.rotation,mv.pose.x,mv.pose.y),
              st={piece:act.piece,hold:act.hold,held:act.hold?a[stNode.next]:null,placement:mv,before:stNode.rows,linesCleared:cl},
              isQuad=act.piece==='I'&&cl===4,
              isSpinClr=cl>0&&mv.spin!=='none',
              skimPen=0;
          if(r==='pc'&&cl>0&&sr.every(e=>e===0)){
            let sc=3e3-stNode.penalty-(stNode.steps.length+1)*10;
            (!l2||sc>l2.score)&&(l2={steps:[...stNode.steps,st],finish:{spin:mv.spin,lines:cl,pc:!0},score:sc},cleanStop=!0);
            continue;
          }
          let fin=act.piece==='T'&&cl>0?finishBonus(r,mv.spin,cl):null;
          if(fin!==null){
            let sc=fin+smartEval(sr,r,!0)*.7-stNode.penalty-(stNode.steps.length+1)*12;
            (!l2||sc>l2.score)&&(l2={steps:[...stNode.steps,st],finish:{spin:mv.spin,lines:cl},score:sc},cleanStop=(r!=='tst'||cl===3));
            continue;
          }
          if(cl>0&&r!=='pc'){
            let ah=countHoles(sr,Math.max(0,ch-cl+4));
            if(isQuad){
              skimPen=r==='auto'?(stNode.b2b?-65:-45):-15;
            }else if(isSpinClr){
              if(stNode.b2b){
                skimPen=ah<=curHoles?-55:-10;
              }else{
                skimPen=ah<=curHoles?-18:22;
              }
            }else{
              if(stNode.b2b){
                skimPen=(ch>=13&&ah<curHoles)?25:115;
              }else if(ah<curHoles){
                skimPen=curHoles>=3?10:45;
              }else{
                skimPen=75;
              }
            }
          }
          let tuckPen=mv.tuck?(act.piece==='T'?4:(isSpinClr?6:22)):0;
          let pen=stNode.penalty+skimPen+tuckPen+(act.hold?4:0)+(act.piece==='T'&&mv.spin==='none'&&!hasT&&r!=='pc'?22:0);
          let nb=isQuad||isSpinClr?!0:cl>0?!1:stNode.b2b;
          let val=smartEval(sr,r,nb)-pen;
          nxt.push({rows:sr,next:act.next,hold:act.holdAfter,canHold:!0,steps:[...stNode.steps,st],penalty:pen,b2b:nb,value:val});
        }
        if(performance.now()>i)break;
      }
      if(performance.now()>i)break;
    }
    if(cleanStop)break;
    let dSet=new Set;
    nxt.sort((e,t)=>t.value-e.value);
    let f=[];
    for(let q of nxt){
      let k=_(q.rows)+'|'+q.next+'|'+q.hold+'|'+(q.b2b?1:0);
      if(!dSet.has(k)&&(dSet.add(k),f.push(q),f.length>=n))break;
    }
    c2=f;
    c2[0]&&(!u||c2[0].steps.length>=u.steps.length)&&(u=c2[0]);
    if(performance.now()>i)break;
  }
  let p=e=>({...e,steps:e.steps.map(e=>{
    let cl=e.placement.cells??c(e.placement.pose);
    return{...e,placement:{...e.placement,cells:cl,path:L(e.before,e.piece,cl,e.placement.spin)??[]}};
  })});
  return l2?p(l2):!u||u.steps.length===0?null:p({steps:u.steps.slice(0,3),finish:null,score:u.value});
}
`;

const WORKER_TAIL = `self.onmessage=e=>{let{id:t,input:n}=e.data,r=performance.now(),a=typeof WorkerGlobalScope!=='undefined'&&self instanceof WorkerGlobalScope,i=B_smart(n,{beam:a?20:16,timeMs:a?85:55,target:n.target??'auto',worker:a});self.postMessage({id:t,plan:i,ms:performance.now()-r,engine:'js-smart'})};})();`;
const FALLBACK_TAIL = `globalThis.__httFallbackSolve=function(n){var r=performance.now();var i=B_smart(n,{beam:16,timeMs:50,target:n.target??'auto',worker:!1});return{plan:i,ms:performance.now()-r,engine:'js-smart'}};})();`;

const NEW_WORKER_STR = SOLVER_CORE + WORKER_TAIL;
const NEW_FALLBACK_STR = SOLVER_CORE + FALLBACK_TAIL;

// Проверяем синтаксис нового солвера
new Function(NEW_WORKER_STR);
new Function(NEW_FALLBACK_STR);

// ==========================================
// 3. Патч tspin/howToTSpinBundle.ts
// ==========================================
let bundle = fs.readFileSync(bundlePath, 'utf8');

// 3a. Обновляем TETRIO_BEFORE_LOAD_SCRIPT (даунскейл захвата до 720p для FPS на Android)
const NEW_BEFORE_LOAD = `(function(){
  if (window.__tspinWebGLHooked) return;
  window.__tspinWebGLHooked = true;
  window.__tspinCaptureWanted = false;
  window.__tspinGlDirty = false;
  window.__tspinLastGlCanvas = null;
  window.__tspinCapturedCanvas = null;
  function wrapDraw(ctx, name) {
    var orig = ctx[name];
    if (typeof orig === 'function') {
      ctx[name] = function() {
        window.__tspinLastGlCanvas = this.__tspinCanvas;
        window.__tspinGlDirty = true;
        return orig.apply(this, arguments);
      };
    }
  }
  var origGetContext = HTMLCanvasElement.prototype.getContext;
  HTMLCanvasElement.prototype.getContext = function(type, attrs) {
    var ctx = origGetContext.call(this, type, attrs);
    if (ctx && (type === 'webgl' || type === 'webgl2' || type === 'experimental-webgl') && !ctx.__tspinWrapped) {
      ctx.__tspinWrapped = true;
      ctx.__tspinCanvas = this;
      wrapDraw(ctx, 'drawElements');
      wrapDraw(ctx, 'drawArrays');
      wrapDraw(ctx, 'drawElementsInstanced');
      wrapDraw(ctx, 'drawArraysInstanced');
    }
    return ctx;
  };
  var capCanvas = null, capCtx = null, lastCapAt = 0, origRAF = window.requestAnimationFrame;
  if (typeof origRAF === 'function') {
    window.requestAnimationFrame = function(cb) {
      return origRAF.call(window, function(ts) {
        window.__tspinGlDirty = false;
        var res;
        try { res = cb.call(this, ts); } finally {
          if (window.__tspinGlDirty && window.__tspinCaptureWanted) {
            var src = document.querySelector('#pixi') || window.__tspinLastGlCanvas;
            if (src && src.width > 32 && src.height > 32) {
              var now = performance.now();
              if (now - lastCapAt >= 50) {
                lastCapAt = now;
                try {
                  var scale = src.height > 720 ? 720 / src.height : 1;
                  var cw = Math.max(32, Math.round(src.width * scale));
                  var ch = Math.max(32, Math.round(src.height * scale));
                  if (!capCanvas) { capCanvas = document.createElement('canvas'); capCtx = capCanvas.getContext('2d', { willReadFrequently: true }); }
                  if (capCanvas.width !== cw || capCanvas.height !== ch) { capCanvas.width = cw; capCanvas.height = ch; }
                  if (capCtx) {
                    capCtx.fillStyle = '#000';
                    capCtx.fillRect(0, 0, cw, ch);
                    capCtx.drawImage(src, 0, 0, cw, ch);
                    window.__tspinCapturedCanvas = capCanvas;
                  }
                } catch (_) {}
              }
            }
          }
        }
        return res;
      });
    };
  }
})();
true;`;

new Function(NEW_BEFORE_LOAD);

const beforeMatch = bundle.match(/export const TETRIO_BEFORE_LOAD_SCRIPT = ("[\s\S]*?");\n/);
if (!beforeMatch) throw new Error('Не найден TETRIO_BEFORE_LOAD_SCRIPT');
bundle = bundle.replace(beforeMatch[1], JSON.stringify(NEW_BEFORE_LOAD));

// 3b. Декодируем HOW_TO_TSPIN_INJECT_SCRIPT
const injectMatch = bundle.match(/export const HOW_TO_TSPIN_INJECT_SCRIPT = ("[\s\S]*?");\n/);
if (!injectMatch) throw new Error('Не найден HOW_TO_TSPIN_INJECT_SCRIPT');
let code = JSON.parse(injectMatch[1]);

function replaceBetween(str, startMark, endMark, replacement, label) {
  const sIdx = str.indexOf(startMark);
  if (sIdx === -1) throw new Error('Не найден маркер начала: ' + label);
  const from = sIdx + startMark.length;
  const eIdx = str.indexOf(endMark, from);
  if (eIdx === -1) throw new Error('Не найден маркер конца: ' + label);
  return str.slice(0, from) + replacement + str.slice(eIdx);
}

// Заменяем 3 копии солвера
code = replaceBetween(
  code,
  'var __SOLVER_WORKER_BODY = ',
  ';\n  var __SOLVER_WORKER_CODE',
  JSON.stringify(NEW_WORKER_STR),
  '__SOLVER_WORKER_BODY'
);

code = replaceBetween(
  code,
  'selfShim.self = selfShim;\n    (function(self) {\n',
  '\n    })(selfShim);',
  NEW_WORKER_STR,
  '__inlineWasmPort'
);

code = replaceBetween(
  code,
  'if (!keptOpen && !responded) resolve(undefined);\n        });\n      }\n    }\n  };\n\n',
  '\nvar __pieceMod=',
  NEW_FALLBACK_STR,
  '__httFallbackSolve'
);

// Ускоряем детектор локов (2 кадра вместо 3)
code = code.replace(
  'constructor(e={}){this.stableFrames=e.stableFrames??3,this.resyncFrames=e.resyncFrames??5,this.lostFrames=e.lostFrames??10}',
  'constructor(e={}){this.stableFrames=e.stableFrames??2,this.resyncFrames=e.resyncFrames??4,this.lostFrames=e.lostFrames??10}'
);

// Исправляем ce() под реальный размер захваченного кадра (t, n)
code = code.replace(
  'var sx=(c.width/cr.width)*zx,sy=(c.height/cr.height)*zy;return{scale:(sx+sy)/2,scaleX:sx,scaleY:sy,offsetX:(hr.left-cr.left)*(c.width/cr.width),offsetY:(hr.top-cr.top)*(c.height/cr.height)};',
  'var sx=(t/cr.width)*zx,sy=(n/cr.height)*zy;return{scale:(sx+sy)/2,scaleX:sx,scaleY:sy,offsetX:(hr.left-cr.left)*(t/cr.width),offsetY:(hr.top-cr.top)*(n/cr.height)};'
);

// Обновляем Se (BFS для adapt), q (лейблы спинов), Ce (форматирование клавиш 180°)
const NEW_OFFSCREEN_BFS = `var he={"0>1":[[0,0],[-1,0],[-1,1],[0,-2],[-1,-2]],"1>0":[[0,0],[1,0],[1,-1],[0,2],[1,2]],"1>2":[[0,0],[1,0],[1,-1],[0,2],[1,2]],"2>1":[[0,0],[-1,0],[-1,1],[0,-2],[-1,-2]],"2>3":[[0,0],[1,0],[1,1],[0,-2],[1,-2]],"3>2":[[0,0],[-1,0],[-1,-1],[0,2],[-1,2]],"3>0":[[0,0],[-1,0],[-1,-1],[0,2],[-1,2]],"0>3":[[0,0],[1,0],[1,1],[0,-2],[1,-2]]},ge={"0>1":[[0,0],[1,0],[-2,0],[-2,-1],[1,2]],"1>0":[[0,0],[-1,0],[2,0],[-1,-2],[2,1]],"1>2":[[0,0],[-1,0],[2,0],[-1,2],[2,-1]],"2>1":[[0,0],[-2,0],[1,0],[-2,1],[1,-2]],"2>3":[[0,0],[2,0],[-1,0],[2,1],[-1,-2]],"3>2":[[0,0],[1,0],[-2,0],[1,2],[-2,-1]],"3>0":[[0,0],[1,0],[-2,0],[1,-2],[-2,1]],"0>3":[[0,0],[-1,0],[2,0],[2,-1],[-1,2]]},k180_ot={"0>2":[[0,0],[0,1],[1,1],[-1,1],[1,0],[-1,0]],"1>3":[[0,0],[1,0],[1,2],[1,1],[0,2],[0,1]],"2>0":[[0,0],[0,-1],[-1,-1],[1,-1],[-1,0],[1,0]],"3>1":[[0,0],[-1,0],[-1,2],[-1,1],[0,2],[0,1]]},k180_os={"0>2":[[0,0],[0,1]],"1>3":[[0,0],[1,0]],"2>0":[[0,0],[0,-1]],"3>1":[[0,0],[-1,0]]};function _e(e,t){return(e+(t===\`cw\`?1:t===\`ccw\`?3:2))%4}function ve(e,t,n){if(e===\`O\`)return[[0,0]];let k=t+\`>\`+n;if((t+2)%4===n)return(e===\`T\`||e===\`L\`||e===\`J\`?k180_ot:k180_os)[k]??[[0,0]];return(e===\`I\`?ge:he)[k]??[[0,0]]}var I=[\`cw\`,\`ccw\`,\`180\`,\`left\`,\`right\`,\`drop\`,\`down\`],L=8192,ye=Object.fromEntries([\`I\`,\`O\`,\`T\`,\`S\`,\`Z\`,\`J\`,\`L\`].map(e=>[e,[0,1,2,3].map(t=>[\`cw\`,\`ccw\`,\`180\`].map(n=>ve(e,t,_e(t,n)).flatMap(([e,t])=>[e,t])))]));function be(e,t,n,r){let i=t,a=n,o=r;return e===\`O\`?i=0:(e===\`S\`||e===\`Z\`||e===\`I\`)&&(t===2?(i=0,o=r-1):t===3&&(i=1,a=n-1)),(i*32+(a+8)<<6)+(o+8)}var R=new Int8Array(L),z=new Int8Array(L),B=new Uint8Array(L),V=new Uint8Array(L),H=new Uint8Array(L),U=new Uint8Array(L),W=new Int16Array(L),G=new Uint8Array(L),K=new Uint8Array(24576);function isImOff(e,t,r,x,y){return!N(e,t,r,x-1,y)&&!N(e,t,r,x+1,y)&&!N(e,t,r,x,y+1)&&!N(e,t,r,x,y-1)}function xe(e,t,n,r,i,pt){if(i===0)return\`none\`;if(pt===\`T\`){let a=t+1,o=n-1,s=P(e,a-1,o+1),c=P(e,a+1,o+1),l=P(e,a-1,o-1),u=P(e,a+1,o-1);if(Number(s)+Number(c)+Number(l)+Number(u)>=3)return(r===0?s&&c:r===1?c&&u:r===2?l&&u:s&&l)||i===2?\`full\`:\`mini\`;return isImOff(e,\`T\`,r,t,n)?\`mini\`:\`none\`}return pt!==\`O\`&&isImOff(e,pt,r,t,n)?\`mini\`:\`none\`}function Se(e,t,r={}){let i=\`type\`in r?{start:r,paths:!0}:r,a=i.start??h(t),o=i.paths??!0;if(!N(e,t,a.rotation,a.x,a.y))return[];let isO=t===\`O\`;K.fill(0);let c=(e,t,n,r)=>((n*3+r)*64+(t+8)<<5)+(e+8),l=0,u=(e,t,n,r,i,a,o,u)=>{let d=c(e,t,n,isO?0:r);K[d]||l>=L||(K[d]=1,R[l]=e,z[l]=t,B[l]=n,V[l]=r,W[l]=i,G[l]=a,H[l]=o,U[l]=u,l++)};u(a.x,a.y,a.rotation,0,-1,255,0,0);for(let n=0;n<l;n++){let r=R[n],i=z[n],a=B[n],o=H[n],s=U[n];for(let c=0;c<I.length;c++){let l=I[c];if(l===\`left\`||l===\`right\`){let s=l===\`left\`?-1:1;N(e,t,a,r+s,i)&&u(r+s,i,a,0,n,c,o,o)}else if(l===\`down\`){N(e,t,a,r,i-1)&&u(r,i-1,a,0,n,c,1,s)}else if(l===\`drop\`){let o=i;for(;N(e,t,a,r,o-1);)o--;o!==i&&u(r,o,a,0,n,c,1,s)}else if(!isO){let s=l===\`cw\`?0:l===\`ccw\`?1:2,d=(a+(s===0?1:s===1?3:2))%4,f=ye[t][a][s];for(let q=0;q<f.length;q+=2){let sx=r+f[q],ly=i+f[q+1];if(N(e,t,d,sx,ly)){u(sx,ly,d,s<2&&q===8?2:1,n,c,o,o);break}}}}}let d=new Set,f=[];for(let r=0;r<l;r++){if(N(e,t,B[r],R[r],z[r]-1))continue;let i=xe(e,R[r],z[r],B[r],V[r],t),a=be(t,B[r],R[r],z[r])*3+(i===\`none\`?0:i===\`mini\`?1:2);if(d.has(a))continue;d.add(a);let c={type:t,rotation:B[r],x:R[r],y:z[r]},l=n(c),u=[];if(o){for(let e=r;W[e]!==-1;e=W[e])u.push(I[G[e]]);u=u.reverse()}f.push({pose:c,cells:l,path:u,spin:i,tuck:U[r]===1})}return f}function q(e,t,p=\`T\`){let n=[\`Zero\`,\`Single\`,\`Double\`,\`Triple\`][t]??\`\${t}\`;return e===\`none\`?t===4?\`Quad\`:t>0?\`\${n}\`:\`No clear\`:(p&&p!==\`T\`?\`\${p}-Spin \`: \`T-Spin \`)+(e===\`mini\`?\`Mini \`: \`\`)+n}function Ce(e){if(e.length===0)return[\`⤓\`];let t=[],n=e.findIndex(e=>e===\`drop\`||e===\`down\`),r=(e,t,n,r)=>e===\`cw\`?n&&r?\`↻\${t>1?\` ×\${t}\`:\`\`} spin\`:t>1?\`↻ ×\${t}\`:\`↻\`:e===\`ccw\`?n&&r?\`↺\${t>1?\` ×\${t}\`:\`\`} spin\`:t>1?\`↺ ×\${t}\`:\`↺\`:e===\`180\`?n&&r?\`180°\${t>1?\` ×\${t}\`:\`\`} spin\`:t>1?\`180° ×\${t}\`:\`180°\`:e===\`left\`?\`← \${t}\`:e===\`right\`?\`→ \${t}\`:\`\`,i=0;for(;i<e.length;){let a=e[i];if(a===\`drop\`||a===\`down\`){for(;i<e.length&&(e[i]===\`drop\`||e[i]===\`down\`);)i++;t.push(i>=e.length?\`⤓\`:\`⇣ soft drop\`);continue}let o=0;for(;i<e.length&&e[i]===a;)o++,i++;t.push(r(a,o,n!==-1&&i>n,i>=e.length))}return e[e.length-1]!==\`drop\`&&e[e.length-1]!==\`down\`&&t.push(\`⤓\`),t}`;

code = replaceBetween(
  code,
  'var he={',
  'var we=400,Te=',
  NEW_OFFSCREEN_BFS.slice('var he={'.length) + 'var we=400,Te=',
  'offscreen_bfs'
);
// Убираем дубликат var we=400,Te= образованный replaceBetween
code = code.replace('var we=400,Te=var we=400,Te=', 'var we=400,Te=');

// Обновляем Oe.view() и Oe.onLock() для показа промежуточных All-Spin и сохранения B2B
const OLD_VIEW_TAIL = `if(r.finish){let n=q(r.finish.spin,r.finish.lines),a=r.steps[r.steps.length-1],u=r.steps.length-i;if(i===r.steps.length-1)return{target:t,status:\`now\`,headline:o?\`Hold, then spin the T into the purple ghost: \${n}!\`:\`\${n} now! Spin the T into the purple ghost.\`,place:s,slot:a.placement.cells,spin:n,piecesLeft:u,sim:m,pattern:[],stats:e};let d=r.steps.slice(i,-1).some(e=>e.linesCleared>0);return{target:t,status:\`soon\`,headline:\`\${c} on the ghost. (Building toward a \${n}.)\`,place:s,slot:d?[]:a.placement.cells,spin:n,piecesLeft:u,sim:m,pattern:l,stats:e}}return{target:t,status:\`build\`,headline:\`\${c} on the ghost. (Building toward a \${n}.)\`,place:s,slot:[],spin:null,piecesLeft:0,sim:m,pattern:l,stats:e}`;

const NEW_VIEW_TAIL = `if(a.placement.spin!==\`none\`&&a.linesCleared>0&&(i<r.steps.length-1||!r.finish)){let mid=q(a.placement.spin,a.linesCleared,a.piece);return{target:t,status:\`now\`,headline:o?\`Hold, then \${a.piece}-spin to keep B2B: \${mid}!\`:\`\${mid} now! Spin the \${a.piece} to keep B2B.\`,place:s,slot:a.placement.cells,spin:mid,piecesLeft:1,sim:m,pattern:[],stats:e}}if(r.finish){let fStep=r.steps[r.steps.length-1],n=q(r.finish.spin,r.finish.lines,fStep.piece),u=r.steps.length-i;if(i===r.steps.length-1)return{target:t,status:\`now\`,headline:o?\`Hold, then spin the \${fStep.piece} into the purple ghost: \${n}!\`:\`\${n} now! Spin the \${fStep.piece} into the purple ghost.\`,place:s,slot:fStep.placement.cells,spin:n,piecesLeft:u,sim:m,pattern:[],stats:e};let d=r.steps.slice(i,-1).some(e=>e.linesCleared>0);return{target:t,status:\`soon\`,headline:\`\${c} on the ghost. (Building toward a \${n}.)\`,place:s,slot:d?[]:fStep.placement.cells,spin:n,piecesLeft:u,sim:m,pattern:l,stats:e}}return{target:t,status:\`build\`,headline:\`\${c} on the ghost. (Building toward a \${n}.)\`,place:s,slot:[],spin:null,piecesLeft:0,sim:m,pattern:l,stats:e}`;

if (!code.includes(OLD_VIEW_TAIL)) throw new Error('Не найден OLD_VIEW_TAIL в Oe.view()');
code = code.replace(OLD_VIEW_TAIL, NEW_VIEW_TAIL);

// Фикс finish в sim (в Oe.view) с учётом имени фигуры:
code = code.replace(
  'finish:d&&r.finish?q(r.finish.spin,r.finish.lines):u&&i===r.steps.length-1?`Perfect Clear`:null',
  'finish:d&&r.finish?q(r.finish.spin,r.finish.lines,f.piece):u&&i===r.steps.length-1?`Perfect Clear`:null'
);

const OLD_ONLOCK = `onLock(e){let t=!1;if(e.piece===\`T\`&&e.linesCleared>0){let n=Ae(e.boardBefore,e.cells);t=n!==null,n===\`mini\`?this.stats.minis++:n===\`full\`&&(e.linesCleared===1?this.stats.tss++:e.linesCleared===2?this.stats.tsd++:this.stats.tst++)}e.linesCleared>0&&(this.chain=t||e.linesCleared===4?this.chain+1:0),e.linesCleared>0&&ke(e.boardBefore,e.cells)&&this.stats.pcs++;let n=this.plan?.steps[this.stepIndex];n&&n.piece===e.piece&&c(n.placement.cells)===c(e.cells)?(this.stepIndex++,this.holdDone=!1,this.plan&&this.stepIndex>=this.plan.steps.length&&(this.plan.finish&&this.stats.plansFollowed++,this.invalidate())):(this.plan&&this.stats.offPlan++,this.invalidate())}`;

const NEW_ONLOCK = `onLock(e){let t=!1,n=this.plan?.steps[this.stepIndex],matched=!!(n&&n.piece===e.piece&&c(n.placement.cells)===c(e.cells));if(e.linesCleared>0){if(e.piece===\`T\`){let sp=Ae(e.boardBefore,e.cells);if(sp===null&&BeIm(e.boardBefore,e.cells))sp=\`mini\`;t=sp!==null;sp===\`mini\`?this.stats.minis++:sp===\`full\`&&(e.linesCleared===1?this.stats.tss++:e.linesCleared===2?this.stats.tsd++:this.stats.tst++);}else if(e.piece!==\`O\`){if((matched&&n.placement.spin!==\`none\`)||BeIm(e.boardBefore,e.cells)){t=!0;this.stats.minis++;}}this.chain=t||e.linesCleared===4?this.chain+1:0;ke(e.boardBefore,e.cells)&&this.stats.pcs++;}matched?(this.stepIndex++,this.holdDone=!1,this.plan&&this.stepIndex>=this.plan.steps.length&&(this.plan.finish&&this.stats.plansFollowed++,this.invalidate())):(this.plan&&this.stats.offPlan++,this.invalidate())}`;

if (!code.includes(OLD_ONLOCK)) throw new Error('Не найден OLD_ONLOCK в Oe');
code = code.replace(
  OLD_ONLOCK,
  NEW_ONLOCK
);

// Добавляем helper BeIm рядом с ke/Ae
code = code.replace(
  'function ke(e,t){',
  'function BeIm(e,t){let n=e.length,occ=(x,y)=>{if(x<0||x>=10||y<0)return!0;let i=n-1-y;return i>=0&&i<n&&e[i][x]!==\`. \`[0]};for(let[dx,dy]of[[-1,0],[1,0],[0,1],[0,-1]]){let ok=!0;for(let c of t)if(occ(c.x+dx,c.y+dy)){ok=!1;break}if(ok)return!1}return!0}function ke(e,t){'
);

// Проверяем синтаксис итогового HOW_TO_TSPIN_INJECT_SCRIPT
new Function(code);

bundle = bundle.replace(injectMatch[1], JSON.stringify(code));
fs.writeFileSync(bundlePath, bundle, 'utf8');
console.log('[OK] tspin/howToTSpinBundle.ts обновлён и прошёл проверку синтаксиса!');
EOF
node patch_tspin.mjs && rm patch_tspin.mjs