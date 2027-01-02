--!strict
-- Ziele und Vorschau für den Fortschritt: Was gibt es als Nächstes, was fehlt noch, was liegt bereit – und die Chancen der Kisten.
-- Reine Rechnung ohne Roblox-Befehle (geprüft in tests/regeln.test.luau). Alle Zahlen kommen aus denselben Tabellen und Regeln,
-- mit denen der Server abrechnet und würfelt; gutgeschrieben wird hier nie etwas.
local D: any = require(script.Parent.Daten)
local R = require(script.Parent.Regeln)
local F = require(script.Parent.Fortschritt)
local Gesten = require(script.Parent.Gesten)
local FD: any = F.D
local MD: any = F.MD

local Z = {}
Z.FOLGE = { "c", "u", "r", "e", "l" }
Z.RANG = { c = 1, u = 2, r = 3, e = 4, l = 5 } :: { [string]: number }

-- ---------- Kisten: Chancen in Prozent ----------
-- teil[Seltenheit] = Chance, dass ein Teil aus dieser Kiste diese Seltenheit hat (Summe 100, oder 0, wenn man schon alles hat).
-- Mit hat/hatHut gilt sie genau für diesen Spieler: Ist eine Seltenheit komplett gesammelt, rückt dieselbe Ersatz-Reihe nach wie in F.kiste.
export type Chancen = { teil: { [string]: number }, platz: number, plaetze: number, mindestens: number, sicher: string?, mythisch: boolean? }
function Z.chancen(art: string, hat: ((number) -> boolean)?, hatHut: ((number) -> boolean)?, hatZier: F.HatZier?): Chancen
	local W, T = FD.KISTEN_TEIL[art], FD.KISTEN[art]
	local grosse = art == "t" or art == "d" -- Titan-Kiste und Drachentruhe würfeln gleich
	local frei: { [string]: number } = {}
	for i0, s in D.SKINS do
		local i = i0 - 1
		if i > 0 and not s.bp and not (hat and hat(i)) then
			local ra = F.skinSelten(i)
			frei[ra] = (frei[ra] or 0) + 1
		end
	end
	for i, ra in MD.HUT_SELTEN do
		if MD.HUETE[i] and not (hatHut and hatHut(i)) then frei[ra] = (frei[ra] or 0) + 1 end
	end
	for _, x in if hatZier then F.ZIER_TEILE else {} do
		if not (hatZier :: any)(x.t, x.i) then frei[x.r] = (frei[x.r] or 0) + 1 end
	end
	-- Titan-Kiste und Drachentruhe: Das sichere legendäre Teil ist schon vergeben, wenn die übrigen Plätze gewürfelt werden
	local sicher: string? = if grosse and (frei.l or 0) > 0 then "l" else nil
	if sicher then frei.l -= 1 end
	local teil: { [string]: number } = { c = 0, u = 0, r = 0, e = 0, l = 0 }
	local alle = { "l", "e", "r", "u", "c" }
	local irgendeins = false
	for k0, ra in alle do
		local folge: { string } = {}
		if grosse then
			folge = { ra, "l", "e", "r" }
		else
			for i = k0, #alle do table.insert(folge, alle[i]) end
			for i = k0 - 1, 1, -1 do table.insert(folge, alle[i]) end
		end
		for _, rr in folge do
			if (frei[rr] or 0) > 0 then
				teil[rr] += W[ra]
				if W[ra] > 0 then irgendeins = true end
				break
			end
		end
	end
	-- Drachentruhe: eine mythische Aura ist sicher, solange noch eine fehlt (sonst gibt es den Ersatz aus F.DRACHE)
	local mythisch: boolean? = if art == "d" then #F.mythischFehlt(hatZier) > 0 else nil
	-- (sie steht in ihrer eigenen Zeile und zählt darum nicht zu „mindestens ein Teil“: Dort geht es um die fünf Seltenheiten darunter)
	local mindestens = if sicher then 100 elseif irgendeins then (1 - (1 - T.item) ^ T.drops) * 100 else 0
	return { teil = teil, platz = T.item * 100, plaetze = T.drops, mindestens = mindestens, sicher = sicher, mythisch = mythisch }
