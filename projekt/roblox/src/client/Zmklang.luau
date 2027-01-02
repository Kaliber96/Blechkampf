--!strict
-- Zombies hört man, bevor man sie sieht: Jede Art stöhnt, knurrt, schreit, schlägt zu und stirbt mit eigener Stimme, sie schleifen die Füße, hämmern an Bretter und
-- Gitter, atmen einem in den Nacken; eine Welle beginnt mit einem fernen Chor, und im Gebäude knarrt und schreit es irgendwo. Die Aufnahmen stehen in Zmlaute.luau.
-- Alles nur auf dem eigenen Rechner und nur im Zombiemodus: Solange „Ton.zm“ leer ist, klingt alles wie in den anderen Modi.
-- Kosten: höchstens 14 Stimmen zugleich (Mittel 10, Niedrig 6), die nächsten und wichtigsten zuerst. Je Aufnahme entstehen höchstens zwei Töne, die immer wieder
-- benutzt werden; nach dem Match sind alle weg. Geladen wird erst mit dem ersten Zombie-Match.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Uhr = require(RS.Shared.Uhr)
local os = Uhr.os -- die Spieluhr (steht in der Pause)
local Netz = require(RS.Shared.Netz)
local ZK = require(RS.Shared.ZmKarte)
local Ton = require(script.Parent.Ton)
local Leistung = require(script.Parent.Leistung)

local K = {}
K.LAUTE = require(script.Parent.Zmlaute)
-- je Grafik-Stufe: Niedrig, Mittel, Hoch
K.STIMMEN = { 6, 10, 14 } -- so viele klingen höchstens zugleich
K.STOEHNEN = { 3, 4, 6 } -- davon Stöhnen und Knurren: Dreißig Zombies sind kein Brei, sondern immer die nächsten
K.TRITTE = { 1, 2, 3 } -- davon schleifende Füße
K.JE = { 3, 4, 99 } -- so viele Aufnahmen je Anlass werden geladen (Datenvolumen)
K.LUFT = { 0.45, 0.3, 0.2 } -- so viele Sekunden liegen mindestens zwischen zwei Stöhnern
K.GRUSEL = { { 16, 30 }, { 9, 18 }, { 6, 13 } } -- alle so viele Sekunden ein Geräusch im Gebäude
K.WIEDER = 5 -- frühestens so viele Sekunden später kommt dieselbe Aufnahme wieder (außer, es gibt keine andere)
K.HOERT = 85 -- weiter weg stöhnt keiner hörbar
K.NAH = 16 -- ab hier knurrt er statt zu stöhnen
K.SIEHT = 50 -- so weit entdeckt er einen
K.RUECKEN = 15 -- so nah im Rücken hört man ihn atmen
K.LAUT = 0.85 -- Lautstärke der ganzen Gruppe …
K.LEISER = 0.7 -- … solange geschossen wird …
K.DUCKEN = 0.5 -- … und beim „Kling“ eines Abschusses oder einer Warnung

K.an = false -- läuft ein Zombie-Match?
K.bereit = false -- sind die wichtigsten Aufnahmen da? (bis dahin klingen die bisherigen Töne)

local V = Vector3.new
local clamp, max, min, random = math.clamp, math.max, math.min, math.random

-- ---------- Die Stimmen ----------
-- Ein Zombie, wie ihn die Ohren kennen. stimme: seine eigene Tonhöhe (jeder klingt ein wenig anders)
type Wesen = { figur: Model, wurzel: BasePart, hum: Humanoid, art: string, boss: boolean, stimme: number, ort: Vector3, d: number, laut: number, schlag: any,
	gesehen: boolean, blickAb: number, wehAb: number, tot: boolean }
type Stimme = { ton: Sound, name: string, rang: number, bis: number, ort: Vector3, weit: number, laut: number, wesen: Wesen?, weg: boolean }
local stimmen: { Stimme } = {}
local kopien: { [number]: { Sound } } = {} -- je Aufnahme höchstens zwei Töne, jeder an seinem eigenen Ankerpunkt
local belegt: { [Sound]: boolean } = {}
local wesen: { [Model]: Wesen } = {}
local reihe: { Wesen } = {} -- dieselben, die nächsten zuerst
local gruppe: SoundGroup? = nil -- alles von den Zombies …
local kehle: SoundGroup? = nil -- … und darin die Stimmen: rau und verzerrt
local haelt = false -- Pause: Alles steht still
local effekte: { SoundEffect } = {} -- Verzerrer und Regler der Kehlen; auf „Niedrig“ aus
K.stimmen, K.wesen, K.kopien = stimmen, wesen, kopien -- (für die Prüfungen)

