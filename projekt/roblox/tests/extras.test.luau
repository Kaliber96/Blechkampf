-- ===== Jedes Extra einzeln abstellen (Regelfelder: tdmNeu, klNeu, rkNeu, besonders, ring, extras) =====
-- Den Warteraum spielt hier die Prüfung selbst (Privat.warten), genau wie in privatfelder.
M.studio = true
workspace:SetAttribute("TestModus", "tdm")
workspace:SetAttribute("PauseStart", 2)
workspace.CurrentCamera.ViewportSize = M.Vector2.new(1280, 720)
local Sp = game:GetService("Players")
local V3 = M.Vector3.new
local Fe, X, T, KP, P = holen("shared/Regelfelder"), holen("shared/RkZusatz"), holen("shared/TdmDaten"), holen("shared/KlPerks"), holen("shared/PerkDaten")
T.GESUCHT.AB, T.ZONE.AB = 3, 12 -- sonst dauert jede Runde hier zwei Minuten
local stand: { [any]: any } = {}
local gesagt: { string } = {}
do
	local alt = M.meta.METH.FireClient
	M.meta.METH.FireClient = function(self: any, sp: any, a: any, b: any, ...)
		if self.Name == "Stand" then stand[sp] = a end
		return alt(self, sp, a, b, ...)
	end
end
skript("server/Main", sv)
local function s(name: string): any return geladen["server/" .. name] end
local Kampf, RKs, Karten, G, Zu, Privat, RM, TM, KM = s("Kampf"), s("Raketen"), s("Karten"), s("Rundenregeln"), s("Zusatz"), s("Privat"), s("Rkmehr"), s("Tdmmehr"), s("Klmehr")
M.karte = function() return Karten.ordner end
local function dazu(name: string, id: number, lokal: boolean): any
	local sp = M.spieler(name, id, lokal)
	Sp.PlayerAdded:Fire(sp)
	return sp
end
local ich = dazu("Eins", 3001, true)
skript("client/Main", cl)
local du = dazu("Zwei", 3002, false)
local Mehr = geladen["client/Mehr"]
do
	local A = geladen["client/Ansage"]
	local alt = A.sagen
	A.sagen = function(t: string, u: string?, ...) table.insert(gesagt, t .. " | " .. (u or "")) return alt(t, u, ...) end
end
local still = true -- niemand kämpft, alle bleiben am Leben
local pause: any = nil
local function ruhe()
	for _, k in Kampf.liste do
		if k.spieler and k.spieler ~= pause then k.stillSek = 0 end
		if still and k.lebt then
			if k.bot then k.stunBis = 1e9 end
			k.hp = math.max(k.hp, 1)
		end
		if k.bot and k.rk then k.rk.kaufAb = 1e9 end
	end
end
local function bis(b: () -> any, hoechstens: number): boolean
	local ende = M.jetzt() + hoechstens
	while not b() do
		if M.jetzt() >= ende then return false end
		M.lauf(0.05, ruhe)
	end
	return true
end
local naechste: any = nil
local altWarten = Privat.warten
local function warteraum(an: boolean)
	Privat.an = an
	Privat.warten = if an then function(): any
		local n = naechste
		naechste = nil
		return n
	end else altWarten
end
local function schluss()
	for _, k in Kampf.liste do Kampf.beiGGSieg(k) break end
	bis(function() return stand[ich].phase == "pause" end, 60)
end
local function runde(modus: string, regeln: any?): boolean
	warteraum(regeln ~= nil)
	if regeln then
		regeln.modus = modus
		naechste = { modus = modus, karte = 2, regeln = regeln }
	else
		workspace:SetAttribute("TestModus", modus)
		for _, w in Privat.welt.Z.wahl do w.modus = modus end
	end
	return bis(function() return stand[ich] and stand[ich].phase == "spiel" and stand[ich].modus == modus end, 40) and (M.lauf(1.2, ruhe) :: any or true)
end
local function dinge(art: string): number
	local o, z = workspace:FindFirstChild("TdmDinge"), 0
	if o then for _, t in o:GetChildren() do if t:GetAttribute("Art") == art then z += 1 end end end
	return z
end
local function andere(k: any): any
	for _, q in Kampf.liste do if q ~= k and q.team ~= k.team then return q end end
	return nil
end
local function umschlag(k: any, anzahl: number)
	k.k = anzahl
	M.lauf(0.8, ruhe)
end

