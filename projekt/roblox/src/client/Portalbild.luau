--!strict
-- Portalbild (02.01., fünfte Fassung): Die sieben Portale der Lobby sind Risse in der Wirklichkeit, jeder mit Blick in die Welt seiner Karte. Sie stehen immer da, immer offen.
-- Rahmen, Boden und Bildschirm stellt der Server (Portalbau.luau); den Riss baut jeder Rechner selbst (Portalriss.luau), hier wird er bewegt.
--   Tiefe: Die Welt im Riss rutscht gegen den Blick, das Ferne am meisten. Sie steht immer hinter der Öffnung, von welcher Seite man auch schaut.
--   Wirbel und Motiv (Portalwirbel, Portalmotiv) laufen für sich, in jedem Bild und nach der Zeit gerechnet: nah jedes Bild, fern rund 28-mal je Sekunde. Wer näher kommt,
--   für den dreht es schneller und glüht kräftiger (P.treiben); alle paar Sekunden bricht es kurz aus. Was in den Wirbel gesogen wird, hängt an seiner innersten Scheibe: Spiralen.
--   Splitter: jede Spielart bewegt sie anders (GANG): Schrapnell ruckt, Hülsen werden nachgeladen, Eis zuckt und friert, Kristall schwebt …
--   Nähe: Die Bruchkante weicht zurück, der Schleier wölbt sich entgegen, das Summen wird lauter. Eigene Stimme: Alles rastet ein und hält still.
--   Durchgang (Portalgang.luau meldet ihn): Der Rand fliegt auseinander und schnappt zurück, das Licht quillt aus dem Bruch.
-- Rang: Die Portale werden nach Nähe und Blick geordnet. Die ersten zwei leben voll, das dritte halb so oft, die übrigen selten und mit kleinen Bewegungen – sie sehen
-- genauso aus und haben dieselbe Welt, nur ruhiger. Wie lebhaft (leb) wechselt weich, damit man das Umschalten nicht sieht.
-- Teilchen: ein Konto für alle Portale. Der Dauerlauf bekommt höchstens P.DAUER, für den eigenen Durchgang bleibt immer P.EIGEN frei, der Rest ist für die anderen.
-- Höchstens gleichzeitig über alle Portale: 450 Teilchen („Hoch“), 200 („Mittel“), 60 („Niedrig“, dort steht alles andere still) · 10 Lichter · zwei summen.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Takt = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Takt"))
local Leistung = require(script.Parent.Leistung)
local ST = require(script.Parent.Portalstoff)
local Riss = require(script.Parent.Portalriss)
local Wirbel = require(script.Parent.Portalwirbel)
local Motiv = require(script.Parent.Portalmotiv)
local PM = require(game:GetService("ReplicatedStorage").Shared.Portalmass)
local D = require(game:GetService("ReplicatedStorage").Shared.Daten)
local Ton = require(script.Parent.Ton)

local P = {}
P.WEIT = 320 -- weiter weg steht alles still (die Halle misst 250 Studs: In ihr ist kein Portal je tot)
P.HOECHSTENS = { 60, 200, 450 } -- so viele Teilchen gleichzeitig über alle Portale zusammen, auch wenn es überall kracht
P.JE = { { 10, 10, 8, 6, 6, 5, 5 }, { 34, 32, 20, 10, 9, 8, 8 }, { 76, 70, 44, 22, 20, 18, 18 } } -- davon in Ruhe je Stufe und Rang des Portals, egal welche Spielart; der Rest ist Luft für Schläge
P.DAUER = { 52, 105, 236 } -- mehr bekommt der Dauerlauf aller Portale zusammen nie …
P.EIGEN = { 0, 38, 81 } -- … und so viel bleibt immer frei, falls man selbst hindurchläuft (Fetzen, Ringe und was am Roboter haftet)
P.STAERKE = { 1, 1, 0.7, 0.35 } -- so lebhaft ist ein Portal nach seinem Rang (ab dem vierten der letzte Wert)
P.LICHTER = { 0, 2, 3 } -- zusätzliche Lichter zu den sieben des Servers: Sie wandern zu den nächsten Portalen
P.STOSS = { 0, 0.45, 1 } -- Stärke eines Schlags je Stufe
P.ZONE = PM.ZONE
P.NAEHE = { 0, 0, 0.3 } -- so viel mehr Teilchen bekommt ein Portal, vor dem man steht (nur „Hoch“; wächst mit dem Weg)
P.AUSBRUCH = { 5, 11 } -- Sekunden zwischen zwei Ausbrüchen (nur bei den zwei nächsten)
P.TAKTE = { 0, 0, 1 / 45, 1 / 28 } -- so lange darf der Wirbel eines Portals nach seinem Rang stehen (0 = jedes Bild)
P.MOTIVTAKT = { 1 / 15, 1 / 15, 1 / 28 } -- … und die Motive ab Rang 3, je Stufe: Aus der Ferne sieht man den Unterschied nicht

local NULL = Vector3.zero
local PI = math.pi
local reihe, farben, quelle, striche, wurf, traeger = ST.reihe, ST.farben, ST.quelle, ST.striche, ST.wurf, ST.traeger
type Quelle = ST.Quelle

export type Portal = {
	nr: number, anker: BasePart, farbe: Color3, basis: CFrame, ordner: Folder, riss: Riss.Riss, st: ST.Stoff, modus: string?, quellen: { Quelle }, stoffe: { Quelle },
	mund: Part, stoss: ParticleEmitter?, welle: ParticleEmitter?, schein: ParticleEmitter?, fetzen: ParticleEmitter?, hier: Attachment?, lampe: PointLight?, summen: Sound?, scheibe: Instance?, suche: number,
	seite: number, zeit: number, nah: number, fern: number, schub: number, hell: number, fuehrung: number, laden: number, ruhe: number, fest: number, offen: number, tempo: number,
	stossZeit: number, stossKraft: number, stossHoch: number, reiss: number, genaht: number, flanke: number, glanz: number, bild: number, drin: boolean, zuletzt: number,
	menge: number, fliegen: number, wunsch: number, rest: number, restAb: number, lang: number, ton: number, laut: number, gehoert: number, fein: boolean, fenster: number, fensterstand: number, rang: number, laeuft: number?, leb: number, sammel: number, welle1: number, lichtstand: number, th: string?, blickX: number, blickY: number, haut: number,
	wirbelZeit: number, wartet: number, motivWartet: number, schwung: number, wegX: number, wegY: number, sollX: number, sollY: number, puls: number, pulsSoll: number, ausbruch: number, sog: Instance?,
}
P.portale = {} :: { Portal }
P.schritte = 0 -- (für die Prüfung)

local lobby: Instance? = nil
local stufe = 0
local ordner: Folder? = nil
local meine: any = nil
local offen: { BasePart } = {} -- Anker, deren Portal noch gebaut werden muss
-- Was der Server zu einem Portal gestellt hat und hier seine Farbe bekommt, nach Nummern geordnet. Einmal durchgesehen statt für jedes Portal die ganze Halle
-- (Tausende Teile); was später ankommt, meldet sich selbst
local gestell: { [number]: { Part } } = {}
local scheiben: { BasePart } = {}
local neueTeile: RBXScriptConnection? = nil
local stimmen: { [number]: number }? = nil -- letzter Stand der Abstimmung
local fuehrend: { [number]: boolean } = {}
local wahl: { [number]: string } = {} -- Spielart je Portal
local welten: { [number]: string } = {} -- Kartenwelt je Portal (bleibt stehen, bis eine neue Wahl kommt: Ein Portal ist nie leer)
local lampen: { { l: PointLight, t: Part, p: Portal?, hell: number, stand: number } } = {}
local countdown = 0 -- 0 = kein Start in Sicht … 1 = gleich geht es los