end
-- 12 → „12 %“, 0,5 → „0,5 %“
function Z.prozent(x: number): string
	local z = math.floor(x * 10 + 0.5) / 10
	local s = if z == math.floor(z) then string.format("%d", z) else string.format("%.1f", z)
	return (string.gsub(s, "%.", ",")) .. " %"
end

-- Aus der Zeile einer geöffneten Kiste („Skin „Panda““, „Hut „Krone““, „Aura „…““) wieder das Teil machen – für Bild und „Anlegen“
local nachText: { [string]: { t: string, i: number } }? = nil
function Z.teilAusText(text: any): { t: string, i: number }?
	if type(text) ~= "string" then return nil end
	local n = nachText
	if not n then
		n = {}
		for i0 in D.SKINS do (n :: any)[F.lohnText({ k = "i", t = "s", i = i0 - 1 })] = { t = "s", i = i0 - 1 } end
		for i in MD.HUETE do (n :: any)[F.lohnText({ k = "i", t = "h", i = i })] = { t = "h", i = i } end
		for _, l in { F.ZIER_TEILE, F.MYTHISCH } do
			for _, x in l do (n :: any)[F.lohnText({ k = "i", t = x.t, i = x.i })] = { t = x.t, i = x.i } end
		end
		for _, x in F.PASS_TEILE do (n :: any)[F.lohnText({ k = "i", t = x.t, i = x.i })] = { t = x.t, i = x.i } end
		nachText = n
	end
	return (n :: any)[text]
end

-- ---------- Im Match: Sofort-Punkte aus den Regeln der Abrechnung ----------
local function roh(st: any): number
	local s = 0
	for _, t in F.belohnung(st).teile do s += t[2] end
	return s
end
-- XP für den nächsten Abschuss, Kopfschuss, Rundensieg (bzw. überstandene Welle) – abgelesen an F.belohnung, damit nie zwei Zahlen gelten
function Z.sofort(modus: string, runde: number?, menschen: number?): { k: number, hs: number, r: number }
	local r, m = runde or 0, menschen
	return {
		k = roh({ modus = modus, menschen = m, k = 1 }) - roh({ modus = modus, menschen = m }),
		-- aus zwei Kopfschüssen gerechnet: Bei Zombies bringt erst jeder zweite 1 XP, da soll nicht jeder „+1“ versprechen
		hs = (roh({ modus = modus, menschen = m, k = 1, hs = 2 }) - roh({ modus = modus, menschen = m, k = 1 })) // 2,
		r = roh({ modus = modus, menschen = m, r = r + 1 }) - roh({ modus = modus, menschen = m, r = r }),
	}
end
-- XP für die Serie: Zuwachs, wenn die beste Serie von `vorher` auf `nachher` steigt
function Z.serie(modus: string, vorher: number, nachher: number): number
	return math.max(0, roh({ modus = modus, bs = nachher }) - roh({ modus = modus, bs = vorher }))
end
-- Zwischendurch, damit es im Match nie lange still ist: XP für je volle 100 Schaden und für jede volle Minute Einsatz (0, wo es nicht zählt)
function Z.schadenXp(modus: string): number
	if modus == "rk" or modus == "zm" then return 0 end -- dort hängt der Schaden an anderem (Mauern, Kern, Zahl der Zombies)
	return roh({ modus = modus, d = 100 }) - roh({ modus = modus })
end
function Z.einsatzXp(minute: number, modus: string?, menschen: number?): number
	local m = modus or "dm"
	return roh({ modus = m, menschen = menschen, k = 1, t = minute * 60 }) - roh({ modus = m, menschen = menschen, k = 1, t = (minute - 1) * 60 })