-- Woran man merkt, dass ein Extra läuft: alle Zeichen einer Runde auf einmal, die der Reihe nach entstehen
local MERK: { [string]: () -> { [string]: boolean } } = {}
function MERK.rk()
	local r: { [string]: boolean } = {}
	local z, k = RM.zustand(), Kampf.von(ich)
	r.wetter = #z.plan > 0
	r.kiste = z.kisteAb < 1e6
	k.komAb, k.kommando = 0, 2
	r.kom = RM.kommando(k, nil) == "" and stand[ich].mehr.kom ~= nil
	r.stoer = RM.rkWarum(k, X.KAUF.stoer) ~= nil and RKs.warum(k, X.KAUF.stoer) ~= "aus"
	r.netz = RM.rkWarum(k, X.KAUF.netz) ~= nil and RKs.warum(k, X.KAUF.netz) ~= "aus"
	RM.rkGekauft(k, 5, 3000)
	r.stufen = z.seiten[k.team + 1].stufe == 2 and RM.stand(k, ich).stufe ~= nil
	RKs.funk.o = k.team
	r.funk = RM.rkPreis(k, 1000) == 900
	RKs.funk.o = -1
	local a = RKs.seiten[1]
	a.hp = a.mhp * 0.5
	M.lauf(1.5, ruhe)
	r["not"] = z.seiten[1].strom == true
	a.hp = RKs.seiten[2].hp / RKs.seiten[2].mhp * a.mhp
	r.ueber = RM.nachspiel() ~= nil
	return r
end
function MERK.tdm()
	local r: { [string]: boolean } = {}
	local k = Kampf.von(ich)
	local g = andere(k)
	r.zone, r.verst = dinge("zone") == 5, dinge("verst") == 3
	k.serie, g.totPos = 3, k.wurzel.Position + V3(12, 0, 0)
	TM.tot(g, k, false, true)
	local st = TM.stand(k, ich)
	r.lohn = st.vorrat[1] == true
	r.marken = dinge("marke") == 1
	k.k, g.k = 5, 5
	M.lauf(3, ruhe)
	r.gesucht = #(TM.stand(k, ich).gesucht or {}) == 2
	umschlag(k, 20)
	r.hilfe = TM.stand(k, ich).hilfe == g.team
	table.clear(gesagt)
	umschlag(k, 46)
	r.schluss = TM.stand(k, ich).schluss == true
	umschlag(k, 5)
	r.gold = TM.nachspiel() ~= nil
	return r
end
function MERK.kl()
	local r: { [string]: boolean } = {}
	local k = Kampf.von(ich)
	r.perks = P.VON.start.aus == nil
	r.mischen = k.neuMischen == 1
	k.ups = { slow = 1, chain = 1 }
	KM.aufgestellt(k)
	r.kombos = k.klKombo.eis == true
	KM.WERTE.gold = 1
	KM.zahl.gold = 0
	k.ups = {}
	for _ = 1, 4 do KM.angebot(k, 4) end
	r.gold = KM.zahl.gold > 0
	KM.WERTE.gold = 0.06
	-- noch zwei am Leben
	KM.runde_.teilnehmer = 4
	for _, q in table.clone(Kampf.liste) do if q.spieler == nil and q.lebt then q.schutzBis = 0; Kampf.schaden(q, 1e6, nil, false, nil, { fx = true }) end end
	M.lauf(0.4, ruhe)
	r.zwei = KM.runde_.zwei ~= nil
	r.ring = KM.ring ~= nil
	-- einem fehlt noch ein Sieg
	k.punkte = 4
	KM.runde(3)
	r.entsch = KM.runde_.entsch == true
	k.punkte = 0
	return r
end
local function liste(t: { [string]: boolean }, wert: boolean): string
	local l = {}
	for id, w in t do if w == wert then table.insert(l, id) end end
	table.sort(l)
	return table.concat(l, ", ")
end
local FELD = { rk = "rkNeu", tdm = "tdmNeu", kl = "klNeu" }

bis(function() return stand[ich] and stand[ich].phase == "pause" end, 30)
local vorher: { [string]: string } = {}
for _, m in { "tdm", "kl", "rk" } do
	local da = runde(m)
	local r = if da then MERK[m]() else {}
	if m == "tdm" then
		local gut = false
		for _, t in gesagt do if string.find(t, "Zone in der Mitte", 1, true) then gut = true end end
		pruefe("tdm öffentlich: Schlussphase mit Hinweis auf Zone und Marken", gut, table.concat(gesagt, " / "))
	end
	vorher[m] = liste(r, true)
	pruefe(m .. ": öffentlich ist jedes Extra an, das man einzeln abstellen kann", da and liste(r, false) == "" and (function() for _, id in Fe.VON[FELD[m]].liste do if r[id] ~= true then return false end end return true end)(), "fehlt: " .. liste(r, false))
	pruefe(m .. ": im öffentlichen Spiel steht nichts von abgestellten Extras im Stand", stand[ich].mehr == nil or stand[ich].mehr.aus == nil)
	schluss()
end

