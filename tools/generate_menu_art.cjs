// Regenerate the four menu SVG backgrounds with Node.js.
const fs=require('fs');const path=require('path');
let seed=41;function rand(){seed=(seed*1664525+1013904223)>>>0;return seed/4294967296}
const out=path.join(__dirname,'..','assets');
const palettes={
 inventory:['#111b20','#354940','#c4a46d','#719088'],
 talents:['#101820','#293c39','#d2b778','#72998c'],
 achievements:['#181722','#483840','#d4ac66','#a07363'],
 settings:['#141c25','#314450','#a8b7b4','#b99b6a']
};
function line(x1,y1,x2,y2,c,w=1,o=1){return `<path d="M${x1.toFixed(1)} ${y1.toFixed(1)}L${x2.toFixed(1)} ${y2.toFixed(1)}" stroke="${c}" stroke-width="${w}" opacity="${o}" fill="none"/>`}
function circle(x,y,r,c,o=1,stroke='none',w=1){return `<circle cx="${x}" cy="${y}" r="${r}" fill="${c}" opacity="${o}" stroke="${stroke}" stroke-width="${w}"/>`}
function ring(x,y,r,c,opacity=1){return circle(x,y,r,'none',opacity,c,1.4)}
function dial(x,y,r,c){let a=ring(x,y,r,c,.52)+ring(x,y,r-7,c,.28)+ring(x,y,r*.72,c,.34);
 for(let i=0;i<120;i++){let t=i*Math.PI/60,ri=r-(i%5===0?16:6);a+=line(x+Math.cos(t)*ri,y+Math.sin(t)*ri,x+Math.cos(t)*r,y+Math.sin(t)*r,c,i%5===0?1.7:.8,.42)}
 return a}
