--!strict
-- Zombies, die Flucht: Nach Welle 20, 25, 30 … kann die Gruppe über das Funkgerät in der Start-Halle einen Hubschrauber rufen. Dann kommt statt der
-- nächsten Welle die Fluchtwelle mit dem Kettenwächter. Fällt er, landet der Hubschrauber auf dem Dach; wer einsteigt, ist entkommen und bekommt mehr
-- (Spielstand: „Flucht geschafft“). Zombies.luau ruft diese Datei an wenigen Stellen; ein Fehler hier soll nie ein Match anhalten.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local RS = game:GetService("ReplicatedStorage")
local H = require(RS.Shared.Hubschrauber)
local Netz = require(RS.Shared.Netz)
local ZmWege = require(script.Parent.ZmWege)
local Kampf = require(script.Parent.Kampf)

local F = {}
local Effekt, Meldung = Netz.holen("Effekt"), Netz.holen("Meldung")

F.AB, F.JE = 20, 5 -- nach diesen Wellen: 20, 25, 30 …
F.PAUSE = 28 -- so lange ist dann Zeit zum Abstimmen
F.VORLAUF = 8 -- beschlossen: So lange noch bis zur Fluchtwelle
F.TUEREN = { "treppe", "funkt", "dachw" } -- der Weg von der Start-Halle zum Landeplatz
F.NACHSCHUB = 7 -- so viele Zombies kommen immer wieder nach, solange der Hubschrauber unterwegs ist und wartet
F.BOSS = "waechter"
-- So viel stärker als ein gewöhnlicher Boss derselben Welle: dort sinkt der Wert, weil gewöhnliche Bosse selbst immer zäher werden
F.BOSS_LEBEN = { { 20, 2.5 }, { 30, 1.7 }, { 40, 1.05 }, { 75, 1.05 }, { 100, 1.5 } }
F.HAERTE = { zahl = 1.4, leben = 1.35, hieb = 1.3, tempo = 1.06 } -- gegen die gewöhnliche nächste Welle

local Z: any = {}
local menschen: () -> { any } = function() return {} end
local aussehen: (any) -> any = function() return {} end
local oeffnen: (string) -> () = function() end
local zst: any = {} -- der Zustand von Zombies.luau

local st = {
	phase = nil :: string?, -- angebot · vorlauf · welle · anflug · warten · film · leer
	bis = 0, -- os.clock(): Ende dieses Abschnitts
	t0 = 0, -- Serverzeit, ab der sich der Hubschrauber bewegt
	runde = 0, -- nach dieser Welle wurde gerufen
	weg = nil :: { Vector3 }?, gerufen = false, stimmen = {} :: { [Player]: boolean }, sitz = {} :: { [number]: any }, entkommen = {} :: { [any]: number }, namen = {} :: { any },
}
F.zustand = st -- (für die Prüfungen)

local function zeit(): number return workspace:GetServerTimeNow() end
local function allen(t: string, gut: boolean?)
	for _, k in menschen() do Meldung:FireClient(k.spieler, t, gut ~= false) end
end
local function nah(k: any, ort: Vector3, weit: number): boolean
	local v: Vector3 = k.wurzel.Position - ort
	return Vector3.new(v.X, 0, v.Z).Magnitude <= weit and math.abs(v.Y) < 6
end

-- ---------- Was die Bildschirme wissen müssen ----------
local function lebend(): { any }
	local l = {}
	for _, k in menschen() do
		if k.lebt then table.insert(l, k) end
	end
	return l
end
local function stimmen(): (number, number)
	local n, l = 0, lebend()
	for _, k in l do
		if st.stimmen[k.spieler] then n += 1 end
	end
	return n, #l // 2 + 1
end
local function angaben(): any
	local p = st.phase
	if not p then return nil end
	local n, noetig = stimmen()
	return { p = p, rest = math.max(0, st.bis - os.clock()), t0 = st.t0, runde = st.runde, gerufen = st.gerufen, ja = n, noetig = noetig, sitze = st.namen, weg = if p == "vorlauf" or p == "anflug" then st.weg else nil }