end
-- Zähler (kills, dmg …) hinter einer Aufgabe, gefunden über ihren Namen
function Z.aufgabeZaehler(name: any, woche: any): string?
	for _, q in (if woche then FD.WOCHEN else FD.TAGES) do
		if q.n == name then return q.k end
	end
	for _, q in (F :: any).KURZ or {} do -- Kurz-Aufgaben, falls es sie gibt
		if q.n == name then return q.k end
	end
	return nil
end

-- ---------- Was fehlt noch? ----------
local summen: { number }? = nil
-- XP, die man insgesamt für dieses Level braucht
function Z.xpFuer(lv: number): number
	local s = summen
	if not s then
		s = { 0 }
		for l = 1, R.MAXLEVEL - 1 do table.insert(s :: { number }, (s :: { number })[l] + R.xpBedarf(l)) end
		summen = s
	end
	return math.ceil((s :: { number })[math.clamp(lv, 1, R.MAXLEVEL)])
end
local function gesamt(p: any): number
	return tonumber(p.gesamt) or tonumber(p.level) or 1
end
Z.gesamt = gesamt

export type Neu = { art: string, n: string, lv: number, i: number, platz: string?, preis: number }
-- Alles, was zwischen zwei Gesamtleveln neu zu kaufen ist (von ausgeschlossen, bis eingeschlossen), Waffen zuerst
function Z.neuAb(von: number, bis: number): { Neu }
	local l: { Neu } = {}
	local function dazu(art: string, n: string, lv: any, i: number, preis: any, platz: string?)
		if type(lv) == "number" and lv > von and lv <= bis then table.insert(l, { art = art, n = n, lv = lv, i = i, preis = preis or 0, platz = platz }) end
	end
	for i, w in D.WAFFEN do
		if not w.gg then dazu("w", w.n, w.lv, i, w.p) end
	end
	for st0, v in D.WESTE do dazu("weste", v.n, v.lv, st0 - 1, v.p) end
	for st0, v in D.HELM do dazu("helm", v.n, v.lv, st0 - 1, v.p) end
	for _, platz in D.AUFSATZ_PLATZ do
		for st0, a in D.AUFSATZ[platz] do dazu("aufsatz", a.n, a.lv, st0 - 1, a.p, platz) end
	end
	return l
end
-- Nummer des kleinen Bildes für Aufsatz, Weste und Helm (PerkBild.TEILE); Waffen haben ihr eigenes
Z.MUENZEN, Z.GESCHENK, Z.ABZEICHEN = 70, 71, 72
function Z.bildNr(art: string, stufe: number, platz: string?): number
	return if art == "weste" then 50 + stufe elseif art == "helm" then 60 + stufe else (table.find(D.AUFSATZ_PLATZ, platz) or 0) * 10 + stufe
end
function Z.bild(x: Neu): { any }
	return if x.art == "w" then { "w", x.i } else { "p", Z.bildNr(x.art, x.i, x.platz) }
end
-- Hat dieser Spieler schon jeden Skin, den es geschenkt geben kann? Dann bringen die Fünfer-Level Juwelen (F.SKIN_ERSATZ)
function Z.alleSkins(p: any): boolean
	return type(p.skins) == "table" and F.geschenk(function(i: number) return p.skins[tostring(i)] == true end, 0) == nil
end
-- Dasselbe für die geschenkten Hüte (F.HUT_LEVEL)
function Z.alleHuete(p: any): boolean
	return type(p.huete) == "table" and F.geschenkHut(function(i: number) return p.huete[tostring(i)] == true end, 0) == nil
end
-- Coins dieses Levels, immer der volle Betrag – sonst schrumpft er von Match zu Match. Was beim nächsten Level davon schon als Vorschuss
-- geflossen ist (p.fl), steht dahinter: „546 Coins (180 schon da)“.
local function levelCoins(p: any, lv: number, c: number): string
	local da = if lv == (tonumber(p.level) or -1) + 1 then tonumber(p.fl) or 0 else 0
	return F.punkte(c) .. " Coins" .. (if da > 0 then " (" .. F.punkte(da) .. " schon da)" else "")
