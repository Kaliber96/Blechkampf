--!strict
-- Wie ein Bot spielt: macht aus einem Spielstil (Lernen.stil) Handgriffe wie bei einem Menschen. Kampf.luau fragt hier an vielen Stellen nach;
-- ein Bot ohne Stil (k.weise = nil, nur in Prüfungen) handelt genau wie vor den lernenden Bots.
-- Wie STARK er ist, bestimmt weiter Kampf.botWerte: Ein Stil verteilt das nur anders. Er schießt im Schnitt gleich oft (Feuerstöße statt Gleichtakt),
-- streut im Schnitt gleich weit (die Hand wandert, statt jede Kugel neu zu würfeln) und reagiert im Schnitt gleich schnell.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local Karten = require(script.Parent.Karten)
local Lernen = require(script.Parent.Lernen)
local RS = game:GetService("ReplicatedStorage")
local D: any = require(RS.Shared.Daten)

local W = {}

-- ===== ALLE ZAHLEN =====
W.ZAHLEN = {
	-- Grenzen der Stärke: nie besser als „meister“ (Kampf.MEISTER), nie langsamer als 1,2 s
	REAKT_MIN = 0.12, REAKT_MAX = 1.2, ZIEL_MIN = 0.03,
	-- Wessen Hand wandert, der trifft mal gar nicht und mal mehrmals hintereinander. Das hilft dem Schwächeren: Ohne Ausgleich gewannen Bots der Stufe „normal“ gegen
	-- gleich gute Menschen 43 statt 31 von 100 Gefechten (gemessen in der Nachbildung). Darum zielen sie ein wenig ungenauer, je schwächer, desto mehr
	AUSGLEICH = 0.9, AUSGLEICH_MAX = 0.13, -- mal (Zielfehler - 0,06), aber nie um mehr: Sonst träfen gerade die Bots für Anfänger fast nichts mehr
	-- Der Stil soll kaum mitbestimmen, wie stark ein Bot ist: Seine Zielgenauigkeit weicht höchstens so weit vom Mittel ab. Wer sich früh zurückzieht, schießt
	-- seltener und zielt dafür etwas genauer (je Zehntel Leben über 0,35 um 4 %)
	ZIEL_VON = 0.85, ZIEL_BIS = 1.12, VORSICHT = 0.4,
	MERKT = 0.4, -- diesen Teil seiner Reaktionszeit läuft er weiter wie eben und dreht sich noch nicht um
	ZOEGERN = 0.12, ZOEGERN_SEK = 0.3, -- so oft zögert er vor dem ersten Schuss, und höchstens so lange
	-- Hand: schwingt um das Ziel wie ein gedämpftes Pendel
	QUER = 0.92, HAND = 9, DAEMPFUNG = 0.45, HAND_WEIT = 2.2, HAND_SCHRITT = 0.03,
	SCHAUT = math.cos(math.rad(32)), -- erst wenn er so genau hinschaut, schießt er
	DREHEN = 2.2, DREHEN_MIN = 260, DREHEN_MAX = 900, -- Grad je Sekunde: so schnell dreht er höchstens (Merkmal „drehen“ ist das Mittel, darum mal 2,2)
	SPRUNG = 0.9, -- Sekunden von einem Sprung bis zum nächsten
	SEITE = 1.5, -- Deckung, Nachlaufen und Wände schlucken ein Drittel der Seitwechsel, darum so viel mal öfter
	DUCKEN = 0.6, -- der Rest kommt vom Hocken und Rutschen in der Deckung
	RENNEN = 1.7, -- im Gefecht schießt er die halbe Zeit und kann dann nicht rennen, darum in der übrigen so viel mal öfter
	UMSEHEN = 0.55, -- beim Rasten schaut er hin und wieder zurück: Das zählt doppelt
	STOSS_AB = 2.5, -- Waffen mit weniger Schuss je Sekunde kennen keine Feuerstöße
	BILD = 0.125, -- ein Denkschritt: schneller hintereinander kann er nicht schießen
	STEHEN_WEIT = 0.9, -- im Stehen schießt er bis zu diesem Teil der Reichweite
	RAST_MAX = 5, LAUFZEIT = 5, -- Rast an einem Wegpunkt höchstens so lange; so lange läuft er im Mittel zwischen zweien
	LADEN = 2.6, -- „laden“ ist der mittlere Rest im Magazin: Er lädt nach, sobald weniger als das 2,6-fache davon drin ist
	SPART = 0.2, -- unter diesem Rest geht er zum Nachladen in Deckung (so oft, wie es sein Stil vorgibt), statt bis zur letzten Kugel zu schießen
	SPART_SEK = 2, -- so lange höchstens: Findet er bis dahin keine Ruhe zum Laden, schießt er den Rest leer (sonst lief er mehr als 10 s vor dem Gegner her, ohne sich zu wehren)
	VERGISST = 0.2, VERGISST_SEK = 2.5, -- so oft lädt er nach einem Gefecht erst so viel später nach
	WEGE = 0.75, WEG_WEIT = 65, -- so oft nimmt er beim Streifen einen Ort, an dem Menschen laufen (wenn genug gelernt ist, siehe Lernen.wegAnteil), und so weit weg höchstens
	UMWEG = 0.15, UMWEG_AB = 45, -- so oft macht er auf langen Strecken einen Bogen
	SCHLENKER = 0.2, -- so weit (Bogenmaß) pendelt sein Lauf im freien Feld um die gerade Linie
}
local Z = W.ZAHLEN
local ART: { [string]: string } = { pistol = "abstandNah", smg = "abstandNah", shotgun = "abstandNah", deagle = "abstandWeit", sniper = "abstandWeit", jagd = "abstandWeit" } -- wie in Lernen.luau