local function stufe(): number return clamp(Leistung.stufe, 1, 3) end
local function ohr(): Vector3?
	local cam = workspace.CurrentCamera
	return if cam then cam.CFrame.Position else nil
end
local function zwischen(t: { number }): number return t[1] + random() * (t[2] - t[1]) end

-- Gemischter Stapel je Anlass: Erst wenn alle Aufnahmen dran waren, kommt eine wieder, nie dieselbe zweimal nacheinander und möglichst nicht so bald
local stapel: { [string]: { number } } = {}
local zuletzt: { [string]: number } = {}
local klangAb: { [number]: number } = {} -- wann diese Aufnahme zuletzt begann
-- Schweigt noch eine Kopie dieser Aufnahme? (Nur was wirklich klingt, zählt als „eben gehört“)
local function schweigt(id: number): boolean
	local l = kopien[id]
	if not l or #l < 2 then return true end
	for _, s in l do if not belegt[s] then return true end end
	return false
end
local function ziehen(name: string): (number?, number)
	local e = K.LAUTE[name]
	local s = stapel[name]
	local jetzt = os.clock()
	for anlauf = 1, 3 do
		-- Gibt es nichts anderes, kommt ein Hieb auch sofort wieder; Stöhnen und Atmen schweigen dann lieber kurz
		local frist = if anlauf < 3 then K.WIEDER elseif e.rau and e.rang <= 2 then K.WIEDER * 0.6 else -1
		if not s or #s == 0 then
			s = {}
			for i = 1, #e do table.insert(s, random(i), i) end
			stapel[name] = s
		end
		for p = #s, 1, -1 do
			local i = s[p]
			if i ~= zuletzt[name] and Ton.istBereit(e[i][1]) and schweigt(e[i][1]) and jetzt - (klangAb[e[i][1]] or -99) > frist then
				table.remove(s, p)
				zuletzt[name], klangAb[e[i][1]] = i, jetzt
				return e[i][1], e[i][2]
			end
		end
		s = nil -- nur noch eben gehörte oder nicht geladene übrig: neu mischen
	end
	return nil, 0
end

local function frei(nr: number)
	local v = stimmen[nr]
	table.remove(stimmen, nr)
	belegt[v.ton] = nil
	v.ton:Stop()
end
-- Wie dringend ist sie? Erst der Rang, dann wie laut sie hier ankommt
local function wert(rang: number, laut: number, weit: number, d: number): number
	local k = clamp(1 - d / weit, 0, 1)
	return rang + min(0.95, laut * k * k)
end
local function zahl(rangBis: number, name: string?): number
	local n = 0
	for _, v in stimmen do
		if v.weg then continue end
		if v.name == name or (not name and v.rang <= rangBis and v.wesen) then n += 1 end
	end
	return n
end

-- Eine Kopie dieser Aufnahme, die gerade schweigt
local function kopie(id: number): Sound?
	local l = kopien[id]
	if not l then
		l = {}
		kopien[id] = l
	end
	for _, s in l do if not belegt[s] then return s end end
	if #l >= 2 then return nil end
	local vorlage = Ton.aufnahme(id)
	if not vorlage then return nil end
	local s = vorlage:Clone()
	s.Name = "Zombie"
	s.RollOffMode = Enum.RollOffMode.LinearSquare -- in der Nähe drängend, in der Ferne nur noch ein Ahnen
	s.RollOffMinDistance = 7
	s.Parent = Ton.anker()
	table.insert(l, s)
	return s
end