end
-- Neuer Rang genau auf diesem Level (Ränge hängen am Gesamtlevel)
function Z.rangBeiLevel(p: any, lv: number): string?
	local gl = (tonumber(p.pr) or 0) * 100 + lv
	for i, x in D.RAENGE do
		if i > 1 and x.l == gl then return x.n end
	end
	return nil
end
-- Was bringt dieses Level? (kurzer Text für „Noch 120 XP bis Level 8 – …“)
function Z.levelBringt(p: any, lv: number): string
	local neu = if (tonumber(p.pr) or 0) > 0 then {} else Z.neuAb(lv - 1, lv)
	if neu[1] then return "schaltet " .. neu[1].n .. " frei" end
	local l = F.levelLohn(lv, FD.ALLEIN)
	local voll = l.skin and Z.alleSkins(p)
	if l.b then return "bringt: " .. FD.KISTEN[l.b].n .. (if voll then " + " .. F.SKIN_ERSATZ .. " Juwelen" elseif l.skin then " + Skin" else "") end
	if voll then return "bringt " .. F.SKIN_ERSATZ .. " Juwelen" end
	local geste = if (tonumber(p.pr) or 0) == 0 then Gesten.beiLevel(lv) else nil
	if geste and not l.skin then return "bringt die Geste „" .. Gesten.LISTE[geste].n .. "“" end
	if l.hut then return if Z.alleHuete(p) then "bringt " .. F.SKIN_ERSATZ .. " Juwelen" else "schenkt dir einen Hut" end
	local rang = if l.skin then nil else Z.rangBeiLevel(p, lv)
	if rang then return "bringt den Rang „" .. rang .. "“" end
	return if l.skin then "schenkt dir einen Skin" else "bringt " .. levelCoins(p, lv, l.c)
end

-- Alles, was ein Level bringt, das Beste zuerst: Waffe, Rüstung, Aufsatz, Kiste, Skin, Coins (für die Level-Straße)
export type Preis = { art: string, n: string, i: number?, bild: { any }? }
function Z.levelPreise(p: any, lv: number): { Preis }
	local l: { Preis } = {}
	if (tonumber(p.pr) or 0) == 0 then
		for _, x in Z.neuAb(lv - 1, lv) do table.insert(l, { art = x.art, n = x.n, i = x.i, bild = Z.bild(x) }) end
		local geste = Gesten.beiLevel(lv)
		if geste then table.insert(l, { art = "geste", n = "Geste: " .. Gesten.LISTE[geste].n, bild = { "p", Gesten.BILD + geste } }) end
	end
	local lohn = F.levelLohn(lv, FD.ALLEIN)
	if lohn.b then table.insert(l, { art = "kiste", n = FD.KISTEN[lohn.b].n, bild = { "k", table.find(F.KISTEN_ARTEN, lohn.b) } }) end
	if lohn.skin then table.insert(l, { art = "skin", n = if Z.alleSkins(p) then F.SKIN_ERSATZ .. " Juwelen" else "Skin geschenkt", bild = { "p", Z.GESCHENK } }) end
	if lohn.hut then table.insert(l, { art = "hut", n = if Z.alleHuete(p) then F.SKIN_ERSATZ .. " Juwelen" else "Hut geschenkt", bild = { "p", Z.GESCHENK } }) end
	local rang = Z.rangBeiLevel(p, lv)
	if rang then table.insert(l, { art = "rang", n = "Rang: " .. rang, bild = { "p", Z.ABZEICHEN } }) end
	if lv == R.DAILY_LEVEL and (tonumber(p.pr) or 0) == 0 then table.insert(l, { art = "code", n = "Daily-Code", bild = { "p", Z.MUENZEN } }) end
	table.insert(l, { art = "coins", n = levelCoins(p, lv, lohn.c), bild = { "p", Z.MUENZEN } })
	return l
end