local function zufall(von: number, bis: number): number
	return von + (bis - von) * math.random()
end
local function glocke(): number -- Mittel 0, Streuung 1, höchstens 3
	return (math.random() + math.random() + math.random() - 1.5) * 2
end
-- Kommt etwas so oft je Minute vor: Ist es in den letzten dt Sekunden so weit?
local function faellig(jeMinute: number, dt: number): boolean
	return math.random() < jeMinute / 60 * dt
end

-- Einem Bot seine Spielweise geben, einmal beim Entstehen. koennen = Mittel der Menschen im Match (0 bis 3); stil: nur für Prüfungen
function W.geben(k: any, koennen: number, stil: any?)
	local s = stil or Lernen.stil(Lernen.gruppe(koennen))
	k.stil = s
	local vorsicht = 1 - Z.VORSICHT * math.max(0, s.werte.rueckzug - 0.35)
	k.weise = { s = s.werte, t = 0, dt = 0, werte = {}, reakt = Lernen.verhaeltnis(s, "reaktion"),
		ziel = math.clamp(Lernen.verhaeltnis(s, "zielRuhig"), Z.ZIEL_VON, Z.ZIEL_BIS) * vorsicht, erst = math.clamp(Lernen.verhaeltnis(s, "zielErst"), Z.ZIEL_VON, Z.ZIEL_BIS) * vorsicht }
	W.neu(k)
end

-- Neues Leben
function W.neu(k: any)
	local w = k.weise
	if not w then return end
	w.u, w.du, w.v, w.dv = glocke() * 0.5, 0, glocke() * 0.5, 0
	w.stoss, w.takt, w.merktBis, w.stehBis, w.duckBis, w.sprungAb = 0, 0, 0, 0, 0, 0
	w.lauf, w.rastBis, w.rastAb, w.frisch, w.schauBis, w.schauWinkel, w.ladenAb, w.danach, w.spart = nil, nil, 0, true, 0, 0, nil, nil, nil
	w.rennt, w.phase = true, math.random() * 6
	w.eilt, w.eiltBis = false, 0
end
function W.drehtempo(k: any): number -- Bogenmaß je Sekunde
	return math.rad(math.clamp(k.weise.s.drehen * Z.DREHEN, Z.DREHEN_MIN, Z.DREHEN_MAX))
end

-- Einmal je Denkschritt: Zeit und Hand laufen weiter
function W.schritt(k: any, jetzt: number)
	local w = k.weise
	local dt = math.clamp(jetzt - w.t, 0, 0.3)
	w.t, w.dt = jetzt, dt
	local h = Z.HAND_SCHRITT
	local stoss = math.sqrt(4 * Z.DAEMPFUNG * Z.HAND ^ 3 * h) -- so bleibt die Streuung auf Dauer 1
	for _ = 1, math.round(dt / h) do
		w.du += (-Z.HAND ^ 2 * w.u - 2 * Z.DAEMPFUNG * Z.HAND * w.du) * h + stoss * glocke()
		w.u = math.clamp(w.u + w.du * h, -Z.HAND_WEIT, Z.HAND_WEIT)
		w.dv += (-Z.HAND ^ 2 * w.v - 2 * Z.DAEMPFUNG * Z.HAND * w.dv) * h + stoss * glocke()
		w.v = math.clamp(w.v + w.dv * h, -Z.HAND_WEIT, Z.HAND_WEIT)
	end