-- Spielt einen Laut am Ort. Gibt nichts zurück, wenn er unterging: zu weit weg, noch nicht geladen oder nur Wichtigeres im Ohr
function K.spielen(name: string, ort: Vector3, w: Wesen?, laut: number?, tempo: number?): Stimme?
	local e = K.LAUTE[name]
	local o = ohr()
	if not e or not o or not K.an or not K.bereit or Uhr.steht then return nil end
	local d = (ort - o).Magnitude
	if d >= e.weit * 0.95 then return nil end
	local l = e.laut * (laut or 1)
	-- Alle Stimmen vergeben? Dann weicht die unwichtigste, aber nur einer, die mehr zu sagen hat. Füße verdrängen nie jemanden
	local opfer: number? = nil
	local hoechstens = K.STIMMEN[stufe()] - (if e.rang == 0 then 2 else 0)
	if #stimmen >= hoechstens then
		if e.rang == 0 then return nil end
		local klein = wert(e.rang, l, e.weit, d) - 0.15
		for i, v in stimmen do
			local x = if v.weg then -1 else wert(v.rang, v.laut, v.weit, (v.ort - o).Magnitude)
			if x < klein then opfer, klein = i, x end
		end
		if not opfer then return nil end
	end
	local id, sek = ziehen(name)
	local s = if id then kopie(id) else nil
	if not id or not s then return nil end
	if opfer then frei(opfer) end
	local t = zwischen(e.hoehe) * (tempo or 1) * (if w then w.stimme else 1)
	belegt[s] = true
	s.SoundGroup = if e.rau then kehle else gruppe;
	(s.Parent :: Attachment).Position = ort
	s.RollOffMaxDistance = e.weit
	s.PlaybackSpeed = t
	s.Volume = clamp(l, 0, 3)
	s.TimePosition = 0
	s:Play()
	local v: Stimme = { ton = s, name = name, rang = e.rang, bis = os.clock() + sek / t, ort = ort, weit = e.weit, laut = l, wesen = w, weg = false }
	table.insert(stimmen, v)
	return v
end
local spielen = K.spielen
-- verklingt in einem Augenblick statt hart abzureißen
local function ausklingen(v: Stimme?) if v then v.weg = true end end

-- ---------- Wer ist da? ----------
local function artVon(f: Model): (string, number)
	local art = f:GetAttribute("Art")
	local sonder = f:GetAttribute("ZmArt")
	if art == "boss" then return "boss", 1 end
	-- Sonderlinge klingen nach ihrer Grundart, nur anders gestimmt: Schildträger tiefer, Flitzer heller, Kettenzünder tiefer
	local hoehe = if sonder == 5 then 0.88 elseif sonder == 6 then 1.14 elseif sonder == 7 then 0.9 else 1
	return if sonder == 8 then "8" elseif art == 2 or art == 3 or art == 4 then tostring(art) else "1", hoehe
end
-- Hat seine Art diesen Laut nicht selbst, nimmt er den des Schlurfers
local function seiner(anlass: string, w: Wesen): string
	return if K.LAUTE[anlass .. w.art] then anlass .. w.art else anlass .. "1"
end
local function suchen(jetzt: number)
	local da: { [Model]: boolean } = {}
	for _, m in workspace:GetChildren() do
		if not m:IsA("Model") or m:GetAttribute("Zombie") ~= true then continue end
		local hum, w = m:FindFirstChildOfClass("Humanoid"), m.PrimaryPart
		if not hum or not w then continue end
		da[m] = true
		if not wesen[m] then
			local art, hoehe = artVon(m)
			wesen[m] = { figur = m, wurzel = w, hum = hum, art = art, boss = art == "boss" or m:GetAttribute("Boss") ~= nil, stimme = hoehe * (0.92 + random() * 0.16), ort = w.Position, d = 999,
				laut = jetzt + 0.2 + random() * 2, schlag = m:GetAttribute("Schlag"), gesehen = false, blickAb = 0, wehAb = 0, tot = false }
		end
	end
	table.clear(reihe)
	for m, w in wesen do if da[m] then table.insert(reihe, w) else wesen[m] = nil end end
end
local function naechster(p: Vector3, hoechstens: number, auchTote: boolean?): Wesen?
	local best: Wesen?, weg = nil, hoechstens
	for _, w in wesen do
		local d = (w.ort - p).Magnitude
		if d < weg and (auchTote or not w.tot) then best, weg = w, d end
	end
	return best
end

-- ---------- Anlässe ----------
local wehAb, trefferAb, todAb, hiebAb, schreiAb, murrAb, nackenAb, bissAb = 0, 0, 0, 0, 0, 0, 0, 0
local todZahl = 0
-- Schrei beim Entdecken; zwischen zwei Schreien bleibt Luft
local function schreien(w: Wesen, jetzt: number): boolean
	if jetzt < schreiAb or not spielen(seiner("schrei", w), w.ort, w) then return false end
	schreiAb = jetzt + 1.8 + random() * 2.4
	w.laut = max(w.laut, jetzt + 2.5)
	return true