local function weich(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
local function wuerfel(k: number, i: number): number -- −1 … 1, für denselben Schritt immer gleich
	return math.sin(k * 12.9898 + i * 78.233) * 43758.5453 % 1 * 2 - 1
end

-- ---------- Teilchen ----------
-- Ein Schwall Teilchen nur, solange Platz ist: Was gerade fliegt (Dauerlauf und frühere Schwälle), zählt mit. So bleibt es auch dann unter
-- P.HOECHSTENS, wenn acht Leute im selben Augenblick abstimmen.
local schwall: { { bis: number, n: number, eigen: boolean } } = {}
local uhr = 0
-- So viele Teilchen eines Portals sind höchstens in der Luft: der Dauerlauf, dazu der Rest von vorhin, der in „lang“ Sekunden ausfliegt
local function luft(p: Portal): number return p.fliegen + math.max(0, p.rest) * math.max(0, 1 - (uhr - p.restAb) / p.lang) end
local function dauerlauf(ausser: Portal?): number
	local n = 0
	for _, x in P.portale do if x ~= ausser then n += luft(x) end end
	return n
end
-- Wie viele dürfen jetzt noch dazu? eigen: man läuft selbst hindurch, dafür ist immer etwas zurückgelegt
function P.platz(eigen: boolean?): number
	local s = math.clamp(Leistung.stufe, 1, 3)
	local meins, fremd = 0, 0
	for i = #schwall, 1, -1 do
		local x = schwall[i]
		if x.bis <= uhr then table.remove(schwall, i) elseif x.eigen then meins += x.n else fremd += x.n end
	end
	return P.HOECHSTENS[s] * 0.88 - dauerlauf() - fremd - (if eigen then meins else math.max(meins, P.EIGEN[s])) -- (0,88: Luft für das, was beim Wechsel der Spielart noch ausfliegt)
end
local function ausstossen(e: ParticleEmitter?, n: number, leben: number, eigen: boolean?)
	if not e then return end
	n = math.min(math.floor(n + 0.5), math.floor(P.platz(eigen)))
	if n <= 0 then return end
	table.insert(schwall, { bis = uhr + leben, n = n, eigen = eigen == true })
	e:Emit(n)
end
-- Was an den Robotern haftet, zählt mit (Portalgang.luau)
function P.vormerken(n: number, sek: number, eigen: boolean?) table.insert(schwall, { bis = uhr + sek, n = n, eigen = eigen == true }) end

-- Woraus das Zeug fliegt: eine Fläche im Riss, die zum Betrachter zeigt
local function mundort(p: Portal): CFrame
	return p.basis * CFrame.new(0, 7.5, 0.7 * p.seite) * CFrame.Angles(0, if p.seite < 0 then PI else 0, 0)
end

-- Dreht den Mund zum Betrachter. Was zu einer Hälfte des Rahmens gehört (die zwei Heere), wechselt dabei nicht die Seite
local function richten(p: Portal)
	p.mund.CFrame = mundort(p)
	for _, a in p.mund:GetChildren() do
		local s = a:GetAttribute("Heer")
		if a:IsA("Attachment") and type(s) == "number" then
			local x = s * p.seite
			a.CFrame = CFrame.lookAt(Vector3.new(x * 7.6, -3, 0.4), Vector3.new(-x * 3, 0, 5))
		end
	end
end

-- Ein Teil vom Gestell des Servers bekommt den Stoff und die Farbe der Spielart
local function anmalen(p: Portal, t: Part)
	local st = p.st
	if t.Name == "PortalFeld" then t.Color = st.kante:Lerp(st.kante2 or st.kante, 0.5) -- die Glut in den Fugen des Bodens
	elseif t.Name == "PortalStein" then -- die dicken Randsteine
		local links = p.basis:PointToObjectSpace(t.Position).X < 0
		t.Material, t.Reflectance = st.felsstoff, st.felsglanz or 0
		t.Color = st.fels[if t.Size.Y > 5 then 1 else 2]:Lerp(if links then st.kante else st.kante2 or st.kante, if st.kante2 then 0.3 else 0.06)
	elseif t.Name == "PortalBacke" and st.kante2 then -- zwei Heere: Jeder Greifer trägt die Farbe seiner Seite
		t.Color = (if p.basis:PointToObjectSpace(t.Position).X > 0 then st.kante2 else st.kante):Lerp(Color3.fromRGB(150, 150, 158), 0.3):Lerp(Color3.new(0, 0, 0), 0.18)
	end
end
local ANMALEN = { PortalFeld = true, PortalStein = true, PortalBacke = true }
local function einordnen(t: Instance, neu: boolean?)
	if t.Name == "PortalScheibe" and t:IsA("BasePart") then table.insert(scheiben, t) end
	if not ANMALEN[t.Name] or not t:IsA("Part") then return end
	local nr = t:GetAttribute("Nr")
	if type(nr) ~= "number" then return end
	local l = gestell[nr] or {}
	gestell[nr] = l
	table.insert(l, t)
	if neu then
		for _, p in P.portale do if p.nr == nr then anmalen(p, t) end end
	end
end

-- Spielart dieses Portals: Alte Quellen versiegen (was noch fliegt, fliegt zu Ende), neue springen an
local function themaSetzen(p: Portal, modus: string?)
	local th = welten[p.nr] or ({ dm = "lava", tdm = "neon", gg = "desert", bz = "ice", kl = "cave", rk = "rk", zm = "zmb" } :: { [string]: string })[modus or "dm"]
	local neuerStoff = p.modus ~= modus or #p.stoffe == 0
	if not neuerStoff and p.th == th then return end
	if not neuerStoff then -- nur das Ziel hat gewechselt
		p.th = th
		Riss.welt(p.riss, th, p.st)
		p.blickX, p.blickY = 99, 99
		return
	end
	p.modus = modus
	for _, q in p.stoffe do
		q.e.Enabled = false
		task.delay(5, function() q.e:Destroy() end)
	end
	table.clear(p.stoffe)
	local st = (if modus then ST.STOFFE[modus] else nil) or ST.STOFFE.dm
	p.st = st
	p.th = th
	Riss.faerben(p.riss, st, modus)
	Riss.welt(p.riss, th, st)
	p.blickX, p.blickY = 99, 99
	st.werfen(p.stoffe, p.mund, st.kante)
	if p.sog then st.ziehen(p.stoffe, p.sog, Leistung.stufe >= 3, p.riss.motiv and p.riss.motiv.duese) end -- was in den Wirbel gesogen wird
	richten(p)
	if Leistung.stufe <= 1 then -- „Niedrig“: nur das Kennzeichen der Spielart
		for i = #p.stoffe, 1, -1 do if i > 2 then p.stoffe[i].e:Destroy(); table.remove(p.stoffe, i) end end
	end
	for _, q in p.quellen do
		local n = q.e.Name
		q.e.Color = if n == "Ring" then farben(st.kante, st.kante2 or st.kante, st.himmel[3])
			else farben(st.kern, st.kante, st.kante2 or st.zweit)
	end
	if p.fetzen then p.fetzen.Color = farben(st.kern, st.kante) end
	-- Große Flächen in Farbe, nie weiß. Ring und Wellen tragen den hellen Kern: In der Farbe der Welt dahinter sähe man sie nicht (Grün auf Grün)
	if p.schein then p.schein.Color = farben(st.kante, st.glut) end
	for _, e in { p.stoss, p.welle } do (e :: ParticleEmitter).Color = farben(st.kern:Lerp(st.kante, 0.35), st.kante2 or st.kante) end
	if p.lampe then p.lampe.Color = st.kante:Lerp(st.kante2 or st.kante, 0.5) end
	for _, t in gestell[p.nr] or {} do anmalen(p, t) end
	p.lang = 1
	for _, l in { p.quellen, p.stoffe } do for _, q in l do p.lang = math.max(p.lang, q.bis) end end
	p.menge = -1
	p.glanz = -1
end

local function bauen(anker: BasePart, nr: number, farbe: Color3, eltern: Folder): Portal
	local s = Leistung.stufe
	local o = Instance.new("Folder")
	o.Name = "Portal" .. nr
	local basis = anker.CFrame
	local p: Portal = { nr = nr, anker = anker, farbe = farbe, basis = basis, ordner = o, riss = Riss.bauen(basis, nr, o), quellen = {}, stoffe = {}, seite = -1, zeit = nr * 3.1, nah = 0, fern = 99, schub = 0,
		hell = 0, fuehrung = 0, laden = 0, ruhe = 0, fest = 0, offen = 0, tempo = 0, stossZeit = 9, stossKraft = 0, stossHoch = 4, reiss = 0, genaht = 0, flanke = -1, glanz = -1, bild = nr, drin = false,
		zuletzt = -9, menge = -1, fliegen = 0, wunsch = 0, rest = 0, restAb = 0, lang = 1, ton = 0, laut = 0, gehoert = -9, fein = true, fenster = 0, fensterstand = 0, suche = 0, rang = 1, leb = 1, sammel = 0, welle1 = 6 + nr * 1.7, lichtstand = -1, blickX = 99, blickY = 99, haut = -1,
		wirbelZeit = nr * 7.3, wartet = 0, motivWartet = 0, schwung = 0.8, wegX = 0, wegY = 0, sollX = 0, sollY = 0, puls = 0, pulsSoll = 0, ausbruch = 3 + nr * 1.1, sog = nil } :: any
	p.lampe = anker:FindFirstChildWhichIsA("PointLight", true) :: PointLight?
	p.mund = traeger("Portalmund", mundort(p), Vector3.new(8, 11, 0.2), o)
	if s >= 2 then
		-- Der Wirbel trägt seine Teilchen selbst: Sie fliegen auf die Mitte zu, während sich die Scheibe unter ihnen dreht
		local scheibe = p.riss.wirbel.traeger
		p.sog = scheibe[#scheibe]
		-- Ringe laufen von außen in die Tiefe und werden dabei klein: So liest das Auge die Mitte als Schacht
		if s >= 3 then
			local auge = Instance.new("Attachment")
			auge.Name = "Auge"
			auge.CFrame = CFrame.new(0, Wirbel.MITTE, 0)
			auge.Parent = p.riss.weltteil
			quelle(p.quellen, "Ring", auge, ST.WELLE, 0.5, 2.6, 3.4, 1, function(q)
				q.Speed, q.Orientation, q.LockedToPart = NumberRange.new(0.02), Enum.ParticleOrientation.VelocityPerpendicular, true
				q.Size, q.Transparency = reihe(0, 27, 0.4, 15, 0.75, 6, 1, 1), reihe(0, 1, 0.25, 0.6, 0.8, 0.3, 1, 1)
				q.Brightness = 1.1
			end)
		end
		-- nur beim führenden Portal: Licht steigt aus den Fugen des Bodens
		local boden = traeger("Portalboden", basis * CFrame.new(0, 0.6, 0) * CFrame.Angles(-PI / 2, 0, 0), Vector3.new(14, 14, 0.05), o)
		quelle(p.quellen, "Saeule", boden, ST.FLECK, 11, 1, 1.6, 0, function(q)
			wurf(q, 4, 8, 0, NULL, 0.3, 0)
			striche(q, 2.4)
			q.Size, q.Transparency = reihe(0, 0, 0.2, 1.5, 1, 0.3), reihe(0, 0, 0.6, 0.15, 1, 1)
			q.Brightness = 1.8
		end, "fuehrt")
		-- am Ort des Durchgangs: zwei Druckwellen in der Ebene des Risses und Fetzen, die in Laufrichtung mitgerissen werden
		local am = Instance.new("Attachment")
		am.Name = "Durchgang"
		am.CFrame = CFrame.new(0, 8, 0)
		am.Parent = p.riss.leer
		p.hier = am
		local lose: { Quelle } = {}
		p.stoss = quelle(lose, "Stoss", am, ST.WELLE, 0, 0.5, 1, 0, function(q)
			q.Size, q.Transparency = reihe(0, 6, 0.4, 23, 1, 31), reihe(0, 0, 0.45, 0.25, 1, 1) -- läuft über den Rand hinaus
			q.Speed, q.Orientation, q.Brightness, q.ZOffset = NumberRange.new(0.02), Enum.ParticleOrientation.VelocityPerpendicular, 3.4, 2
		end)
		p.welle = quelle(lose, "Kraeusel", am, ST.WELLE, 0, 0.5, 1, 0, function(q)
			q.Size, q.Transparency = reihe(0, 2, 1, 13), reihe(0, 0.05, 0.6, 0.35, 1, 1)
			q.Speed, q.Orientation, q.Brightness = NumberRange.new(0.02, 3), Enum.ParticleOrientation.VelocityPerpendicular, 3
		end)
		p.schein = quelle(lose, "Aufglimmen", am, ST.FLECK, 0, 0.6, 0.6, 0, function(q)
			q.Size, q.Transparency = reihe(0, 5, 0.3, 14, 1, 17), reihe(0, 0.15, 0.4, 0.45, 1, 1)
			q.Speed, q.Brightness = NumberRange.new(0), 1.5
		end)
		p.fetzen = quelle(lose, "Fetzen", am, ST.FLECK, 0, 0.4, 0.8, 0, function(q)
			wurf(q, 14, 34, 38, Vector3.new(0, -5, 0), 1.6, 0)
			striche(q, 2.8)
			q.Size, q.Transparency = reihe(0, 0.5, 0.25, 1.4, 1, 0.1), reihe(0, 0, 0.7, 0.1, 1, 1)
			q.Brightness = 2.4
		end)
	end
	themaSetzen(p, wahl[nr] or PM.REIHE[nr]) -- jede Nummer hat ihre feste Spielart, auch bevor der Server etwas sagt
	o.Parent = eltern
	return p
end

-- ---------- Bewegen ----------
-- Schlag: Splitter fahren auseinander, Licht flammt auf, eine Welle rollt heraus. kraft 1 = eigene Stimme, darunter fremde Stimme und Start
local function schlagen(p: Portal, kraft: number)
	p.schub = math.max(p.schub, kraft)
	if Leistung.stufe <= 1 then return end
	p.stossZeit, p.stossKraft, p.stossHoch = 0, kraft * 0.8, 8
	local m = P.STOSS[Leistung.stufe] * kraft
	if p.hier then p.hier.CFrame = CFrame.new(0.2, 8, 0.5 * p.seite) end
	ausstossen(p.stoss, if kraft > 0.8 then 2 else 1, 1)
	for _, l in { p.stoffe, p.quellen } do -- das Eigene der Spielart zuerst
		for _, q in l do
			if q.stoss > 0 then ausstossen(q.e, q.stoss * m, q.leben * 1.25) end
		end
	end
end

-- Jemand läuft hindurch. ort: wo (Raum des Portals), richtung: 1 = von vorn nach hinten, stark: 1 = man selbst
function P.durch(p: Portal, ort: Vector3, richtung: number, stark: number, eigen: boolean?)
	p.schub = math.max(p.schub, 0.75 * stark)
	if Leistung.stufe <= 1 then return end
	p.stossZeit, p.stossKraft, p.stossHoch = 0, 2.2 * stark, ort.Y + 1
	p.reiss = math.max(p.reiss, stark)
	local m = P.STOSS[Leistung.stufe] * stark
	local a = p.hier
	if a then a.CFrame = CFrame.new(math.clamp(ort.X, -2.5, 2.5), ort.Y + 0.8, 0.5 * p.seite) * CFrame.Angles(0, if richtung > 0 then 0 else PI, 0) end -- „hinten“ zeigt dorthin, wohin man läuft
	-- Mehrere kurz nacheinander: Jeder nimmt sich höchstens zwei Fünftel von dem, was frei ist. So sieht man auch den fünften noch
	local g = if eigen then 1 else math.min(1, P.platz() * 0.42 / math.max(1, 5 + 61 * m))
	-- Man selbst hat die Kamera dicht dahinter: Große Flächen verdeckten alles, darum nur Ringe und Fetzen. Wer von außen zusieht, bekommt das volle Aufleuchten
	if not eigen then ausstossen(p.stoss, math.max(1, 3 * g), 1) end
	if not eigen then ausstossen(p.schein, 2 * g, 0.6) end -- (die eigene Kamera fährt gleich mitten durch den großen Ring: Er färbte das ganze Bild)
	ausstossen(p.welle, (if eigen then 3 else 5) * m * g, 1, eigen)
	ausstossen(p.fetzen, (if eigen then 40 else 56) * m * g, 0.8, eigen)
end

-- Gleich noch einmal hindurch (Portalgang.luau lässt das volle Programm nur alle paar Sekunden zu): Nur die Splitter zucken
function P.zucken(p: Portal, ort: Vector3)
	p.schub = math.max(p.schub, 0.2)
	if Leistung.stufe <= 1 or p.stossZeit < 0.5 then return end
	p.stossZeit, p.stossKraft, p.stossHoch = 0, 0.7, ort.Y + 1
end

-- Wieder draußen: Die Splitter zucken noch einmal kurz
function P.nachbeben(p: Portal, kraft: number)
	if Leistung.stufe <= 1 or p.stossZeit < 0.7 then return end
	p.stossZeit, p.stossKraft, p.stossHoch = 0, kraft, 5
	ausstossen(p.welle, 2 * P.STOSS[Leistung.stufe], 1)
end

-- So weit sind die Splitter t Sekunden nach dem Stoß draußen: hinaus, kurz halten, zurückschnappen und nachfedern
local function flug(t: number): number
	if t <= 0 then return 0 end
	local w = 1 - math.exp(-16 * t)
	if t > 0.36 then w *= math.exp(-7 * (t - 0.36)) * math.cos(10.5 * (t - 0.36)) end
	return w
end

-- Gangart der Splitter je Spielart: hinaus, hinauf, Drehung. T: Zeit, i: Nummer, u: Stelle auf der Naht, s: links −1, rechts 1
type Gang = (T: number, i: number, u: number, s: number) -> (number, number, number)
local function schritt(T: number, rast: number): (number, number) -- Nummer des Schritts und wie weit er ist: erst schnell, dann Ruhe
	local k = math.floor(T)
	return k, weich(0, rast, T - k)
end
local GANG: { [string]: Gang } = {
	ruckt = function(T, i)
		local k, f = schritt(T * 0.8 + i * 0.37, 0.16)
		local a, b = wuerfel(k, i), wuerfel(k + 1, i)
		return (a + (b - a) * f) * 0.35, (b - a) * f * 0.12, (k + f) * 0.7
	end,
	prallt = function(T, i, _, s)
		local c = (T / 3.4 + (if s < 0 then 0 else 0.04)) % 1
		return 0.95 * weich(0.05, 0.6, c) * (1 - weich(0.7, 0.74, c)) - 0.2 * math.sin(PI * weich(0.72, 0.9, c)), 0.1 * math.sin(T + i), 0.12 * math.sin(T * 0.8 + i)
	end,
	laedt = function(T, i, u) -- wie im Magazin: einer nach dem anderen rückt nach
		local k, f = schritt(T * 0.9 - u * 3, 0.3)
		return 0.16 * math.sin(PI * f), 0.34 * f * (1 - weich(0.86, 1, (T * 0.9 - u * 3) - k)), (k + f) * PI / 2 + i
	end,
	friert = function(T, i)
		local k, f = schritt(T * 0.42 + (i % 7) * 0.03, 0.07)
		local a, b = wuerfel(k, i), wuerfel(k + 1, i)
		return (a + (b - a) * f) * 0.42, 0, (a + (b - a) * f) * 0.5
	end,
	schwebt = function(T, i) return 0.32 * math.sin(T * 0.6 + i // 2), 0.42 * math.sin(T * 0.45 + (i // 2) * 1.3), T * 0.24 + i end,
	faucht = function(T, i)
		local c = (T * 0.55 + i * 0.37) % 1
		return 0.05 * math.sin(T * 15 + i * 2), -1.1 * c * (1 - weich(0.88, 1, c)), 0.2 * math.sin(T * 1.7 + i)
	end,
	pumpt = function(T, i, u)
		local h = math.max(0, math.sin(T * 1.7 - (0.5 - math.abs(u - 0.5)) * 9))
		return 0.7 * h * h * h, 0.12 * h, 0.16 * math.sin(T * 0.9 + i)
	end,
}

local teile: { BasePart }, orte: { CFrame } = {}, {}
local function setzen(t: BasePart, cf: CFrame)
	table.insert(teile, t)
	table.insert(orte, cf)
end
-- je Entfernung in der Welt (fern, mittel, nah): so weit liegt sie scheinbar hinter der Öffnung, höchstens so weit rutscht sie quer und hoch
local WEG = { { 46, 2.2, 1.6 }, { 15, 1.35, 0.9 }, { 5, 0.6, 0.45 } }
local GERADE, ZURUECK = CFrame.new(), CFrame.Angles(0, PI, 0)
local quer, hoeh = { 0, 0, 0 }, { 0, 0, 0 }
local function ruecken(rel: number, weit: number, w: { number }, c: number): number
	return w[c] * math.tanh(rel * w[1] / (w[1] + weit) * 0.5 / w[c] * (if c == 2 then 1 else 0.6))
end

-- Ein Bild weiter; auge = Kamera, figur = eigene Figur (oder nil)
function P.bewegen(p: Portal, dt: number, auge: Vector3, figur: Vector3?)
	dt = math.min(dt, 0.2) -- nach einem Hänger nicht springen
	p.zeit += dt
	p.bild += 1
	local r = p.riss
	local basis = p.basis
	local rel = basis:PointToObjectSpace(auge)
	local fern = 99
	local fz = rel.Z
	if figur then
		local f = basis:PointToObjectSpace(figur)
		fz = f.Z
		fern = if f.Y < 14 then math.sqrt(f.X * f.X + f.Z * f.Z) else 99
	end
	p.fern = fern
	-- Fenster: Läuft man selbst hindurch, stünde die Welt zwischen Kamera und Roboter. Dann ist der Riss wirklich offen: Man sieht hindurch, nur Rand und Schleier bleiben.
	-- Ebenso, solange die Kamera selbst hindurchfährt
	local offenSoll = 0
	if math.abs(rel.X) < 11 and math.abs(rel.Z) < 24 then
		if fz * rel.Z < 0 or math.abs(rel.Z) < 3 and math.abs(rel.X) < 7 or math.abs(fz) < 1 and fern < 5 then offenSoll = if math.abs(rel.Z) < 5.5 then 1 else 0.88 end -- (ist die Kamera gleich selbst im Riss, bleibt nichts vor der Linse)
	end
	p.fenster += (offenSoll - p.fenster) * (1 - math.exp(-dt * (if offenSoll > 0 then 18 else 5)))
	p.drin = fern < P.ZONE
	local zug = 1 - math.exp(-dt * 3)
	p.leb += ((P.STAERKE[p.rang] or P.STAERKE[4]) - p.leb) * (1 - math.exp(-dt * 2))
	p.nah += (math.clamp((24 - fern) / 17, 0, 1) - p.nah) * zug
	local vorn = fuehrend[p.nr] == true
	p.fuehrung += ((if vorn then 1 else 0) - p.fuehrung) * zug
	p.laden += ((if vorn then countdown else 0) - p.laden) * zug
	p.ruhe += ((if vorn then 0 else math.min(1, countdown * 2)) - p.ruhe) * zug -- kurz vor dem Start treten die anderen zurück
	p.fest += ((if meine == p.nr then 1 else 0) - p.fest) * (1 - math.exp(-dt * 9))
	p.schub *= math.exp(-dt * 1.8)
	-- Helligkeit folgt weich: So flackert auch bei vielen Stimmen nichts
	local soll = p.schub + p.laden * 0.7
	p.hell += (soll - p.hell) * (1 - math.exp(-dt * (if soll > p.hell then 14 else 2.5)))
	p.reiss *= math.exp(-dt * 3.2)
	p.stossZeit += dt

	-- Auf welcher Seite steht der Betrachter? Dorthin wirft der Riss, und auf der anderen liegt die Welt
	local gewendet = rel.Z * p.seite < -0.6
	if gewendet then
		p.seite = -p.seite
		richten(p)
		p.blickX, p.haut = 99, -1
	end
	table.clear(teile)
	table.clear(orte)
	local fliegt = p.stossZeit < 1.6
	-- Welt: rutscht nur, wenn sich der Blick wirklich geändert hat. (Von hinten ist alles um die Mitte gedreht: dasselbe Bild)
	local s = p.seite
	local weitZ = math.max(math.abs(rel.Z), 2)
	local bx, by = -s * rel.X / (weitZ + 9), (rel.Y - 9) / (weitZ + 9)
	if math.abs(bx - p.blickX) + math.abs(by - p.blickY) > (if p.rang <= 2 then 0.001 elseif p.rang == 3 then 0.004 else 0.02) then
		p.blickX, p.blickY = bx, by
		for e = 1, 3 do quer[e], hoeh[e] = ruecken(-s * rel.X, weitZ, WEG[e], 2), ruecken(rel.Y - 9, weitZ, WEG[e], 3) end
		p.sollX, p.sollY = quer[1], hoeh[1]
		local lage = if s < 0 then basis else basis * ZURUECK
		for _, x in r.schatten do
			if x.t.Transparency < 1 then setzen(x.t, lage * CFrame.new(x.x + quer[x.e], x.y + hoeh[x.e], Riss.TIEFE[x.e]) * x.dreh) end
		end
		for i, h in r.himmel do setzen(h, lage * CFrame.new(0, 0, Riss.HINTEN) * (Riss.HIMMEL[i][2] :: CFrame)) end
		if r.weltteil ~= r.himmelteil then setzen(r.weltteil, lage * CFrame.new(quer[1] * 1.1, hoeh[1] * 1.1, Riss.HINTEN - 0.2)) end
	end
	-- Schleier: wölbt sich entgegen, wenn man näher kommt, und atmet
	local wog = math.floor((p.nah * 1.1 + p.laden * 1.2 + p.reiss * 1.6 + 0.16 * math.sin(p.zeit * 0.9)) * 120 + 0.5) / 120
	if wog ~= p.haut and (p.rang <= 3 or p.haut < 0) then
		p.haut = wog
		if r.hautteil ~= r.leer then setzen(r.hautteil, basis * CFrame.new(0, 0, s * (0.25 + wog * 0.7)) * (if s < 0 then GERADE else ZURUECK)) end
		for _, b in r.haut do b.CurveSize0, b.CurveSize1 = 4 + wog * 5, 4 + wog * 4 end
	end
	local auf = math.floor(p.fenster * 40 + 0.5) / 40
	if auf ~= p.fensterstand then
		p.fensterstand = auf
		Riss.oeffnen(r, auf)
	end

	-- Bruchkante, Krone, Splitter: Feder mit Gewicht. Nähe schiebt sie auf, die eigene Stimme zieht sie fest an den Rand
	local ziel = p.nah * 0.66 * (1 - p.fest * 0.8) - p.fest * 0.16 + p.laden * 0.7 + p.fuehrung * 0.1 - p.ruhe * 0.12
	local ddt = math.min(dt, 0.04)
	p.tempo += ((ziel - p.offen) * 70 - p.tempo * 8) * ddt
	p.offen += p.tempo * ddt
	local gang = GANG[p.st.gang]
	local lebt = (1 - p.fest * 0.75) * (1 + p.laden * 0.8) * p.leb
	-- In Ruhe ist je Bild nur ein Teil dran: Was treibt, bewegt sich so wenig, dass 15-mal je Sekunde reicht
	local fuss = basis.Position
	local bewegt = math.abs(p.tempo) > 0.2
	local halb = if p.rang <= 2 then 1 else 2
	for j = 1 + p.bild % halb, #r.kreisende, halb do -- diese kreisen um den Riss, vorn vorbei und hinten herum
		local x = r.kreisende[j]
		local a, h, d = gang(p.zeit, x.i, x.u, x.seite)
		local w = x.i * 2.4 + p.zeit * (if x.i % 8 == 3 then 0.26 else -0.19)
		local weit = x.kreis + (a * lebt + p.offen * x.k + (if fliegt then p.stossKraft * (0.6 + x.k * 1.5) * flug(p.stossZeit) else 0)) * 0.9
		setzen(x.t, CFrame.fromAxisAngle(x.achse, d + w * 2) + Vector3.new(fuss.X + math.cos(w) * weit, fuss.Y + 3 + (x.i * 5.7) % 15 + h * lebt, fuss.Z + math.sin(w) * weit)) -- (ein Kreis braucht die Richtung des Portals nicht)
	end
	local jedes = if fliegt then 1 elseif bewegt or p.rang == 1 then 2 else 4
	for j = 1 + p.bild % jedes, #r.ruhende, jedes do
		local x = r.ruhende[j]
		local a, h, d = gang(p.zeit, x.i, x.u, x.seite)
		a = a * lebt + p.offen * x.k
		if fliegt then a += p.stossKraft * (0.6 + x.k * 1.5) * flug(p.stossZeit - math.abs(x.lage.Y - fuss.Y - p.stossHoch) * 0.012) end
		h *= lebt
		if fliegt or math.abs(a - x.aus) + math.abs(h - x.hoch) + math.abs(d - x.dreh) > 0.012 then
			x.aus, x.hoch, x.dreh = a, h, d
			local n = x.aussen
			setzen(x.t, x.lage * CFrame.fromAxisAngle(x.achse, d + a * 0.5) + Vector3.new(n.X * a, n.Y * a + h, n.Z * a))
		end
	end
	-- Rand und Krone stehen fest im Fels. Nur Nähe, Schlag und Start bringen sie in Bewegung; die Kristalle der Klassik schweben immer ein wenig
	local schwebt = p.st.gang == "schwebt"
	for g = 1, 2 do
		local liste = if g == 1 then r.kante else r.krone
		local n = if fliegt then 1 elseif bewegt then 3 else 6
		for j = 1 + p.bild % n, #liste, n do
			local x = liste[j]
			local a = p.offen * x.k * (if g == 1 then 0.55 else 0.9)
			local h = if g == 2 and schwebt then 0.4 * math.sin(p.zeit * 0.7 + x.i // 2 * 1.3 + (x.i % 2) * 0) * p.leb else 0
			if fliegt then a += p.stossKraft * x.k * 0.8 * flug(p.stossZeit - math.abs(x.lage.Y - fuss.Y - p.stossHoch) * 0.016) end
			if math.abs(a - x.aus) + math.abs(h - x.hoch) > 0.012 then
				x.aus, x.hoch = a, h
				local o = x.aussen
				setzen(x.t, x.lage * CFrame.fromAxisAngle(x.achse, a * 0.12) + Vector3.new(o.X * a, o.Y * a + h, o.Z * a))
			end
		end
	end
	if #teile > 0 then workspace:BulkMoveTo(teile, orte, Enum.BulkMoveMode.FireCFrameChanged) end

	-- Licht im Bruch: quillt beim Durchgang breiter heraus und atmet in den letzten Sekunden vor dem Start
	local weit = p.reiss + p.puls * 0.3 + p.laden * (0.3 + 0.12 * math.sin(p.zeit * 6))
	if math.abs(weit - p.genaht) > 0.03 then
		p.genaht = weit
		Riss.reissen(r, weit)
	end
	local glanz = math.floor(math.clamp(0.5 + p.nah * 0.3 + p.fuehrung * 0.12 + p.fest * 0.2 + p.hell * 0.6 + p.puls * 0.35 - p.ruhe * 0.3, 0.1, 1.4) * 40 + 0.5) / 40
	if glanz ~= p.glanz then
		p.glanz = glanz
		Wirbel.leuchten(r.wirbel, glanz)
		-- Das Auge glimmt, es gleißt nicht: Auch beim Schlag bleibt die Mitte farbig
		for i, b in r.sonne do b.Brightness = if i == 1 then 0.35 + glanz * 0.35 else 0.4 + glanz * 0.45 end
		for _, b in r.hof do b.Brightness = 0.35 + glanz * 1.2 end
		for _, b in r.haut do b.Brightness = 0.7 + glanz * 0.9 end
		r.aura.Brightness = 0.2 + glanz * 0.6
		if r.boden then r.boden.Brightness = 0.25 + glanz * 0.7 end
	end
	-- Ab und zu läuft eine Welle Glut durch den Bruch, von unten nach oben; dazwischen Sekunden der Ruhe. Nur nah, nie grell
	if #r.glut > 8 and p.rang <= 2 then
		p.welle1 -= dt * (1 + p.nah * 0.6 + p.laden * 4)
		local w = p.welle1
		if w < 1.4 and w > -0.1 and p.bild % 2 == 0 or w <= -0.1 then
			local paare = #r.glut // 2
			for i, t in r.glut do
				local stelle = ((i - 1) // 2) / paare
				local k = if w <= -0.1 then 0 else math.max(0, 1 - math.abs(stelle - (1.2 - w) / 1.1) * 4)
				local grund = (if i % 2 == 1 then p.st.kante else p.st.kante2 or p.st.kante):Lerp(p.st.kern, if i % 5 == 0 then 0.5 elseif i % 3 == 0 then 0.22 else 0.04)
				t.Color = grund:Lerp(p.st.kern, k * 0.8)
			end
			if w <= -0.1 then
				p.welle1 = 6 + math.random() * 7
				if fern < 40 and p.ruhe < 0.3 then Ton.ton("portal_knistern", 0.8 + math.random() * 0.2, 0.12 + p.nah * 0.14, basis * Vector3.new(0, 12, 0), 40) end
			end
		end
	end
	local l = p.lampe
	if l then
		local h = math.floor((1.3 + p.nah * 0.5 + p.fuehrung * 0.4 + math.min(1.2, p.hell) * 2) * (1 - p.ruhe * 0.4) * 8 + 0.5) / 8
		if h ~= p.lichtstand then
			p.lichtstand = h
			l.Brightness = h
		end
	end
	-- Alle paar Sekunden bricht es aus: Der Wirbel schießt an, das Auge glimmt auf, ein Schwall fliegt heraus. Es schwillt an und ab, nichts blitzt
	if p.rang <= 2 and Leistung.stufe > 1 then
		p.ausbruch -= dt * (1 + p.nah * 0.8)
		if p.ausbruch <= 0 then
			p.ausbruch = P.AUSBRUCH[1] + math.random() * (P.AUSBRUCH[2] - P.AUSBRUCH[1])
			if p.ruhe < 0.3 and p.fenster < 0.1 then
				p.pulsSoll = 1
				local m = P.STOSS[Leistung.stufe]
				for _, liste in { p.stoffe, p.quellen } do
					for _, q in liste do
						if q.stoss > 0 then ausstossen(q.e, q.stoss * m * (0.4 + p.nah * 0.5), q.leben * 1.25) end
					end
				end
			end
		end
	end
	p.pulsSoll *= math.exp(-dt * 1.5)
	p.puls += (p.pulsSoll - p.puls) * (1 - math.exp(-dt * 5))
	P.schritte += 1
	if gewendet then P.treiben(p, 0) end -- Wirbel und Motiv wechseln im selben Bild die Seite
end

-- Wirbel und Motiv ein Stück weiter. Alles wird aufaddiert (Tempo mal Zeit): Ein Tempowechsel macht keinen Sprung, und 30, 60 oder 120 Bilder laufen gleich schnell.
-- Setzt nur Lagen von Teilen (gesammelt für alle Portale, P.bild verschiebt sie in einem Aufruf)
P.SCHWUNG = 0 -- (für die Prüfung) das höchste Tempo zuletzt
local function vormerkenLage(p: Portal, dt: number)
	local ruhig = ST.ruhig()
	local soll = (0.8 + p.nah * 1.1 + p.fuehrung * 0.2 + p.laden * 1.6 + math.min(1.2, p.hell) * 0.8 + p.puls * 1.1 + p.reiss * 4.5 - p.ruhe * 0.35) * (if ruhig then 0.35 else 1)
	p.schwung += (soll - p.schwung) * (1 - math.exp(-dt * (if soll > p.schwung then 7 else 2)))
	P.SCHWUNG = p.schwung
	p.wirbelZeit += dt * (0.85 + p.nah * 0.2 + p.puls * 0.3) * (if ruhig then 0.6 else 1)
	local folgt = if dt > 0 and p.wegX ~= 99 then 1 - math.exp(-dt * 30) else 1
	p.wegX += (p.sollX - p.wegX) * folgt
	p.wegY += (p.sollY - p.wegY) * folgt
	local lage = if p.seite < 0 then p.basis else p.basis * ZURUECK
	Wirbel.drehen(p.riss.wirbel, dt, p.schwung, p.wirbelZeit, lage, p.wegX, p.wegY, setzen)
	local m = p.riss.motiv
	p.motivWartet += dt
	if m and (dt <= 0 or p.rang <= 2 or p.motivWartet >= P.MOTIVTAKT[math.clamp(Leistung.stufe, 1, 3)] - dt * 0.5) then
		p.motivWartet = 0
		Motiv.wenden(m, p.seite)
		Motiv.bewegen(m, p.wirbelZeit, 0.5 + p.leb * 0.5, lage, -p.wegX * 0.06, 0, setzen) -- steht vorn in der Öffnung: rutscht kaum, das Auge dahinter umso mehr
	end
end
function P.treiben(p: Portal, dt: number)
	table.clear(teile)
	table.clear(orte)
	vormerkenLage(p, dt)
	workspace:BulkMoveTo(teile, orte, Enum.BulkMoveMode.FireCFrameChanged)
end

-- So viele Teilchen, wie man sieht: hinter dem Rücken und in der Ferne weniger. Gesetzt wird nur bei Änderung.
function P.mengen(p: Portal, anteil: number)
	local vorn = p.fuehrung > 0.5
	local naehe = math.floor(p.nah * 8 + 0.5) / 8 -- in kleinen Stufen: So wird es beim Herankommen weich dichter
	local neu = anteil + p.rang * 10 + (if vorn then 1000 else 0) + naehe * 0.001
	if p.menge == neu and p.fliegen >= p.wunsch then return end
	p.menge = neu
	local s = math.clamp(Leistung.stufe, 1, 3)
	p.wunsch = P.JE[s][math.min(p.rang, 7)] * anteil * (1 + P.NAEHE[s] * naehe)
	-- Mehr bekommt ein Portal nur, solange im Dauerlauf Platz ist: Fliegt bei einem anderen noch etwas von vorhin, wächst es in den nächsten Sekunden nach
	-- (Erst seit einem Augenblick an? Dann ist noch kaum etwas ausgetreten: Im Aufbau zählte sonst jeder Rangwechsel voll, und die hinteren blieben sekundenlang leer)
	local seit = uhr - p.restAb
	local war = p.fliegen + p.rest * math.max(0, 1 - seit / (if p.rest < 0 then 0.7 else p.lang))
	local jetzt = if p.wunsch <= p.fliegen then p.wunsch else math.min(p.wunsch, math.max(p.fliegen, 1, P.DAUER[s] - dauerlauf(p))) -- (ganz leer ist nie eines)
	if p.fliegen == jetzt and p.wunsch > jetzt and p.menge == neu and p.laeuft == neu then return end
	p.laeuft = neu
	-- Wird es weniger, ist das Alte noch eine Weile in der Luft: Es zählt weiter mit, sonst schlüge ein Schwall über die Grenze. Ein Portal hat aber nie mehr
	-- in der Luft als bei seiner höchsten Menge der letzten Sekunden – beim Umschauen wird nichts doppelt gezählt
	p.fliegen = jetzt
	p.rest, p.restAb = war - jetzt, uhr
	-- Alle Spielarten bekommen gleich viele: Was die Quellen im Dauerlauf in der Luft hätten, auf die erlaubte Zahl gebracht
	local summe = 0
	for _, l in { p.quellen, p.stoffe } do
		for _, q in l do if vorn or not q.nur then summe += q.rate * q.leben end end
	end
	local m = if summe > 0 then p.fliegen / summe else 0
	for _, l in { p.quellen, p.stoffe } do
		for _, q in l do q.e.Rate = if q.nur and not vorn then 0 else q.rate * m end
	end
end

-- Das Summen (Ton.luau hängt es an „PortalScheibe“) wird in der Nähe lauter und kaum höher (sonst passte es nicht mehr zum Nachbarn), vor dem Start steigt es weiter. Hörbar sind höchstens die zwei nächsten; der
-- Wechsel blendet, statt zu springen
P.SUMMEN = 2
-- Tonhöhe je Portal: drei Töne eines Dreiklangs (1 : 5/4 : 3/2), so verteilt, dass zwei Nachbarn in der Halle nie denselben und nie einen reibenden Ton haben.
-- Vorher lagen sie einen Halbton auseinander: Zwei zugleich klangen verstimmt
P.TON = { 0.72, 1.08, 1.08, 0.72, 0.9, 0.9, 0.9 }
P.HOEHER = 0.12 -- ganz nah: höchstens ein Achtel höher
P.GLEITEN = TweenInfo.new(0.3, Enum.EasingStyle.Linear)
local klingt = 0 -- so viele sind gerade zu hören
local function summen(p: Portal, hoerbar: boolean)
	local s = p.summen
	if not s or not s.Parent then
		if not p.scheibe and uhr >= p.suche then -- nicht jeden Takt (die Halle kommt stückweise an)
			p.suche = uhr + 1
			for _, t in scheiben do
				if (t.Position - p.basis.Position).Magnitude < 3 then p.scheibe = t end
			end
		end
		s = if p.scheibe then p.scheibe:FindFirstChild("PortalSummen") :: Sound? else nil
		p.summen = s
		p.ton = -1
	end
	if not s then return end
	local stand = math.floor((p.nah + p.laden * 1.4 - p.ruhe * 0.5) * 10 + 0.5) / 10
	local soll = if hoerbar then math.clamp(0.2 + stand * 0.42, 0.05, 0.9) else 0
	if soll > 0 and p.laut == 0 and klingt >= P.SUMMEN then soll = 0 end -- erst muss ein anderes ganz verklungen sein
	local war = p.laut
	p.laut = if math.abs(soll - p.laut) < 0.06 then soll else p.laut + (soll - p.laut) * 0.5
	klingt += (if p.laut > 0 then 1 else 0) - (if war > 0 then 1 else 0)
	-- Beides gleitet: In Schritten hörte man eine Treppe
	if p.laut ~= p.gehoert or stand ~= p.ton then
		local hoehe = (P.TON[p.nr] or 0.9) * (1 + stand * P.HOEHER)
		if p.laut == 0 and war == 0 or p.ton == -1 then
			s.Volume, s.PlaybackSpeed = p.laut, hoehe
		else
			TweenService:Create(s, P.GLEITEN, { Volume = p.laut, PlaybackSpeed = hoehe }):Play()
		end
		p.ton, p.gehoert = stand, p.laut
	end
end

-- Alle Viertelsekunde: Wer ist wie wichtig?
local takt = 0
type Reihe = { p: Portal, w: number, o: number, a: number, weit: number }
local reihen: { Reihe } = {}
local umgestellt = true -- ein Portal kam dazu, ging oder wurde ausgetauscht: Liste neu
function P.takt(dt: number, auge: Vector3, blick: Vector3?, figur: Vector3?)
	takt += dt
	uhr += dt
	if takt < 0.25 then return end
	takt = 0
	local spar = tonumber((Leistung :: any).sparen) or 0 -- weiche Entlastung der Grafik-Automatik, falls es sie gibt
	-- Rang nach Nähe; was im Rücken liegt, zählt weiter weg. Wer schon vorn ist, behält einen kleinen Vorsprung: sonst wechselten zwei gleich weite ständig
	if umgestellt or #reihen ~= #P.portale then
		umgestellt = false
		table.clear(reihen)
		for i, p in P.portale do reihen[i] = { p = p, w = 0, o = 0, a = 0, weit = 0 } end
	end
	for _, q in reihen do
		local r = q.p.basis.Position - auge
		local weit = r.Magnitude
		q.w = weit + (if blick and weit > 22 and r:Dot(blick) < weit * 0.2 then 60 else 0) - (if q.p.rang <= 3 then 3 else 0) - (if q.p.stossZeit < 1.6 then 25 else 0)
		q.o = (if figur then figur - q.p.basis.Position else r).Magnitude
	end
	table.sort(reihen, function(a: Reihe, b: Reihe): boolean return a.w < b.w end)
	klingt = 0
	for i, q in reihen do
		q.p.rang = i
		if q.p.laut > 0 then klingt += 1 end
	end
	local erster: number, zweiter: number = 1e9, 1e9
	for _, q in reihen do
		if q.o < erster then erster, zweiter = q.o, erster elseif q.o < zweiter then zweiter = q.o end
	end
	local will = 0
	for i, q in reihen do
		local weit = (q.p.basis.Position - auge).Magnitude
		local a = if weit > P.WEIT then 0 elseif q.w > weit + 30 then 0.35 elseif weit > 85 then 0.7 else 1
		if spar >= 2 then a *= 0.6 end
		q.a = a * (1 - 0.5 * math.floor(q.p.ruhe + 0.5))
		q.weit = weit
		will += P.JE[math.clamp(Leistung.stufe, 1, 3)][math.min(i, 7)] * q.a
	end
	-- Alle geben gleich viel ab, bis es ins Konto passt: Sonst bekämen die ersten alles und die letzten nichts
	local teilen = if will > P.DAUER[math.clamp(Leistung.stufe, 1, 3)] then math.floor(P.DAUER[math.clamp(Leistung.stufe, 1, 3)] / will * 20) / 20 else 1
	for _, q in reihen do
		local p = q.p
		local weit = q.weit
		P.mengen(p, q.a * teilen)
		local nahe = weit < (if p.fein then 75 else 68) -- mit etwas Spiel, sonst schaltete es an der Grenze hin und her
		if nahe ~= p.fein then
			p.fein = nahe
			Riss.fein(p.riss, nahe)
		end
		if Leistung.stufe <= 1 then -- hier rechnet P.bewegen nicht: nur die Nähe, damit man das Portal wenigstens hört
			local d = if figur then ((figur - p.basis.Position) * Vector3.new(1, 0, 1)).Magnitude else 99
			p.fern, p.nah = d, math.clamp((24 - d) / 17, 0, 1)
			p.laden, p.ruhe = if fuehrend[p.nr] then countdown else 0, if fuehrend[p.nr] then 0 else math.min(1, countdown * 2)
		end
		local dran = if p.summen then Ton.summt(p.summen) else nil -- welche zwei summen, entscheidet Ton.luau; ohne dessen Liste zählt die Nähe
		summen(p, if dran == nil then q.o <= zweiter and q.o < 60 else dran)
	end
end

-- Zusatzlichter wandern zu den nächsten Portalen: erst ausblenden, dann umziehen, dann wieder angehen
local function leuchten(dt: number)
	for _, x in lampen do
		local p = x.p
		if p and p.rang > #lampen then
			x.hell = math.max(0, x.hell - dt * 2.5)
			if x.hell <= 0 then x.p = nil end
		elseif p then
			x.hell = math.min(1, x.hell + dt * 2)
		else
			for _, q in P.portale do
				if q.rang > #lampen then continue end
				local frei = true
				for _, y in lampen do if y.p == q then frei = false end end
				if frei then
					x.p = q
					x.l.Color = q.st.kante:Lerp(q.st.kern, 0.25)
					break
				end
			end
		end
		p = x.p
		local h = if p then math.floor(x.hell * (1.5 + p.nah * 0.6 + math.min(1.2, p.hell) * 2.6) * (1 - p.ruhe * 0.4) * 10 + 0.5) / 10 else 0
		if p and x.t:GetAttribute("Seite") ~= p.nr * p.seite then -- vor der Öffnung, auf der Seite des Betrachters: Dann glänzen die Kanten, die man sieht
			x.t:SetAttribute("Seite", p.nr * p.seite)
			x.t.CFrame = p.basis * CFrame.new(0, 9, p.seite * 5)
		end
		if h ~= x.stand then
			x.stand = h
			x.l.Brightness = h
		end
	end
end

-- Alle Portale ein Bild weiter, jedes so oft, wie es seinem Rang zukommt
function P.bild(dt: number, auge: Vector3, blick: Vector3?, figur: Vector3?, nr: number)
	local spar = tonumber((Leistung :: any).sparen) or 0
	for i, p in P.portale do
		p.sammel += dt
		if not p.anker.Parent then continue end
		local jedes = if p.stossZeit < 1.6 and p.rang <= 4 then (if p.rang <= 2 then 2 else 3) elseif p.rang == 1 then 1 elseif p.rang <= 3 then 2 else 8 -- zusammen höchstens 180 Schritte je Sekunde, so viele wie früher drei Portale
		if spar >= 2 or Leistung.stufe == 2 then jedes *= 2 end
		if p.rang <= 2 and p.fern < 14 then jedes = 1 end -- man steht davor oder läuft hindurch: jedes Bild
		if (nr + i) % jedes ~= 0 then continue end
		local r = p.basis.Position - auge
		local weit = r.Magnitude
		if weit > 26 and blick and r:Dot(blick) < weit * 0.2 and (nr + i) % 24 ~= 0 then continue end -- im Rücken: nur ab und zu
		P.bewegen(p, p.sammel, auge, figur)
		p.sammel = 0
	end
	-- Wirbel und Motive: alle, die man sieht, in einem einzigen Aufruf
	table.clear(teile)
	table.clear(orte)
	for _, p in P.portale do
		p.wartet += dt
		if not p.anker.Parent then continue end
		local r = p.basis.Position - auge
		local weit = r.Magnitude
		if weit > P.WEIT or weit > 26 and blick and r:Dot(blick) < weit * 0.2 then continue end -- im Rücken steht es; der Winkel läuft beim Umdrehen von dort weiter
		local pause = (P.TAKTE[p.rang] or P.TAKTE[4]) * (if spar >= 2 or Leistung.stufe == 2 then 1.5 else 1)
		if p.wartet < pause - dt * 0.5 then continue end
		vormerkenLage(p, math.min(p.wartet, 0.2))
		p.wartet = 0
	end
	if #teile > 0 then workspace:BulkMoveTo(teile, orte, Enum.BulkMoveMode.FireCFrameChanged) end
	leuchten(dt)
end

-- Der Sog läuft rückwärts und wird erst am Ende laut: Er beginnt so weit in der Aufnahme, dass sein Höhepunkt genau in „sek“ Sekunden liegt
P.SOG_LANG = 2.3 -- so lang ist die Aufnahme
function P.sog(name: string, sek: number, tempo: number, laut: number, ort: Vector3?, weit: number?): Sound?
	local s = Ton.ton(name, tempo, laut, ort, weit)
	if s and string.find(s.SoundId, "9114365483", 1, true) then s.TimePosition = math.clamp(P.SOG_LANG - 0.1 - sek * s.PlaybackSpeed, 0, P.SOG_LANG - 0.3) end -- (der Ersatzton ist kurz: von vorn)
	return s
end

-- Eigene Stimme angekommen: Die Splitter fahren auf, dann rastet alles ein
function P.schlag(nr: number)
	for _, p in P.portale do
		if p.nr == nr then schlagen(p, 1) end
	end
end

function P.stand(s: any)
	if type(s) ~= "table" then return end
	local pause = s.phase == "pause"
	-- Spielart und Kartenwelt je Portal. Ohne Wahl (im Match) bleibt alles, wie es war
	for i, w in if pause and type(s.wahl) == "table" then s.wahl else {} do
		if type(w) == "table" and type(w.modus) == "string" then
			wahl[i] = w.modus
			local karte = if type(w.karte) == "number" then (D :: any).KARTEN[w.karte] else nil
			welten[i] = if w.modus == "zm" then "zmb" elseif w.modus == "rk" then "rk" elseif karte and type(karte.th) == "string" then karte.th else welten[i]
		end
	end
	for _, p in P.portale do if wahl[p.nr] then themaSetzen(p, wahl[p.nr]) end end
	-- letzte Sekunden vor dem Start: Das führende Portal lädt sich auf
	local rest = if pause and not s.wartet then tonumber(s.rest) else nil
	local lade = if rest and rest <= 5 then math.clamp(1.2 - rest * 0.2, 0, 1) else 0
	local zuendet = lade > 0.9 and countdown <= 0.9
	countdown = lade
	-- eigene Stimme
	local neu = if pause then s.meineStimme else nil
	local eigen = 0
	if neu ~= meine then
		meine = neu
		if type(neu) == "number" then
			for _, p in P.portale do
				if p.nr == neu then
					Ton.ton("portal_raste", 1, 0.55, p.basis.Position + Vector3.new(0, 5, 0), 60)
					if p.fern > P.ZONE + 4 then Ton.ton("portal_schlag", 1.25, 0.3, p.basis.Position + Vector3.new(0, 5, 0), 60) end -- im Menü gewählt; wer hineinläuft, hört den Schlag gleich beim Durchgang
				end
			end
			if Leistung.stufe > 1 then
				eigen = neu
				P.schlag(neu)
			end
		end
	end
	-- Stimmen aller: Wer führt, und wo ist eine dazugekommen?
	local vorher = stimmen
	stimmen = nil
	table.clear(fuehrend)
	if pause and type(s.stimmen) == "table" then
		local jetzt, best = {} :: { [number]: number }, 0
		for i, n in s.stimmen do
			jetzt[i] = tonumber(n) or 0
			best = math.max(best, jetzt[i])
		end
		stimmen = jetzt
		for i, n in jetzt do fuehrend[i] = best > 0 and n == best end
		for _, p in P.portale do
			local n = jetzt[p.nr] or 0
			if Leistung.stufe > 1 and p.nr ~= eigen then
				if vorher and n > (vorher[p.nr] or 0) and p.schub < 0.25 then schlagen(p, 0.5) end
				if zuendet and fuehrend[p.nr] then schlagen(p, 1) end -- gleich geht es los
			end
			if zuendet and fuehrend[p.nr] then P.sog("portal_sog", 1, 0.8, 0.5, p.basis.Position + Vector3.new(0, 6, 0), 90) end
		end
	end
	if not pause and #P.portale > 0 then P.pruefen() end -- Matchstart: nicht erst auf den nächsten Takt warten
end

-- Farbe des führenden Portals (für den Übergang in das Match)
function P.fuehrt(): Color3?
	for _, p in P.portale do if fuehrend[p.nr] then return p.st.kante end end
	return nil
end

local function wegraeumen(p: Portal)
	umgestellt = true
	p.ordner:Destroy()
	for _, x in lampen do if x.p == p then x.p, x.hell = nil, 0 end end
end
-- Steht eine andere Lobby da? Dann alles neu. Andere Grafik-Stufe: Eins nach dem anderen wird ausgetauscht, das alte steht, bis das neue da ist. Kommt ein Portal
-- später an (langsame Leitung), wird nur dieses ergänzt – die fertigen bleiben stehen. stueckweise: je Bild ein Portal (kein Ruckler)
P.gebaut = 0 -- (für die Prüfung)
function P.pruefen(stueckweise: boolean?)
	local l = workspace:FindFirstChild("Lobby")
	local anker = {}
	for _, t in if l then l:GetChildren() else {} do
		if t.Name == "PortalAnker" and t:IsA("BasePart") and type(t:GetAttribute("Nr")) == "number" then table.insert(anker, t) end
	end
	if l ~= lobby or #anker == 0 and #P.portale > 0 then
		lobby, stufe = l, -1
		local o = ordner
		if o and not l then
			o.Name = "PortalbildAlt"
			Takt.abreissen(o, 60, function() return true end) -- die Halle ist fort: in Häppchen, sonst stockt der Start
		elseif o then
			o:Destroy()
		end
		table.clear(lampen)
		ordner = nil
		table.clear(P.portale)
		umgestellt = true
		table.clear(offen)
		table.clear(gestell)
		table.clear(scheiben)
		if neueTeile then neueTeile:Disconnect() end
		neueTeile = nil
		if l then
			for _, t in l:GetChildren() do einordnen(t) end
			neueTeile = l.ChildAdded:Connect(function(t: Instance) einordnen(t, true) end)
		end
	end
	if stufe ~= Leistung.stufe and #anker > 0 then
		stufe = Leistung.stufe
		offen = table.clone(anker)
		local o: Folder = ordner or Instance.new("Folder")
		o.Name = "Portalbild"
		o.Parent = workspace
		ordner = o
		for _, x in lampen do x.t:Destroy() end
		table.clear(lampen)
		for i = 1, P.LICHTER[math.clamp(Leistung.stufe, 1, 3)] do
			local tr = traeger("Portallicht", anker[1].CFrame, Vector3.new(0.2, 0.2, 0.2), o)
			local lt = Instance.new("PointLight")
			lt.Range, lt.Brightness, lt.Shadows = 30, 0, false
			lt.Parent = tr
			lampen[i] = { l = lt, t = tr, p = nil, hell = 0, stand = 0 }
		end
	end
	if #anker ~= #P.portale then
		for i = #P.portale, 1, -1 do -- weg ist weg …
			if not P.portale[i].anker.Parent then
				wegraeumen(P.portale[i])
				table.remove(P.portale, i)
			end
		end
		for _, t in anker do -- … und was neu ist, kommt dazu
			local da = table.find(offen, t) ~= nil
			for _, p in P.portale do if p.anker == t then da = true end end
			if not da then table.insert(offen, t) end
		end
	end
	while #offen > 0 and ordner do
		local t = table.remove(offen, 1) :: BasePart
		if not t.Parent then continue end
		local p = bauen(t, t:GetAttribute("Nr") :: number, t:GetAttribute("Farbe") :: Color3, ordner)
		P.gebaut += 1
		local platz = #P.portale + 1
		for i, x in P.portale do
			if x.anker == t then -- Tausch nach einem Stufenwechsel: Was gerade klingt und wie es steht, geht mit
				platz = i
				p.seite, p.zeit, p.nah, p.rang, p.leb, p.laut, p.ton, p.gehoert, p.summen, p.scheibe, p.wirbelZeit, p.schwung = x.seite, x.zeit, x.nah, x.rang, x.leb, x.laut, x.ton, x.gehoert, x.summen, x.scheibe, x.wirbelZeit, x.schwung
				richten(p)
				wegraeumen(x)
				break
			end
		end
		P.portale[platz] = p
		umgestellt = true
		local cam = workspace.CurrentCamera
		P.bewegen(p, 0, if cam then cam.CFrame.Position else p.basis * Vector3.new(0, 5, -40), nil) -- gleich richtig hinstellen („Niedrig“ bleibt so)
		P.treiben(p, 0)
		P.mengen(p, 1)
		if stueckweise then return end
	end
end

function P.start()
	local spieler = game:GetService("Players").LocalPlayer
	local zeit, bilder = 1, 0
	RunService.RenderStepped:Connect(function(dt: number)
		zeit += dt
		if zeit > 0.5 or #offen > 0 then
			if zeit > 0.5 then zeit = 0 end
			P.pruefen(true)
		end
		if #P.portale == 0 then return end
		local cam = workspace.CurrentCamera
		if not cam then return end
		bilder += 1
		local auge, blick = cam.CFrame.Position, cam.CFrame.LookVector
		local c = spieler and spieler.Character
		local w = c and c.PrimaryPart
		P.takt(dt, auge, blick, w and w.Position)
		if Leistung.stufe <= 1 then return end
		P.bild(dt, auge, blick, w and w.Position, bilder)
	end)
end

return P