end

-- Werte aus Kampf.botWerte, nach seinem Stil verteilt. Die Tabellen dort gibt es nur 31-mal, darum je Bot einmal gerechnet
function W.werte(k: any, st: any): any
	local w = k.weise
	local e = w.werte[st]
	if not e then
		e = table.clone(st)
		e.react = math.clamp(st.react * w.reakt, Z.REAKT_MIN, Z.REAKT_MAX)
		e.err = math.max(Z.ZIEL_MIN, st.err * w.ziel * (1 + math.min(Z.AUSGLEICH_MAX, Z.AUSGLEICH * math.max(0, st.err - 0.06))))
		e.anfang = math.max(0.3, 0.9 * w.erst / w.ziel) -- so viel ungenauer am Anfang eines Kampfes (ohne Stil 0,9)
		w.werte[st] = e
	end
	return e
end

-- ---------- Zielen ----------
local function winkelZu(k: any, flach: Vector3): number -- wie weit muss er sich drehen, mit Vorzeichen
	local b = k.wurzel.CFrame.LookVector
	return math.atan2(b.X * flach.Z - b.Z * flach.X, b.X * flach.X + b.Z * flach.Z)
end
-- Ein neuer Gegner. wieder = eben erst aus den Augen verloren. Antwort: so viel später fällt der erste Schuss (er zögert)
function W.entdeckt(k: any, flach: Vector3, st: any, wieder: boolean, jetzt: number): number
	local w = k.weise
	local dreh = winkelZu(k, flach)
	-- Die Hand schwingt über das Ziel hinaus, in die Richtung, in die er sich dreht: je weiter die Drehung, desto mehr
	if math.abs(dreh) > 0.1 then
		w.u, w.du = (if dreh > 0 then 1 else -1) * math.min(Z.HAND_WEIT, 0.7 + math.abs(dreh)), 0
	end
	w.stoss, w.rastBis = 0, nil
	w.merktBis = if wieder or jetzt - (k.letzterSchaden or -9) < 0.5 then 0 else jetzt + st.react * Z.MERKT * zufall(0.6, 1.4)
	return if not wieder and math.random() < Z.ZOEGERN then math.random() * Z.ZOEGERN_SEK else 0
end
-- Wo ist die Hand gerade, quer und in der Höhe (-1 bis 1)? Gleichmäßig verteilt wie die gewürfelte Streuung der Bots ohne Stil: Eine Glockenkurve träfe
-- bei gleicher Streuung bis zu doppelt so oft
local function gleichmaessig(x: number): number
	return (if x < 0 then -1 else 1) * math.sqrt(1 - math.exp(-2 / math.pi * x * x))
end
function W.hand(k: any): (number, number)
	return gleichmaessig(k.weise.u) * Z.QUER, gleichmaessig(k.weise.v)
end
-- Wohin er schaut, wenn er auf diese Richtung zielt: dorthin, wo seine Hand gerade ist. fehler = Zielfehler im Bogenmaß
function W.blick(k: any, flach: Vector3, fehler: number): Vector3
	local a = W.hand(k) * fehler
	local c, s = math.cos(a), math.sin(a)
	return Vector3.new(flach.X * c - flach.Z * s, 0, flach.X * s + flach.Z * c)
end
function W.schautHin(k: any, flach: Vector3): boolean
	local b = k.wurzel.CFrame.LookVector
	return b.X * flach.X + b.Z * flach.Z >= Z.SCHAUT * math.sqrt((b.X * b.X + b.Z * b.Z) * (flach.X * flach.X + flach.Z * flach.Z))
end

-- ---------- Feuerstöße ----------
-- Nach einem Schuss: Zeit bis zum nächsten. kurz = Takt der Waffe, lang = so lange wartet ein Bot dieser Stärke im Schnitt. Im Schnitt bleibt es dabei
function W.takt(k: any, kurz: number, lang: number, pausiert: boolean): number
	local w = k.weise
	if 1 / kurz < Z.STOSS_AB then return math.max(kurz, lang * zufall(0.85, 1.15)) end
	if w.stoss <= 0 or pausiert then
		w.zahl = math.max(1, math.round(w.s.stoss / kurz * zufall(0.5, 1.5)))
		w.stoss = if pausiert then math.random(1, w.zahl) else w.zahl -- der erste Stoß ist angebrochen: Sonst träfe er am Anfang öfter als ein Bot im Gleichtakt
	end
	w.stoss -= 1
	local eng = math.clamp(lang - w.s.pause / w.zahl, math.min(lang, math.max(kurz, Z.BILD)), math.max(lang, kurz))
	if eng > kurz * 1.5 + 0.1 then eng = math.min(lang, kurz * 1.5 + 0.1) end
	return if w.stoss > 0 then eng else eng + w.zahl * (lang - eng)
