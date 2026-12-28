const {spawn}=require('child_process'),fs=require('fs'),WebSocket=require('ws'),assert=require('assert');
const db='/tmp/nepal-test.json';fs.rmSync(db,{force:true});
const srv=spawn('node',[__dirname+'/server.js'],{env:{...process.env,PORT:8099,DB:db},stdio:'inherit'});
const wait=(ms=300)=>new Promise(r=>setTimeout(r,ms));
async function client(name,t='register'){
  const w=new WebSocket('ws://localhost:8099');w.log=[];w.on('message',d=>w.log.push(JSON.parse(d)));
  await new Promise(r=>w.on('open',r));w.say=m=>w.send(JSON.stringify(m));w.say({t,name,pw:'password123'});await wait();return w;
}
const got=(w,f)=>w.log.some(f);
(async()=>{try{
  await wait(500);const a=await client('asha'),b=await client('bikash');
  const state=(w,x,car=-1)=>w.say({t:'state',p:[x,1,0],r:0,car});
  state(a,1,3);await wait();assert(got(b,m=>m.t==='state'&&m.car===3),'player and vehicle sync');
  state(a,500);await wait();assert(got(a,m=>m.t==='fix'),'teleport rejected');
  a.say({t:'travel',city:'Pokhara'});const n=a.log.filter(m=>m.t==='fix').length;a.say({t:'state',p:[-2622,1,-1074],r:0,car:-1});await wait();
  assert.strictEqual(a.log.filter(m=>m.t==='fix').length,n,'city travel allowed');
  a.say({t:'private'});await wait();const code=a.log.findLast(m=>m.text?.startsWith('Joined private-')).text.split('private-')[1];
  b.say({t:'code',room:code});await wait();assert(got(b,m=>m.text==='Joined private-'+code),'private room');
  a.say({t:'friend',op:'add',to:'bikash'});await wait();b.say({t:'friend',op:'accept',to:'asha'});await wait();
  b.say({t:'friend',op:'list'});await wait();assert(got(b,m=>m.text?.includes('asha (online)')),'friends');
  b.say({t:'block',to:'asha'});await wait();a.say({t:'chat',text:'hi'});await wait();assert(!got(b,m=>m.text==='hi'),'block');
  a.close();await wait();const a2=await client('asha','login');assert(got(a2,m=>m.t==='ok'),'reconnect');
  console.log('ALL SERVER TESTS PASSED');
}catch(e){console.error(e.message);process.exitCode=1}srv.kill();process.exit()})();
