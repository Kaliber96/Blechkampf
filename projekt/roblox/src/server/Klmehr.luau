--!strict
-- Klassik: Sonderrunden, Schrottring, Rache, Kombos, Entscheidungsrunde, Zweikampf, sechs neue Fähigkeiten und die Karten-Wahl (neu mischen, Pechschutz, Goldkarte).
-- Welche Funktionen gerufen werden, steht oben in Zusatz.luau. Listen (Namen, Farben, Werte): shared/KlPerks.luau. Bild und Ton: client/Klmehrbild.luau.
-- Alles entscheidet der Server; vom Spieler kommt nur „ich möchte neu mischen“.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local RS = game:GetService("ReplicatedStorage")
local R: any = require(RS.Shared.Regeln)
local P: any = require(RS.Shared.PerkDaten)
local KP = require(RS.Shared.KlPerks)
local Bau: any = require(RS.Shared.Bau)
local Netz: any = require(RS.Shared.Netz)
local Kampf: any = require(script.Parent.Kampf)
local Karten: any = require(script.Parent.Karten)
local Regelwerk = require(script.Parent.Rundenregeln)

local M = {}
M.welt = nil :: any -- was Main bereitstellt: Z, senden, melden, menschen, teamPunkte, hinstellen
M.WERTE = {
	ringAb = 45, ringAbEntsch = 20, ringVor = 8, ringVorSofort = 3, ringDauer = 45, ringEnde = 14, ringSchaden = 4, ringMehr = 2, ringMax = 12, ringRand = 6, ringWeit = 20,
	mischen = 1, mischenMax = 2, pech = 3, gold = 0.06,
	startSek = 6, startTempo = 1.3, startSchaden = 0.6, reserveAlle = 8, wallAb = 0.3, wallSek = 3, wallSchaden = 0.5,
	bebenHoch = 2.9, bebenAlle = 4, bebenRadius = 8, bebenSchaden = 25, meteorRadius = 12, meteorSchaden = 45,
	koederAb = 0.5, koederSek = 4, koederTreu = 1.5, koederLeben = 40,
	wolkeRadius = 5, wolkeSek = 3, wolkeSchaden = 4, wolkeAb = 0.5, wolkeAlle = 1.5,
	schallSek = 2, schallStoss = 26, burgRuhe = 5, burgMal = 0.5, trommelSek = 2, trommelTempo = 1.15,
}
local W = M.WERTE
M.zahl = {} :: { [string]: number } -- wie oft kam was vor (Prüfungen und Messungen)
M.fest = nil :: string? -- Prüfungen: genau diese Sonderrunde als Nächstes
M.naechste = nil :: string? -- Sonderrunde der nächsten Runde (steht nach dem Ende der vorigen fest)
M.runde_ = nil :: any -- die laufende Runde { nr, ab, entsch, sonder, teilnehmer, zwei }
M.ring = nil :: any -- { mitte, r0, r1, ab, dauer }

local Effekt: RemoteEvent = Netz.holen("Effekt")
local benutzt: { [string]: boolean } = {}
local wolken: { any } = {}
local koeder: { any } = {}
local gold: { [any]: { nr: number, id: string, vor: number } } = {}
local zweite: { [any]: boolean } = {} -- vor der Entscheidung: bekommt noch eine Karte
local merk: { [any]: { neuMischen: number, ohneSelten: number } } = {} -- je Spieler: überlebt eine Pause in der Lobby

local function zaehlen(was: string) M.zahl[was] = (M.zahl[was] or 0) + 1 end
local function hat(k: any, id: string): number return if k.ups then k.ups[id] or 0 else 0 end
local function da(k: any): boolean return (k.lebt and k.wurzel ~= nil and k.hum ~= nil and k.figur ~= nil and k.figur.Parent ~= nil) == true end
local function flach(v: Vector3): Vector3 return Vector3.new(v.X, 0, v.Z) end
local function an(k: any, art: string, e: any?) if k.spieler and k.spieler.Parent then Effekt:FireClient(k.spieler, art, e or {}) end end
-- Wem gehört ein Tod im Ring? Dem Gegner, der zuletzt getroffen hat (6 s), wie bei einem Absturz
local function letzterFeind(k: any): any
	local best, wannBest = nil, os.clock() - 6
	for h, wann in k.helfer or {} do
		if wann > wannBest and table.find(Kampf.liste, h) and Kampf.feind(h, k) then best, wannBest = h, wann end
	end
	return best
end
local function hoechste(): number
	local n = 0
	for _, k in Kampf.liste do n = math.max(n, k.punkte or 0) end
	return n
end
local function boden(pos: Vector3): Vector3
	local t = workspace:Raycast(pos + Vector3.new(0, 1, 0), Vector3.new(0, -30, 0), Karten.strahlKarte())
	return if t then t.Position else Vector3.new(pos.X, 0, pos.Z)
end

-- ---------- Tempo: mehrere Gründe auf einmal ----------
local function tempo(k: any)
	local jetzt = os.clock()
	local f = 1
	if jetzt < (k.klStartBis or 0) then f *= W.startTempo end
	if jetzt < (k.klTrommelBis or 0) then f *= W.trommelTempo end
	local neu: number? = if f ~= 1 then f else nil
	if k.tempoMehr ~= neu then
		k.tempoMehr = neu
		Kampf.tempo(k)
	end
end