end

-- ---------- Laufen im Gefecht ----------
function W.abstand(k: any): number
	local s = k.weise.s[ART[D.WAFFEN[k.wi].m] or "abstandMittel"]
	return math.clamp(s, 6, math.max(10, k.werte.reichweite * 0.7))
end
-- Seitwechsel: so lange läuft er jetzt zu dieser Seite. Mal kurz, mal lang, wie es sein Stil vorgibt
function W.seite(k: any, jetzt: number): number
	local w = k.weise
	local mittel = 1 / math.clamp(w.s.seitwechsel * Z.SEITE, 0.2, 2.5)
	local dauer = math.clamp(mittel * (1 + glocke() * w.s.seitUnruhe), mittel * 0.25, mittel * 3)
	-- Wer beim Schießen langsam ist, bleibt vorher ein Stück stehen
	local steht = math.clamp(1 - w.s.schussTempo, 0, 0.9)
	w.stehBis = if steht > 0.03 then jetzt + dauer * math.min(1, steht * zufall(0.5, 1.5)) else 0
	return dauer
end
-- Rennt er im Gefecht, wenn er gerade nicht schießen kann? Entschieden wird alle paar Augenblicke neu
function W.eilt(k: any, jetzt: number): boolean
	local w = k.weise
	if jetzt >= w.eiltBis then
		w.eiltBis = jetzt + zufall(0.5, 1.3)
		w.eilt = math.random() < w.s.rennen * Z.RENNEN
	end
	return w.eilt
end
function W.springt(k: any, jetzt: number): boolean
	local w = k.weise
	local n = w.s.spruenge
	if jetzt < w.sprungAb or not faellig(n / (1 - n * Z.SPRUNG / 60), w.dt) then return false end -- in der Luft kann er nicht springen, darum danach etwas öfter
	w.sprungAb = jetzt + Z.SPRUNG
	return true
end
-- duckt er sich gerade? frei: Sieht er den Gegner auch von dort unten?
function W.duckt(k: any, jetzt: number, frei: () -> boolean): boolean
	local w = k.weise
	if jetzt < w.duckBis then return true end
	if not faellig(w.s.ducken * Z.DUCKEN, w.dt) or not frei() then return false end
	w.duckBis = jetzt + zufall(0.35, 0.9)
	return true
end
-- Rutscht er in die Deckung? Wer sich selten duckt, rutscht auch selten
function W.rutscht(k: any): boolean
	return math.random() < k.weise.s.ducken / 16
end
-- Rückzug: ab diesem Anteil Leben, so lange, und so lange danach nicht wieder
function W.rueckzug(k: any): (number, number, number)
	local s = k.weise.s
	return math.clamp(s.rueckzug, 0.08, 0.7), 1.2 + 2 * s.deckung * math.random(), 13 - 8 * s.deckung
end

-- Fast leer, Gegner in Sicht: Hebt er den Rest auf und lädt erst in Deckung? Entschieden wird einmal je Magazin
function W.spart(k: any): boolean
	local w = k.weise
	if k.ladenBis > 0 or k.ammo > k.werte.mag * Z.SPART or k.werte.mag < 5 then
		w.spart = nil
	elseif w.spart == nil then
		w.spart = math.random() < w.s.ladenDeckung
		w.spartBis = os.clock() + Z.SPART_SEK
	elseif w.spart and os.clock() > w.spartBis then
		w.spart = false
	end
	return w.spart == true
end

-- ---------- Ohne Gegner ----------
-- Nachladen, wenn niemand zu sehen ist: je nach Stil schon bei halb vollem Magazin, und manchmal vergisst er es erst
function W.laedt(k: any, jetzt: number): boolean
	local w = k.weise
	if k.ammo >= k.werte.mag * math.clamp(w.s.laden * Z.LADEN, 0.05, 0.95) then
		w.ladenAb = nil
		return false
	end
	if not w.ladenAb then w.ladenAb = jetzt + (if math.random() < Z.VERGISST then Z.VERGISST_SEK else zufall(0.1, 0.6)) end
	if jetzt < w.ladenAb then return false end
	w.ladenAb = nil
	return true
