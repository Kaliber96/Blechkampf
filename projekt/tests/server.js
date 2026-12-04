// Kleiner Webserver für die Tests von Website und Launcher: liefert einen Ordner aus, der sich im laufenden Betrieb austauschen lässt.
const http=require('http'),fs=require('fs'),path=require('path'),crypto=require('crypto');
const TYP={'.html':'text/html; charset=utf-8','.js':'text/javascript; charset=utf-8','.css':'text/css; charset=utf-8','.json':'application/json','.webmanifest':'application/manifest+json','.png':'image/png','.jpg':'image/jpeg','.woff2':'font/woff2','.txt':'text/plain; charset=utf-8','.exe':'application/octet-stream'};
exports.start=function(ordner,port=0){const st={ordner,aus:false,haengt:false,langsam:null,abrufe:[],stoer:null};
  const srv=http.createServer((q,a)=>{let p;try{p=decodeURIComponent(new URL(q.url,'http://x').pathname)}catch(e){a.writeHead(400);return a.end()}
    st.abrufe.push(p);if(st.aus){q.socket.destroy();return}if(st.haengt)return; // haengt: Anfrage annehmen, aber nie antworten
    if(p.endsWith('/'))p+='index.html';const f=path.join(st.ordner,path.normalize(p));
    if(!f.startsWith(st.ordner)||!fs.existsSync(f)||fs.statSync(f).isDirectory()){const e=path.join(st.ordner,'404.html'); // wie GitHub Pages: eigene Fehlerseite, wenn vorhanden
      if(fs.existsSync(e)){a.writeHead(404,{'content-type':TYP['.html']});return a.end(fs.readFileSync(e))}a.writeHead(404,{'content-type':'text/plain'});return a.end('404')}
    let b=fs.readFileSync(f);if(st.stoer)b=st.stoer(p,b);
    // Wie GitHub Pages: Kennung der Fassung mitschicken (daran erkennt der Offline-Speicher eine neue Fassung, bevor sie ganz geladen ist)
    const kopf={'content-type':TYP[path.extname(f).toLowerCase()]||'application/octet-stream','content-length':b.length,'cache-control':'max-age=600','etag':'"'+crypto.createHash('sha1').update(b).digest('hex').slice(0,16)+'"'};
    // langsam: {re,ms} – passende Dateien kommen erst zur Hälfte, der Rest nach ms Millisekunden (langsames Handynetz)
    if(st.langsam&&st.langsam.re.test(p)){a.writeHead(200,kopf);a.write(b.subarray(0,b.length>>1));setTimeout(()=>{try{a.end(b.subarray(b.length>>1))}catch(e){}},st.langsam.ms);return}
    a.writeHead(200,kopf);a.end(b)});
  return new Promise(r=>srv.listen(port,'127.0.0.1',()=>r({st,port:srv.address().port,url:`http://127.0.0.1:${srv.address().port}/`,stop:()=>new Promise(z=>{srv.closeAllConnections&&srv.closeAllConnections();srv.close(()=>z())})})))};
