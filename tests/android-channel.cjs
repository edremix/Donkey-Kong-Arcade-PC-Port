const net=require('net'),cp=require('child_process'),crypto=require('crypto'),path=require('path'),fs=require('fs'),assert=require('assert/strict');
(async()=>{
 const key=crypto.randomBytes(16).toString('hex'),messages=[];let authenticated=false,connections=0;
 const server=net.createServer(socket=>{
  connections++;let buffer='',auth=false;socket.setEncoding('utf8');socket.on('error',()=>{});
  socket.on('data',bytes=>{buffer+=bytes;let end;while((end=buffer.indexOf('\n'))>=0){const line=buffer.slice(0,end);buffer=buffer.slice(end+1);
   if(!auth){assert.equal(line,key);auth=true;authenticated=true;continue;}
   const m=JSON.parse(line);messages.push(m);
   if(m.t==='hello')socket.write(JSON.stringify({t:'list',achievements:[],leaderboards:[]})+'\n');
  }});
 });
 await new Promise(ok=>server.listen(0,'127.0.0.1',ok));
 const session='tcp:'+server.address().port+':'+key;
 const godot=path.resolve(process.argv[2]),project=path.resolve(process.argv[3]);
 const scratch=path.resolve(project,'../build/android-channel-test');fs.mkdirSync(scratch,{recursive:true});
 const child=cp.spawn(godot,['--headless','--log-file',path.join(scratch,'game.log'),'--path',project,'--script','../tests/android_channel_test.gd','--',session],{env:{...process.env,APPDATA:scratch,LOCALAPPDATA:scratch}});let output='';
 child.stdout.on('data',b=>output+=b);child.stderr.on('data',b=>output+=b);
 const timer=setTimeout(()=>child.kill(),20000);const code=await new Promise(ok=>child.on('close',ok));clearTimeout(timer);server.close();
 assert.equal(code,0,output);assert.ok(authenticated);assert.equal(connections,1);
 assert.ok(messages.some(m=>m.t==='hello'&&m.version==='1.1.0'));
 assert.equal(new Set(messages.filter(m=>m.t==='event').map(m=>m.name)).size,16);
 assert.ok(messages.findIndex(m=>m.t==='casual')<messages.findIndex(m=>m.t==='event'));
 assert.ok(messages.some(m=>m.t==='save_loaded'));assert.ok(messages.some(m=>m.t==='lboard'&&m.value===12345));
 assert.ok(messages.some(m=>m.t==='list_ok'));assert.ok(!output.includes('SCRIPT ERROR'),output);
 console.log('ANDROID CHANNEL PASSED: loopback key, hello, all 16 events, Casual ordering, save loading, leaderboard and list acknowledgement');
})().catch(error=>{console.error(error);process.exitCode=1;});
