const {WebSocketServer}=require('ws'),fs=require('fs'),crypto=require('crypto');
const PORT=process.env.PORT||8080,DB=process.env.DB||'users.json',MAX=16;
const CITY={"Kathmandu":[0,20],"Lalitpur":[0,230],"Bhaktapur":[210,20],"Pokhara":[-2622,-1074],"Chitwan":[-1746,96],"Butwal":[-3677,56],"Dharan":[3842,2030],"Biratnagar":[3818,2827],"Nepalgunj":[-7266,-719],"Janakpur":[1182,2214],"Hetauda":[-572,662],"Dhangadhi":[-9273,-2148]};
const users=new Map(fs.existsSync(DB)?Object.entries(JSON.parse(fs.readFileSync(DB))):[]);
const save=()=>{fs.writeFileSync(DB+'.tmp',JSON.stringify(Object.fromEntries(users)));fs.renameSync(DB+'.tmp',DB)};
const online=new Map(),fails=new Map();
const wss=new WebSocketServer({port:PORT,maxPayload:2048});
const send=(w,m)=>w&&w.readyState===1&&w.send(JSON.stringify(m));
const sys=(w,text)=>send(w,{t:'sys',text});
const peers=r=>[...online.values()].filter(w=>w.room===r);
const blocked=(a,b)=>users.get(a).blocked.includes(b);
const level=u=>1+Math.floor(u.xp/500);
function join(w,room){
  if(peers(room).filter(p=>p!==w).length>=MAX)return sys(w,'Room full');
  if(w.room)peers(w.room).forEach(p=>p!==w&&send(p,{t:'left',name:w.name}));
  w.room=room;w.last=null;sys(w,'Joined '+room);
}
wss.on('connection',(w,req)=>{
  const ip=req.socket.remoteAddress;let n=0;
  const timer=setInterval(()=>n=0,1000);
  w.on('error',()=>{});
  w.on('message',raw=>{
   try{
    if(++n>30)return;
    const m=JSON.parse(raw),str=(v,l=200)=>String(v??'').slice(0,l);
    if(!w.name){
      if(m.t!=='login'&&m.t!=='register')return;
      const name=str(m.name,16).toLowerCase(),pw=str(m.pw,64);
      const f=fails.get(ip)||{n:0,at:Date.now()};
      if(Date.now()-f.at>600000){f.n=0;f.at=Date.now()}
      if(f.n>=10)return sys(w,'Too many attempts. Wait 10 minutes.');
      let u=users.get(name);
      const hash=s=>crypto.scryptSync(pw,s,32).toString('hex');
      if(m.t==='register'){
        if(!/^[a-z0-9_]{3,16}$/.test(name)||pw.length<8||u){f.n++;fails.set(ip,f);return sys(w,'Name taken or invalid (password 8+ characters)')}
        const salt=crypto.randomBytes(16).toString('hex');
        u={salt,hash:hash(salt),xp:0,wins:0,friends:[],requests:[],blocked:[]};users.set(name,u);save();
      }else if(!u||hash(u.salt)!==u.hash){f.n++;fails.set(ip,f);return sys(w,'Wrong name or password')}
      if(online.has(name))online.get(name).close();
      w.name=name;online.set(name,w);send(w,{t:'ok',name});return join(w,'public-1');
    }
    const me=users.get(w.name),to=str(m.to,16).toLowerCase(),other=users.has(to)?users.get(to):null,ow=online.get(to);
    if(m.t==='travel'){
      const c=CITY[m.city];if(!c||Date.now()-(w.travelled||0)<10000)return;
      w.travelled=Date.now();w.last={p:[c[0],1,c[1]],at:Date.now()};
    }else if(m.t==='state'){
      const p=m.p;if(!Array.isArray(p)||p.length!==3||!p.every(Number.isFinite))return;
      const now=Date.now();
      if(w.last){
        const dt=Math.min((now-w.last.at)/1000,1),d=Math.hypot(p[0]-w.last.p[0],p[2]-w.last.p[2]);
        if(d>70*dt+4)return send(w,{t:'fix',p:w.last.p});
      }
      w.last={p,at:now};
      const out={t:'state',name:w.name,p,r:+m.r||0,car:Number.isInteger(m.car)?m.car:-1};
      peers(w.room).forEach(q=>q!==w&&!blocked(q.name,w.name)&&send(q,out));
      const race=w.race;
      if(race&&now>race.start&&Math.hypot(p[0]-race.goal[0],p[2]-race.goal[1])<10&&out.car>=0){
        me.xp+=250;me.wins++;save();
        peers(w.room).forEach(q=>{if(q.race===race){q.race=null;sys(q,w.name+' wins the race')}});
      }
    }else if(m.t==='chat'){
      const out={t:'chat',name:w.name,text:str(m.text)};
      if(to){if(ow&&!blocked(to,w.name)){send(ow,{...out,pm:true});sys(w,'Sent to '+to)}else sys(w,'Not available')}
      else peers(w.room).forEach(q=>!blocked(q.name,w.name)&&send(q,out));
    }else if(m.t==='list'){
      const rooms={};online.forEach(q=>{if(!q.room.startsWith('private-'))rooms[q.room]=(rooms[q.room]||0)+1});
      sys(w,Object.entries(rooms).map(([r,c])=>`${r} ${c}/${MAX}`).join(', ')||'No public rooms');
    }else if(m.t==='join'){
      const r=str(m.room,16).toLowerCase();if(/^[a-z0-9-]+$/.test(r)&&!r.startsWith('private-'))join(w,r);
    }else if(m.t==='private'){join(w,'private-'+crypto.randomBytes(4).toString('hex'));
    }else if(m.t==='code'){
      const r='private-'+str(m.room,8);if(peers(r).length)join(w,r);else sys(w,'No such room');
    }else if(m.t==='friend'){
      if(m.op==='list')return sys(w,'Friends: '+(me.friends.map(f=>f+(online.has(f)?' (online)':' (offline)')).join(', ')||'none')+'. Requests: '+(me.requests.join(', ')||'none'));
      if(!other||to===w.name)return sys(w,'No such player');
      const drop=(a,v)=>a.filter(x=>x!==v);
      if(m.op==='add'&&!other.blocked.includes(w.name)&&!other.requests.includes(w.name)&&!me.friends.includes(to)){other.requests.push(w.name);sys(ow,w.name+' sent a friend request')}
      if(m.op==='accept'&&me.requests.includes(to)){me.requests=drop(me.requests,to);me.friends.push(to);other.friends.push(w.name)}
      if(m.op==='remove'){me.friends=drop(me.friends,to);other.friends=drop(other.friends,w.name);me.requests=drop(me.requests,to)}
      save();sys(w,'Done');
    }else if(m.t==='invite'||m.t==='joinf'){
      if(!me.friends.includes(to)||!ow)return sys(w,'Friend not online');
      if(m.t==='invite')sys(ow,`${w.name} invites you: /joinf ${w.name}`);else join(w,ow.room);
    }else if(m.t==='block'&&other&&to!==w.name){
      if(!me.blocked.includes(to))me.blocked.push(to);
      me.friends=me.friends.filter(x=>x!==to);other.friends=other.friends.filter(x=>x!==w.name);save();sys(w,'Blocked '+to);
    }else if(m.t==='report'&&other){
      fs.appendFileSync(DB+'.reports',JSON.stringify({at:new Date(),from:w.name,to,why:str(m.text)})+'\n');sys(w,'Report saved');
    }else if(m.t==='race'){
      const race={start:Date.now()+5000,goal:[0,240]};
      peers(w.room).forEach(q=>{q.race=race;sys(q,'Race starts in 5 s. Drive to Patan (0, 240).')});
    }else if(m.t==='profile'){sys(w,`${w.name}: level ${level(me)}, ${me.xp} XP, ${me.wins} wins`)}
   }catch(e){console.error(e.message)}
  });
  w.on('close',()=>{clearInterval(timer);if(w.name&&online.get(w.name)===w){online.delete(w.name);peers(w.room).forEach(p=>send(p,{t:'left',name:w.name}))}});
});