export type Ziel = { art: string, titel: string, text: string, anteil: number, i: number?, lv: number?, fehlt: number, jetzt: boolean?, zaehler: string?, bild: { any }? }
-- Nächste Freischaltung: Waffe, Aufsatz, Rüstung – sind alle offen, das Prestige
function Z.freischaltung(p: any): Ziel?
	local gl = gesamt(p)
	local xp = tonumber(p.xp) or 0
	if p.prestigeGeht then
		return { art = "prestige", titel = "Prestige " .. tostring((p.pr or 0) + 1), text = "Bereit! Starten unter „Mehr: Profil“", anteil = 1, fehlt = 0, jetzt = true }
	end
	if (tonumber(p.pr) or 0) == 0 then
		local vor, ziel = 1, nil :: any
		for _, x in Z.neuAb(0, R.MAXLEVEL) do
			if x.lv <= gl then
				vor = math.max(vor, x.lv)
			elseif not ziel or x.lv < ziel.lv then
				ziel = x
			end
		end
		if ziel then
			local a, b = Z.xpFuer(vor), Z.xpFuer(ziel.lv)
			local fehlt = math.max(0, b - xp)
			return { art = ziel.art, titel = tostring(ziel.n), text = "ab Level " .. ziel.lv .. " – noch " .. F.punkte(fehlt) .. " XP", anteil = math.clamp((xp - a) / math.max(1, b - a), 0, 1), i = ziel.i, lv = ziel.lv, fehlt = fehlt, bild = Z.bild(ziel) }
		end
	end
	if (tonumber(p.pr) or 0) >= FD.PRESTIGE.max then return nil end
	local alle = R.xpMax()
	return { art = "prestige", titel = "Prestige " .. tostring((p.pr or 0) + 1), text = "auf Level " .. R.MAXLEVEL .. " – noch " .. F.punkte(math.max(0, alle - xp)) .. " XP", anteil = math.clamp(xp / alle, 0, 1), fehlt = math.max(0, alle - xp) }
end
-- Günstigste Waffe oder Rüstung, die schon offen ist, einem aber noch nicht gehört
function Z.kauf(p: any): Ziel?
	local best: any = nil
	for _, x in Z.neuAb(0, gesamt(p)) do
		local hat = true
		if x.art == "w" then
			hat = (p.wf or {})[D.WAFFEN[x.i].id] == true
		elseif x.art == "weste" or x.art == "helm" then
			hat = (p[x.art] or {})[tostring(x.i)] == true
		end
		if not hat and (not best or x.preis < best.preis) then best = x end
	end
	if not best then return nil end
	local fehlt = math.max(0, best.preis - (tonumber(p.coins) or 0))
	return { art = best.art, titel = tostring(best.n), text = if fehlt > 0 then "Es fehlen: " .. F.punkte(fehlt) .. " Coins" else "Deine Coins reichen!", anteil = math.clamp((tonumber(p.coins) or 0) / math.max(1, best.preis), 0, 1), i = best.i, fehlt = fehlt, jetzt = fehlt == 0, bild = Z.bild(best) }
end
-- Tages- und Wochenaufgaben, dazu die laufende Kurz-Aufgabe (p.kurz), falls der Server eine schickt
function Z.alleAufgaben(p: any): { any }
	local l = table.clone(p.aufgaben or {})
	if type(p.kurz) == "table" and type(p.kurz.v) == "number" and type(p.kurz.ist) == "number" then
		local k = table.clone(p.kurz)
		k.kurz = true
		table.insert(l, k)
	end
	return l
end
-- Die offene Tages- oder Wochenaufgabe, die am weitesten ist – ohne die Kurz-Aufgabe (Zeile aus p.aufgaben)
function Z.offeneAufgabe(p: any): any
	local best: any, ba = nil, -1
	for _, a in p.aufgaben or {} do
		local anteil = if a.v > 0 then a.ist / a.v else 0
		if not a.fertig and anteil > ba then best, ba = a, anteil end
	end
	return best
