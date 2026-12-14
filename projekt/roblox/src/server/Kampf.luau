--!strict
-- Kämpfer (Spieler, Bots, Zombies), Schüsse, Schaden, Abschüsse. Der Server entscheidet über jeden Treffer.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local D: any = require(RS.Shared.Daten)
local R = require(RS.Shared.Regeln)
local Bau = require(RS.Shared.Bau)
local Netz = require(RS.Shared.Netz)
local Karten = require(script.Parent.Karten)
local Spielstand = require(script.Parent.Spielstand)

local K = {}
K.liste = {} :: { any }
K.modus = "dm" -- dm, tdm, gg, zm
K.laeuft = false
K.ggFolge = {} :: { number }
K.beiTod = function(_opfer: any, _taeter: any) end :: any
K.beiGGSieg = function(_k: any) end :: any
local naechsteId = 0
local vonFigur: { [Model]: any } = {}
local vonSpieler: { [Player]: any } = {}

local Effekt = Netz.holen("Effekt")
local WaffeEv = Netz.holen("Waffe")

function K.von(sp: Player)
	return vonSpieler[sp]
end

function K.vonTeil(inst: Instance?)
	local n = inst
	while n and n ~= workspace do
		if n:IsA("Model") and vonFigur[n] then return vonFigur[n] end
		n = n.Parent
	end
	return nil
end

function K.feind(a: any, b: any): boolean
	if a == b then return false end
	if K.modus == "zm" then return a.zombie ~= b.zombie end
	if K.modus == "tdm" then return a.team ~= b.team end
	return true
end

function K.akzent(k: any): Color3
	return if K.modus == "tdm" then Bau.farbe(D.TEAMFARBEN[(k.team or 0) + 1][1]) else k.farbe
end

