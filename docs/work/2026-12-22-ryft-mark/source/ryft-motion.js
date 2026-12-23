const ink='#101211',lime='#d1fa38', mono='#f7f8f6'
const f="M9 82L24 42C30.5 24 43 15 61 15C77 15 88 24 88 36C88 49 79 58 65 61L83 82H60L45 62C39 54 43 46.5 52 46.5H57C65 46.5 69 43 69 38C69 33.5 65 31 59 31C50 31 44 36 41 45L27 82Z"
const R=[[9,82],[24,42],[30.5,24,43,15,61,15],[77,15,88,24,88,36],[88,49,79,58,65,61],[83,82],[60,82],[45,62],[39,54,43,46.5,52,46.5],[57,46.5],[65,46.5,69,43,69,38],[69,33.5,65,31,59,31],[50,31,44,36,41,45],[27,82]]
const Y='M0 16H20L26 40L49 16H72L32 58L23 82H4L13 57Z'
const F='M0 82L20 28Q24 16 37 16H78L72 32H41Q37 32 36 36L33 44H65L59 59H27L19 82Z'
const T='M0 32L6 16H72L66 32H43L24 82H5L24 32Z'
const letters=[[Y,93],[F,143],[T,221]]
const fmt=n=>Math.round(n*1000)/1000
const tr=(s,cx=49,cy=48)=>'translate(50 50)scale('+s+')translate('+(-cx)+' '+(-cy)+')'
function svg(body,sz=1024,v='0 0 100 100',height=sz){return '<svg xmlns="http://www.w3.org/2000/svg" width="'+sz+'" height="'+height+'" viewBox="'+v+'">'+body+'</svg>'}
const clamp=x=>Math.min(1,Math.max(0,x))
function step(a,b,t){const x=clamp((t-a)/(b-a));return x*x*(3-2*x)}
const ease=(a,b,t)=>{const u=clamp((t-a)/(b-a));return 1-Math.pow(1-u,4)}
const grad=(id,colors,from='0% 0%',to='100% 100%')=>{let [x,y]=from.split(' '),[X,Y]=to.split(' ');return '<linearGradient id="'+id+'" x1="'+x+'" y1="'+y+'" x2="'+X+'" y2="'+Y+'">'+colors.map(([p,c])=>'<stop offset="'+p+'%" stop-color="'+c+'"/>').join('')+'</linearGradient>'}
const shades=grad('bg',[[0,'#e1ff6b'],[47,'#d1fa38'],[100,'#b9ed19']],'26% 0%','76% 100%')+grad('bk',[[0,'#252824'],[60,'#101210'],[100,'#090a09']])+grad('fold',[[0,'#282d25'],[22,'#171a16'],[55,'#090b0a'],[76,'#191c17'],[100,'#292d26']],'20% 5%','65% 100%')+grad('neon',[[0,'#efffab'],[30,'#dcff5c'],[68,'#cefb29'],[100,'#afdb15']],'25% 0%','68% 100%')+grad('leg',[[0,'#050604'],[55,'#10120f'],[100,'#34392e']],'0% 15%','60% 100%')+grad('legD',[[0,'#81a30c'],[60,'#c7ef23'],[100,'#e3ff70']],'0% 15%','60% 100%')
function tile(variant='lime',small=false,r=0,flat=false) {
 let dark=variant=='dark',gray=variant=='tinted',bg=gray?'#181818':dark?(flat?ink:'url(#bk)'):flat?lime:'url(#bg)',fg=gray?'#e7e7e7':dark?(flat?lime:'url(#neon)'):flat?ink:'url(#fold)'
 let mark=small?'M7 83L22 42C29 23 43 14 61 14C78 14 90 23 90 36C90 50 80 59 67 62L85 83H60L46 63C40.5 55 44 46 54 46H57C65 46 69 43 69 38C69 34 65 31 59 31C49 31 43 37 40 46L26 83Z':f
 return (flat?'':'<defs>'+shades+'</defs>')+'<rect width="100" height="100" rx="'+r+'" fill="'+bg+'"/><g transform="'+tr(small?.97:.896,48,48.5)+'"><path d="'+mark+'" fill="'+fg+'"/>'+(!flat&&!gray?'<path d="M45 62C49 64 58 63 65 61L83 82H60Z" fill="url(#leg'+(dark?'D':'')+')" />':'')+'</g>'
}
const word=(color=ink)=>'<g fill="'+color+'"><path d="'+f+'"/>'+letters.map(([d,x])=>'<path transform="translate('+x+' 0)" d="'+d+'"/>').join('')+'</g>'
const pi=Math.PI
function morph(t,spin=0){
 const ang=[110,180,270,337,403,470,470,410,375,351,326,270,187,110].map(a=>a*pi/180+spin)
 const pt=(a,r)=>[48+Math.cos(a)*r,48.5+Math.sin(a)*r]
 const bez=(a,b,r)=>{let [x,y]=pt(a,r),[u,v]=pt(b,r),w=4*r/3*Math.tan((b-a)/4);return [x-w*Math.sin(a),y+w*Math.cos(a),u+w*Math.sin(b),v-w*Math.cos(b),u,v]}
 const line=(i)=>{let [x,y]=R[i-1].slice(-2),[u,v]=R[i];return [(2*x+u)/3,(2*y+v)/3,(x+2*u)/3,(y+2*v)/3,u,v]}
 const pair=(a,b)=>a.map((x,j)=>fmt(x+(b[j]-x)*t)).join(' ')
 let p='M'+pair(pt(ang[0],34),R[0])
 for(let i=1;i<R.length;i++){
  const r=i>5?18:34
  p+=i===6?'L'+pair(pt(ang[i],r),R[i]):'C'+pair(bez(ang[i-1],ang[i],r),R[i].length==2?line(i):R[i])
 }
 return p+'Z'
}
const duration=3
function draw(ctx,t){
 const w=ctx.canvas.width,h=ctx.canvas.height,unit=w/430
 const dark='#0c0e0d',lime='#d1fa38'
 const expo=x=>1-Math.pow(1-x,3)
 const move=(a,b,t)=>{const u=clamp((t-a)/(b-a));return u<.5?8*u**4:1-8*(1-u)**4}
 const enter=ease(-.05,.50,t),fold=step(.62,1.14,t),spread=move(1.17,2.09,t)

 ctx.save()
 ctx.fillStyle=dark;ctx.fillRect(0,0,w,h)
 ctx.translate(w/2,h*.492)
 ctx.scale(unit,unit)
 ctx.save()
 const light=.5*enter*(1-step(.48,1.55,t))+.08*step(1,1.8,t)
 const bg=ctx.createRadialGradient(0,0,0,0,0,230)
 bg.addColorStop(0,'rgba(169,232,34,'+(light*.15)+')');bg.addColorStop(1,'rgba(120,169,31,0)')
 ctx.fillStyle=bg;ctx.fillRect(-240,-240,480,480)
 ctx.restore()
 if(t<.88){
   const start=-Math.PI*.6+Math.PI*1.35*ease(.0,.82,t)
   for(let i=0;i<3;i++){
    const u=clamp((t+.03-i*.054)/.64),fade=1-step(.50,.675,t)
    const radius=(57-i*15.3)*(.87+.13*enter)+(i-1)*15.3*step(.375,.68,t)
    const angle=start+.64*i
    if(!u)continue
    ctx.save()
    ctx.globalAlpha=Math.min(1,u*7)*fade
    ctx.beginPath();ctx.arc(0,0,radius,angle,angle+Math.PI*2*expo(u))
    ctx.lineWidth=11.8+9*step(.425,.65,t)
    ctx.lineCap='round'
    ctx.strokeStyle=['#ddff60','#b5de2b','#819f20'][i]
    ctx.shadowColor='rgba(200,254,45,.4)';ctx.shadowBlur=10*unit
    ctx.stroke();ctx.restore()
   }
 }
 const size=1.6-.6*spread+.056*Math.sin(Math.PI*fold)+.025*Math.sin(Math.PI*spread)
 const active=step(.46,.625,t)
 const x=-103*spread
 if(active>0){
   ctx.save();ctx.translate(x,0);ctx.scale(size,size);ctx.translate(-48,-48.5)
   const Rpath=new Path2D(morph(fold,-.64*(1-fold)))
   let sweep=-48+178*step(.30,1.49,t)
   let coat=ctx.createLinearGradient(sweep-67,14,sweep+45,76)
   coat.addColorStop(0,lime);coat.addColorStop(.44,lime);coat.addColorStop(.65,'#f1ffaf');coat.addColorStop(.86,lime);coat.addColorStop(1,'#b3dc22')
   ctx.fillStyle=coat;ctx.globalAlpha=active;ctx.shadowColor='rgba(206,255,41,.38)';ctx.shadowBlur=14*unit*(1-step(.65,1.20,t))
   ctx.fill(Rpath);ctx.shadowBlur=0
   ctx.globalAlpha=step(.88,1.08,t)*(1-step(1.3,1.75,t))*.82
   ctx.clip(Rpath)
   let leg=ctx.createLinearGradient(0,60,8,79)
   leg.addColorStop(0,'#789807');leg.addColorStop(1,lime)
   ctx.fillStyle=leg;ctx.fill(new Path2D('M45 62C49 64 58 63 65 61L83 82H60Z'))
   ctx.restore()
 }
 for(let i=0;i<letters.length;i++){
    const [d,ox]=letters[i]
    const u=step(1.44+.095*i,1.99+.095*i,t)
    if(u<=0)continue
    const px=x+(ox-48)*size
    ctx.save()
    ctx.translate(px-15*(1-u),-48.5*size+4*(1-u));ctx.scale(size,size)
    ctx.globalAlpha=step(.05,.63,u)
    ctx.beginPath();ctx.moveTo(-2,8);ctx.lineTo(-2+105*u,8);ctx.lineTo(-32+105*u,86);ctx.lineTo(-32,86);ctx.closePath();ctx.clip()
    ctx.fillStyle='#f6f7f0'
    ctx.fill(new Path2D(d));ctx.restore()
 }
 ctx.restore()
}