end
-- Die Aufgabe, die am nächsten an der Belohnung ist
function Z.aufgabe(p: any): Ziel?
	local best: any, ba = nil, -1
	for _, a in Z.alleAufgaben(p) do
		local anteil = if a.v > 0 then a.ist / a.v else 0
		if not a.fertig and anteil > ba then best, ba = a, anteil end
	end
	if not best then return nil end
	return { art = if best.woche then "woche" elseif best.kurz then "kurz" else "tag", titel = tostring(best.n), text = F.punkte(best.ist) .. " / " .. F.punkte(best.v) .. "  ·  " .. tostring(best.lohn), anteil = math.clamp(ba, 0, 1), fehlt = math.max(0, best.v - best.ist), zaehler = Z.aufgabeZaehler(best.n, best.woche) }
end
-- Der Erfolg, der am nächsten ist: je Familie nur die nächste offene Stufe. Das Gesamtlevel zählt hier nicht mit (dafür gibt es das Level-Ziel),
-- ebenso wenig, was schon voll ist und nur noch auf das Matchende wartet. je = Durchschnitt je Match (nil: eine Bestleistung, die sich nicht addiert)
function Z.erfolg(p: any): (Ziel?, number?)
	if type(p.ach) ~= "table" or type(p.st) ~= "table" then return nil, nil end
	local best: any, ba = nil, -1
	for _, fam in F.ERFOLG_FAMILIE do
		local a = if fam.k == "lvl" then nil else F.erfolgOffen(fam.k, p.ach)
		if a then
			local anteil = F.erfolgWert(a.k, p.st, 0) / a.v
			if anteil < 1 and anteil > ba then best, ba = a, anteil end
		end
	end
	if not best then return nil, nil end
	local ist = F.erfolgWert(best.k, p.st, 0)
	local je = if best.k == "bestS" or best.k == "zmBest" then nil else ist / math.max(1, tonumber(p.st.matches) or 0)
	local ziel: Ziel = { art = "erfolg", titel = tostring(best.d), text = F.punkte(ist) .. " / " .. F.punkte(best.v) .. "  ·  " .. F.erfolgLohn(best.c, best.g), anteil = ba, fehlt = best.v - ist, zaehler = tostring(best.k) }
	return ziel, je
end
-- Belohnungen, die nur noch abgeholt oder geöffnet werden müssen
function Z.bereit(p: any): { pass: number, kisten: number, geschenk: boolean, sammler: boolean, code: boolean, alle: number }
	local b = { pass = 0, kisten = 0, geschenk = false, sammler = false, code = p.daily ~= nil and p.dailyDa ~= true, alle = 0 }
	local B = p.pass
	if type(B) == "table" then
		for n = 1, tonumber(B.stufe) or 0 do
			if not (B.cf or {})[tostring(n)] then b.pass += 1 end
			if B.own and not (B.cp or {})[tostring(n)] then b.pass += 1 end
		end
	end
	for _, art in F.KISTEN_ARTEN do b.kisten += (p.boxes or {})[art] or 0 end
	b.geschenk = type(p.geschenk) == "table" and p.geschenk.da == true
	if type(p.skins) == "table" and type(p.sammler) == "number" then
		local hat, alle = F.sammlungVon(p)
		local st = F.sammlerStufe(hat, alle, p.sammler)
		b.sammler = st ~= nil and st.da
	end
	b.alle = b.pass + b.kisten + (if b.geschenk then 1 else 0) + (if b.sammler then 1 else 0) + (if b.code then 1 else 0)
	return b