end
-- Ein Zombie ist zerstört (Meldung „kill“). true: Sein Ende klingt schon, der alte Ton bleibt aus
function K.tod(e: any): boolean
	if not K.an or not K.bereit or typeof(e.pos) ~= "Vector3" then return false end
	local jetzt = os.clock()
	local w = naechster(e.pos, 10)
	if w then
		w.tot = true
		for _, v in stimmen do if v.wesen == w then ausklingen(v) end end -- Tote stöhnen nicht weiter
	end
	if e.boss == true or (w and w.boss) then return true end -- Bosston.luau
	if e.kopf == true then spielen("kopf", e.pos) end
	-- Reißt eine Granate zehn auf einmal um, schreien drei
	todZahl = if jetzt > todAb then 1 else todZahl + 1
	if todZahl == 1 then todAb = jetzt + 0.3 end
	if todZahl <= 3 then
		spielen(if w then seiner("tod", w) else "tod1", e.pos, nil, 1, if w then w.stimme else 1)
		os.spaeter(0.32, function() spielen("fall", e.pos - V(0, 2, 0)) end)
	end
	return true
end
-- Der Spieler hat getroffen (Meldung „treffer“): Knochen knacken, ab und zu heult er auf
function K.getroffen(e: any)
	if not K.an or typeof(e.pos) ~= "Vector3" then return end
	local jetzt = os.clock()
	if jetzt >= trefferAb then
		trefferAb = jetzt + 0.1
		spielen("fleisch", e.pos, nil, if e.kopf == true then 1.7 else 1)
	end
	if e.tot == true or jetzt < wehAb then return end
	local w = naechster(e.pos, 7)
	if w and not w.boss and jetzt >= w.wehAb and random() < (if e.kopf == true then 0.9 else 0.55) then
		if spielen("schmerz", w.ort, w, 1, if w.art == "3" then 0.72 else 1) then w.wehAb, wehAb = jetzt + 1.3 + random(), jetzt + 0.4 end
	end
end
-- Der Spieler wurde getroffen (Meldung „schaden“): War es ein Zombie neben ihm, klingt es nass und hart
function K.gebissen(e: any)
	local o = ohr()
	if not K.an or not o or typeof(e.von) ~= "Vector3" then return end
	local jetzt = os.clock()
	local w = naechster(e.von, 6)
	if not w or w.boss or (e.von - o).Magnitude > 16 or jetzt < bissAb then return end
	bissAb = jetzt + 0.25
	local hin = e.von - o
	local p = o + (if hin.Magnitude > 0.1 then hin.Unit * 2 else V(0, -1, 0))
	spielen("biss", p)
	spielen("hieb", p)
end

-- ---------- Einstiege (ZmEinbruch.luau) ----------
local amWerk: { [number]: Stimme } = {}
-- Einer arbeitet am Einstieg: Hämmern, Poltern, Scharren, dazu seine Stimme aus dem Loch
function K.klopfen(nr: number, art: string, ort: Vector3, offen: boolean)
	ausklingen(amWerk[nr])
	-- liegen die Bretter oder Steine schon am Boden, ist nichts mehr da, woran er hämmern könnte
	if offen and (art == "fenster" or art == "haufen") then amWerk[nr] = nil :: any else amWerk[nr] = spielen("klopfen_" .. art, ort) :: Stimme end
	if art == "schacht" or art == "gully" then spielen("rohr", ort) else spielen("kratzen", ort, nil, 1.3) end
end
function K.bruch(nr: number, art: string, ort: Vector3, offen: boolean)
	ausklingen(amWerk[nr])
	amWerk[nr] = nil :: any
	if not offen then spielen("bruch_" .. art, ort) end
end

-- ---------- Schritte (Ton.luau zählt den Weg, Regung.luau die Tritte des Kolosses) ----------
local trittAb = 0
function K.schritt(figur: Model, ort: Vector3, tempo: number)
	local w = wesen[figur]
	local jetzt = os.clock()
	if not w or w.art == "3" or w.boss or jetzt < trittAb then return end
	local name = if w.art == "2" then "schritt2" else "schritt1"
	if zahl(0, "schritt1") + zahl(0, "schritt2") >= K.TRITTE[stufe()] then return end
	if spielen(name, ort, nil, if tempo < 11 then 0.8 else 1.15, w.stimme) then trittAb = jetzt + 0.09 end
