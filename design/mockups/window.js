// Static design studies. All titles, stations and covers here are fictional.
const page=document.body.dataset.page
const paths={
 sidebar:'M4 4H20Q22 4 22 6V18Q22 20 20 20H4Q2 20 2 18V6Q2 4 4 4ZM9 4V20M5 8H6M5 11H6',
 wave:'M3 10V14M7.5 6V18M12 2V22M16.5 8V16M21 5V19',
 queue:'M3 6H13M3 12H13M3 18H10M16 10L22 14L16 18Z',
 star:'M12 2L15 8.5L22 9.5L17 14.5L18 22L12 18L6 22L7 14.5L2 9.5L9 8.5Z',
 list:'M2 5H12M2 10H12M2 15H9M16 16V5L22 4V8L16 9M16 16A3.5 2.7 0 1 1 9 18A3.5 2.7 0 1 1 16 16Z',
 library:'M3 4H7V20H3ZM10 4V20M14 5L18 4L22 19L18 20Z',
 rooms:'M3 4Q3 2 5 2H13Q15 2 15 4V20Q15 22 13 22H5Q3 22 3 20ZM8.7 6H9.3M12 14A3 3 0 1 1 6 14A3 3 0 1 1 12 14M18 5H19Q21 5 21 7V17Q21 19 19 19H18',
 alarm:'M21 13A9 9 0 1 1 3 13A9 9 0 1 1 21 13M12 8V13L15 15M2 6L6 2M18 2L22 6M6 20L4 22M18 20L20 22',
 services:'M10 7L13 4A5 5 0 0 1 20 11L17 14M14 17L11 20A5 5 0 0 1 4 13L7 10M8 16L16 8',
 down:'M6 9L12 15L18 9',right:'M9 6L15 12L9 18',select:'M8 9L12 5L16 9M8 15L12 19L16 15',
 audio:'M3 9H7L12 5V19L7 15H3ZM16 8Q19 12 16 16M19 5Q24 12 19 19',
 search:'M17 10A7 7 0 1 1 3 10A7 7 0 1 1 17 10M15 15L21 21',x:'M5 5L19 19M5 19L19 5',
 sleep:'M20 16A9 9 0 0 1 8 4A9 9 0 1 0 20 16ZM17 3V9M14 6H20',
 sound:'M4 3V13M4 18V21M12 3V6M12 11V21M20 3V11M20 16V21M2 13H6V18H2ZM10 6H14V11H10ZM18 11H22V16H18Z',
 pause:'M6 5H10V19H6ZM14 5H18V19H14Z',prev:'M11 5V19L2 12ZM21 5V19L12 12Z',next:'M3 5V19L12 12ZM13 5V19L22 12Z',
 repeat:'M3 11V9Q3 6 6 6H20L17 3M20 6L17 9M21 13V15Q21 18 18 18H4L7 15M4 18L7 21',
 shuffle:'M2 6H5C11 6 12 18 18 18H22L19 15M22 18L19 21M2 18H5Q8 18 10 14M14 9Q16 6 18 6H22L19 3M22 6L19 9',
 more:'M4 12H4.1M12 12H12.1M20 12H20.1',plus:'M5 12H19M12 5V19',check:'M4 12L10 18L20 6',
 sofa:'M5 10V7Q5 4 8 4H16Q19 4 19 7V10M6 14H18V12A2 2 0 0 1 22 12V18H2V12A2 2 0 0 1 6 12ZM5 18V20M19 18V20',
 kitchen:'M3 6H17V13Q17 18 12 18H8Q3 18 3 13ZM17 8H19A3 3 0 0 1 19 14H17M2 21H20',
 bed:'M2 20V5M22 20V14H2M5 14V9H10V14M13 14V8H19Q22 8 22 11V14M2 17H22',
 shop:'M3 5H21V16H3ZM12 16V20M8 20H16',info:'M22 12A10 10 0 1 1 2 12A10 10 0 1 1 22 12M12 11V17M12 7V7.3'
}
function icon(k){return '<svg aria-hidden="true" viewBox="0 0 24 24" fill="'+(['pause','prev','next'].includes(k)?'currentColor':'none')+'" stroke="currentColor" stroke-linejoin="round" stroke-linecap="round" stroke-width="'+(k==='more'?3.5:k==='check'?2.7:1.8)+'"><path d="'+paths[k]+'"/></svg>'}
const handle=k=>'<span class="handle">'+icon(k)+'</span>'
const palettes=[['#f8c582','#fb5c39','#0e3945','#13847e'],['#eb8959','#f8c89e','#943635','#3b1734'],['#bfb7e8','#5952a3','#2f2e5c','#fff4ce'],['#1b4441','#49a17c','#ede2b4','#97ce95'],['#fae5c1','#351937','#d13f56','#ff8461'],['#4377b6','#c9dffc','#172f5e','#ef994f'],['#edba62','#f16045','#892753','#fae9c4'],['#423753','#9785ca','#ee8c6a','#fcdb97']]
function art(n){
 let [a,b,c,d]=palettes[n%8],out='<rect width="400" height="400" fill="'+a+'"/>'
 const circle=(x,y,r,col)=>'<circle cx="'+x+'" cy="'+y+'" r="'+r+'" fill="'+col+'"/>'
 const path=(p,col)=>'<path d="'+p+'" fill="'+col+'"/>'
 if(n===0){
 out+=circle(236,154,108,b)
 for(let i=0;i<24;i++){
 const y=164+i*12, shift=42*Math.sin(i*.44)
 out+=path('M-4 '+y+' Q'+(85+shift)+' '+(y-62)+' '+(196+shift)+' '+(y+12)+' T410 '+(y+7)+'V410H-4Z',[c,d,'#ffedc5',d,c,c,'#0d6065'][i%7])
 }
 } else if(n%4===1){for(let i=0;i<10;i++)out+=circle(140+15*i,210-5*i,208-19*i,[c,b,d,a][i%4])}
 else if(n%4===2){for(let i=0;i<7;i++)out+=path('M'+(i*66-85)+' 400l170 -400h50l-170 400Z',i%2?b:c);out+=circle(194,174,70,d)}
 else if(n%4===3){out+=circle(208,193,161,d)+circle(257,153,124,b)+circle(293,118,80,c)+path('M0 230L400 340V400H0Z',c)}
 else {for(let i=0;i<4;i++)out+=path('M'+(i*100)+' 0v400l100 -'+(80+i*70)+'Z', [b,c,d,b][i])}
 return '<svg class="art" viewBox="0 0 400 400" aria-hidden="true">'+out+'</svg>'
}
const upcoming=[['Copper Wire','Halden','2:56'],['Eleven Bridges','North & Pine','5:03'],['A Longer Way Around the Same Old Reservoir','Marguerite Oake and the Lamplighters','4:28'],['Saffron','Ines Varo','3:19'],['Second Window','Tomas Reel','3:42'],['Kettle Song','The Quiet Mile','2:38'],['Overcast','Halden','4:01']]
const tracks=[['Harbor Lights','North & Pine · Song'],['The Outer Harbor','Leni Sava · Album'],['Harbor in June','The Quiet Mile · Song'],['Harbor Glass','Ines Varo · Song'],['Slow Harbor','North & Pine · Album'],['Across the Harbor','Halden · Song']]
const radio=[['Harbor FM','Indie · Brighton'],['Night Harbor','Electronic · Malmö'],['Harbor Jazz','Jazz · Bristol'],['The Harbor Room','Folk · Halifax']]
function song([name,who,time],i){
return '<div class="row song"><div class="tile">'+art(i)+'</div><div class="flex"><strong>'+name+'</strong><small>'+who+'</small></div>'+(time?'<span class="num">'+time+'</span>':handle('more'))+'</div>'
}
const track=n=>'<div class="track" style="--pct:'+n+'%"></div>'
const volume=n=>'<div class="row volume">'+icon('audio')+track(n)+'<span class="num">'+n+'</span></div>'
const destinations=[['wave','Now Playing','main'],['queue','Queue'],['star','Favorites'],['list','Playlists'],['library','Library'],['rooms','Rooms','rooms'],['alarm','Alarms','alarm'],['services','Services']]
const nav=destinations.map(([k,t,id],i)=>(i===0?'<h3>Music</h3>':i===5?'<h3>Home</h3>':'')+'<div class="row dest '+(page===id?'active':'')+'">'+icon(k)+'<b>'+t+'</b>'+(i===1?'<small class="num">10</small>':'')+'</div>').join('')
const rail='<aside><div class="line chrome"><div class="row lights"><i></i><i></i><i></i></div>'+icon('sidebar')+'</div><nav>'+nav+'</nav><div class="output"><div class="row">'+icon('rooms')+'<div class="flex"><strong>Living room</strong><small>and Kitchen</small></div>'+icon('down')+'</div>'+volume(32)+'</div></aside>'
const searching=page==='search'
const title={main:'Now Playing',rooms:'Rooms',alarm:'Alarms',search:'Search'}[page]
const header='<header class="row"><h1 class="flex">'+title+'</h1>'+(page==='alarm'?'<div class="pill">'+icon('plus')+'Add Alarm</div>':'<div class="row tools">'+handle('sleep')+handle('sound')+'</div>')+'<div class="row tools search '+(searching?'busy':'')+'">'+icon('search')+(searching?'<span class="flex">harbor</span>'+icon('x'):'Search')+'</div></header>'
const transport=(full=false)=>'<div class="row transport">'+(full?handle('shuffle'):'')+handle('prev')+'<div class="play">'+icon('pause')+'</div>'+handle('next')+(full?'<div class="green">'+handle('repeat')+'<div class="repeat-on"></div></div>':'')+'</div>'
const seek='<div class="seek">'+track(43.43)+'<div class="line fine num times"><span>1:49</span><span>4:11</span></div></div>'
const mini='<div class="row mini"><div class="row"><div class="tile">'+art(0)+'</div><div class="flex"><strong>Low Tide Radio</strong><small>The Quiet Mile</small></div></div>'+transport()+seek+'</div>'
const main='<div class="player"><section class="record"><div class="cover">'+art(0)+'</div><div class="line caption"><div class="flex"><h1>Low Tide Radio</h1><div class="sub">The Quiet Mile · Soundings</div></div>'+handle('star')+handle('more')+'</div>'+seek+transport(true)+'</section><section class="next"><div class="line"><h2>Up Next</h2><div class="row link">Queue'+icon('right')+'</div></div>'+upcoming.map((s,i)=>song(s,i+1)).join('')+'</section></div>'
const search='<div class="page"><div class="row scope"><span>All</span><span>Apple Music</span><span>Radio</span></div><div class="results"><section><h2>Apple Music</h2>'+tracks.map((s,i)=>song(s,i+1)).join('')+'</section><section><h2>Radio</h2>'+radio.map((s,i)=>song(s,7-i)).join('')+'</section></div></div>'
const roomData=[['sofa','Living room','Playing · Group source',38],['kitchen','Kitchen','Playing',26],['shop','Workshop','Will join',18],['bed','Bedroom','Idle',14]]
const rooms='<div class="page rooms"><div class="line"><h2>Group with Living room</h2><span class="sub">3 rooms selected</span></div><div class="group">'+roomData.map(([k,t,s,v],i)=>'<div class="row room"><div class="check '+(i!==3?'on':'')+'">'+(i!==3?icon('check'):'')+'</div><div class="row">'+icon(k)+'<div><h3>'+t+'</h3><small>'+s+'</small></div></div>'+volume(v)+handle('sound')+'</div>').join('')+'</div><div class="row note sub">'+icon('info')+'<span>Workshop will join at volume 18. Volume changes take effect immediately.</span></div><div class="row line actions"><div class="pill">Cancel</div><div class="pill primary">Apply Group</div></div></div>'
const toggle=on=>'<div class="toggle '+(on?'on':'')+'"></div>'
const alarm='<div class="page rooms"><div class="line"><h2>Morning</h2></div><div class="group">'+[['7:15 AM','Bedroom','Weekdays'],['8:30 AM','Kitchen','Weekends'],['9:00 AM','Workshop','Saturday']].map(([t,n,d],i)=>'<div class="row alarm"><h2 class="num">'+t+'</h2><div class="flex"><strong>'+n+'</strong><small>'+d+'</small></div>'+toggle(i<2)+'</div>').join('')+'</div></div>'
const field=(label,value)=>'<div class="line field"><span>'+label+'</span>'+value+'</div>'
const ctl=t=>'<div class="ctl num">'+t+icon('select')+'</div>'
const week='<div class="week">'+['M','Tu','W','Th','F','Sa','Su'].map((d,i)=>'<span class="'+(i<5?'on':'')+'">'+d+'</span>').join('')+'</div>'
const sheet='<div class="veil"><div class="sheet"><h2>Edit Alarm</h2><div class="group">'+field('Time',ctl('7:15 AM'))+field('Repeat',week)+field('Room',ctl('Bedroom'))+field('Music',ctl('Harbor Lights · North & Pine'))+field('Volume','<div class="row volume">'+track(22)+'<span class="num">22</span></div>')+field('Duration',ctl('30 minutes'))+field('Include grouped rooms',toggle(false))+field('Enabled',toggle(true))+'</div><p class="sub">Next alarm on Monday at 7:15 AM in Bedroom.</p><div class="line actions"><div class="pill">Cancel</div><div class="pill primary">Save</div></div></div></div>'
document.getElementById('app').innerHTML=rail+'<main>'+header+({main,rooms,search,alarm}[page])+(page==='main'?'':mini)+'</main>'+(page==='alarm'?sheet:'')