end
-- „Fast geschafft“: das Ziel, das prozentual am nächsten ist – mit ehrlicher Zahl, was noch fehlt
function Z.fast(p: any): (string, number)
	local text, best = "", -1
	local function versuch(t: string, anteil: number)
		if anteil > best and anteil < 1 then text, best = t, anteil end
	end
	if (tonumber(p.need) or 0) > 0 then
		versuch("Noch " .. F.punkte(p.need - p.cur) .. " XP bis Level " .. (p.level + 1) .. " – " .. Z.levelBringt(p, p.level + 1), p.cur / p.need)
	end
	local k = Z.kauf(p)
	if k and k.jetzt then return "Deine Coins reichen für: " .. k.titel, 1 end
	if k then versuch("Noch " .. F.punkte(k.fehlt) .. " Coins bis: " .. k.titel, k.anteil) end
	local a = Z.aufgabe(p)
	if a then versuch("Fast geschafft: " .. a.titel .. "  (" .. a.text .. ")", a.anteil) end
	local erfolg = Z.erfolg(p)
	if erfolg then versuch("Fast geschafft: " .. erfolg.titel .. "  (" .. erfolg.text .. ")", erfolg.anteil) end
	local B = p.pass
	if type(B) == "table" and B.stufe >= FD.PASS.stufen then
		local rest = B.tok % FD.PASS.punkte
		versuch("Noch " .. F.punkte(FD.PASS.punkte - rest) .. " Pass-Punkte bis zur Bonus-Kiste", rest / FD.PASS.punkte)
	elseif type(B) == "table" then
		local rest = B.tok % FD.PASS.punkte
		versuch("Noch " .. F.punkte(FD.PASS.punkte - rest) .. " Pass-Punkte bis Stufe " .. (B.stufe + 1) .. ": " .. F.lohnText(F.passGewinn(F.passLohn("f", B.stufe + 1, nil, B.s), F.passBesitz(p))), rest / FD.PASS.punkte)
	end
	return text, math.max(0, best)
end