end
local function melden() Effekt:FireAllClients("flucht", angaben() or { p = "aus" }) end
function F.stand(sp: Player): any
	local a = angaben()
	if a then a.ich = st.stimmen[sp] == true end
	return a
end

local function sitzeNeu()
	st.namen = {}
	for i = 1, #H.SITZE do
		local k = st.sitz[i]
		if k then
			local a = aussehen(k)
			a.sitz, a.name, a.uid = i, k.name, if k.spieler then k.spieler.UserId else 0
			table.insert(st.namen, a)
		end
	end
end
local function phase(p: string?, sek: number?)
	st.phase, st.bis = p, os.clock() + (sek or 0)
	melden()
end

-- ---------- Angebot und Abstimmung ----------
function F.moeglich(r: number): boolean return ZmWege.an and r >= F.AB and r % F.JE == 0 end
-- Nach einer überstandenen Welle: Sekunden Pause, wenn es jetzt eine Flucht gibt
function F.nachWelle(r: number): number?
	table.clear(st.stimmen)
	table.clear(st.sitz)
	st.gerufen, st.namen = false, {}
	if not F.moeglich(r) then
		if st.phase then phase(nil) end
		return nil
	end
	st.runde = r
	phase("angebot", F.PAUSE)
	return F.PAUSE
end
-- Lichter am Boden vom Funkgerät bis zum Landeplatz: alle paar Studs ein Punkt auf dem Weg, den auch die Zombies kennen
function F.wegpunkte(): { Vector3 }
	local l: { Vector3 } = {}
	local ort, ziel = Vector3.new(H.FUNK.X, H.FUNK.Y + 2, H.FUNK.Z - 5), H.ORT + Vector3.new(0, 2, 0)
	local rest = 0
	for _ = 1, 90 do
		local n = ZmWege.weg(ort, ziel)
		if not n then break end
		local v = Vector3.new(n.X - ort.X, 0, n.Z - ort.Z)
		local weit = v.Magnitude
		if weit < 0.3 then break end
		local d = 7 - rest
		while d <= weit do
			local p = ort + v.Unit * d
			-- Boden hier: der, der am besten zum letzten Licht passt (Treppen steigen auf 7 Studs um 3,5)
			local alt = if #l > 0 then l[#l].Y else H.FUNK.Y
			local best = math.huge
			for _, y in { 0.5, 2, 4, 5.5, -2, -4 } do
				local b = ZmWege.bodenBei(Vector3.new(p.X, alt + y, p.Z))
				if math.abs(b - alt) < math.abs(best - alt) then best = b end
			end
			table.insert(l, Vector3.new(p.X, best, p.Z))
			d += 7
		end
		rest = (rest + weit) % 7
		ort = Vector3.new(n.X, ZmWege.bodenBei(Vector3.new(n.X, n.Y, n.Z)) + 2, n.Z)
		if Vector3.new(ziel.X - ort.X, 0, ziel.Z - ort.Z).Magnitude < 14 and math.abs(ziel.Y - ort.Y) < 5 then break end
	end
	return l
end
local function beschliessen()
	local n, noetig = stimmen()
	if n < noetig then
		melden()
		return
	end
	for _, id in F.TUEREN do oeffnen(id) end
	Z.zmPause = os.clock() + F.VORLAUF
	table.clear(zst.bereit)
	st.weg = F.wegpunkte()
	phase("vorlauf", F.VORLAUF)
end