-- Waffe eines Kämpfers setzen (Werte, volles Magazin) und dem Spieler mitteilen
function K.waffeSetzen(k: any, wi: number, att: { number }?, weste: number?, helm: number?)
	k.wi = wi
	k.werte = R.waffe(wi, att, weste, helm)
	k.ammo = k.werte.mag
	k.ladenBis = 0
	if k.hum then k.hum.WalkSpeed = 16.9 * k.werte.spd end
	if k.figur then Bau.waffeTauschen(k.figur, wi, K.akzent(k)) end
	if k.spieler then WaffeEv:FireClient(k.spieler, { wi = wi, w = k.werte, ammo = k.ammo, stufe = k.ggStufe, stufen = #K.ggFolge, modus = K.modus }) end
end

-- Blitz: jedes Leben eine zufällige Waffe (nie zweimal dieselbe hintereinander, kein Blaster), Aufsätze zufällig (je Platz 40 %)
K.BZ_WAFFEN = { 2, 3, 4, 5, 6, 7, 8, 9 }
function K.bzWaffe(k: any)
	local l = K.BZ_WAFFEN
	local i = math.random(1, #l)
	if l[i] == k.bzLetzte then i = (i - 1 + math.random(1, #l - 1)) % #l + 1 end
	k.bzLetzte = l[i]
	local att = {}
	for n = 1, 4 do att[n] = if math.random() < 0.4 then math.random(1, 3) else 0 end
	K.waffeSetzen(k, l[i], att)
end

function K.ausruestung(k: any)
	if K.modus == "bz" then
		K.bzWaffe(k)
	elseif K.modus == "gg" then
		K.waffeSetzen(k, K.ggFolge[math.min(k.ggStufe, #K.ggFolge)] or 1)
	elseif k.spieler then
		local p = Spielstand.von(k.spieler)
		local wp = (p and p.wp) or { 1, 0, 0, 0, 0, 0, 0 }
		K.waffeSetzen(k, k.zmWaffe or wp[1], if k.zmWaffe then nil else { wp[2], wp[3], wp[4], wp[5] }, wp[6], wp[7])
	else
		K.waffeSetzen(k, k.botWaffe or 1)
	end
end

function K.neu(o: any)
	naechsteId += 1
	local k: any = {
		id = naechsteId, name = o.name, spieler = o.spieler, bot = o.bot == true, zombie = o.zombie == true, team = o.team,
		farbe = o.farbe or Color3.fromRGB(160, 170, 190), arm = o.arm, stufe = o.stufe or "normal", art = o.art,
		wi = 1, werte = R.waffe(1), ammo = 10, ladenBis = 0, letzterSchuss = 0, lebt = false, schutzBis = 0, hp = 100, maxHp = 100,
		k = 0, t = 0, d = 0, hs = 0, serie = 0, bs = 0, ggStufe = 1, punkte = 0, start = os.clock(), totSeit = 0, botWaffe = o.botWaffe,
		ki = { naechst = 0, wp = nil, wpBis = 0, gesehen = 0, seite = 1, seiteBis = 0, letztePos = nil, festSeit = 0, hieb = 0 },
	}
	table.insert(K.liste, k)
	if k.spieler then vonSpieler[k.spieler] = k end
	return k
end

K.SCHUTZ_SEK = 1.6
K.SCHUTZ_BLITZ = 1.3

-- Wer schießt, verliert den Startschutz (und das sichtbare Schild)
local function schutzWeg(k: any)
	if k.schutzBis > 0 then
		k.schutzBis = 0
		local s = k.figur and k.figur:FindFirstChild("Startschutz")
		if s then s:Destroy() end
	end
end

function K.figurWeg(k: any)
	if k.figur then
		vonFigur[k.figur] = nil
		local f = k.figur
		k.figur, k.hum, k.wurzel = nil, nil, nil
		if k.spieler and k.spieler.Character == f then k.spieler.Character = nil end
		f:Destroy()
	end
end

function K.entfernen(k: any)
	K.figurWeg(k)
	k.lebt = false
	local i = table.find(K.liste, k)
	if i then table.remove(K.liste, i) end
	if k.spieler and vonSpieler[k.spieler] == k then vonSpieler[k.spieler] = nil end
end

function K.alleWeg()
	for i = #K.liste, 1, -1 do
		K.entfernen(K.liste[i])
	end
end

-- Figur bauen und an den Startpunkt stellen
function K.aufstellen(k: any, pos: Vector3)
	K.figurWeg(k)
	local mass = if k.zombie then (D.ZOMBIE[k.art or 1].sc) else 1
	local figur = Bau.roboter({ name = k.name, farbe = if K.modus == "tdm" and not k.zombie then K.akzent(k):Lerp(k.farbe, 0.25) else k.farbe, akzent = K.akzent(k), zombie = k.zombie, mass = mass, arm = k.arm })
	figur:PivotTo(CFrame.new(pos + Vector3.new(0, (mass - 1) * 2.3, 0)) * CFrame.Angles(0, math.random() * math.pi * 2, 0))
	local hum = figur:FindFirstChildOfClass("Humanoid") :: Humanoid
	k.figur, k.hum, k.wurzel = figur, hum, figur.PrimaryPart
	vonFigur[figur] = k
	k.hp = k.maxHp
	hum.MaxHealth = k.maxHp
	hum.Health = k.maxHp
	k.lebt = true
	local schutzSek = if K.modus == "bz" then K.SCHUTZ_BLITZ else K.SCHUTZ_SEK
	k.schutzBis = os.clock() + (if k.zombie then 0 else schutzSek)
	if not k.zombie then
		-- Startschutz sichtbar machen: Schutzschild um die Figur, bis der Schutz endet oder die Figur schießt
		local schild = Instance.new("ForceField")
		schild.Name = "Startschutz"
		schild.Visible = true
		schild.Parent = figur
		task.delay(schutzSek, function()
			if schild.Parent then schild:Destroy() end
		end)
	end
	k.ki.letztePos = nil
	if k.spieler then
		k.spieler.Character = figur
		figur.Parent = workspace
		pcall(function() k.wurzel:SetNetworkOwner(k.spieler) end)
	else
		hum.AutoRotate = k.zombie
		figur.Parent = workspace
		pcall(function() k.wurzel:SetNetworkOwner(nil) end)
	end
	if not k.zombie then
		K.ausruestung(k)
	else
		hum.WalkSpeed = k.tempo or 12
	end
	hum.Died:Connect(function()
		if k.figur == figur and k.lebt then K.tot(k, nil, false) end
	end)
end

function K.tot(opfer: any, taeter: any, kopf: boolean?)
	if not opfer.lebt then return end
	opfer.lebt = false
	opfer.t += 1
	opfer.serie = 0
	opfer.totSeit = os.clock()
	local pos = if opfer.wurzel then opfer.wurzel.Position else Vector3.zero
	local kopfgeld = false
	if taeter and taeter ~= opfer and K.modus == "bz" then
		-- Kopfgeld: Wer den alleinigen Anführer (mindestens 3 Punkte) erwischt, bekommt 2 statt 1
		kopfgeld = opfer.punkte >= 3
		for _, q in K.liste do
			if q ~= opfer and not q.zombie and q.punkte >= opfer.punkte then kopfgeld = false end
		end
		taeter.punkte += if kopfgeld then 2 else 1
	end
	if taeter and taeter ~= opfer then
		taeter.k += 1
		taeter.serie += 1
		taeter.bs = math.max(taeter.bs, taeter.serie)
		if kopf then taeter.hs += 1 end
	end
	Effekt:FireAllClients("kill", { taeter = taeter and taeter.name, opfer = opfer.name, kopf = kopf == true, wi = taeter and taeter.wi, pos = pos, zombie = opfer.zombie,
		serie = taeter and taeter.serie, kopfgeld = kopfgeld, modus = K.modus,
		tf = taeter and K.akzent(taeter), of = K.akzent(opfer) })
	K.figurWeg(opfer)
	K.beiTod(opfer, taeter)
end

function K.schaden(ziel: any, betrag: number, von: any, kopf: boolean?, pos: Vector3?)
	if not ziel.lebt or not K.laeuft or betrag <= 0 then return end
	if os.clock() < ziel.schutzBis then return end
	if von and not K.feind(von, ziel) then return end
	if K.modus == "bz" and von and von ~= ziel then betrag = ziel.hp end -- Blitz: ein Treffer reicht
	betrag = math.min(betrag, ziel.hp)
	ziel.hp -= betrag
	ziel.letzterSchaden = os.clock()
	if ziel.hum then ziel.hum.Health = math.max(0.01, ziel.hp) end
	if von then
		von.d += betrag
		if K.modus == "zm" and von.spieler then von.punkte += 10 end
		if von.spieler then Effekt:FireClient(von.spieler, "treffer", { dmg = betrag, kopf = kopf == true, tot = ziel.hp <= 0, pos = pos or (ziel.wurzel and ziel.wurzel.Position) }) end
	end
	if ziel.spieler then Effekt:FireClient(ziel.spieler, "schaden", { von = von and von.wurzel and von.wurzel.Position, dmg = betrag }) end
	if ziel.hp <= 0 then
		if von and K.modus == "zm" and von.spieler then von.punkte += (if kopf then 100 else 60) + (D.ZOMBIE[ziel.art or 1].pts or 0) end
		K.tot(ziel, von, kopf)
		if von and von.lebt and K.modus == "gg" and not ziel.zombie then
			von.ggStufe += 1
			if von.ggStufe > #K.ggFolge then
				K.beiGGSieg(von)
			else
				K.ausruestung(von)
			end
		end
	end
end

-- Explosion: voller Schaden in der Mitte, am Rand 25 %; Wände schützen
function K.explosion(pos: Vector3, radius: number, schaden: number, von: any)
	Effekt:FireAllClients("explosion", { pos = pos, r = radius })
	local nurKarte = RaycastParams.new()
	nurKarte.FilterType = Enum.RaycastFilterType.Include
	nurKarte.FilterDescendantsInstances = Karten.nurKarte()
	for _, z in table.clone(K.liste) do
		if z.lebt and z.wurzel and (z == von or K.feind(von, z)) then
			local v = z.wurzel.Position - pos
			if v.Magnitude <= radius and not workspace:Raycast(pos + Vector3.new(0, 0.5, 0), v, nurKarte) then
				local f = 1 - 0.75 * (v.Magnitude / radius)
				if z == von then
					-- Eigene Rakete: halber Schaden (Schutz gegen Selbstabschuss aus Versehen bleibt spürbar)
					z.hp = math.max(1, z.hp - schaden * f * 0.5)
					if z.hum then z.hum.Health = z.hp end
				else
					K.schaden(z, schaden * f * z.werte.ruestung, von, false, z.wurzel.Position)
				end
			end
		end
	end
end

local function auge(k: any): Vector3
	return k.wurzel.Position + Vector3.new(0, 1.45, 0)
end

local function sicht(von: Vector3, nach: Vector3): boolean
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Include
	p.FilterDescendantsInstances = Karten.nurKarte()
	return workspace:Raycast(von, nach - von, p) == nil
end
K.sicht = sicht

-- Magazin: Nachladen läuft über die Uhr des Servers
local function magazin(k: any): boolean
	local jetzt = os.clock()
	if k.ladenBis > 0 then
		if jetzt < k.ladenBis then return false end
		k.ammo = k.werte.mag
		k.ladenBis = 0
	end
	return k.ammo > 0
end

function K.nachladen(k: any)
	if not k.lebt or k.ladenBis > 0 or k.ammo >= k.werte.mag then return end
	k.ladenBis = os.clock() + k.werte.reload * 0.92
end

-- Schuss eines Spielers: Der Spieler meldet, was er getroffen hat – der Server prüft Takt, Magazin, Reichweite und freie Schussbahn.
local function schussVomSpieler(sp: Player, treffer: any)
	local k = vonSpieler[sp]
	if not k or not k.lebt or not K.laeuft or not k.wurzel or type(treffer) ~= "table" then return end
	local jetzt = os.clock()
	if not magazin(k) then return end
	if jetzt - k.letzterSchuss < 0.8 / k.werte.rate then return end
	k.ammo -= 1
	k.letzterSchuss = jetzt
	schutzWeg(k)
	local von = auge(k)
	local start = k.wurzel.Position + Vector3.new(0, 0.6, 0) -- vorher merken: Die eigene Explosion kann den Schützen umwerfen
	local enden = {}
	local n = 0
	for _, t in treffer do
		n += 1
		if n > k.werte.count then break end
		if type(t) == "table" and typeof(t.pos) == "Vector3" then
			local pos: Vector3 = t.pos
			local weg = pos - von
			if weg.Magnitude <= k.werte.reichweite + 10 then
				local p = RaycastParams.new()
				p.FilterType = Enum.RaycastFilterType.Include
				p.FilterDescendantsInstances = Karten.nurKarte()
				local wand = workspace:Raycast(von, weg, p)
				local frei = not wand or (wand.Position - von).Magnitude >= weg.Magnitude - 1.5
				if not frei and wand then pos = wand.Position end
				table.insert(enden, pos)
				if frei then
					local ziel = if typeof(t.teil) == "Instance" then K.vonTeil(t.teil) else nil
					if ziel and ziel.lebt and ziel.wurzel and K.feind(k, ziel) and (ziel.wurzel.Position - pos).Magnitude < 6 * (if ziel.zombie then D.ZOMBIE[ziel.art or 1].sc else 1) + 2 then
						local kopf = t.teil.Name == "Head" or t.teil.Name == "Visier"
						if k.werte.ex <= 0 then
							K.schaden(ziel, R.schaden(k.werte, weg.Magnitude, kopf, ziel.werte.kopf, ziel.werte.ruestung), k, kopf, pos)
						end
					end
					if k.werte.ex > 0 then K.explosion(pos, k.werte.ex, k.werte.dmg, k) end
				end
			end
		end
	end
	for _, anderer in Players:GetPlayers() do
		if anderer ~= sp then Effekt:FireClient(anderer, "spur", { von = start, nach = enden, wi = k.wi, sil = k.werte.sil }) end
	end
end

-- ---------- Bots ----------
local function schwenk(v: Vector3, winkel: number): Vector3
	local c, s = math.cos(winkel), math.sin(winkel)
	return Vector3.new(v.X * c - v.Z * s, 0, v.X * s + v.Z * c)
end

-- Laufrichtung mit Ausweichen: Ist der gerade Weg versperrt, die nächste freie Richtung nehmen; niedrige Hindernisse überspringen
-- weit: wie weit der Fühler nach vorn tastet (höchstens bis zum nächsten Wegpunkt – sonst trifft er die Wand dahinter)
local function steuern(k: any, wunsch: Vector3, weit: number?)
	local hum, wurzel = k.hum, k.wurzel
	wunsch = Vector3.new(wunsch.X, 0, wunsch.Z)
	if wunsch.Magnitude < 0.05 then
		hum:Move(Vector3.zero)
		return
	end
	local tast = math.clamp(weit or 5, 2, 5)
	wunsch = wunsch.Unit
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Include
	p.FilterDescendantsInstances = Karten.nurKarte()
	local unten = wurzel.Position + Vector3.new(0, -1.2, 0)
	local oben = wurzel.Position + Vector3.new(0, 3.6, 0)
	local dir = wunsch
	for _, w in { 0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9, 2.6, -2.6 } do
		local r = schwenk(wunsch, w * k.ki.seite)
		if not workspace:Raycast(unten, r * tast, p) then
			dir = r
			break
		elseif w == 0 and not workspace:Raycast(oben, r * tast, p) and not k.zombie then
			hum.Jump = true
			dir = r
			break
		end
	end
	hum:Move(dir)
	-- Hängt die Figur fest? Dann springen und die Ausweichseite wechseln.
	local jetzt = os.clock()
	if not k.ki.letztePos or (wurzel.Position - k.ki.letztePos).Magnitude > 1.5 then
		k.ki.letztePos = wurzel.Position
		k.ki.festSeit = jetzt
	elseif jetzt - k.ki.festSeit > 1.2 then
		k.ki.festSeit = jetzt
		k.ki.seite = -k.ki.seite
		k.ki.wp = nil
		hum.Jump = true
	end
end

-- Richtung zum Ziel: geradeaus, wenn nichts im Weg steht, sonst entlang des Wegenetzes um die Hindernisse herum
local function wegZu(k: any, ziel: Vector3): Vector3
	local von = k.wurzel.Position
	if Karten.geradeFrei(von, ziel) then return ziel - von end
	local punkt = Karten.wegpunkt(Karten.feld(ziel), von)
	return if punkt then punkt - von else ziel - von
end
K.wegZu = wegZu

local function naechsterFeind(k: any, mitSicht: boolean)
	local best, bd = nil, 1e9
	for _, z in K.liste do
		if z.lebt and z.wurzel and K.feind(k, z) then
			local d = (z.wurzel.Position - k.wurzel.Position).Magnitude
			if d < bd and (not mitSicht or (d < 160 and sicht(auge(k), auge(z)))) then
				best, bd = z, d
			end
		end
	end
	return best, bd
end

local function botSchuss(k: any, ziel: any, abstand: number)
	local st = D.BOTSTUFE[k.stufe] or D.BOTSTUFE.normal
	local jetzt = os.clock()
	if not magazin(k) then
		if k.ladenBis == 0 then K.nachladen(k) end
		return
	end
	if jetzt - k.letzterSchuss < (1 / k.werte.rate) * (1 + st.cool * 0.5) then return end
	if abstand > k.werte.reichweite then return end
	k.ammo -= 1
	k.letzterSchuss = jetzt
	schutzWeg(k)
	local von = auge(k)
	local enden = {}
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	p.FilterDescendantsInstances = { k.figur, workspace:FindFirstChild("Effekte") :: Instance }
	local start = k.wurzel.Position + Vector3.new(0, 0.6, 0)
	for _ = 1, k.werte.count do
		-- Stirbt das Ziel (oder der Schütze durch die eigene Explosion) mitten in der Salve, ist Schluss
		if not ziel.lebt or not ziel.wurzel or not k.lebt then break end
		local zielpunkt = ziel.wurzel.Position + Vector3.new(0, 0.3, 0) + ziel.wurzel.AssemblyLinearVelocity * (abstand / 400) * st.lead
		local fehler = st.err * 0.55 + (if k.werte.sg then k.werte.spread else k.werte.inacc)
		local r = (zielpunkt - von).Unit
		r = (r + Vector3.new((math.random() - 0.5) * 2 * fehler, (math.random() - 0.5) * fehler, (math.random() - 0.5) * 2 * fehler)).Unit
		local hit = workspace:Raycast(von, r * k.werte.reichweite, p)
		local ende = if hit then hit.Position else von + r * k.werte.reichweite
		table.insert(enden, ende)
		if hit then
			local z = K.vonTeil(hit.Instance)
			if z and K.feind(k, z) and k.werte.ex <= 0 then
				local kopf = hit.Instance.Name == "Head" or hit.Instance.Name == "Visier"
				K.schaden(z, R.schaden(k.werte, (ende - von).Magnitude, kopf, z.werte.kopf, z.werte.ruestung) * st.dm, k, kopf, ende)
			end
			if k.werte.ex > 0 then K.explosion(ende, k.werte.ex, k.werte.dmg * st.dm, k) end
		end
	end
	Effekt:FireAllClients("spur", { von = start, nach = enden, wi = k.wi })
end

local function botDenken(k: any)
	local st = D.BOTSTUFE[k.stufe] or D.BOTSTUFE.normal
	local jetzt = os.clock()
	local ki = k.ki
	local ziel, abstand = naechsterFeind(k, true)
	if ziel then
		if ki.ziel ~= ziel then
			ki.ziel = ziel
			ki.gesehen = jetzt
		end
		ki.zuletzt = ziel.wurzel.Position
		local hin = ziel.wurzel.Position - k.wurzel.Position
		local flach = Vector3.new(hin.X, 0, hin.Z)
		if flach.Magnitude > 0.1 then k.wurzel.CFrame = CFrame.lookAt(k.wurzel.Position, k.wurzel.Position + flach) else flach = Vector3.new(0, 0, -1) end
		local wunschAbstand = math.clamp(k.werte.reichweite * 0.45, 10, 32)
		if jetzt > ki.seiteBis then
			ki.seite = if math.random() < 0.5 then -1 else 1
			ki.seiteBis = jetzt + 0.8 + math.random() * 1.6
		end
		local quer = Vector3.new(-flach.Z, 0, flach.X).Unit * ki.seite
		local lauf = quer * (0.4 + st.dodge * 0.6)
		if abstand > wunschAbstand + 3 then lauf += flach.Unit elseif abstand < wunschAbstand - 4 then lauf -= flach.Unit * 0.7 end
		-- Seitwärts nur ausweichen, wo Platz ist – sonst bleibt der Bot an der Wand hängen
		if not Karten.geradeFrei(k.wurzel.Position, k.wurzel.Position + lauf.Unit * 3.5) then
			local w = wegZu(k, ziel.wurzel.Position)
			w = Vector3.new(w.X, 0, w.Z)
			lauf = if abstand > wunschAbstand and w.Magnitude > 0.1 then w.Unit else -quer
			ki.seite = -ki.seite
		end
		steuern(k, lauf, 3.5)
		if jetzt - ki.gesehen >= st.react then botSchuss(k, ziel, abstand) end
	else
		ki.ziel = nil
		if k.ammo < k.werte.mag * 0.4 and k.ladenBis == 0 then K.nachladen(k) end
		if ki.zuletzt and (ki.zuletzt - k.wurzel.Position).Magnitude > 5 and jetzt - ki.gesehen < 6 then
			ki.wp = ki.zuletzt
		elseif not ki.wp or jetzt > ki.wpBis or (ki.wp - k.wurzel.Position).Magnitude < 5 then
			local f = naechsterFeind(k, false)
			-- Meist Richtung nächster Gegner laufen (sonst stehen Bots auf großen Karten lange herum), manchmal frei streifen
			ki.wp = if f and math.random() < 0.7 then f.wurzel.Position else Karten.startpunkt()
			ki.wpBis = jetzt + 7
			ki.zuletzt = nil
		end
		local hin = wegZu(k, ki.wp)
		local flach = Vector3.new(hin.X, 0, hin.Z)
		if flach.Magnitude > 0.1 then k.wurzel.CFrame = k.wurzel.CFrame:Lerp(CFrame.lookAt(k.wurzel.Position, k.wurzel.Position + flach), 0.5) end
		steuern(k, flach, flach.Magnitude)
	end
end

local function zombieDenken(k: any)
	local ziel, abstand = naechsterFeind(k, false)
	if not ziel then
		k.hum:Move(Vector3.zero)
		return
	end
	local art = D.ZOMBIE[k.art or 1]
	local jetzt = os.clock()
	local hin = wegZu(k, ziel.wurzel.Position)
	steuern(k, hin, Vector3.new(hin.X, 0, hin.Z).Magnitude)
	if abstand < 3.6 * art.sc + 1.6 and jetzt - k.ki.hieb > 1 then
		k.ki.hieb = jetzt
		if k.art == 4 then
			-- Zünder: sprengt sich neben dem Spieler
			local pos = k.wurzel.Position
			K.tot(k, nil, false)
			Effekt:FireAllClients("explosion", { pos = pos, r = 9 })
			for _, z in table.clone(K.liste) do
				if z.lebt and not z.zombie and z.wurzel and (z.wurzel.Position - pos).Magnitude < 9 then K.schaden(z, 32 * z.werte.ruestung, k, false, pos) end
			end
		else
			K.schaden(ziel, (k.hieb or 16) * art.dmg * ziel.werte.ruestung, k, false, ziel.wurzel.Position)
		end
	end
end

-- Zombie-Shop: Waffen gegen Punkte
K.ZM_PREIS = { glock = 500, mp5 = 1000, pump = 1250, deagle = 1500, ak47 = 1750, m4 = 2000, jagd = 3000, sniper = 2750, lmg = 3500, rpg = 5000 }
function K.zmKauf(sp: Player, wi: number)
	local k = vonSpieler[sp]
	local W = D.WAFFEN[wi]
	if not k or not W or K.modus ~= "zm" or not k.lebt then return end
	local preis: number? = K.ZM_PREIS[W.id]
	if not preis then return end
	if k.punkte < preis then
		Netz.holen("Meldung"):FireClient(sp, "Zu wenig Punkte (" .. preis .. " nötig).", false)
		return
	end
	k.punkte -= preis
	k.zmWaffe = wi
	K.waffeSetzen(k, wi)
	Netz.holen("Meldung"):FireClient(sp, W.n .. " gekauft.", true)
end

function K.start()
	Netz.holen("Schuss").OnServerEvent:Connect(schussVomSpieler)
	task.spawn(function()
		while true do
			task.wait(0.12)
			if K.laeuft then
				for _, k in table.clone(K.liste) do
					if k.lebt and k.wurzel and k.figur and k.figur.Parent then
						if k.wurzel.Position.Y < -30 then
							K.tot(k, nil, false)
						elseif k.zombie then
							local ok, f = pcall(zombieDenken, k)
							if not ok then warn("[Blechduell] Zombie:", f) end
						elseif k.bot then
							local ok, f = pcall(botDenken, k)
							if not ok then warn("[Blechduell] Bot:", f) end
						elseif K.modus == "zm" and k.hp < k.maxHp and os.clock() - (k.letzterSchaden or 0) > 5 then
							-- Zombies: Wer 5 s nicht getroffen wird, repariert sich langsam
							k.hp = math.min(k.maxHp, k.hp + 1.2)
							k.hum.Health = k.hp
						end
					elseif k.lebt then
						K.tot(k, nil, false)
					end
				end
			end
		end
	end)
end

return K
