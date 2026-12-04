// Admin-Code des Spiels wechseln – ohne dass der Code selbst irgendwo gespeichert wird.
//
//   node tools/dev/admin-code.js --neu                    würfelt einen neuen Code, trägt den Schlüsselsatz ins Spiel ein
//                                                          und zeigt den Code EINMAL im Terminal an
//   BD_ADMIN='EIGENER-CODE' node tools/dev/admin-code.js   dasselbe mit einem selbst gewählten Code (mindestens 10 Zeichen)
//
// So ist der Admin-Zugang geschützt:
// - Zum Admin gehört ein Schlüsselpaar (ECDSA P-256). Im Spiel steht der öffentliche Teil – und der geheime Teil nur
//   verschlüsselt (AES-GCM). Der Schlüssel dafür entsteht aus dem Admin-Code (PBKDF2, 200.000 Runden).
//   Nur wer den Code kennt, bekommt den geheimen Teil heraus. Aus der Spieldatei lässt sich der Code nicht errechnen.
// - Das Admin-Gerät unterschreibt mit dem geheimen Teil alles, was andere Spiele ausführen sollen (Konten ändern,
//   Kräfte in einer fremden Lobby). Die anderen prüfen die Unterschrift mit dem öffentlichen Teil.
//   Jede Unterschrift gilt nur für genau einen Empfänger und Inhalt – abfangen und woanders verwenden geht nicht.
// - Alles läuft über die eingebauten Verschlüsselungs-Funktionen des Browsers (WebCrypto), nichts Selbstgebautes.
//
// Der Code gehört NICHT in Dateien, Tests oder Commit-Texte – das Repository ist öffentlich.
// Bei der Eingabe sind Groß-/Kleinschreibung, Leerzeichen und Bindestriche egal.
// Nach einem Wechsel gilt der alte Code nicht mehr; jedes Admin-Gerät gibt den neuen einmal ein.
const {webcrypto}=require('crypto'),fs=require('fs'),path=require('path');
const S=webcrypto.subtle,enc=s=>new TextEncoder().encode(s),b64u=u=>Buffer.from(u).toString('base64url');
const RUNDEN=200000,MINDEST=10;
const norm=c=>String(c==null?'':c).toUpperCase().replace(/[\s\-–—]+/g,'');
// Zeichen ohne Verwechslungsgefahr (kein O/0, I/1): 32 Zeichen, 12 Stellen = 60 Bit Zufall
const ZEICHEN='ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
function neuerCode(){const u=webcrypto.getRandomValues(new Uint8Array(12));return[...u].map((b,i)=>(i&&i%4===0?'-':'')+ZEICHEN[b&31]).join('')}
// Neuer Schlüsselsatz: frisches Schlüsselpaar, geheimer Teil (d) mit dem Code verschlüsselt
async function satz(code,runden=RUNDEN){
  const kp=await S.generateKey({name:'ECDSA',namedCurve:'P-256'},true,['sign','verify']),j=await S.exportKey('jwk',kp.privateKey);
  const salz=webcrypto.getRandomValues(new Uint8Array(16)),iv=webcrypto.getRandomValues(new Uint8Array(12));
  const basis=await S.importKey('raw',enc('blechduell-admin|'+norm(code)),'PBKDF2',false,['deriveKey']);
  const aes=await S.deriveKey({name:'PBKDF2',salt:salz,iterations:runden,hash:'SHA-256'},basis,{name:'AES-GCM',length:256},false,['encrypt']);
  const c=new Uint8Array(await S.encrypt({name:'AES-GCM',iv},aes,enc(j.d)));
  return{x:j.x,y:j.y,s:b64u(salz),n:runden,iv:b64u(iv),c:b64u(c),d:j.d}} // d verlässt dieses Programm nur für die Tests (Test-Schlüsselsatz)
const zeile=p=>`const ADMP={x:'${p.x}',y:'${p.y}',s:'${p.s}',n:${p.n},iv:'${p.iv}',c:'${p.c}'};`;
const MUSTER=/const ADMP=\{x:'[\w-]*',y:'[\w-]*',s:'[\w-]*',n:\d+,iv:'[\w-]*',c:'[\w-]*'\};/;
const hat=html=>MUSTER.test(html);
function einsetzen(html,p){if(!hat(html))throw new Error('Schlüsselsatz (ADMP) im Spiel nicht gefunden');return html.replace(MUSTER,zeile(p))}
module.exports={satz,zeile,einsetzen,hat,norm,neuerCode,RUNDEN,MINDEST};
if(require.main===module)(async()=>{
  const neu=process.argv.includes('--neu'),code=neu?neuerCode():process.env.BD_ADMIN;
  if(!code||norm(code).length<MINDEST){console.error(`Aufruf: node tools/dev/admin-code.js --neu   oder   BD_ADMIN='CODE' node tools/dev/admin-code.js  (mindestens ${MINDEST} Zeichen)`);process.exit(1)}
  const f=path.join(__dirname,'..','..','Blechduell.html');fs.writeFileSync(f,einsetzen(fs.readFileSync(f,'utf8'),await satz(code)));
  console.log('Schlüsselsatz eingetragen.'+(neu?'\nNeuer Admin-Code (nur hier zu sehen, nirgends im Projekt speichern):  '+code:'')+'\nJetzt: Version erhöhen, testen, veröffentlichen. Der alte Code gilt danach nicht mehr.')
})().catch(e=>{console.error(e.message);process.exit(1)});