-- ---------- Einsteigen ----------
local function hinein(k: any, nr: number)
	st.sitz[nr] = k
	k.imFlug = nr
	k.schutzBis, k.schutzFest = os.clock() + 3600, os.clock() + 3600
	k.hp = k.maxHp
	if k.hum then k.hum.Health = k.hp end
	-- Die Figur selbst steht unsichtbar an ihrem Sitz; zu sehen ist der Roboter, den jeder Bildschirm in den Hubschrauber setzt (Fluchtbild.luau)
	local s = H.SITZE[nr]
	k.wurzel.Anchored = true
	k.wurzel.AssemblyLinearVelocity = Vector3.zero
	Kampf.versetzen(k, (H.lage("steht", 0) * CFrame.new(s.pos)).Position)
	for _, t in k.figur:GetDescendants() do
		if t:IsA("BasePart") then
			t.Transparency = 1
			t.CanCollide, t.CanQuery = false, false
		elseif t:IsA("Decal") then
			t.Transparency = 1
		elseif t:IsA("ParticleEmitter") or t:IsA("Light") or t:IsA("BillboardGui") or t:IsA("Trail") or t:IsA("Beam") then
			(t :: any).Enabled = false
		elseif t:IsA("ForceField") then
			t.Visible = false
		end
	end
end
-- Ein Druck auf das Funkgerät („funk“), die Zustimmung von überall („ja“) oder das Einsteigen („ein“). Geprüft wird alles hier
function F.wunsch(sp: Player, was: string)
	local k = Kampf.von(sp)
	if not k or not k.lebt or not k.wurzel or not table.find(Kampf.liste, k) then return end
	if st.phase == "angebot" and (was == "funk" or was == "ja") then
		if st.stimmen[sp] then return end
		if was == "funk" and not nah(k, H.FUNK, 10) then return end
		if was == "ja" and not st.gerufen then return end
		if not st.gerufen then
			st.gerufen = true
			for _, m in menschen() do
				if m ~= k then Meldung:FireClient(m.spieler, k.name .. " will fliehen. Stimmst du zu?", true) end
			end
		end
		st.stimmen[sp] = true
		k.stillSek = 0
		beschliessen()
	elseif st.phase == "warten" and was == "ein" then
		if k.imFlug or not nah(k, H.lage("steht", 0) * H.TUER, H.NAH) then return end
		for nr = 1, #H.SITZE do
			if not st.sitz[nr] then
				hinein(k, nr)
				sitzeNeu()
				melden()
				for _, m in menschen() do
					if m ~= k then Meldung:FireClient(m.spieler, k.name .. " ist eingestiegen.", true) end
				end
				return
			end
		end
	end
end

-- ---------- Fluchtwelle ----------
-- Von der Landung bis zum Abflug fliegt der Hubschrauber nach der Serverzeit, und die lässt sich nicht anhalten (Pause.nichtJetzt)
function F.fliegt(): boolean return st.phase == "anflug" or st.phase == "warten" or st.phase == "film" or st.phase == "leer" end
function F.steht(): boolean return st.phase == "vorlauf" end -- die nächste Welle ist die Fluchtwelle
function F.laeuft(): boolean return st.phase ~= nil and st.phase ~= "angebot" and st.phase ~= "vorlauf" end
-- w = Zahlen der gewöhnlichen Welle (ohne Besonderheit): schwerer, und nur der Kettenwächter als Boss
function F.werte(w: any): any
	local n = table.clone(w)
	n.zahl = math.floor(w.zahl * F.HAERTE.zahl + 0.5)
	n.leben, n.hieb, n.tempo = w.leben * F.HAERTE.leben, w.hieb * F.HAERTE.hieb, w.tempo * F.HAERTE.tempo
	n.bosse, n.besonders = { F.BOSS }, nil
	return n