-- ---------- Kombos ----------
local function kombos(k: any)
	local neu = if Regelwerk.neu("kombos") then KP.kombos(k.ups or {}) else {}
	local gesehen: { [string]: boolean } = k.klGesehen or {}
	k.klGesehen = gesehen
	for id in neu do
		if not gesehen[id] then
			gesehen[id] = true
			zaehlen("kombo_" .. id)
			an(k, "kl_kombo", { id = id }) -- groß, aber nur bei ihm selbst; die anderen sehen es am Roboter
		end
	end
	k.klKombo = neu
end

-- ---------- Sonderrunden ----------
local function planen(nr: number)
	M.naechste = nil
	local wie = Regelwerk.wert("besonders")
	if wie == "nie" or (wie == "manchmal" and nr % 2 == 1) then return end
	if M.fest then
		M.naechste = M.fest
		return
	end
	local topf: { string } = {}
	for _ = 1, 2 do
		for _, s in KP.SONDER do
			if not benutzt[s.id] then table.insert(topf, s.id) end
		end
		if #topf > 0 then break end
		table.clear(benutzt) -- alle neun waren schon dran
	end
	M.naechste = topf[math.random(1, #topf)]
end
-- Trefferfläche des Kopfes: genau so viel größer wie der sichtbare Kopf (den zeichnet Klmehrbild.luau nach dem Merkmal „KopfMal“)
local HALS = 1.0
local function dickerKopf(k: any, mal: number)
	k.kopfMal = mal
	local s = k.groesse or 1
	for _, name in { "Head", "Visier" } do
		local t = k.figur:FindFirstChild(name)
		local w = t and t:FindFirstChildOfClass("Weld")
		if t and w then
			t.Size *= mal
			local ort: Vector3 = w.C0.Position
			w.C0 = CFrame.new(ort.X * mal, HALS * s + (ort.Y - HALS * s) * mal, ort.Z * mal) * w.C0.Rotation
		end
	end
	k.figur:SetAttribute("KopfMal", mal)
end

-- ---------- Schrottring ----------
local function ringAn(vor: number)
	local m = Karten.aktuell
	if M.ring or not m or Regelwerk.wert("ring") == false then return end
	local mitte = Vector3.new(0, 0, 0)
	for _ = 1, 30 do
		local w, r = math.random() * 2 * math.pi, W.ringWeit * math.sqrt(math.random())
		local x, z = math.cos(w) * r, math.sin(w) * r
		if Karten.frei(x, z, 3) then
			mitte = Vector3.new(x, 0, z)
			break
		end
	end
	-- Er beginnt außerhalb der fernsten Ecke: Niemand steht von Anfang an draußen
	local r0 = math.sqrt((m.w / 2 + math.abs(mitte.X)) ^ 2 + (m.h / 2 + math.abs(mitte.Z)) ^ 2) + 2
	local dauer = math.min(W.ringDauer, Regelwerk.sek(150) * 0.3)
	M.ring = { mitte = mitte, r0 = r0, r1 = W.ringEnde, ab = os.clock() + vor, dauer = dauer }
	zaehlen("ring")
	Effekt:FireAllClients("kl_ring", { x = mitte.X, z = mitte.Z, r0 = r0, r1 = W.ringEnde, vor = vor, dauer = dauer })
end
function M.ringRadius(): number
	local g = M.ring
	if not g then return math.huge end
	return g.r0 + (g.r1 - g.r0) * math.clamp((os.clock() - g.ab) / g.dauer, 0, 1)
end
-- Ein Punkt nah an der Mitte, für jeden Bot ein anderer. Höchstens 6,3 weit: Dort ist man auch im kleinsten Ring mehr als ringRand vom Rand weg und darf wieder kämpfen
local function ringOrt(k: any): Vector3
	local g = M.ring
	if k.klRing == g and k.klRingOrt then return k.klRingOrt end
	local ort = g.mitte
	for _ = 1, 8 do
		local w, r = math.random() * 2 * math.pi, g.r1 * 0.45 * math.sqrt(math.random())
		local x, z = g.mitte.X + math.cos(w) * r, g.mitte.Z + math.sin(w) * r
		if Karten.frei(x, z, 2) then
			ort = Vector3.new(x, 0, z)
			break
		end
	end
	k.klRing, k.klRingOrt = g, ort
	return ort
end
local function ringNaehe(k: any): number -- Abstand zum Rand: negativ = draußen
	local g = M.ring
	return M.ringRadius() - flach(k.wurzel.Position - g.mitte).Magnitude
end
local function ringSchritt(dt: number)
	local g = M.ring
	local jetzt = os.clock()
	if not g or jetzt < g.ab then return end
	local stark = math.min(W.ringMax, W.ringSchaden + W.ringMehr * math.floor((jetzt - g.ab) / 10))
	for _, k in table.clone(Kampf.liste) do
		if not da(k) then continue end
		local innen = ringNaehe(k)
		if innen < 0 then
			k.klRingRest = (k.klRingRest or 0) + stark * dt
			if k.klRingRest >= stark * 0.5 then -- zweimal je Sekunde
				local b = k.klRingRest
				k.klRingRest = 0
				zaehlen("ringSchaden")
				local p = k.werte.p
				if b >= k.hp and not (p and p.phoenix > 0 and not k.phoenixWeg) then
					zaehlen("ringTod")
					Kampf.tot(k, letzterFeind(k), false)
				else
					Kampf.schaden(k, b, nil, false, nil, { neben = true, fest = true, quelle = false, kl = true })
				end
			end
		else
			k.klRingRest = 0
		end
		-- Bots im Gefecht: Der Weg zur Mitte gilt als ihre Deckung. Sie schießen dabei weiter (ohne Gegner führt botPlan sie)
		if k.bot and da(k) and innen < W.ringRand and k.ki then
			local hier: Vector3 = k.wurzel.Position
			local weg = flach(Kampf.wegZu(k, ringOrt(k)))
			if weg.Magnitude > 0.5 then
				k.ki.deck, k.ki.deckNr = hier + weg, nil
				k.ki.rueckBis, k.ki.deckAb = math.max(k.ki.rueckBis or 0, jetzt + 0.3), jetzt + 0.3
				zaehlen("botAusRing")
			end
		end
	end
end

-- ---------- Karten-Wahl ----------
local GUT: { [string]: boolean } = { r = true, e = true, l = true }
local function gutes(l: { string }): boolean
	for _, id in l do
		if GUT[P.VON[id].r] then return true end
	end
	return false
end
local function ziehen(k: any, zahl: number, ohne: { string }?): { string }
	local ups = k.ups
	if ohne then
		ups = table.clone(k.ups)
		for _, id in ohne do ups[id] = P.VON[id].max end
	end
	local a: { string } = R.perkAngebot(ups, zahl)
	if ohne and #a < zahl then
		for _, id in R.perkAngebot(k.ups, zahl) do
			if #a < zahl and not table.find(a, id) then table.insert(a, id) end
		end
	end
	return a
end
-- Pechschutz: dreimal nacheinander nichts Seltenes → jetzt sicher etwas
local function pechschutz(k: any, a: { string })
	if (k.ohneSelten or 0) >= W.pech and #a > 0 and not gutes(a) then
		local topf, summe = {}, 0
		for _, u in P.LISTE do
			if not u.aus and GUT[u.r] and (k.ups[u.id] or 0) < u.max then
				table.insert(topf, u)
				summe += P.SELTEN[u.r].w
			end
		end
		local x = math.random() * summe
		for i, u in topf do
			x -= P.SELTEN[u.r].w
			if x <= 0 or i == #topf then
				a[math.random(1, #a)] = u.id
				zaehlen("pechschutz")
				break
			end
		end
	end
	k.ohneSelten = if gutes(a) then 0 else (k.ohneSelten or 0) + 1
end
local function vergolden(k: any, a: { string })
	local frei = {}
	for i, id in a do
		if P.VON[id].max - (k.ups[id] or 0) >= 2 then table.insert(frei, i) end
	end
	if #frei == 0 or not Regelwerk.neu("gold") then return end
	local i = frei[math.random(1, #frei)]
	gold[k] = { nr = i, id = a[i], vor = k.ups[a[i]] or 0 }
	zaehlen("gold")
end
-- Hat er die Goldkarte genommen? Dann gibt es die zweite Stufe
local function goldPruefen(k: any)
	local g = gold[k]
	local offen = M.welt and M.welt.Z.kl.angebot and M.welt.Z.kl.angebot[k]
	if not g or offen then return end
	gold[k] = nil
	if (k.ups[g.id] or 0) == g.vor + 1 and k.ups[g.id] < P.VON[g.id].max then
		k.ups[g.id] += 1
		k.klPlus = (k.klPlus or 0) + 1
		zaehlen("goldGenommen")
		if k.spieler then
			M.welt.melden("Goldkarte: zwei Stufen auf einmal!", true, k.spieler)
			an(k, "kl_gold")
		end
	end
end
function M.angebot(k: any, zahl: number): { string }?
	local a = ziehen(k, zahl)
	pechschutz(k, a)
	if #a == 0 then return nil end
	if k.bot then
		-- Bots nehmen am liebsten, was eine Kombo ergibt; passt nichts, mischen sie einmal neu
		for versuch = 1, 2 do
			for _, id in a do
				if Regelwerk.neu("kombos") and KP.kombo(k.ups, id) then return { id } end
			end
			if versuch == 1 and (k.neuMischen or 0) > 0 and next(k.ups) and math.random() < 0.5 then
				k.neuMischen -= 1
				a = ziehen(k, zahl, a)
				zaehlen("mischenBot")
			else
				break
			end
		end
	end
	if math.random() < W.gold then vergolden(k, a) end
	return if #a > 0 then a else nil
end
local function mischen(k: any)
	local kl = M.welt.Z.kl
	local alt = kl.angebot and kl.angebot[k]
	if not alt or (k.neuMischen or 0) < 1 then return end
	k.neuMischen -= 1
	local a = ziehen(k, #alt, alt)
	if #a == 0 then return end
	local warGold = gold[k] ~= nil
	gold[k] = nil
	kl.angebot[k] = a
	if warGold then vergolden(k, a) end -- das Glück bleibt ihm
	zaehlen("mischen")
	an(k, "kl_gemischt")
end
local function zweiteKarte(k: any)
	if not zweite[k] then return end
	zweite[k] = nil
	local kl = M.welt.Z.kl
	local a = ziehen(k, 3)
	if #a == 0 then return end
	kl.angebot[k] = a
	kl.bis = math.max(kl.bis, os.clock() + 10)
	k.klPlus = (k.klPlus or 0) + 1
	zaehlen("zweiteKarte")
end

function M.aktion(k: any, was: string, _wert: any)
	if was == "mischen" then mischen(k) end
end

-- ---------- Köder ----------
local function koederStellen(k: any)
	if not da(k) then return end
	local jetzt = os.clock()
	local ort: CFrame = k.wurzel.CFrame
	local m = Bau.roboter({ name = k.name, farbe = k.farbe, akzent = Kampf.akzent(k), mass = k.groesse or 1, arm = k.arm, hut = k.hut, skin = k.skin, schlicht = #Kampf.liste > 8, zombie = false, aura = k.aura })
	m.PrimaryPart.Anchored = true
	m:PivotTo(ort)
	m:SetAttribute("Koeder", true)
	if k.figur then m:SetAttribute("Ups", k.figur:GetAttribute("Ups")) end -- Anbauten der Fähigkeiten: Sonst verrät ihr Fehlen den Köder
	for _, t in m:GetDescendants() do
		if t:IsA("BasePart") then t.CanCollide = false end -- niemand bleibt daran hängen
	end
	m.Parent = workspace
	table.insert(koeder, { m = m, bis = jetzt + W.koederSek, hp = W.koederLeben, ort = ort.Position })
	zaehlen("koeder")
	Effekt:FireAllClients("kl_koeder", { pos = ort.Position, sek = W.koederSek })
	for _, b in Kampf.liste do
		if b.bot and b ~= k and da(b) and b.weise and b.ki.ziel == k then
			b.klTaeusch = { bis = jetzt + W.koederTreu * (0.6 + 0.4 * math.random()), ort = ort.Position + Vector3.new(0, 0.3, 0), ab = jetzt + 0.2 }
			zaehlen("getaeuscht")
		end
	end
end
local function koederWeg(e: any)
	Effekt:FireAllClients("kl_koederAus", { pos = e.ort })
	e.m:Destroy()
end
local function koederSchritt()
	local jetzt = os.clock()
	for i = #koeder, 1, -1 do
		if jetzt >= koeder[i].bis or koeder[i].hp <= 0 then
			koederWeg(koeder[i])
			table.remove(koeder, i)
		end
	end
	for _, b in Kampf.liste do
		local t = b.klTaeusch
		if not t then continue end
		if jetzt >= t.bis or not da(b) then
			b.klTaeusch = nil
			continue
		end
		-- Er hält den Köder für echt: Den Richtigen bemerkt er so lange nicht (Spielweise.merktBis) und feuert daneben
		b.weise.merktBis = jetzt + 0.25
		local hin = flach(t.ort - b.wurzel.Position)
		if b.ausricht and hin.Magnitude > 0.1 then b.ausricht.CFrame = CFrame.lookAt(Vector3.zero, hin) end
		if jetzt >= t.ab and b.ammo > 0 and b.ladenBis <= jetzt and Kampf.sicht(b.wurzel.Position + Vector3.new(0, 1.45, 0), t.ort) then
			t.ab = jetzt + 1 / math.max(1, b.werte.rate)
			if not b.werte.endlos then b.ammo -= 1 end
			b.letzterSchuss = jetzt
			local streu = Vector3.new(math.random() - 0.5, (math.random() - 0.5) * 1.6, math.random() - 0.5)
			Effekt:FireAllClients("spur", { von = b.wurzel.Position + Vector3.new(0, 0.6, 0), nach = { t.ort + streu }, wi = b.wi, sf = b.sf })
		end
	end
end
function M.teil(_k: any, teil: any, _pos: Vector3, betrag: number): boolean?
	if not teil then return nil end
	for _, e in koeder do
		if teil:IsDescendantOf(e.m) then
			e.hp -= betrag
			return true
		end
	end
	return nil
end

-- ---------- Giftwolke ----------
function M.knall(pos: Vector3, radius: number, _schaden: number, von: any)
	if not von or not von.imSchuss or not von.klKombo or not von.klKombo.gift then return end
	local p = von.werte.p
	local jetzt = os.clock()
	if not p or math.abs(radius - p.explode / 16) > 0.4 or jetzt < (von.klWolkeAb or 0) then return end
	von.klWolkeAb = jetzt + W.wolkeAlle
	local ort = boden(pos)
	table.insert(wolken, { von = von, pos = ort, ab = jetzt + W.wolkeAb, bis = jetzt + W.wolkeAb + W.wolkeSek })
	zaehlen("wolke")
	Effekt:FireAllClients("kl_wolke", { pos = ort, r = W.wolkeRadius, vor = W.wolkeAb, sek = W.wolkeSek, u = if von.spieler then von.spieler.UserId else nil })
end
local function wolkenSchritt()
	local jetzt = os.clock()
	for i = #wolken, 1, -1 do
		local w = wolken[i]
		if jetzt >= w.bis then
			table.remove(wolken, i)
			continue
		end
		local wirkt = jetzt >= w.ab
		if wirkt then w.ab += 0.5 end
		for _, z in table.clone(Kampf.liste) do
			if not da(z) or not Kampf.feind(w.von, z) then continue end
			local v = z.wurzel.Position - w.pos
			if flach(v).Magnitude > W.wolkeRadius or v.Y < -2 or v.Y > 7 or not Kampf.sicht(w.pos + Vector3.new(0, 1.2, 0), z.wurzel.Position) then continue end
			if wirkt and not Regelwerk.wert("nurKopf") then
				zaehlen("wolkeTreffer")
				Kampf.schaden(z, W.wolkeSchaden, w.von, false, nil, { neben = true, quelle = w.pos, kl = true })
			end
			-- Bots gehen auf dem kürzesten Weg hinaus
			if z.bot and da(z) and not (M.ring and ringNaehe(z) < W.ringRand) then
				local weg = flach(v)
				local hin = z.wurzel.Position + (if weg.Magnitude > 0.2 then weg.Unit else Vector3.xAxis) * (W.wolkeRadius + 2)
				if Karten.geradeFrei(z.wurzel.Position, hin) then
					z.ki.deck, z.ki.deckNr, z.ki.deckAb = hin, nil, jetzt + 0.3
					z.ki.rueckBis = math.max(z.ki.rueckBis or 0, jetzt + 0.3)
				end
			end
		end
	end
end

-- ---------- Nachbeben und Meteor ----------
local function beben(k: any)
	local jetzt = os.clock()
	if jetzt < (k.klBebenAb or 0) then return end
	k.klBebenAb = jetzt + W.bebenAlle
	local meteor = k.klKombo ~= nil and k.klKombo.meteor == true
	local r = if meteor then W.meteorRadius else W.bebenRadius
	local b = if meteor then W.meteorSchaden else W.bebenSchaden + 10 * (hat(k, "beben") - 1)
	local hier: Vector3 = k.wurzel.Position -- gleich merken: Wirft ein Getroffener Schaden zurück, kann k mitten in der Schleife fallen
	local fuss = hier - Vector3.new(0, 2.2 * (k.groesse or 1), 0)
	zaehlen(if meteor then "meteor" else "beben")
	Effekt:FireAllClients("kl_beben", { pos = fuss, r = r, meteor = meteor, u = if k.spieler then k.spieler.UserId else nil })
	for _, z in table.clone(Kampf.liste) do
		if z == k or not da(z) or not Kampf.feind(k, z) then continue end
		local v = z.wurzel.Position - hier
		if flach(v).Magnitude <= r and math.abs(v.Y) < 6 and Kampf.sicht(hier, z.wurzel.Position) then
			zaehlen("bebenTreffer")
			Kampf.schaden(z, b * z.werte.ruestung, k, false, z.wurzel.Position, { fest = true, quelle = fuss, kl = true })
		end
	end
end
-- Gelandet? Der höchste Punkt seit dem Abheben zählt. Ein Hüpfer berührt den Boden nur kurz: Steigt die Figur wieder, obwohl sie eben noch fiel, war sie unten
local function landung(k: any)
	local y: number, vy: number = k.wurzel.Position.Y, k.wurzel.AssemblyLinearVelocity.Y
	local unten = k.hum.FloorMaterial ~= Enum.Material.Air
	-- Bei Figuren, die ein Spieler steuert, kennt der Server das Bodenmaterial nicht verlässlich: ein Strahl nach unten
	local nah = not unten and (math.abs(vy) < 1.5 or (k.klFaellt and vy > 4)) and workspace:Raycast(k.wurzel.Position, Vector3.new(0, -4.5 * (k.groesse or 1), 0), Karten.strahlKarte()) ~= nil
	if nah and math.abs(vy) < 1.5 then unten = true end
	if unten or nah then
		local hoch, tief = k.klHoch, math.min(y, k.klTief or y)
		k.klHoch, k.klTief, k.klFaellt = if unten then nil else y, nil, false
		if hoch and hoch - tief >= W.bebenHoch then
			beben(k)
			if not da(k) then return end -- am Stachelpanzer eines Getroffenen gefallen
		end
	else
		k.klHoch = math.max(k.klHoch or y, y)
		k.klTief = math.min(k.klTief or y, y)
		k.klFaellt = k.klFaellt or vy < -6
	end
	if k.bot and unten and os.clock() >= (k.klBebenAb or 0) and k.ki.ziel and da(k.ki.ziel) then
		local r = if k.klKombo and k.klKombo.meteor then W.meteorRadius else W.bebenRadius
		if (k.ki.ziel.wurzel.Position - k.wurzel.Position).Magnitude < r - 1 then k.hum.Jump = true end
	end
end

-- ---------- Jeden Takt je Kämpfer ----------
local function kaempferSchritt(k: any, dt: number)
	local jetzt = os.clock()
	tempo(k)
	-- Reservemagazin
	if hat(k, "reserve") > 0 and k.ammo <= 0 and jetzt >= (k.klReserveAb or 0) then
		k.klReserveAb = jetzt + W.reserveAlle
		k.ammo, k.ladenBis = k.werte.mag, 0
		Kampf.waffeSenden(k)
		an(k, "kl_reserve")
		zaehlen("reserve")
	end
	if hat(k, "beben") > 0 then
		landung(k)
		if not da(k) then return end
	end
	local c = k.klKombo
	if c then
		if c.schall then
			local v = flach(k.wurzel.AssemblyLinearVelocity).Magnitude
			if v >= 16.9 * k.werte.spd * math.max(0.6, k.tempoF or 1) * 1.15 then
				k.klSprint = (k.klSprint or 0) + dt
				if k.klSprint >= W.schallSek then
					if jetzt > (k.klSchallBis or 0) then an(k, "kl_schall", { da = true }) end
					k.klSchallBis = jetzt + 2
				end
			else
				k.klSprint = 0
			end
		end
		if c.trommel and k.ladenBis > 0 and jetzt >= k.ladenBis and k.klGeladen ~= k.ladenBis then
			k.klGeladen = k.ladenBis
			k.klTrommelBis = jetzt + W.trommelSek
			zaehlen("trommel")
			tempo(k)
		end
	end
	if k.klWallBis and jetzt >= k.klWallBis then
		k.klWallBis = nil
		k.figur:SetAttribute("Notpanzer", nil)
	end
end

function M.schritt(dt: number)
	local rd = M.runde_
	if not rd then return end
	local jetzt = os.clock()
	local lebend: { any } = {}
	for _, k in table.clone(Kampf.liste) do
		if da(k) then
			table.insert(lebend, k)
			kaempferSchritt(k, dt)
		end
	end
	wolkenSchritt()
	koederSchritt()
	-- Zweikampf: nur noch zwei von mindestens drei
	if #lebend == 2 and rd.teilnehmer >= 3 and not rd.zwei and Regelwerk.neu("zwei") then
		rd.zwei = lebend
		zaehlen("zweikampf")
		if not (rd.entsch and jetzt - rd.ab < 10) then Effekt:FireAllClients("kl_zwei", { a = lebend[1].name, b = lebend[2].name }) end
		ringAn(W.ringVorSofort)
		if M.ring and M.ring.ab > jetzt + W.ringVorSofort then -- der Ring war schon angesagt: Er fängt jetzt gleich an
			M.ring.ab = jetzt + W.ringVorSofort
			local g = M.ring
			Effekt:FireAllClients("kl_ring", { x = g.mitte.X, z = g.mitte.Z, r0 = g.r0, r1 = g.r1, vor = W.ringVorSofort, dauer = g.dauer })
		end
	end
	local sek = Regelwerk.sek(150)
	local ab = math.min(if rd.entsch then W.ringAbEntsch else W.ringAb, sek * 0.3)
	if not M.ring and #lebend > 1 and jetzt - rd.ab >= ab - W.ringVor then ringAn(math.max(2, rd.ab + ab - jetzt)) end
	ringSchritt(dt)
end

-- ---------- Treffer ----------
local function knockZurueck(k: any)
	if k.klKnock then
		if k.werte and k.werte.p then k.werte.p.knock = k.klKnock end
		k.klKnock = nil
	end
end
function M.treffer(ziel: any, betrag: number, von: any, _kopf: boolean, opt: any): number?
	local jetzt = os.clock()
	local b = betrag
	local gezielt = opt.fx == true
	if von then knockZurueck(von) end
	local fremd = von ~= nil and von ~= ziel
	if jetzt < (ziel.klStartBis or 0) and fremd then
		b *= W.startSchaden
		zaehlen("start")
	end
	local zk, vk = ziel.klKombo, von and von.klKombo
	if zk and zk.burg and fremd then
		local vp = von.werte and von.werte.p
		if gezielt and vp and vp.knock > 0 then
			von.klKnock = vp.knock
			vp.knock = 0
			task.defer(knockZurueck, von)
		end
		if jetzt - (ziel.klRuhe or -99) >= W.burgRuhe then
			b *= W.burgMal
			zaehlen("burg")
			an(ziel, "kl_burg")
		end
	end
	if fremd then ziel.klRuhe = jetzt end
	if vk and fremd and not opt.kl then
		-- Eissturm: Der überspringende Blitz (Kampf.kette) bremst mit
		if vk.eis and opt.fest and opt.quelle then
			ziel.langsamBis = jetzt + 1.5
			Kampf.tempo(ziel)
			zaehlen("eis")
		end
		-- Ölrausch: noch einmal so viel, wie der Vampirkern heilt
		local vp = von.werte.p
		if vk.oel and vp and vp.leech > 0 and not opt.neben and von.lebt and von.hp < von.maxHp * 0.3 then
			local vorher = von.d
			task.defer(function()
				if not da(von) then return end
				von.hp = math.min(von.maxHp, von.hp + math.clamp(von.d - vorher, 0, b * 1.4) * vp.leech)
				von.hum.Health = von.hp
				zaehlen("oel")
			end)
		end
		if vk.schall and gezielt and jetzt < (von.klSchallBis or 0) and von.wurzel and ziel.wurzel and not (zk and zk.burg) then
			local r = flach(ziel.wurzel.Position - von.wurzel.Position)
			von.klSchallBis, von.klSprint = 0, 0
			if r.Magnitude > 0.1 then
				zaehlen("schall")
				local stoss = r.Unit * W.schallStoss
				if ziel.spieler then
					ziel.stossBis = jetzt + 1.2
					Effekt:FireClient(ziel.spieler, "stoss", { v = stoss })
				else
					ziel.wurzel.AssemblyLinearVelocity += stoss
				end
				Effekt:FireAllClients("kl_stoss", { pos = ziel.wurzel.Position, v = r.Unit })
			end
		end
	end
	-- Notpanzer: Der Treffer, der unter 30 % führen würde, trifft schon auf die Platten
	if hat(ziel, "wall") > 0 and not ziel.klWallWeg and ziel.hp - b < ziel.maxHp * W.wallAb and ziel.figur then
		ziel.klWallWeg = true
		ziel.klWallBis = jetzt + W.wallSek
		ziel.figur:SetAttribute("Notpanzer", true)
		zaehlen("wall")
		if ziel.wurzel then Effekt:FireAllClients("kl_wall", { pos = ziel.wurzel.Position, u = if ziel.spieler then ziel.spieler.UserId else nil }) end
	end
	if jetzt < (ziel.klWallBis or 0) then b *= W.wallSchaden end
	-- Köder: der erste Treffer unter halbes Leben, den er überlebt
	if hat(ziel, "koeder") > 0 and not ziel.klKoederWeg and fremd and ziel.hp - b < ziel.maxHp * W.koederAb and ziel.hp - b > 0 then
		ziel.klKoederWeg = true
		task.defer(koederStellen, ziel)
	end
	return b
end

function M.tot(opfer: any, taeter: any, _kopf: boolean, _direkt: boolean)
	if taeter and taeter ~= opfer then
		opfer.klRache = taeter
		if taeter.klRacheZiel == opfer and Regelwerk.neu("mischen") then
			-- Rache: einmal mehr neu mischen
			taeter.klRacheZiel = nil
			taeter.neuMischen = math.min(W.mischenMax, (taeter.neuMischen or 0) + 1)
			zaehlen("rache")
			an(taeter, "kl_rache")
		end
		local n = hat(taeter, "sammler")
		if n > 0 and da(taeter) then
			taeter.maxHp += 10 * n
			taeter.hp += 10 * n
			taeter.hum.MaxHealth, taeter.hum.Health = taeter.maxHp, taeter.hp
			zaehlen("sammler")
			an(taeter, "kl_sammler", { n = 10 * n })
		end
	end
	if opfer.klKombo and opfer.klKombo.feld and opfer.totPos then
		-- Minenfeld: drei Minen im Kreis, nie hinter einer Wand
		local jetzt = os.clock()
		local w0 = math.random() * 2 * math.pi
		for i = 0, 2 do
			local ort = opfer.totPos + Vector3.new(math.cos(w0 + i * 2.094) * 4, 0, math.sin(w0 + i * 2.094) * 4)
			if not Kampf.sicht(opfer.totPos, ort) then continue end
			local pos = boden(ort) + Vector3.new(0, 0.2, 0)
			local teil = Instance.new("Part")
			teil.Name = "Mine"
			teil.Shape = Enum.PartType.Cylinder
			teil.Size = Vector3.new(0.4, 1.6, 1.6)
			teil.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2)
			teil.Anchored, teil.CanCollide, teil.CanQuery, teil.CanTouch = true, false, false, false
			teil.Material = Enum.Material.Neon
			teil.Color = Kampf.akzent(opfer)
			teil.Parent = workspace:FindFirstChild("Effekte") or workspace
			table.insert(Kampf.minen, { von = opfer, pos = pos, scharf = jetzt + 1.2, bis = jetzt + 25, teil = teil })
			zaehlen("feld")
		end
	end
end

-- ---------- Bots ----------
function M.botPlan(k: any): any
	local rd = M.runde_
	if not rd or not da(k) then return nil end
	if M.ring and ringNaehe(k) < W.ringRand then return { wp = ringOrt(k), eilig = true } end
	-- Zweikampf: aufeinander zu, ungefähr
	if rd.zwei then
		local z = if rd.zwei[1] == k then rd.zwei[2] else rd.zwei[1]
		if z ~= k and da(z) then
			local jetzt = os.clock()
			if not k.klZweiOrt or jetzt >= (k.klZweiAb or 0) then
				k.klZweiAb = jetzt + 3
				local w = math.random() * 2 * math.pi
				local e = Karten.endpunkt(z.wurzel.Position + Vector3.new(math.cos(w) * 6, 0, math.sin(w) * 6))
				k.klZweiOrt = if e and Karten.erreichbar(e.X, e.Z) then e else z.wurzel.Position
			end
			return { wp = k.klZweiOrt, eilig = false }
		end
	end
	return nil
end

-- ---------- Ablauf ----------
local function raeumen()
	for _, e in koeder do e.m:Destroy() end
	table.clear(koeder)
	table.clear(wolken)
	M.ring = nil
	Kampf.sichtWeit = 160
end
function M.dazu(k: any)
	local m = k.spieler and merk[k.spieler]
	k.neuMischen = if m then m.neuMischen elseif Regelwerk.neu("mischen") then W.mischen else 0
	k.ohneSelten = if m then m.ohneSelten else 0
end
function M.geht(k: any)
	goldPruefen(k)
	gold[k], zweite[k] = nil, nil
	if k.spieler then merk[k.spieler] = { neuMischen = k.neuMischen or 0, ohneSelten = k.ohneSelten or 0 } end
end
function M.aufgestellt(k: any)
	local jetzt = os.clock()
	k.klStartBis, k.klTrommelBis, k.klReserveAb, k.klBebenAb, k.klWolkeAb, k.klSchallBis, k.klSprint = nil, nil, 0, 0, 0, 0, 0
	k.klWallWeg, k.klWallBis, k.klKoederWeg, k.klTaeusch, k.klRuhe, k.klGeladen = false, nil, false, nil, nil, nil
	k.klHoch, k.klTief, k.klFaellt, k.klRingRest, k.klZweiOrt, k.tempoMehr, k.kopfMal = nil, nil, false, 0, nil, nil, nil
	kombos(k)
	if hat(k, "start") > 0 then
		k.klStartBis = jetzt + W.startSek
		k.figur:SetAttribute("Blitzstart", true)
	end
	tempo(k)
	local rd = M.runde_
	local s = rd and rd.sonder and KP.SONDERVON[rd.sonder]
	if s and s.kopf then dickerKopf(k, s.kopf) end
	if s and s.id == "mond" and k.bot then k.hum.JumpHeight *= 0.6 end -- Bots springen dort weniger hoch: Wer schwebt, trifft schlecht und ist leichte Beute
	if rd and rd.teilnehmer then
		if not rd.dabei[k] then
			rd.dabei[k] = true
			rd.teilnehmer += 1
		end
	end
end
function M.runde(nr: number)
	raeumen()
	for _, k in Kampf.liste do
		goldPruefen(k)
		if zweite[k] then
			-- wer die zweite Karte nicht gewählt hat (Bots, Zeit um), bekommt eine gute
			local a = ziehen(k, 3)
			local id = a[1]
			for _, x in a do
				if Regelwerk.neu("kombos") and KP.kombo(k.ups, x) then id = x end
			end
			if id then
				k.ups[id] = (k.ups[id] or 0) + 1
				k.klPlus = (k.klPlus or 0) + 1
				zaehlen("zweiteKarte")
			end
		end
		k.klRacheZiel = if Regelwerk.neu("mischen") and k.klRache and table.find(Kampf.liste, k.klRache) then k.klRache else nil
		k.klRache = nil
	end
	table.clear(gold)
	table.clear(zweite)
	local ziel = Regelwerk.ziel(5)
	local mitEntsch = Regelwerk.neu("entsch")
	local entsch = mitEntsch and ziel > 1 and hoechste() >= ziel - 1
	local sonder = if entsch then nil else M.naechste
	M.naechste = nil
	if sonder then
		benutzt[sonder] = true
		zaehlen("sonder_" .. sonder)
	end
	if entsch then zaehlen("entscheidung") end
	local s = if sonder then KP.SONDERVON[sonder] else nil
	M.runde_ = { nr = nr, ab = os.clock(), entsch = entsch, sonder = sonder, teilnehmer = 0, dabei = {}, zwei = nil }
	Regelwerk.auflegen(if s then s.regeln else nil)
	Kampf.sichtWeit = if s and s.sicht then s.sicht else 160
	-- Wer früh fällt, wählt schon jetzt: Fehlt allen mehr als ein Sieg zur Entscheidung, steht die nächste Sonderrunde schon fest
	if not entsch and (not mitEntsch or hoechste() < ziel - 2) then planen(nr + 1) end
end
function M.rundeAus(_sieger: any)
	raeumen()
	local rd = M.runde_
	local ziel = Regelwerk.ziel(5)
	local beste = hoechste()
	table.clear(zweite)
	for _, k in Kampf.liste do k.klTaeusch = nil end
	if beste >= ziel then return end
	if Regelwerk.neu("entsch") and ziel > 1 and beste == ziel - 1 then
		-- Vor der Entscheidung holen die Letzten auf
		for _, k in Kampf.liste do
			if (k.punkte or 0) <= 1 and beste > 1 then zweite[k] = true end
		end
		M.naechste = nil
	elseif not M.naechste or M.fest then
		planen((rd and rd.nr or M.welt.Z.runde) + 1)
	end
end
function M.stand(k: any, _sp: Player): any
	local rd = M.runde_
	if not rd then return nil end
	local kl = M.welt.Z.kl
	local e: any = { sonder = rd.sonder, nr = rd.nr, entsch = if rd.entsch then true else nil, aus = Regelwerk.neuAus(), ohneRing = if Regelwerk.wert("ring") then nil else true }
	if kl.phase ~= "kampf" then e.naechste, e.sonder = M.naechste, nil elseif k and kl.angebot[k] then e.naechste = M.naechste end
	if k then
		goldPruefen(k)
		if kl.phase == "wahl" and kl.tauschBis == 0 and zweite[k] and not kl.angebot[k] and kl.neu[k] then zweiteKarte(k) end -- (wird die Karte schon getauscht, gibt M.runde ihm eine gute)
		local z = k.klRacheZiel
		if z and z.lebt and k.lebt then e.rache = z.id end
		if kl.angebot[k] then
			e.mischen = k.neuMischen or 0
			e.gold = if gold[k] then gold[k].nr else nil
		end
	end
	return e
end
function M.nachreichen(sp: Player)
	local g = M.ring
	if g then Effekt:FireClient(sp, "kl_ring", { x = g.mitte.X, z = g.mitte.Z, r0 = g.r0, r1 = g.r1, vor = g.ab - os.clock(), dauer = g.dauer }) end
end
function M.beginn()
	KP.imTopf(Regelwerk.neu("perks"))
	table.clear(benutzt)
	table.clear(merk)
	table.clear(gold)
	table.clear(zweite)
	planen(1)
	if M.naechste and Regelwerk.wert("besonders") ~= "immer" then M.naechste = nil end
end
function M.ende()
	raeumen()
	Regelwerk.auflegen(nil)
end
function M.weg()
	raeumen()
	Regelwerk.auflegen(nil)
	KP.imTopf(false)
	M.runde_, M.naechste = nil, nil
	table.clear(gold)
	table.clear(zweite)
	table.clear(merk)
end
function M.start(welt: any)
	M.welt = welt
	KP.imTopf(false)
end

return M