local teile: any = nil
for _, m in { "tdm", "kl", "rk" } do
	local f = Fe.VON[FELD[m]]
	for _, id in f.liste do
		local an = {}
		for _, x in f.liste do if x ~= id then an[x] = true end end
		local da = runde(m, { [f.id] = an })
		if not da then pruefe(m .. " ohne " .. id .. ": Runde beginnt", false) continue end
		local aus = stand[ich].mehr and stand[ich].mehr.aus
		local r = MERK[m]()
		-- „ring“ kommt mit dem Zweikampf früher, „gold“ (Verlängerung) gehört in Team-Deathmatch zur Schlussphase
		local soll = r[id] == false
		local mit = if m == "tdm" and id == "schluss" then { gold = true } elseif m == "kl" and id == "zwei" then { ring = true } else {}
		local rest = {}
		for x, w in r do if x ~= id and not w and not mit[x] then table.insert(rest, x) end end
		pruefe(m .. " ohne „" .. id .. "“: genau das fehlt, alles andere läuft", soll and #rest == 0 and aus ~= nil and aus[id] == true, (if soll then "" else "läuft trotzdem; ") .. "fehlt zu viel: " .. table.concat(rest, ", "))
		if m == "tdm" and (id == "lohn" or id == "marken") then
			local pg = ich.PlayerGui:FindFirstChild("BlechduellTdm")
			local l = pg and pg:FindFirstChild("Lohn")
			local kachel, akku = 0, l and l:FindFirstChild("Akku")
			for _, x in if l then l:GetChildren() else {} do if x:IsA("TextButton") and x.Visible then kachel += 1 end end
			pruefe("… und die Anzeige lässt es weg", l ~= nil and kachel == (if id == "lohn" then 0 else 4) and akku.Visible == (id ~= "marken") and (id ~= "lohn" or akku.Position.X.Offset == 0), kachel .. " Kacheln")
		end
		if m == "tdm" and id == "zone" then
			local falsch = false
			for _, t in gesagt do if string.find(t, "Zone", 1, true) then falsch = true end end
			pruefe("… und die Schlussphase verspricht keine Zone", not falsch and #gesagt > 0, table.concat(gesagt, " / "))
		end
		schluss()
	end
end

-- Alles auf einmal aus, Ring aus, Sonderrunden nie und immer
do
	runde("kl", { ring = false, besonders = "nie" })
	KM.rundeAus(nil)
	local nie = KM.naechste == nil
	local r = MERK.kl()
	pruefe("kl: Schrottring aus, Sonderrunden nie; der Rest läuft", nie and r.ring == false and r.zwei and r.entsch and stand[ich].mehr.ohneRing == true)
	schluss()
	runde("kl", { besonders = "immer" })
	pruefe("kl: Sonderrunden immer – schon die erste Runde ist eine", KM.runde_.sonder ~= nil, KM.runde_.sonder)
	schluss()
	for _, m in { "tdm", "kl", "rk" } do
		runde(m, { extras = false, [FELD[m]] = { [Fe.VON[FELD[m]].liste[1]] = true } })
		pruefe(m .. ": Extras ganz aus – nichts Neues läuft, die Einzelliste zählt nicht mehr", Zu.jetzt == nil and G.wert(FELD[m]) == true and stand[ich].mehr == nil and dinge("zone") == 0 and P.VON.start.aus == true)
		schluss()
	end
end

-- Kommando und Gutschein überstehen eine Pause in der Lobby (öffentlich)
do
	runde("rk")
	local k = Kampf.von(ich)
	k.kommando, k.rkHalb = 3, true
	pause = ich
	k.stillSek = 1e4
	local fort = bis(function() return Kampf.von(ich) == nil end, 5)
	M.lauf(3, ruhe)
	ich.Character.PrimaryPart.CFrame += V3(4, 0, 0)
	pause = nil
	local zurueck = bis(function() return Kampf.von(ich) ~= nil end, 5)
	local n = Kampf.von(ich)
	pruefe("rk: Nach der Pause in der Lobby sind Kommando und Gutschein noch da", fort and zurueck and n ~= k and n.kommando == 3 and n.rkHalb == true, n and (tostring(n.kommando) .. " / " .. tostring(n.rkHalb)))
	schluss()
end

for _, m in { "tdm", "kl", "rk" } do
	local da = runde(m)
	pruefe(m .. ": öffentlich danach wieder alles an", da and liste(MERK[m](), true) == vorher[m], vorher[m])
	schluss()
end
pruefe("Kein Fehler in den Zusätzen, auf dem Server und beim Spieler", Zu.fehler == 0 and Mehr.fehler == 0, Zu.fehler .. " / " .. Mehr.fehler)
fehlerZeigen("Extras")
print(if ok then "✓ extras: " .. n .. " Prüfungen" else "✗ extras: Fehler oben (" .. n .. " Prüfungen)")
if not ok then error("extras") end