end
function F.bossMal(r: number): number
	local l = F.BOSS_LEBEN
	if r <= l[1][1] then return l[1][2] end
	for i = 2, #l do
		if r <= l[i][1] then return l[i - 1][2] + (l[i][2] - l[i - 1][2]) * (r - l[i - 1][1]) / (l[i][1] - l[i - 1][1]) end
	end
	return l[#l][2]
end
-- Die Welle hat eben begonnen. Wahr, wenn es die Fluchtwelle ist; sonst hat niemand gerufen
function F.los(): boolean
	if st.phase == "vorlauf" then
		phase("welle")
		return true
	end
	if st.phase then phase(nil) end
	return false
end

-- ---------- Ablauf (Zombies.schritt, alle 0,25 s) ----------
-- "ende": Das Match ist aus · "halt": Der Film läuft, sonst passiert nichts mehr · nil: weiter wie immer
function F.schritt(): string?
	local p = st.phase
	if not p then return nil end
	local jetzt = os.clock()
	if p == "film" then return if jetzt >= st.bis then "ende" else "halt" end
	if p == "angebot" then
		-- Fällt einer weg, kann die Mehrheit schon stehen
		local n, noetig = stimmen()
		if st.gerufen and n >= noetig and n > 0 then beschliessen() end
		return nil
	end
	if p == "welle" then
		if #zst.bosse == 0 and #zst.bossOffen == 0 then
			st.t0 = zeit() + 0.3
			phase("anflug", H.ANFLUG + 0.3)
		end
		return nil
	end
	-- unterwegs oder wartend: Es kommen weiter Zombies nach
	if p == "anflug" or p == "warten" then
		if Z.zmOffen < 1 then Z.zmOffen = F.NACHSCHUB end
	end
	if p == "anflug" and jetzt >= st.bis then
		phase("warten", H.WARTEN)
	elseif p == "warten" then
		-- Sitze freigeben, deren Spieler gegangen sind
		local drin, weg = 0, false
		for nr, k in table.clone(st.sitz) do
			if table.find(Kampf.liste, k) and k.lebt then
				drin += 1
				k.stillSek = 0
			else
				st.sitz[nr] = nil
				weg = true
			end
		end
		if weg then
			sitzeNeu()
			melden()
		end
		local draussen = 0
		for _, k in lebend() do
			if not k.imFlug then draussen += 1 end
		end
		if drin > 0 and (draussen == 0 or jetzt >= st.bis) then
			for _, k in st.sitz do st.entkommen[k] = st.runde end
			Kampf.laeuft = false -- ab hier kann keinem mehr etwas passieren
			sitzeNeu()
			st.t0 = zeit() + 0.4
			phase("film", H.FILM + 0.4)
		elseif jetzt >= st.bis then
			-- niemand ist eingestiegen: Er fliegt leer ab, und es geht weiter wie immer
			st.t0 = zeit() + 0.4
			phase("leer", H.FILM + 0.4)
			Z.zmOffen = 0
			allen("Niemand ist eingestiegen. Der Hubschrauber fliegt ohne euch.", false)
		end
	elseif p == "leer" and jetzt >= st.bis then
		phase(nil)
	end
	return nil
end
-- Solange er unterwegs ist oder wartet, endet die Welle nicht
function F.haelt(): boolean return st.phase == "welle" and #zst.bosse == 0 or st.phase == "anflug" or st.phase == "warten" end

-- Entkommen? Dann die Welle, nach der gerufen wurde (für den Lohn)
function F.geschafft(k: any): number? return st.entkommen[k] end
-- Für den Endbildschirm: wer im Hubschrauber saß und ob man selbst dabei war
function F.wer(k: any): any
	if Z.phase ~= "ende" or next(st.entkommen) == nil then return nil end
	local l = {}
	for m in st.entkommen do table.insert(l, m.name) end
	table.sort(l)
	return { namen = l, ich = k ~= nil and st.entkommen[k] ~= nil }
end
function F.titel(): string?
	return if next(st.entkommen) then "Entkommen nach Welle " .. st.runde else nil
end

function F.beginn()
	table.clear(st.stimmen)
	table.clear(st.sitz)
	table.clear(st.entkommen)
	st.phase, st.bis, st.t0, st.runde, st.gerufen, st.namen = nil, 0, 0, 0, false, {}
end
-- Match aus (die Liste der Entkommenen bleibt: Abgerechnet wird gleich danach)
function F.aus()
	for _, k in Kampf.liste do k.imFlug = nil end
	table.clear(st.stimmen)
	table.clear(st.sitz)
	if st.phase then phase(nil) end
end
function F.einrichten(o: any)
	Z, menschen, oeffnen, zst = o.Z, o.menschen, o.oeffnen, o.st
	if o.aussehen then aussehen = o.aussehen end
end

return F