-- ---------- Nach dem Match: die nächsten Ziele mit dem Tempo dieses Matches ----------
-- e = Abrechnung des Servers. matches = so viele Matches wie dieses fehlen noch (geschätzt; 1 oder weniger = mit dem nächsten Match).
-- bild = { Art, Nummer } für Buehne.bild. Höchstens drei, das Naheste zuerst.
export type Nah = { art: string, titel: string, text: string, anteil: number, matches: number, bild: { any }?, stufe: number?, wohin: string }
function Z.nahe(p: any, e: any): { Nah }
	local l: { Nah } = {}
	local function dazu(n: Nah)
		if n.matches == n.matches and n.matches < 1000 then table.insert(l, n) end
	end
	-- Level
	if (tonumber(p.need) or 0) > 0 and (tonumber(e.xp) or 0) > 0 then
		local lv = p.level + 1
		local neu = if (tonumber(p.pr) or 0) > 0 then nil else Z.neuAb(lv - 1, lv)[1]
		local fehlt = p.need - p.cur
		dazu({ art = "level", titel = "Level " .. lv .. (if neu then ": " .. neu.n else ""), text = "Noch " .. F.punkte(fehlt) .. " XP – " .. Z.levelBringt(p, lv), anteil = p.cur / p.need, matches = fehlt / e.xp,
			bild = Z.levelPreise(p, lv)[1].bild, wohin = "fortschritt" })
	end
	-- Meisterschaft: nur die Waffe, die in diesem Match am meisten geleistet hat
	local w = (e.waffen or {})[1]
	local weg = w and F.meisterWeg(tonumber(w.nach) or 0)
	if w and weg and D.WAFFEN[w.i] and (tonumber(w.n) or 0) > 0 then
		dazu({ art = "meister", titel = D.WAFFEN[w.i].n .. ": " .. weg.n .. "-Lack", text = "Noch " .. F.punkte(weg.fehlt) .. (if weg.fehlt == 1 then " Abschuss · " else " Abschüsse · ") .. F.meisterLohn(weg.nr), anteil = weg.anteil, matches = weg.fehlt / w.n,
			bild = { "l", w.i * 10 + weg.nr }, stufe = weg.nr, wohin = "arsenal" })
	end
	-- Kauf
	local k = Z.kauf(p)
	if k and (k.jetzt or (tonumber(e.coins) or 0) > 0) then
		dazu({ art = "kauf", titel = k.titel, text = if k.jetzt then k.text else "Noch " .. F.punkte(k.fehlt) .. " Coins bis zum Kauf", anteil = k.anteil, matches = if k.jetzt then 0 else k.fehlt / e.coins, bild = k.bild, wohin = "arsenal" })
	end
	-- Blech-Pass
	local B = p.pass
	if type(B) == "table" and B.stufe < FD.PASS.stufen and (tonumber(e.punkte) or 0) > 0 then
		local rest = B.tok % FD.PASS.punkte
		local lohn = F.passGewinn(F.passLohn("f", B.stufe + 1, nil, B.s), F.passBesitz(p))
		dazu({ art = "pass", titel = "Blech-Pass Stufe " .. (B.stufe + 1), text = "Noch " .. F.punkte(FD.PASS.punkte - rest) .. " Pass-Punkte · " .. F.lohnText(lohn), anteil = rest / FD.PASS.punkte, matches = (FD.PASS.punkte - rest) / e.punkte,
			bild = if lohn.k == "box" then { "k", table.find(F.KISTEN_ARTEN, lohn.b) } else nil, wohin = "pass" })
	end
	if type(B) == "table" and B.stufe >= FD.PASS.stufen and (tonumber(e.punkte) or 0) > 0 then
		local rest = B.tok % FD.PASS.punkte
		dazu({ art = "pass", titel = "Bonus-Kiste", text = "Noch " .. F.punkte(FD.PASS.punkte - rest) .. " Pass-Punkte · " .. FD.KISTEN[F.PASS_BONUS].n, anteil = rest / FD.PASS.punkte, matches = (FD.PASS.punkte - rest) / e.punkte, bild = { "k", 1 }, wohin = "pass" })
	end
	-- Große Kiste bei jedem 10. gewerteten Match
	if type(p.st) == "table" and type(p.st.matches) == "number" and e.zaehlt then
		local m = F.kistenMatches(p.st) % F.GROSSE_KISTE
		local fehlt = F.GROSSE_KISTE - m
		dazu({ art = "kiste", titel = FD.KISTEN.g.n, text = if fehlt == 1 then "Im nächsten Match" else "Noch " .. fehlt .. " Matches", anteil = m / F.GROSSE_KISTE, matches = fehlt, bild = { "k", 2 }, wohin = "kisten" })
	end
	-- Aufgabe: Tempo aus dem Zähler dieses Matches (Abschüsse), sonst grob nach dem, was schon geschafft ist
	local a = Z.aufgabe(p)
	if a then
		local jeMatch = if a.zaehler == "kills" then tonumber(e.k) or 0 elseif a.zaehler == "matches" then 1 else 0
		dazu({ art = "aufgabe", titel = a.titel, text = a.text, anteil = a.anteil, matches = if jeMatch > 0 then a.fehlt / jeMatch else 1 + (1 - a.anteil) * 4, wohin = "aufgaben" })
	end
	-- Meisterschaft der gerade gespielten Spielart. Nie „Gleich geschafft!“: Das nächste Match ist meist eine andere Spielart.
	local s = e.spielart
	local sweg = type(s) == "table" and F.spielartWeg(tonumber(s.nach) or 0)
	if sweg and (tonumber(s.plus) or 0) > 0 then
		dazu({ art = "spielart", titel = tostring(s.n) .. ": Stufe " .. sweg.nr, text = "Noch " .. F.punkte(sweg.fehlt) .. (if sweg.fehlt == 1 then " Punkt in " else " Punkte in ") .. tostring(s.n) .. " · " .. F.spielartLohn(sweg.nr, (tonumber(p.level) or 0) >= R.MAXLEVEL), anteil = sweg.anteil, matches = math.max(1.5, sweg.fehlt / s.plus), wohin = "fortschritt" })
	end
	-- Erfolg: erst, wenn er zu drei Vierteln geschafft ist
	local erfolg, je = Z.erfolg(p)
	if erfolg and erfolg.anteil >= 0.75 then
		dazu({ art = "erfolg", titel = "Erfolg: " .. erfolg.titel, text = erfolg.text, anteil = erfolg.anteil, matches = if je then erfolg.fehlt / je else 1 + (1 - erfolg.anteil) * 4, wohin = "fortschritt" })
	end
	table.sort(l, function(x: Nah, y: Nah) return if x.matches == y.matches then x.anteil > y.anteil else x.matches < y.matches end)
	while #l > 3 do table.remove(l) end
	return l
end

return Z