function arch(x,y,w,h,c){return `<path d="M${x-w/2} ${y+h}V${y+w*.45}Q${x-w/2} ${y+w*.15} ${x} ${y}Q${x+w/2} ${y+w*.15} ${x+w/2} ${y+w*.45}V${y+h}" fill="none" stroke="${c}" stroke-width="3" opacity=".42"/>`}
for(const [kind,p] of Object.entries(palettes)){
 const [dark,mid,gold,mist]=p;seed=kind.length*1234;
 let a=`<svg xmlns="http://www.w3.org/2000/svg" width="1280" height="720" viewBox="0 0 1280 720"><defs>
 <linearGradient id="sky" x2="0" y2="1"><stop stop-color="${dark}"/><stop offset="1" stop-color="${mid}"/></linearGradient>
 <radialGradient id="glow"><stop stop-color="${gold}" stop-opacity=".34"/><stop offset=".55" stop-color="${mist}" stop-opacity=".12"/><stop offset="1" stop-color="${dark}" stop-opacity="0"/></radialGradient>
 <linearGradient id="metal" x2=".8" y2="1"><stop stop-color="${gold}"/><stop offset=".48" stop-color="${mid}"/><stop offset="1" stop-color="${dark}"/></linearGradient>
 <pattern id="hatch" width="7" height="7" patternUnits="userSpaceOnUse"><path d="M0 7L7 0" stroke="${mist}" stroke-opacity=".14" stroke-width="1"/></pattern>
 </defs><rect width="1280" height="720" fill="url(#sky)"/>`;
 let cx=kind==='achievements'?315:kind==='talents'?640:950,cy=kind==='talents'?390:320;
 a+=`<ellipse cx="${cx}" cy="${cy}" rx="510" ry="410" fill="url(#glow)"/>`;
 // Etched clouds and fine paper grain.
 for(let i=0;i<700;i++){let x=rand()*1280,y=rand()*720;a+=circle(+x.toFixed(1),+y.toFixed(1),+(rand()*.85+.18).toFixed(1),rand()>.5?gold:mist,.04+rand()*.13)}
 if(kind==='inventory'){
  for(let k=0;k<4;k++)a+=arch(950,56+k*12,490-k*30,610-k*12,gold);
  for(let side of [-1,1]){let x=950+side*252;
   a+=`<path d="M${x-15} 660L${x-10} 195L${x} 122L${x+10} 195L${x+15} 660Z" fill="${dark}" stroke="${gold}" stroke-opacity=".35"/>`;
   for(let y=210;y<640;y+=26)a+=line(x-9,y,x+9,y-9,gold,1,.28);
  }
  a+=`<path d="M715 646Q950 607 1185 646L1210 695H690Z" fill="${dark}" stroke="${gold}" stroke-opacity=".35"/>`;
  a+=`<path d="M821 644L833 603Q950 573 1067 603L1079 644Z" fill="url(#metal)" stroke="${gold}" stroke-opacity=".55" stroke-width="2"/><path d="M836 611H1064V639H836Z" fill="${dark}" stroke="${gold}" stroke-opacity=".5"/><path d="M936 603H964V631L950 640L936 631Z" fill="${gold}" opacity=".66"/>`;
  for(let i=0;i<9;i++)a+=circle(845+i*26,621,2,gold,.65);
 }else if(kind==='talents'){
  a+=dial(640,365,286,gold)+ring(640,365,238,mist,.26);
  for(let side of [-1,1]){
   let x=640+side*475;a+=arch(x,85,220,590,mist);
   for(let j=0;j<20;j++){let y=175+j*23;a+=line(x-66,y,x+66,y-22,gold,.8,.16)}
  }
  for(let i=0;i<42;i++){let t=i*Math.PI*2/42,r=170+rand()*95,x=640+Math.cos(t)*r,y=365+Math.sin(t)*r;
   a+=line(640+Math.cos(t)*65,365+Math.sin(t)*65,x,y,mist,1,.2)+circle(+x.toFixed(1),+y.toFixed(1),3,gold,.6);
  }
  a+=ring(640,365,52,gold,.5);
 }else if(kind==='achievements'){
  a+=dial(315,320,228,gold)+arch(315,65,435,565,gold);
  a+=`<g stroke="${gold}" stroke-width="3" stroke-opacity=".65"><path d="M232 214Q315 188 398 214L383 322Q362 374 315 389Q268 374 247 322Z" fill="url(#metal)"/><path d="M239 234Q168 215 190 288Q207 326 251 322M391 234Q462 215 440 288Q423 326 379 322" fill="none"/><path d="M300 382H330L341 437H375V455H255V437H289Z" fill="url(#metal)"/></g>`;
  a+=`<path d="M315 245L324 268L349 270L330 286L336 311L315 297L294 311L300 286L281 270L306 268Z" fill="${gold}" opacity=".8"/>`;
  for(let side of [-1,1])for(let i=0;i<11;i++){let t=.3+i*.105,x=315+side*Math.sin(t)*171,y=455-i*14;
    a+=`<ellipse cx="${x}" cy="${y}" rx="6" ry="16" transform="rotate(${side*(35+i*4)} ${x} ${y})" fill="${gold}" opacity=".42"/>`}
 }else{
  a+=dial(950,350,236,gold)+dial(950,350,158,mist)+ring(950,350,94,gold,.5);
  for(let i=0;i<8;i++){let t=i*Math.PI/4,x=950+Math.cos(t)*115,y=350+Math.sin(t)*115;a+=line(950,350,x,y,gold,2,.48)+circle(+x.toFixed(1),+y.toFixed(1),6,mid,.9,gold,1)}
  a+=circle(950,350,31,'url(#metal)',1,gold,2);
  for(let x of [710,1190]){a+=arch(x,92,98,580,mist);for(let y=165;y<620;y+=22)a+=line(x-21,y,x+21,y-10,gold,1,.23)}
 }
 // Border engravings and low foreground.
 a+=`<path d="M0 681Q210 650 435 688T860 679T1280 665V720H0Z" fill="${dark}" opacity=".55"/><rect x="12" y="12" width="1256" height="696" fill="none" stroke="${gold}" stroke-opacity=".23"/>`;
 for(let x of [18,1262])for(let y of [18,702])a+=circle(x,y,3,gold,.6);
 a+='</svg>';fs.writeFileSync(path.join(out,kind+'_background.svg'),a);
}
