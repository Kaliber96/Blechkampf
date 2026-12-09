// Einmalige Prüfung der Umweg-Server (TURN) von einem Rechner im offenen Internet. Schreibt ergebnis.json.
const {chromium}=require('playwright-core');const crypto=require('crypto'),dns=require('dns').promises,fs=require('fs');
const u=(Math.floor(Date.now()/1000)+172800)+':blechduell',pw=crypto.createHmac('sha1','openrelayprojectsecret').update(u).digest('base64');
const SH='staticauth.openrelay.metered.ca',OH='openrelay.metered.ca';
const st=url=>({urls:url,username:u,credential:pw}),alt=url=>({urls:url,username:'openrelayproject',credential:'openrelayproject'}),pj=url=>({urls:url,username:'peerjs',credential:'peerjsp'});
const STUN=[{urls:'stun:stun.l.google.com:19302'},{urls:'stun:stun.cloudflare.com:3478'}];
const EINZEL={
  'peerjs-eu':[pj('turn:eu-0.turn.peerjs.com:3478')],'peerjs-us':[pj('turn:us-0.turn.peerjs.com:3478')],
  'alt-80':[alt('turn:'+OH+':80')],'alt-443':[alt('turn:'+OH+':443')],'alt-443tcp':[alt('turn:'+OH+':443?transport=tcp')],
  'neu-80':[st('turn:'+SH+':80')],'neu-80tcp':[st('turn:'+SH+':80?transport=tcp')],'neu-443':[st('turn:'+SH+':443')],'neu-443tcp':[st('turn:'+SH+':443?transport=tcp')],'neu-tls':[st('turns:'+SH+':443?transport=tcp')]};
const SPIEL={
  'spiel-0.29':[...STUN,{urls:['turn:eu-0.turn.peerjs.com:3478','turn:us-0.turn.peerjs.com:3478'],username:'peerjs',credential:'peerjsp'},alt('turn:'+OH+':443?transport=tcp')],
  'spiel-0.30':[...STUN,pj('turn:eu-0.turn.peerjs.com:3478'),{urls:['turn:'+SH+':80','turn:'+SH+':443?transport=tcp','turns:'+SH+':443?transport=tcp'],username:u,credential:pw}]};
(async()=>{const R={zeit:new Date().toISOString(),dns:{},stun:null,einzel:{},schleife:{},spiel:{}};
  for(const h of['stun.l.google.com','stun.cloudflare.com','eu-0.turn.peerjs.com','us-0.turn.peerjs.com',OH,SH]){try{R.dns[h]=(await dns.lookup(h,{all:true})).map(a=>a.address).slice(0,4)}catch(e){R.dns[h]='FEHLER '+e.code}}
  const b=await chromium.launch({channel:'chrome',headless:true});const p=await(await b.newContext()).newPage();
  await p.route('http://probe.test/',r=>r.fulfill({contentType:'text/html',body:'<!doctype html><title>probe</title>'}));await p.goto('http://probe.test/');
  R.chrome=await p.evaluate(()=>navigator.userAgent);
  const sammeln=(ice,pol,ms)=>p.evaluate(async([ice,pol,ms])=>{const pc=new RTCPeerConnection({iceServers:ice,iceTransportPolicy:pol}),o={host:0,srflx:0,relay:0,prflx:0,wege:[],fehler:[]},t0=performance.now();pc.createDataChannel('t');
      pc.onicecandidateerror=e=>{if(o.fehler.length<12)o.fehler.push([e.url,e.errorCode,String(e.errorText||'').slice(0,80)])};
      const fin=new Promise(res=>{const to=setTimeout(()=>{o.zeit='abgelaufen';res()},ms);pc.onicecandidate=e=>{if(!e.candidate){clearTimeout(to);o.fertigMs=Math.round(performance.now()-t0);res();return}const c=e.candidate,m=/ typ (\w+)/.exec(c.candidate||'');if(!m)return;o[m[1]]=(o[m[1]]||0)+1;
        if(m[1]==='relay')o.wege.push([c.protocol,c.relayProtocol||'',Math.round(performance.now()-t0)])}});
      try{await pc.setLocalDescription(await pc.createOffer());await fin}catch(e){o.ausnahme=String(e)}pc.close();return o},[ice,pol,ms]);
  // Zwei Verbindungen im selben Browser, beide dürfen NUR über den Umweg-Server gehen: kommt der Datenkanal zustande, und kommen Nachrichten an?
  const schleife=(ice,ms)=>p.evaluate(async([ice,ms])=>{const A=new RTCPeerConnection({iceServers:ice,iceTransportPolicy:'relay'}),B=new RTCPeerConnection({iceServers:ice,iceTransportPolicy:'relay'}),o={offen:false,gesendet:0,zurueck:0,ms:[]},t0=performance.now();
      A.onicecandidate=e=>{e.candidate&&B.addIceCandidate(e.candidate).catch(()=>{})};B.onicecandidate=e=>{e.candidate&&A.addIceCandidate(e.candidate).catch(()=>{})};
      const ch=A.createDataChannel('d');B.ondatachannel=ev=>{ev.channel.onmessage=m=>{try{ev.channel.send(m.data)}catch(e){}}};
      const fin=new Promise(res=>{const to=setTimeout(res,ms);ch.onopen=()=>{o.offen=true;o.offenMs=Math.round(performance.now()-t0);let i=0;const iv=setInterval(()=>{if(i>=100){clearInterval(iv);setTimeout(()=>{clearTimeout(to);res()},1500);return}try{ch.send(String(performance.now()));o.gesendet++}catch(e){}i++},33)};
        ch.onmessage=m=>{o.zurueck++;o.ms.push(performance.now()-parseFloat(m.data))}});
      try{const of=await A.createOffer();await A.setLocalDescription(of);await B.setRemoteDescription(of);const an=await B.createAnswer();await B.setLocalDescription(an);await A.setRemoteDescription(an);await fin;
        const s=await A.getStats();let pr=null;s.forEach(x=>{if(x.type==='candidate-pair'&&x.nominated&&x.state==='succeeded')pr=x});
        if(pr){const l=s.get(pr.localCandidateId),r=s.get(pr.remoteCandidateId);o.weg=[l&&l.candidateType,l&&l.protocol,l&&l.relayProtocol,r&&r.candidateType]}}catch(e){o.ausnahme=String(e)}
      const z=o.ms.slice().sort((a,b)=>a-b);o.median=z.length?Math.round(z[z.length>>1]):null;o.max=z.length?Math.round(z[z.length-1]):null;delete o.ms;A.close();B.close();return o},[ice,ms]);
  R.stun=await sammeln(STUN,'all',8000);console.log('STUN',JSON.stringify(R.stun));
  for(const k in EINZEL){R.einzel[k]=await sammeln(EINZEL[k],'relay',10000);console.log(k,JSON.stringify(R.einzel[k]))}
  for(const k in EINZEL)if(R.einzel[k].relay){R.schleife[k]=await schleife(EINZEL[k],15000);console.log('Schleife',k,JSON.stringify(R.schleife[k]))}
  for(const k in SPIEL){R.spiel[k]=await sammeln(SPIEL[k],'all',8000);console.log(k,JSON.stringify(R.spiel[k]))}
  fs.writeFileSync('ergebnis.json',JSON.stringify(R,null,1));await b.close();process.exit(0)})().catch(e=>{console.log('ABBRUCH',e);try{fs.writeFileSync('ergebnis.json',JSON.stringify({abbruch:String(e&&e.stack||e)}))}catch(x){}process.exit(1)});