end
function K.stampfen(figur: Model, ort: Vector3, nah: number)
	local w = wesen[figur]
	if w and not w.boss then spielen("stampf", ort, nil, 0.5 + 0.7 * nah) end
end

-- ---------- Welle und Gebäude ----------
-- ein Ort ringsum: weit draußen in irgendeiner Richtung
local function ringsum(von: number, bis: number): Vector3
	local w, r = random() * 2 * math.pi, von + random() * (bis - von)
	return (ohr() or Vector3.zero) + V(math.sin(w) * r, 2 + random() * 8, math.cos(w) * r)
end
function K.chor()
	local viele = if stufe() == 1 then 2 else 4
	spielen("chorschlag", ringsum(60, 90))
	for i = 1, viele do
		os.spaeter(0.3 + (i - 1) * 0.85 + random() * 0.4, function() spielen("chor", ringsum(70, 130), nil, 0.8 + random() * 0.4) end)
	end
end
local gruselAb, gruselZuletzt = 0, ""
local spuk: { string } = {} -- auch hier ein gemischter Stapel: Jede Sorte kommt dran, bevor eine wiederkommt
local GRUSEL = { "fern", "knarren", "droehnen", "kratzen", "fluestern", "knarren", "fern", "klopfen" }
-- Irgendwo im Haus: ein Schrei, Balken, ein Dröhnen, Krallen an einem Einstieg in der Nähe
function K.grusel()
	if #spuk == 0 then for i, name in GRUSEL do table.insert(spuk, random(i), name) end end
	local was = table.remove(spuk, if spuk[#spuk] == gruselZuletzt then 1 else #spuk) :: string
	gruselZuletzt = was
	local o = ohr()
	if not o then return end
	if was == "kratzen" or was == "klopfen" then
		-- an einem Einstieg, den man noch hört, aber nicht direkt vor der Nase
		local wahl = {}
		for _, e in ZK.EINSTIEGE do
			local d = (V(e.pos.X, e.pos.Y, e.pos.Z) - o).Magnitude
			if d > 14 and d < 60 then table.insert(wahl, e) end
		end
		if #wahl > 0 then
			local e: any = wahl[random(#wahl)]
			spielen(if was == "kratzen" then was else "klopfen_" .. e.art, e.pos + V(0, 2, 0), nil, 0.6)
			return
		end
		was = "knarren"
	end
	if was == "fluestern" then spielen(was, ringsum(10, 22)) elseif was == "knarren" then spielen(was, ringsum(20, 45)) else spielen(was, ringsum(50, 85)) end
end

-- ---------- Zwanzigmal je Sekunde ----------
local echtAb, letzter, suchAb, sortAb, sehAb = 0, 0, 0, 0, 0
local strahl = RaycastParams.new()
strahl.FilterType = Enum.RaycastFilterType.Include
local function naeher(a: Wesen, b: Wesen): boolean return a.d < b.d end

-- Wer ist als Nächster mit Stöhnen dran? Die Nächsten zuerst, und je näher, desto kürzer seine Pause
local function stoehnen(jetzt: number)
	if jetzt < murrAb or zahl(2) >= K.STOEHNEN[stufe()] then return end
	for _, w in reihe do
		if w.d > K.HOERT and not w.boss then
			if w.d > 170 then break end
			continue
		end
		if w.tot or jetzt < w.laut or w.hum.Health <= 0 then continue end
		local boese = not w.boss and (w.d < K.NAH or (w.gesehen and w.d < 32 and random() < 0.45))
		if boese and random() < 0.1 and schreien(w, jetzt) then return end
		local v = spielen(seiner(if boese then "knurren" else "murren", w), w.ort, w, if w.d < 9 then 1.2 else 1)
		murrAb = jetzt + K.LUFT[stufe()] * (0.7 + random() * 0.6)
		local fern = clamp(w.d / K.HOERT, 0, 1)
		w.laut = (if v then v.bis else jetzt) + (if w.boss then 4 + random() * 5 else (0.4 + 7 * fern) * (0.6 + random() * 0.8))
		return
	end
end
-- Hat ihn einer entdeckt? Ein Strahl je Runde, keine Wand dazwischen
local function entdecken(jetzt: number, o: Vector3)
	if jetzt < sehAb then return end
	sehAb = jetzt + 0.12
	for _, w in reihe do
		if w.d > K.SIEHT then return end
		if w.gesehen or w.tot or w.boss or jetzt < w.blickAb then continue end
		w.blickAb = jetzt + 0.5
		local karte = Leistung.karte()
		if karte then strahl.FilterDescendantsInstances = { karte } end
		if karte and Leistung.mauer(w.ort + V(0, 1.5, 0), o - w.ort - V(0, 1.5, 0), strahl) then return end
		w.gesehen = true
		if not schreien(w, jetzt) then w.laut = min(w.laut, jetzt + 0.3) end
		return
	end
end
-- Atmen im Nacken: der Nächste, den man nicht sieht
local function imNacken(jetzt: number, o: Vector3)
	if jetzt < nackenAb then return end
	local cam = workspace.CurrentCamera
	if not cam then return end
	local blick = cam.CFrame.LookVector
	for _, w in reihe do
		if w.d > K.RUECKEN then return end
		if w.tot or w.boss or w.hum.Health <= 0 then continue end
		local hin = w.ort - o
		if blick.X * hin.X + blick.Z * hin.Z < -0.2 * w.d then
			local v = spielen("nacken", w.ort, w, 0.75 + 0.5 * (1 - w.d / K.RUECKEN))
			nackenAb = if v then v.bis + 0.15 + random() * 0.6 else jetzt + 0.3
			return
		end
	end
end
-- Schüsse, „Kling“ und Warnungen gehen vor: Solange sie klingen, rücken die Zombies einen Schritt zurück
-- (echt: die wirkliche Uhr. Ton.luau kennt die Spieluhr nicht, und nach einer Pause gehen beide auseinander)
local function ducken(dt: number, echt: number)
	local g = gruppe
	if not g then return end
	local ziel = K.LAUT * (if echt - Ton.zeichenAb < 0.35 then K.DUCKEN elseif echt - Ton.schussAb < 0.3 then K.LEISER else 1)
	local ist = g.Volume
	if math.abs(ist - ziel) > 0.005 then g.Volume = if ziel < ist then max(ziel, ist - dt * 5) else min(ziel, ist + dt * 1.2) end
end

function K.takt()
	local echt = os.echt()
	if echt < echtAb then return end
	local dt = clamp(echt - letzter, 0.01, 0.2)
	letzter, echtAb = echt, echt + 0.05
	if not K.an then return end
	if Uhr.steht ~= haelt then
		haelt = Uhr.steht
		for _, v in stimmen do if haelt then v.ton:Pause() else v.ton:Resume() end end
	end
	local o = ohr()
	if haelt or not o then return end
	local jetzt = os.clock()
	if jetzt >= suchAb then
		suchAb, sortAb = jetzt + 0.4, 0
		for _, x in effekte do if x.Enabled ~= (stufe() > 1) then x.Enabled = stufe() > 1 end end
		suchen(jetzt)
	end
	for i = #reihe, 1, -1 do
		local w = reihe[i]
		if not w.wurzel.Parent then
			table.remove(reihe, i) -- eben verschwunden: kein Laut mehr von ihm
			continue
		end
		w.ort = w.wurzel.Position
		w.d = (w.ort - o).Magnitude
	end
	if jetzt >= sortAb then
		sortAb = jetzt + 0.25
		table.sort(reihe, naeher)
	end
	-- Stimmen nachführen: Sie wandern mit ihrem Zombie, wer fertig ist, macht Platz
	for i = #stimmen, 1, -1 do
		local v = stimmen[i]
		if v.weg then
			v.ton.Volume = max(0, v.ton.Volume - dt * 7)
			if v.ton.Volume <= 0.02 then frei(i) end
		elseif jetzt >= v.bis then
			frei(i)
		elseif v.wesen then
			v.ort = v.wesen.ort;
			(v.ton.Parent :: Attachment).Position = v.ort
		end
	end
	ducken(dt, echt)
	if not K.bereit then return end
	-- Hiebe: Der Server zählt „Schlag“ hoch
	for _, w in reihe do
		local s = w.figur:GetAttribute("Schlag")
		if s == w.schlag then continue end
		w.schlag = s
		if w.boss or w.tot or w.d > 70 or jetzt < hiebAb then continue end
		hiebAb = jetzt + 0.2
		if spielen(seiner("angriff", w), w.ort, w) then w.laut = max(w.laut, jetzt + 1.2) end
	end
	entdecken(jetzt, o)
	imNacken(jetzt, o)
	stoehnen(jetzt)
	if jetzt >= gruselAb then
		if gruselAb > 0 then K.grusel() end
		gruselAb = jetzt + zwischen(K.GRUSEL[stufe()])
	end
end

-- ---------- Anfang und Ende ----------
-- Die Gruppe hängt in „Kampf“: Der Nachhall der Karte gilt also auch hier. Stimmen laufen zusätzlich durch Verzerrer und Regler (viel Bauch, wenig Höhen)
local function aufbauen()
	local g = Instance.new("SoundGroup")
	g.Name, g.Volume = "Zombies", K.LAUT
	local k = Instance.new("SoundGroup")
	k.Name, k.Volume = "Kehlen", 0.9
	local v = Instance.new("DistortionSoundEffect")
	v.Level = 0.32
	v.Parent = k
	local e = Instance.new("EqualizerSoundEffect")
	e.LowGain, e.MidGain, e.HighGain = 4, 0, -6
	e.Parent = k
	effekte = { v, e }
	k.Parent = g
	g.Parent = Ton.kampf
	gruppe, kehle = g, k
end
function K.abbauen()
	for i = #stimmen, 1, -1 do frei(i) end
	for id, l in kopien do
		for _, s in l do
			local punkt = s.Parent
			s:Destroy()
			if punkt then punkt:Destroy() end
		end
		kopien[id] = nil
	end
	table.clear(wesen)
	table.clear(reihe)
	table.clear(amWerk)
	if gruppe then gruppe:Destroy() end
	effekte = {}
	gruppe, kehle, haelt = nil, nil, false
	Ton.zm = nil
end

-- Das Wichtigste zuerst: Stimmen und Treffer, dann der Rest
local ZUERST = { murren = true, knurren = true, angriff = true, schrei = true, tod = true, fleisch = true, kopf = true, biss = true, hieb = true }
local laedt = false
function K.laden()
	if laedt then return end
	laedt = true
	local dran: { number }, danach: { number } = {}, {}
	for name, e in K.LAUTE do
		for i = 1, min(#e, K.JE[stufe()]) do table.insert(if ZUERST[(string.gsub(name, "%d$", ""))] then dran else danach, e[i][1]) end
	end
	task.spawn(function()
		for versuch = 1, 3 do -- schlechtes Netz: noch zweimal versuchen
			local fehlt = Ton.vorladen(dran)
			if fehlt < #dran / 2 then
				K.bereit = true
				if K.an then Ton.zm = K end
			end
			fehlt += Ton.vorladen(danach)
			if fehlt == 0 or versuch == 3 then break end
			task.wait(15)
		end
		laedt = false
	end)
end

local runde = 0
function K.stand(s: any)
	if type(s) ~= "table" then return end
	local an = s.modus == "zm" and s.phase == "spiel"
	if an ~= K.an then
		K.an = an
		if an then
			runde, gruselAb, suchAb = tonumber(s.runde) or 0, 0, 0
			aufbauen()
			K.laden()
			if K.bereit then Ton.zm = K end
		else
			K.abbauen()
		end
	end
	if not an then return end
	local r = tonumber(s.runde) or 0
	if r > runde then K.chor() end
	runde = r
end

function K.start()
	Netz.holen("Stand").OnClientEvent:Connect(K.stand)
	Netz.holen("Effekt").OnClientEvent:Connect(function(art: string, e: any)
		if not K.an or type(e) ~= "table" then return end
		if art == "treffer" then
			K.getroffen(e)
		elseif art == "schaden" then
			K.gebissen(e)
		elseif art == "zmZuend" and typeof(e.pos) == "Vector3" then
			spielen("schrei4", e.pos + V(0, 2, 0), nil, 1.1, 1.05) -- der Zünder heult auf, bevor er platzt
		end
	end)
	RunService:BindToRenderStep("BlechduellZmklang", Enum.RenderPriority.Last.Value, K.takt)
end

return K
