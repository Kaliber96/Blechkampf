// Prüfung des eigenen Umweg-Servers (Metered) von einem Rechner im offenen Internet. Schreibt ergebnis.json (ohne Kennwort).
const {chromium}=require('playwright-core');const fs=require('fs'),dns=require('dns').promises;
const E=JSON.parse(fs.readFileSync('eigen.json','utf8'));const cr={username:E.username,credential:E.credential};
const STUN=[{urls:'stun:stun.l.google.com:19302'},{urls:'stun:stun.cloudflare.com:3478'}];
const EINZEL={};for(const t of E.turn)EINZEL[t]=[{urls:t,...cr}];
const SPIEL=[...STUN,...E.stun.map(x=>({urls:x})),{urls:E.turn,...cr}];
(async()=>{const R={zeit:new Date().toISOString(),dns:{},einzel:{},schleife:{},spiel:null,stun:null};
  for(const h of['global.relay.metered.ca','stun.relay.metered.ca']){try{R.dns[h]=(await dns.lookup(h,{all:true})).map(a=>a.address).slice(0,4)}catch(e){R.dns[h]='FEHLER '+e.code}}
  const b=await chromium.launch({channel:'chrome',headless:true});const p=await(await b.newContext()).newPage();
  await p.route('http://probe.test/',r=>r.fulfill({contentType:'text/html',body:'<!doctype html><title>probe</title>'}));await p.goto('http://probe.test/');
  const sammeln=(ice,pol,ms)=>p.evaluate(async([ice,pol,ms])=>{const pc=new RTCPeerConnection({iceServers:ice,iceTransportPolicy:pol}),o={host:0,srflx:0,relay:0,wege:[],fehler:[]},t0=performance.now();pc.createDataChannel('t');
      pc.onicecandidateerror=e=>{if(o.fehler.length<12)o.fehler.push([e.url,e.errorCode,String(e.errorText||'').slice(0,80)])};
      const fin=new Promise(res=>{const to=setTimeout(()=>{o.zeit='abgelaufen';res()},ms);pc.onicecandidate=e=>{if(!e.candidate){clearTimeout(to);o.fertigMs=Math.round(performance.now()-t0);res();return}const c=e.candidate,m=/ typ (\w+)/.exec(c.candidate||'');if(!m)return;o[m[1]]=(o[m[1]]||0)+1;
        if(m[1]==='relay')o.wege.push([c.protocol,c.relayProtocol||'',Math.round(performance.now()-t0)])}});
      try{await pc.setLocalDescription(await pc.createOffer());await fin}catch(e){o.ausnahme=String(e)}pc.close();return o},[ice,pol,ms]);
  const schleife=(ice,ms)=>p.evaluate(async([ice,ms])=>{const A=new RTCPeerConnection({iceServers:ice,iceTransportPolicy:'relay'}),B=new RTCPeerConnection({iceServers:ice,iceTransportPolicy:'relay'}),o={offen:false,gesendet:0,zurueck:0,ms:[]},t0=performance.now();
      A.onicecandidate=e=>{e.candidate&&B.addIceCandidate(e.candidate).catch(()=>{})};B.onicecandidate=e=>{e.candidate&&A.addIceCandidate(e.candidate).catch(()=>{})};
      const ch=A.createDataChannel('d');B.ondatachannel=ev=>{ev.channel.onmessage=m=>{try{ev.channel.send(m.data)}catch(e){}}};
      const fin=new Promise(res=>{const to=setTimeout(res,ms);ch.onopen=()=>{o.offen=true;o.offenMs=Math.round(performance.now()-t0);let i=0;const iv=setInterval(()=>{if(i>=100){clearInterval(iv);setTimeout(()=>{clearTimeout(to);res()},1500);return}try{ch.send(String(performance.now()));o.gesendet++}catch(e){}i++},33)};
        ch.onmessage=m=>{o.zurueck++;o.ms.push(performance.now()-parseFloat(m.data))}});
      try{const of=await A.createOffer();await A.setLocalDescription(of);await B.setRemoteDescription(of);const an=await B.createAnswer();await B.setLocalDescription(an);await A.setRemoteDescription(an);await fin;
        const s=await A.getStats();let pr=null;s.forEach(x=>{if(x.type==='candidate-pair'&&x.nominated&&x.state==='succeeded')pr=x});
        if(pr){const l=s.get(pr.localCandidateId),r=s.get(pr.remoteCandidateId);o.weg=[l&&l.candidateType,l&&l.protocol,l&&l.relayProtocol,r&&r.candidateType]}}catch(e){o.ausnahme=String(e)}
      const z=o.ms.slice().sort((a,b)=>a-b);o.median=z.length?Math.round(z[z.length>>1]):null;o.max=z.length?Math.round(z[z.length-1]):null;delete o.ms;A.close();B.close();return o},[ice,ms]);
  R.stun=await sammeln([{urls:E.stun[0]}],'all',8000);console.log('STUN',JSON.stringify(R.stun));
  for(const k in EINZEL){R.einzel[k]=await sammeln(EINZEL[k],'relay',10000);console.log(k,JSON.stringify(R.einzel[k]))}
  for(const k in EINZEL)if(R.einzel[k].relay){R.schleife[k]=await schleife(EINZEL[k],15000);console.log('Schleife',k,JSON.stringify(R.schleife[k]))}
  R.spiel=await sammeln(SPIEL,'all',10000);console.log('spiel',JSON.stringify(R.spiel));
  R.spielSchleife=await schleife(SPIEL,15000);console.log('spielSchleife',JSON.stringify(R.spielSchleife));
  fs.writeFileSync('ergebnis.json',JSON.stringify(R,null,1));await b.close();process.exit(0)})().catch(e=>{console.log('ABBRUCH',e);try{fs.writeFileSync('ergebnis.json',JSON.stringify({abbruch:String(e&&e.stack||e)}))}catch(x){}process.exit(1)});