end
-- Am Wegpunkt angekommen: bleibt er noch stehen? knall = Zeitpunkt des letzten Knalls, den er hört
function W.rastet(k: any, jetzt: number, knall: number): boolean
	local w = k.weise
	if w.frisch then
		w.frisch = false
		return false
	end
	if not w.rastBis then
		local s = w.s.stehen
		w.rastAb = jetzt
		w.rastBis = jetzt + math.min(Z.RAST_MAX, s / (1 - s) * Z.LAUFZEIT * zufall(0, 2))
	end
	if jetzt < w.rastBis and knall < w.rastAb then return true end
	w.rastBis = nil
	return false
end
-- Blickrichtung ohne Gegner: meist nach vorn, ab und zu zur Seite oder über die Schulter
function W.umsehen(k: any, vorn: Vector3, jetzt: number): Vector3
	local w = k.weise
	if jetzt >= w.schauBis then
		if jetzt < w.schauBis + 0.5 or not faellig(w.s.umsehen * Z.UMSEHEN, w.dt) then return vorn end
		w.schauBis = jetzt + zufall(0.45, 0.95)
		w.schauWinkel = (if math.random() < 0.5 then 1 else -1) * zufall(1, 2.4)
	end
	local c, s = math.cos(w.schauWinkel), math.sin(w.schauWinkel)
	return Vector3.new(vorn.X * c - vorn.Z * s, 0, vorn.X * s + vorn.Z * c)
end
-- Niemand läuft schnurgerade: im freien Feld ein leichter Bogen hin und her
function W.schlenker(k: any, flach: Vector3, jetzt: number): Vector3
	if flach.Magnitude < 12 then return flach end
	local a = Z.SCHLENKER * math.sin(jetzt * 1.3 + k.weise.phase)
	local c, s = math.cos(a), math.sin(a)
	local r = Vector3.new(flach.X * c - flach.Z * s, 0, flach.X * s + flach.Z * c)
	local hier: Vector3 = k.wurzel.Position
	return if Karten.geradeFrei(hier, hier + r.Unit * 7) then r else flach
end

local function moeglich(ort: Vector3?): Vector3?
	local e = ort and Karten.endpunkt(ort)
	return if ort and e and Karten.erreichbar(e.X, e.Z) then Vector3.new(e.X, ort.Y, e.Z) else nil
end
-- Wohin beim Streifen? Gern dorthin, wo Menschen laufen, und in ihrer Richtung. nil = nichts gelernt
function W.wegpunkt(k: any): Vector3?
	if math.random() >= Z.WEGE * Lernen.wegAnteil() then return nil end
	local hier: Vector3 = k.wurzel.Position
	local richtung = Lernen.wegRichtung(hier) or k.wurzel.CFrame.LookVector
	local best, wert = nil, -9
	for _ = 1, 3 do
		local o = moeglich(Lernen.wegZiel(hier, Z.WEG_WEIT))
		if not o then continue end
		local hin = Vector3.new(o.X - hier.X, 0, o.Z - hier.Z)
		if hin.Magnitude < 8 then continue end
		local v = hin.Unit:Dot(richtung) + hin.Magnitude / Z.WEG_WEIT * 0.5
		if v > wert then best, wert = o, v end
	end
	return best
end
-- Ein neues Laufziel: rennt er dorthin? Und manchmal erst ein Bogen zur Seite (das eigentliche Ziel kommt danach dran)
function W.aufbruch(k: any, ziel: Vector3): Vector3
	local w = k.weise
	w.rennt = math.random() < w.s.rennen * 1.5
	if w.danach then
		w.danach = nil
		return ziel
	end
	local hier: Vector3 = k.wurzel.Position
	local hin = Vector3.new(ziel.X - hier.X, 0, ziel.Z - hier.Z)
	if hin.Magnitude < Z.UMWEG_AB or math.random() >= Z.UMWEG then return ziel end
	local quer = Vector3.new(-hin.Z, 0, hin.X).Unit * zufall(10, 22) * (if math.random() < 0.5 then 1 else -1)
	local bogen = moeglich(hier + hin * zufall(0.35, 0.6) + quer)
	if not bogen then return ziel end
	w.danach = ziel
	return bogen
end

return W
