-- ===== Sprachen (wird von tests/sprachen.sh hinter den Anfang von spiel.test.luau gehängt) =====
-- Die meisten Prüfungen laufen mit Probesprachen: Jedes Wort steht dort rückwärts in Klammern, und in Satzmustern steht alles von hinten nach vorn.
-- So hängt das Ergebnis nicht davon ab, wie gerade übersetzt ist, und stehen gebliebenes Deutsch fällt sofort auf.
local Sprache, Text = geladen["shared/Sprache"], geladen["client/Text"]
local D, F = geladen["shared/Daten"], geladen["shared/Fortschritt"]
local Gui, Hud = geladen["client/Gui"], geladen["client/Hud"]
local Wahl = Gui.sprachwahl
local Sp = game:GetService("Players")
local UIS, GuiService = game:GetService("UserInputService"), game:GetService("GuiService")
local Orte = game:GetService("LocalizationService")
local cam: any = workspace.CurrentCamera
local pg: any = ich:WaitForChild("PlayerGui")
local ordner: any = sh:FindFirstChild("Sprachen")
local K: any = req(ordner:FindFirstChild("Schluessel"))
local istMuster: { [number]: number } = {} -- Stelle in TEXTE → Stelle in MUSTER
for n, i in K.MUSTER do istMuster[i] = n end

-- ---------- Werkzeug ----------
local function rueck(w: string): string -- Wort rückwärts
	local z = {}
	for _, c in utf8.codes(w) do table.insert(z, 1, utf8.char(c)) end
	return table.concat(z)
end
-- Probesprache: jedes Wort rückwärts zwischen auf und zu; Lücken bleiben; muster = von hinten nach vorn
local function probeText(de: string, auf: string, zu: string, muster: boolean?): string
	local teile = {}
	for a, m in string.gmatch(de .. "{0}", "(.-)({%d})") do
		table.insert(teile, (string.gsub(a, "[A-Za-z\195-\201][A-Za-z\128-\191\195-\201]*", function(w: string): string
			return if utf8.len(w) and not string.find(w, "^\195[\151\183]") then auf .. rueck(w) .. zu else w
		end)))
		if m ~= "{0}" then table.insert(teile, m) end
	end
	if muster then
		local um = {}
		for n = #teile, 1, -1 do table.insert(um, teile[n]) end
		teile = um
	end
	return table.concat(teile)
end
local function probe(auf: string, zu: string): { string }
	local t = {}
	for i, de in K.TEXTE do t[i] = probeText(de, auf, zu, istMuster[i] ~= nil) end
	return t
end
-- Tabelle einer Sprache durch die Probe ersetzen (auch, wenn es sie noch gar nicht gibt)
local function setzeTabelle(code: string, t: { string }?)
	local vor = Sprache.sprache
	Sprache.setzen("de") -- die alte Tabelle vergessen
	geladen["shared/Sprachen/" .. code] = t
	if not ordner:FindFirstChild(code) then modul("shared/Sprachen/" .. code, ordner) end
	Sprache.setzen(vor)
end
-- Was bleibt von einem Text, wenn man die Wörter der Probesprache wegnimmt? (Farbmarken zählen nicht)
local GLEICH: { [string]: boolean } = {}
for _, w in K.GLEICH do GLEICH[w] = true end
local function rest(s: string): string
	s = string.gsub(s, "<[^<>]*>", "")
	return (string.gsub(string.gsub(s, "【.-】", ""), "〔.-〕", ""))
end
local function beschriftungen(wurzel: any): { any }
	local l = {}
	for _, o in wurzel:GetDescendants() do
		if (o.ClassName == "TextLabel" or o.ClassName == "TextButton") and not rawget(o, "_weg") then table.insert(l, o) end
	end
	return l
end
local function alleTexte(wurzel: any, ohneFeste: boolean?): string
	local l = {}
	for _, o in beschriftungen(wurzel) do
		if not (ohneFeste and o:GetAttribute("Fest")) then table.insert(l, o.Text) end
	end
	return table.concat(l, "\n")
end
local function finde(wurzel: any, name: string): any
	for _, o in wurzel:GetDescendants() do
		if o.Name == name and not rawget(o, "_weg") then return o end
	end
	return nil
end
local function druck(b: any)
	Gui.klickZeit = -1
	b.Activated:Fire()
	M.lauf(0.05)
end
local function taste(k: any)
	UIS.InputBegan:Fire({ UserInputType = M.Enum.UserInputType.Gamepad1, KeyCode = k }, false)
	UIS.InputEnded:Fire({ UserInputType = M.Enum.UserInputType.Gamepad1, KeyCode = k }, false)
	M.lauf(0.05)
end
local PROBE = probe("【", "】")
local fenster = finde(pg, "Sprachwahl")
-- Das Feld mit der Weltkugel steht unter „Mehr“; die Seite wird bei jedem Wechsel neu gebaut, deshalb jedes Mal frisch suchen
local function sprachfeld(): any
	if Gui.reiter ~= "mehr" or not Gui.menuOffen then Gui.menu(true, "mehr") end
	M.lauf(0.05)
	return finde(Gui.grund, "Mehr_sprache")
end
local function eingestellt(): string
	return sprachfeld():FindFirstChild("Eingestellt").Text
end

-- ---------- Zweiter Besuch: Spieler aus Frankreich, der beim letzten Mal Japanisch gewählt hat ----------
if ZWEITER_BESUCH then
	print("Zweiter Besuch (Roblox auf Französisch, gespeichert ist Japanisch):")
	local p = Spielstand.von(ich)
	pruefe("Beitritt: Die gespeicherte Sprache gilt, nicht die von Roblox", p.sprache == "ja" and Sprache.sprache == "ja" and Wahl.wahl == "ja" and eingestellt() == "日本語", p.sprache .. " / " .. Sprache.sprache .. " / " .. Wahl.wahl .. " / " .. eingestellt())
	Gui.sprache("auto", true)
	M.lauf(0.1)
	pruefe("„Automatisch“ stellt auf die Sprache von Roblox um und wird gespeichert", p.sprache == "auto" and Sprache.sprache == "fr" and eingestellt() == "Français", p.sprache .. " / " .. Sprache.sprache .. " / " .. eingestellt())
	fehlerZeigen("Zweiter Besuch")
	print(if ok then "Alle " .. n .. " Prüfungen beim zweiten Besuch bestanden" else "FEHLER beim zweiten Besuch")
	if not ok then error("Sprachen-Prüfungen fehlgeschlagen") end
	return
end

-- ---------- 1. Tabellen (die echten) ----------
do
	local fehlt, kurz, leer, platz, zeichen, rand = {}, {}, {}, {}, {}, {}
	local gleich, da = 0, 0
	local function luecken(s: string): string
		local l = {}
		for x in string.gmatch(s, "{%d}") do table.insert(l, x) end
		table.sort(l)
		return table.concat(l)
	end
	for _, l in Sprache.LISTE do
		local c = l.code
		if c == "de" or c == "en" then continue end
		local datei = ordner:FindFirstChild(c)
		if not datei then
			table.insert(fehlt, c)
			continue
		end
		da += 1
		local t: { string } = req(datei)
		if #t ~= #K.TEXTE then table.insert(kurz, c .. " " .. #t) end
		for i, de in K.TEXTE do
			local x = t[i]
			if type(x) ~= "string" or not string.find(x, "%S") then
				table.insert(leer, c .. " " .. i)
				continue
			end
			if luecken(x) ~= luecken(de) then table.insert(platz, c .. " " .. i .. ": " .. x) end
			for _, z in { "▸", "✕", "⟳", "✔", "✖" } do
				if string.find(x, z, 1, true) then table.insert(zeichen, c .. " " .. i .. ": " .. x) end
			end
			if select(2, string.gsub(x, "\n", "")) ~= select(2, string.gsub(de, "\n", "")) or string.find(x, "^%s") or string.find(x, "%s$") then table.insert(rand, c .. " " .. i .. ": " .. x) end
			if x == de and #de > 12 then gleich += 1 end
		end
	end
	pruefe("Tabellen: Jede Sprache der Liste hat eine", #fehlt == 0, if #fehlt > 0 then "es fehlen: " .. table.concat(fehlt, ", ") else da .. " Sprachen neben Deutsch und Englisch")
	pruefe("Tabellen: Jede ist so lang wie die Schlüsselliste, kein Text ist leer", #kurz == 0 and #leer == 0, if #kurz + #leer > 0 then table.concat(kurz, ", ") .. " | " .. table.concat(leer, ", ") else #K.TEXTE .. " Texte")
	pruefe("Tabellen: In jedem Satz stehen dieselben Platzhalter wie im Deutschen", #platz == 0, if #platz > 0 then table.concat(platz, " | ") else #K.MUSTER .. " Satzmuster")
	pruefe("Tabellen: keine Zeichen, die Roblox nicht zeigen kann, gleich viele Umbrüche, keine Leerzeichen am Rand", #zeichen == 0 and #rand == 0, if #zeichen + #rand > 0 then table.concat(zeichen, " | ") .. table.concat(rand, " | ") else nil)
	pruefe("Tabellen: Höchstens zwei von hundert längeren Texten sind einfach deutsch geblieben", gleich <= da * #K.TEXTE * 0.02, gleich .. " von " .. da * #K.TEXTE)
	-- „{1:монета|монеты|монет}“: das Wort zur Zahl in Lücke 1. In der Lücke muss eine Zahl stehen, und jede Sprache hat ihre Zahl an Formen
	local schief, woerter, arten = {}, 0, {} :: { [number]: string }
	for nr, i in K.MUSTER do arten[i] = K.LUECKEN[nr] end
	for _, l in Sprache.LISTE do
		local datei = l.code ~= "de" and l.code ~= "en" and ordner:FindFirstChild(l.code)
		if not datei then continue end
		local soll = if l.code == "pl" or l.code == "ru" or l.code == "uk" then 3 else 2
		for i, x in req(datei) :: { string } do
			local gut = true
			local ohne = string.gsub(x, "{(%d):([^{}]*)}", function(nr: string, w: string): string
				woerter += 1
				local art = string.sub(arten[i] or "", tonumber(nr) :: number, tonumber(nr) :: number)
				if art == "" or not string.find("ZEP", art, 1, true) or #string.split(w, "|") ~= soll or string.find("|" .. w .. "|", "||", 1, true) then gut = false end
				return ""
			end)
			if not gut or string.find(string.gsub(ohne, "{%d}", ""), "[{}|]") then table.insert(schief, l.code .. " " .. i .. ": " .. x) end
		end
	end
	pruefe("Tabellen: Wörter, die sich nach einer Zahl richten, haben alle Formen (Polnisch, Russisch, Ukrainisch drei, sonst zwei)", #schief == 0, if #schief > 0 then #schief .. ": " .. table.concat(schief, " | ", 1, math.min(5, #schief)) else woerter .. " Stellen")
	-- Rangfolge der Satzmuster: das mit den meisten festen Zeichen zuerst; zu jeder Lücke gibt es eine Art
	local ordentlich, vor = #K.MUSTER == #K.LUECKEN, math.huge
	for nr, i in K.MUSTER do
		local fest = utf8.len((string.gsub(K.TEXTE[i], "{%d}", ""))) :: number
		if fest > vor or #K.LUECKEN[nr] ~= #luecken(K.TEXTE[i]) // 3 then ordentlich = false end
		vor = fest
	end
	pruefe("Schlüsselliste: Satzmuster stehen in der richtigen Reihenfolge, zu jeder Lücke gibt es eine Art", ordentlich)
	local namen = {}
	for _, l in Sprache.LISTE do namen[l.name] = true end
	local zahl = 0
	for _ in namen do zahl += 1 end
	pruefe("Liste: 22 Sprachen, jede mit eigenem Namen", #Sprache.LISTE == 22 and zahl == 22 and Sprache.name("fr") == "Français" and Sprache.gibt("zh-hant") and not Sprache.gibt("xx") and not Sprache.gibt(5) and not Sprache.gibt(nil), zahl)
end

setzeTabelle("es", PROBE)
setzeTabelle("fr", probe("〔", "〕"))

-- ---------- 2. Übersetzer ----------
local function P(de: string): string return probeText(de, "【", "】") end
do
	Sprache.setzen("es")
	local u = Sprache.t
	local falsch = {}
	local function soll(de: string, ziel: string)
		local r = u(de)
		if r ~= ziel then table.insert(falsch, "„" .. de .. "“ → „" .. r .. "“ statt „" .. ziel .. "“") end
	end
	-- jeder ganze Text der Liste kommt genau so heraus, wie er in der Tabelle steht
	for i, de in K.TEXTE do
		if not istMuster[i] then soll(de, PROBE[i]) end
	end
	pruefe("Übersetzer: Jeder ganze Text der Liste kommt so heraus, wie er in der Tabelle steht", #falsch == 0, if #falsch > 0 then #falsch .. ": " .. table.concat(falsch, " | ", 1, math.min(5, #falsch)) else (#K.TEXTE - #K.MUSTER) .. " Texte")
	-- jedes Satzmuster mit eingesetzten Werten: Zahlen und Namen bleiben, Texte in den Lücken werden übersetzt, die Reihenfolge ist die der Tabelle
	falsch = {}
	local EIN: { [string]: { string } } = { Z = { "1.234", "1.234" }, E = { "1", "1" }, P = { "22,6 %", "22,6 %" }, U = { "3:05", "3:05" }, N = { "Rosti", "Rosti" }, M = { "Team Rot", P("Team Rot") }, T = { "Werkhalle", P("Werkhalle") } }
	for nr, i in K.MUSTER do
		local de, ziel = K.TEXTE[i], PROBE[i]
		for l = 1, #K.LUECKEN[nr] do
			local w = EIN[string.sub(K.LUECKEN[nr], l, l)]
			de = string.gsub(de, "{" .. l .. "}", (string.gsub(w[1], "%%", "%%%%")))
			ziel = string.gsub(ziel, "{" .. l .. "}", (string.gsub(w[2], "%%", "%%%%")))
		end
		soll(de, ziel)
	end
	pruefe("Übersetzer: Jedes Satzmuster passt auf seinen Satz; Zahlen und Namen bleiben, Texte in den Lücken werden mit übersetzt", #falsch == 0, if #falsch > 0 then #falsch .. ": " .. table.concat(falsch, " | ", 1, math.min(5, #falsch)) else #K.MUSTER .. " Muster")
	-- Zusammengesetztes: Farbmarken, Trenner, Zeichen davor und dahinter, Zahl dahinter, Zusatz in Klammern
	falsch = {}
	soll("Skins · Hüte", P("Skins") .. " · " .. P("Hüte"))
	soll('<font color="#ff0000">Skins</font>  Hüte', '<font color="#ff0000">' .. P("Skins") .. "</font>  " .. P("Hüte"))
	soll("+ Skins", "+ " .. P("Skins"))
	soll("– Skins", "– " .. P("Skins"))
	soll("Skins\nHüte", P("Skins") .. "\n" .. P("Hüte"))
	soll("Skins (Hüte)", P("Skins") .. " (" .. P("Hüte") .. ")")
	soll("Skins 3", P("Skins") .. " 3")
	soll("Skins ×2", P("Skins") .. " ×2")
	soll("Skins + Hüte", P("Skins") .. " + " .. P("Hüte"))
	soll(" Skins ", " " .. P("Skins") .. " ")
	soll("12.500", "12.500")
	soll("+ 12 · 3", "+ 12 · 3")
	soll("AK-47", "AK-47")
	soll("Glock · 1.500 Coins", "Glock · " .. u("1.500 Coins"))
	pruefe("Übersetzer: Zusammengesetzte Texte werden Stück für Stück übersetzt; Farbmarken, Trenner und Zeichen bleiben an ihrem Platz", #falsch == 0, if #falsch > 0 then table.concat(falsch, " | ") else nil)
	-- Namen: Wer wie ein Wort aus dem Spiel heißt, behält seinen Namen; dieselbe Beschriftung als Text wird übersetzt
	falsch = {}
	local satz = u("ZERSTÖRT von Rosti")
	soll("ZERSTÖRT von Karte", P("ZERSTÖRT von Karte")) -- noch kennt niemand so einen Spieler: ob übersetzt oder nicht, ist hier gleich
	falsch = {}
	Sprache.nameMerken("Karte")
	Sprache.nameMerken("Tom <3")
	soll("ZERSTÖRT von Karte", (string.gsub(satz, "Rosti", "Karte")))
	soll("ZERSTÖRT von Schrottkönig", (string.gsub(satz, "Rosti", P("Schrottkönig")))) -- der Boss ist eine Figur des Spiels
	soll('<font color="#ffffff">Karte</font>  <font color="#aaaaaa">Tom &lt;3</font>', '<font color="#ffffff">Karte</font>  <font color="#aaaaaa">Tom &lt;3</font>')
	soll("Karte", P("Karte"))
	pruefe("Namen: Ein Spieler, der wie ein Wort aus dem Spiel heißt („Karte“), behält seinen Namen – im Satz und in der Abschuss-Liste; die Beschriftung „Karte“ und der Boss werden übersetzt",
		#falsch == 0 and string.find(satz, "Rosti", 1, true) ~= nil and satz ~= "ZERSTÖRT von Rosti", if #falsch > 0 then table.concat(falsch, " | ") else satz)
	-- Unbekanntes: nie ein Fehler, nie ein leerer Text
	local fremd, offen = Sprache.untersuchen("Xylofon Zebra 1.500")
	local _, keine = Sprache.untersuchen("Skins · 1.500 Coins")
	pruefe("Übersetzer: Unbekannte Texte bleiben stehen (Zahlen richtig), und untersuchen() nennt sie", fremd == "Xylofon Zebra 1.500" and #offen == 1 and #keine == 0 and u("") == "", fremd .. " / " .. #offen .. " offen")
	Sprache.setzen("de")
	pruefe("Übersetzer: Auf Deutsch bleibt jeder Text, wie er ist", u("Skins") == "Skins" and u("1.500 Coins") == "1.500 Coins" and u("22,6 %") == "22,6 %")
end

-- ---------- 3. Zahlen ----------
do
	local SCHMAL = "\u{202F}"
	local falsch, zahl = {}, 0
	local PUNKT, LEER, KOMMA = { "de", "es", "pt", "it", "nl", "tr", "id", "vi" }, { "fr", "pl", "ru", "uk" }, { "en", "th", "ja", "ko", "zh-hans", "zh-hant", "ar", "hi", "fil", "ms" }
	for _, x in {
		-- deutsch, mit Leerzeichen, mit Komma
		{ "1.500", "1" .. SCHMAL .. "500", "1,500" }, { "12.500.000", "12" .. SCHMAL .. "500" .. SCHMAL .. "000", "12,500,000" }, { "22,6", "22,6", "22.6" }, { "1.234,5", "1" .. SCHMAL .. "234,5", "1,234.5" },
		{ "0,05", "0,05", "0.05" }, { "100.000 / 250.000", "100" .. SCHMAL .. "000 / 250" .. SCHMAL .. "000", "100,000 / 250,000" }, { "+1.200", "+1" .. SCHMAL .. "200", "+1,200" },
		{ '<font color="rgb(1,2)">1.500</font> 3,5', '<font color="rgb(1,2)">1' .. SCHMAL .. "500</font> 3,5", '<font color="rgb(1,2)">1,500</font> 3.5' },
		-- bleibt überall: Aufzählungen, Versionsnummern, Uhrzeiten, schon Umgestelltes
		{ "1,2,3" }, { "0.53.0" }, { "R-3.2" }, { "1.5" }, { "12:35" }, { "Rang 3, 4 und 5." }, { "1.2345" }, { "1000.000" }, { "12.345.67" }, { "1.234,5,6" }, { "1,080" }, { "500" }, { "" },
	} do
		for g, codes in { PUNKT, LEER, KOMMA } do
			for _, c in codes do
				local ziel = x[g] or x[1]
				zahl += 1
				local r = Sprache.zahlen(x[1], c)
				if r ~= ziel then table.insert(falsch, c .. " " .. x[1] .. " → " .. r) end
			end
		end
	end
	pruefe("Zahlen: Tausender mit Punkt, schmalem Leerzeichen oder Komma, Dezimalstelle dazu passend; Aufzählungen, Versionen und Farbmarken bleiben", #falsch == 0 and #PUNKT + #LEER + #KOMMA == 22, if #falsch > 0 then table.concat(falsch, " | ") else zahl .. " Proben in 22 Sprachen")
	-- Prozent: „74 %“, „74%“ oder türkisch „%74“
	falsch, zahl = {}, 0
	local MIT, OHNE, DAVOR = { "de", "en", "es", "fr" }, { "pt", "it", "nl", "pl", "ru", "uk", "id", "ms", "vi", "th", "fil", "ja", "ko", "zh-hans", "zh-hant", "ar", "hi" }, { "tr" }
	for _, x in {
		{ "100 %", "100 %", "100%", "%100" }, { "−22 % Schaden", "−22 % Schaden", "−22% Schaden", "−%22 Schaden" }, { "+5 %, dann 30 %", "+5 %, dann 30 %", "+5%, dann 30%", "+%5, dann %30" },
		{ '<font size="5 %">7 %</font> 8 %', '<font size="5 %">7 %</font> 8 %', '<font size="5 %">7%</font> 8%', '<font size="5 %">%7</font> %8' },
		{ "50%", "50%", "50%", "%50" }, { "%50", "%50", "%50", "%50" }, { "Prozent %", "Prozent %", "Prozent %", "Prozent %" }, { "%d %s", "%d %s", "%d %s", "%d %s" },
	} do
		for g, codes in { MIT, OHNE, DAVOR } do
			for _, c in codes do
				zahl += 1
				local r = Sprache.zahlen(x[1], c)
				if r ~= x[g + 1] then table.insert(falsch, c .. " " .. x[1] .. " → " .. r) end
				if Sprache.zahlen(r, c) ~= r then table.insert(falsch, c .. " zweimal: " .. r .. " → " .. Sprache.zahlen(r, c)) end -- Sätze in Sätzen laufen zweimal durch
			end
		end
	end
	for c, ziel in { de = "1.022,6 %", en = "1,022.6 %", es = "1.022,6 %", fr = "1" .. SCHMAL .. "022,6 %", pt = "1.022,6%", ru = "1" .. SCHMAL .. "022,6%", tr = "%1.022,6", ja = "1,022.6%", ar = "1,022.6%" } do
		zahl += 1
		local r = Sprache.zahlen("1.022,6 %", c)
		if r ~= ziel or Sprache.zahlen(r, c) ~= ziel then table.insert(falsch, c .. " 1.022,6 % → " .. r) end
	end
	pruefe("Zahlen: Das Prozentzeichen steht wie in der Sprache üblich (74 %, 74% oder türkisch %74) und nie doppelt", #falsch == 0 and #MIT + #OHNE + #DAVOR == 22, if #falsch > 0 then table.concat(falsch, " | ") else zahl .. " Proben in 22 Sprachen")
	-- feste Zahlen in ganzen Texten („… für 2.500 Coins“)
	local feste = 0
	falsch = {}
	for _, c in { "fr", "ru", "ja", "hi" } do
		Sprache.setzen(c)
		for i, de in K.TEXTE do
			if istMuster[i] or not string.find(de, "%d%.%d%d%d") then continue end
			feste += 1
			local r = Sprache.t(de)
			if string.find(r, "%d%.%d%d%d") then table.insert(falsch, c .. ": " .. r) end
		end
	end
	Sprache.setzen("de")
	pruefe("Zahlen: Auch feste Zahlen in ganzen Texten stehen, wie die Sprache sie schreibt", #falsch == 0 and feste > 0, if #falsch > 0 then table.concat(falsch, " | ") else feste .. " Texte")
	Sprache.setzen("en")
	local e1, e2, e3 = Sprache.t("EMP! Abwehr liegt 12 s lahm"), Sprache.t("EMP verfehlt"), Sprache.t("EMP trifft: Abwehr lahmgelegt")
	pruefe("Englisch: Alle drei EMP-Meldungen im Raketenkrieg sind ganz übersetzt", e1 == "EMP! Defence is down for 12 s" and e2 == "EMP missed" and e3 == "EMP hit: defences disabled", e1 .. " | " .. e2 .. " | " .. e3)
	Sprache.setzen("en")
	local a, b, c = Sprache.t("Mindestens ein Skin oder Hut: 22,6 %   ·   Ist einer drin, dann zu:"), Sprache.t("2.500 Abschüsse"), Sprache.t("22,6 %")
	Sprache.setzen("fr")
	local d, e = Sprache.t("2.500 Abschüsse"), Sprache.t("22,6 %")
	Sprache.setzen("de")
	pruefe("Zahlen: Auch in Sätzen – englische Prozentzahlen haben jetzt einen Punkt (22.6 %), französische Tausender ein schmales Leerzeichen",
		string.find(a, "At least one skin or hat: 22.6 %", 1, true) ~= nil and b == "2,500 kills" and c == "22.6 %" and string.find(d, "2" .. SCHMAL .. "500", 1, true) ~= nil and e == "22,6 %", a .. " | " .. b .. " | " .. c .. " | " .. d .. " | " .. e)
end

-- ---------- 3b. Mehrzahl ----------
-- „{1} {1:монета|монеты|монет}“ in einer Übersetzung: Das Wort richtet sich nach der Zahl. Geprüft mit eigenen Wörtern, damit nichts am Wortlaut hängt.
do
	local falsch, zahl = {}, 0
	local function probieren(code: string, de: string, ziel: string, faelle: { [string]: string })
		local alt, t = geladen["shared/Sprachen/" .. code], table.clone(req(ordner:FindFirstChild(code)))
		t[table.find(K.TEXTE, de) :: number] = ziel
		setzeTabelle(code, t)
		Sprache.setzen(code)
		for satz, soll in faelle do
			zahl += 1
			local r = Sprache.t(satz)
			if r ~= soll then table.insert(falsch, code .. " „" .. satz .. "“ → „" .. r .. "“ statt „" .. soll .. "“") end
		end
		Sprache.setzen("de")
		setzeTabelle(code, alt)
	end
	local function coins(code: string, formen: string, faelle: { [string]: string })
		local l = {}
		for z, wort in faelle do l[z .. " Coins"] = Sprache.zahlen(z, code) .. " " .. wort end
		probieren(code, "{1} Coins", "{1} {1:" .. formen .. "}", l)
	end
	for _, c in { "ru", "uk", "pl" } do
		local eins = if c == "pl" then "viele" else "eins" -- 21 монета, aber 21 monet
		coins(c, "eins|wenige|viele", {
			["0"] = "viele", ["1"] = "eins", ["2"] = "wenige", ["3"] = "wenige", ["4"] = "wenige", ["5"] = "viele", ["10"] = "viele", ["11"] = "viele", ["12"] = "viele", ["14"] = "viele", ["15"] = "viele", ["20"] = "viele",
			["21"] = eins, ["22"] = "wenige", ["24"] = "wenige", ["25"] = "viele", ["101"] = eins, ["102"] = "wenige", ["111"] = "viele", ["112"] = "viele", ["1.001"] = eins, ["1.002"] = "wenige", ["1.011"] = "viele", ["1.500"] = "viele", ["2,5"] = "wenige",
		})
		probieren(c, "Noch {1} Punkte bis Stufe {2}", "{2} {2:eins|wenige|viele}, {1:Eins|Wenige|Viele} {1}", { ["Noch 3 Punkte bis Stufe 5"] = "5 viele, Wenige 3", ["Noch 5 Punkte bis Stufe 1"] = "1 eins, Viele 5" })
	end
	for _, c in { "es", "fr", "tr", "ja", "ar" } do
		local null = if c == "fr" then "eins" else "viele" -- 0 pièce, 1,5 pièce
		coins(c, "eins|viele", { ["0"] = null, ["1"] = "eins", ["1,5"] = null, ["2"] = "viele", ["5"] = "viele", ["11"] = "viele", ["21"] = "viele", ["1.001"] = "viele" })
	end
	pruefe("Mehrzahl: Das Wort hinter einer Zahl hat die passende Form (1 монета, 3 монеты, 5 монет, 21 монета – polnisch 21 monet)", #falsch == 0, if #falsch > 0 then #falsch .. ": " .. table.concat(falsch, " | ", 1, math.min(6, #falsch)) else zahl .. " Proben")
end

-- ---------- 3c. Aufzählungen ----------
do
	local falsch = {}
	for _, l in Sprache.LISTE do
		local c = l.code
		if c == "de" or c == "en" then continue end
		Sprache.setzen(c)
		local komma = if c == "ja" or string.sub(c, 1, 2) == "zh" then "、" elseif c == "ar" then "، " else ", "
		local r, soll = Sprache.t("Große Kiste, Skin geschenkt, 840 Coins"), table.concat({ Sprache.t("Große Kiste"), Sprache.t("Skin geschenkt"), Sprache.t("840 Coins") }, komma)
		if r ~= soll then table.insert(falsch, c .. " „" .. r .. "“ statt „" .. soll .. "“") end
	end
	Sprache.setzen("ja")
	local beispiel = Sprache.t("Große Kiste, Skin geschenkt, 840 Coins")
	Sprache.setzen("de")
	pruefe("Aufzählungen: Zwischen den Teilen steht das Komma der Sprache (japanisch und chinesisch „、“, arabisch „،“)", #falsch == 0, if #falsch > 0 then table.concat(falsch, " | ") else beispiel)
end

-- ---------- 4. Gebiete ----------
do
	-- Einstellungen, die Roblox kennt; was wir nicht haben, wird Englisch
	local GEBIETE: { [string]: string } = {
		["de-de"] = "de", ["en-us"] = "en", ["en-gb"] = "en", ["es-es"] = "es", ["es-mx"] = "es", ["pt-br"] = "pt", ["pt-pt"] = "pt", ["fr-fr"] = "fr", ["fr-ca"] = "fr", ["it-it"] = "it", ["nl-nl"] = "nl", ["pl-pl"] = "pl",
		["ru-ru"] = "ru", ["uk-ua"] = "uk", ["tr-tr"] = "tr", ["id-id"] = "id", ["ms-my"] = "ms", ["vi-vn"] = "vi", ["th-th"] = "th", ["fil-ph"] = "fil", ["ja-jp"] = "ja", ["ko-kr"] = "ko", ["zh-cn"] = "zh-hans", ["zh-cjv"] = "zh-hans",
		["zh-hans"] = "zh-hans", ["zh-tw"] = "zh-hant", ["zh-hk"] = "zh-hant", ["zh-hant"] = "zh-hant", ["ar-001"] = "ar", ["ar-sa"] = "ar", ["hi-in"] = "hi",
		["bg-bg"] = "en", ["bn-bd"] = "en", ["bs-ba"] = "en", ["cs-cz"] = "en", ["da-dk"] = "en", ["el-gr"] = "en", ["et-ee"] = "en", ["fi-fi"] = "en", ["hr-hr"] = "en", ["hu-hu"] = "en", ["ka-ge"] = "en", ["kk-kz"] = "en", ["km-kh"] = "en",
		["lt-lt"] = "en", ["lv-lv"] = "en", ["my-mm"] = "en", ["nb-no"] = "en", ["ro-ro"] = "en", ["si-lk"] = "en", ["sk-sk"] = "en", ["sl-si"] = "en", ["sq-al"] = "en", ["sr-rs"] = "en", ["sv-se"] = "en",
		-- andere Schreibweisen und Unsinn
		["DE_AT"] = "de", ["de"] = "de", ["zh-hant-hk"] = "zh-hant", ["zh-sg"] = "zh-hans", ["zh"] = "zh-hans", ["tl-ph"] = "fil", ["in-id"] = "id", [""] = "en", ["x"] = "en", ["-"] = "en", ["filx-ph"] = "en",
	}
	local falsch, zahl = {}, 0
	for g, s in GEBIETE do
		zahl += 1
		if Sprache.ausGebiet(g) ~= s then table.insert(falsch, g .. " → " .. Sprache.ausGebiet(g) .. " statt " .. s) end
	end
	local unsinn: any = 5
	pruefe("Gebiete: Jede Roblox-Einstellung führt zur richtigen Sprache, Unbekanntes zu Englisch", #falsch == 0 and Sprache.ausGebiet(nil) == "en" and Sprache.ausGebiet(unsinn) == "en", if #falsch > 0 then table.concat(falsch, ", ") else zahl .. " Gebiete")
end

-- ---------- 5. Wechsel: alles sofort in der neuen Sprache, zurück auf Deutsch wieder genau der alte Text ----------
-- Wörter, die nach dem Wechsel in die Probesprache noch dastehen. In keiner Sprache übersetzt werden Waffennamen (GLEICH), Texte mit dem Merkmal
-- „Fest“ (Namen, das Code-Wort) und die Zeile mit der Versionsnummer.
local function reste(wurzel: any): { string }
	local l = {}
	for _, o in beschriftungen(wurzel) do
		if o:GetAttribute("Fest") or GLEICH[o.Text] or string.find(o.Text, "^R%-%d") then continue end
		local r = string.gsub(rest(o.Text), "×", "")
		for _, w in K.GLEICH do
			if #w > 1 then r = string.gsub(r, (string.gsub(w, "%p", "%%%0")), "") end
		end
		for w in string.gmatch(r, "[A-Za-z\195-\201][A-Za-z0-9\128-\191\195-\201-]+") do
			table.insert(l, w .. " („" .. string.gsub(o.Text, "\n", " ") .. "“)")
		end
	end
	return l
end
do
	local offen, alt, anders, zurueck, geprueft = {}, {}, 0, 0, 0
	local REITER = { "spielen", "abstimmung", "arsenal", "skins", "aufgaben", "pass", "kisten", "kistenkauf", "tagesshop", "mehr", "fortschritt", "erfolge", "einstellungen", "code", "steuerung" }
	for _, r in REITER do
		Gui.menu(true, r)
		M.lauf(0.02)
		local vor = alleTexte(pg)
		Gui.sprache("es")
		geprueft += #beschriftungen(pg)
		for _, x in reste(pg) do table.insert(offen, r .. ": " .. x) end
		local es = alleTexte(pg, true)
		Gui.sprache("fr") -- von einer Fremdsprache in die nächste: Grundlage ist immer der deutsche Text
		local fr = alleTexte(pg, true)
		if string.find(fr, "【", 1, true) then table.insert(alt, r) end
		es = string.gsub(string.gsub(es, "【", "〔"), "】", "〕")
		if string.find(es, "〔", 1, true) and string.gsub(fr, "\u{202F}", ".") == es then anders += 1 end -- bis auf Klammern und Tausenderzeichen dasselbe
		Gui.sprache("en")
		Gui.sprache("de")
		if alleTexte(pg) == vor then zurueck += 1 end
	end
	fehlerZeigen("Wechsel im Menü")
	pruefe("Wechsel: Auf allen 15 Seiten des Menüs bleibt kein deutscher Text stehen", #offen == 0, if #offen > 0 then #offen .. ": " .. table.concat(offen, " | ", 1, math.min(8, #offen)) else geprueft .. " Beschriftungen")
	pruefe("Wechsel: Von einer Sprache in die nächste bleibt nichts aus der vorigen stehen", #alt == 0 and anders == #REITER, anders .. " von " .. #REITER .. (if #alt > 0 then ", Reste in: " .. table.concat(alt, ", ") else ""))
	pruefe("Wechsel: Zurück auf Deutsch steht überall wieder genau der alte Text", zurueck == #REITER, zurueck .. " von " .. #REITER)
	-- Anzeige im Spiel, Lobby-Schilder und das Eingabefeld für den Code (gibt es ab Level 5)
	Spielstand.von(ich).xp = 20000
	Spielstand.senden(ich)
	M.lauf(0.1)
	Gui.menu(true, "code")
	local function platz(): string?
		for _, o in pg:GetDescendants() do
			if o.ClassName == "TextBox" and not rawget(o, "_weg") then return o.PlaceholderText end
		end
		return nil
	end
	local platzDe = platz()
	Gui.sprache("es")
	local platzEs = platz()
	Gui.sprache("de")
	pruefe("Wechsel: Auch der graue Text im Eingabefeld für den Code wechselt", platzDe ~= nil and platzEs == P(platzDe :: string) and platz() == platzDe, tostring(platzDe) .. " → " .. tostring(platzEs))
	Gui.menu(false)
	local lobby = workspace:FindFirstChild("Lobby")
	local vorA, vorL = alleTexte(pg), alleTexte(lobby)
	Gui.sprache("es")
	local l = reste(pg)
	for _, x in reste(lobby) do table.insert(l, "Lobby: " .. x) end
	Gui.sprache("de")
	pruefe("Wechsel: Anzeige und Schilder in der Lobby wechseln mit und stehen danach wieder genau so da wie vorher", #l == 0 and alleTexte(lobby) == vorL and alleTexte(pg) == vorA and #vorL > 100 and #vorA > 100,
		if #l > 0 then table.concat(l, " | ") else #vorL .. " und " .. #vorA .. " Bytes Text")
	-- Meldungen: eine, die schon dasteht, und eine, die erst nach dem Wechsel kommt
	local M1, M2 = "Deine letzte Geste machst du auch auf dem Siegertreppchen.", "Dein Spielstand konnte nicht geladen werden – Fortschritt wird in dieser Runde nicht gespeichert."
	Gui.meldung(M1, true)
	Gui.sprache("es")
	Gui.meldung(M2, false)
	local t = alleTexte(pg)
	pruefe("Wechsel: Meldungen wechseln mit – die schon stehende und die nächste", string.find(t, P(M1), 1, true) ~= nil and string.find(t, P(M2), 1, true) ~= nil and #reste(pg) == 0, if #reste(pg) > 0 then table.concat(reste(pg), " | ") else nil)
	Gui.sprache("de")
	M.lauf(6) -- die Meldungen sind wieder weg
end

-- ---------- 6. Namen auf den Anzeigen ----------
do
	-- Drei Spieler heißen wie Wörter aus dem Spiel. Auf jeder Anzeige müssen sie heißen, wie sie heißen.
	local NAMEN = { "Welle", "Krone", "Aufgaben" }
	local leute = {}
	for i, name in NAMEN do
		local s = M.spieler(name, 2100 + i)
		Sp.PlayerAdded:Fire(s)
		table.insert(leute, s)
	end
	M.lauf(1)
	Gui.sprache("es")
	-- Bekannt heißt: Der Name bleibt stehen, und der Übersetzer sucht auch nicht nach einer Übersetzung für ihn
	local function fremde(namen: { string }): { string }
		local l = {}
		for _, name in namen do
			local s = '<font color="#ffffff">' .. name .. "</font>"
			local r, offen = Sprache.untersuchen(s)
			if r ~= s or #offen > 0 then table.insert(l, name .. " → " .. r) end
		end
		return l
	end
	local unbekannt = fremde(NAMEN)
	pruefe("Namen: Wer beitritt, ist dem Übersetzer sofort bekannt", #unbekannt == 0, if #unbekannt > 0 then table.concat(unbekannt, ", ") else table.concat(NAMEN, ", "))
	unbekannt = fremde(D.BOTNAMEN)
	pruefe("Namen: Auch die Namen aller Bots bleiben", #unbekannt == 0, if #unbekannt > 0 then table.concat(unbekannt, ", ") else #D.BOTNAMEN .. " Bots")
	-- Abschuss-Liste, Band oben und Punktetafel mit ausgedachtem Spielstand
	local standEcht = Gui.stand
	Gui.menu(false)
	local tafel = { { uid = 2101, name = "Welle", k = 4, t = 1, punkte = 4, lebt = true, farbe = M.Color3.fromRGB(255, 200, 40) }, { uid = 1001, name = "Tester", k = 2, t = 2, punkte = 2, lebt = true, farbe = M.Color3.fromRGB(80, 200, 255) },
		{ uid = 2102, name = "Krone", k = 1, t = 3, punkte = 1, lebt = false, farbe = M.Color3.fromRGB(90, 230, 90) } }
	local s = { phase = "spiel", modus = "dm", modusName = "Deathmatch", karte = "Werkhalle", ziel = 20, tafel = tafel, teams = { 0, 0 } }
	Gui.stand = s
	Hud.band(s, 1001)
	Hud.abschuss({ taeter = "Welle", opfer = "Krone", kopf = true }, 0)
	Gui.tafelZeigen(true)
	Gui.tafelNeu()
	local bandName, feed, zeilen = nil, Hud.feedZeilen()[1], {}
	for _, o in beschriftungen(pg) do
		if o.Text == "Welle" then bandName = o end
	end
	for _, o in beschriftungen(Gui.tafel) do table.insert(zeilen, (string.gsub(o.Text, "<[^<>]*>", ""))) end
	local tafelText = table.concat(zeilen, " | ")
	pruefe("Namen: In der Abschuss-Liste, im Band oben und auf der Punktetafel stehen die Namen unverändert, alles andere ist übersetzt",
		bandName ~= nil and feed ~= nil and string.find(feed.Text, ">Welle<", 1, true) ~= nil and string.find(feed.Text, ">Krone<", 1, true) ~= nil and string.find(tafelText, "Welle", 1, true) ~= nil and string.find(tafelText, "Krone", 1, true) ~= nil
			and string.find(tafelText, P("Deathmatch"), 1, true) ~= nil and string.find(tafelText, P("Werkhalle"), 1, true) ~= nil and string.find(tafelText, P("DU"), 1, true) ~= nil and string.find(tafelText, P("SPIELER"), 1, true) ~= nil and string.find(tafelText, P("TODE"), 1, true) ~= nil, tostring(bandName and bandName.Text) .. " | " .. tostring(feed and feed.Text) .. " | " .. tafelText)
	-- Arabische Zombie-Namen drehen sonst die ganze Zeile um: Wer trifft, steht immer links, wer getroffen wird, rechts
	do
		Hud.abschuss({ opfer = "Krone" }, 0)
		local mit, ohne, gut = 0, 0, true
		for _, o in Hud.feedZeilen() do
			local zwei = string.find(o.Text, ">Welle<", 1, true) ~= nil -- der Täter steht in seiner Farbe davor
			if zwei then mit += 1 else ohne += 1 end
			if o.TextDirection ~= (if zwei then M.Enum.TextDirection.LeftToRight else M.Enum.TextDirection.Auto) then gut = false end
		end
		pruefe("Abschuss-Liste: Täter und Opfer stehen in jeder Sprache von links nach rechts, ein ganzer Satz so, wie die Sprache es will", gut and mit > 0 and ohne > 0, mit .. " mit Täter, " .. ohne .. " ohne")
	end
	Gui.tafelZeigen(false)
	-- Am Handy bleibt im Raketenkrieg neben „1.250 +300“ kaum Platz: „Rot“ und „Blau“ passen gerade noch, längere Wörter fallen ganz weg
	do
		local rk = { phase = "spiel", modus = "rk", modusName = "Raketenkrieg", karte = "Werkhalle", tafel = tafel, teams = { 0, 0 }, rk = { seiten = {
			{ hp = 1250, mhp = 2000, sh = 300, emp = 0 }, { hp = 1250, mhp = 2000, sh = 300, emp = 0 } } } }
		local band: any = pg:FindFirstChild("Punkteband", true)
		local function sicht(): string
			Hud.band(rk, 1001)
			local l = {}
			for _, seite in { "Links", "Rechts" } do
				local n: any = band:FindFirstChild(seite):FindFirstChild("Name")
				table.insert(l, if n.Visible then n.Text else "–")
			end
			return table.concat(l, " ")
		end
		local gross = sicht()
		Hud.anordnen(667, 375, true)
		local klein = sicht()
		Gui.sprache("de")
		local deutsch = sicht()
		Hud.anordnen(1280, 720, false)
		pruefe("Anzeigen: Wo der Name des Teams nicht hineinpasst (Handy, Raketenkrieg), steht keiner – abgeschnitten wird er nicht", gross == P("Rot") .. " " .. P("Blau") and klein == "– –" and deutsch == "Rot Blau",
			gross .. " / " .. klein .. " / " .. deutsch)
	end
	Gui.stand = standEcht
	Gui.standNeu(standEcht)
	Gui.sprache("de")
	for _, s in leute do
		Sp.PlayerRemoving:Fire(s)
		s.Parent = nil
	end
	M.lauf(0.1)
	fehlerZeigen("Namen")
end

-- ---------- 7. Fenster „Sprache wählen“ ----------
do
	local K1 = M.Enum.KeyCode
	local bild0 = cam.ViewportSize
	local p = Spielstand.von(ich)
	local raster, liste = finde(fenster, "Raster"), finde(fenster, "Liste")
	local menue: any = finde(pg, "Menue")
	local function feld(code: string): any return raster:FindFirstChild("Sprache_" .. code) end
	local function gewaehlt(): string
		local l = {}
		for _, b in raster:GetChildren() do
			if b.ClassName == "TextButton" and b:GetAttribute("Gewaehlt") then table.insert(l, (string.gsub(b.Name, "Sprache_", ""))) end
		end
		return table.concat(l, ",")
	end
	Gui.sprache("auto")
	Gui.menu(true, "mehr")
	pruefe("Fenster: Das Feld unter „Mehr“ zeigt die Weltkugel und die eingestellte Sprache, das Fenster ist noch zu", eingestellt() == "Deutsch" and sprachfeld():FindFirstChild("Bild") ~= nil and #sprachfeld().Bild:GetDescendants() > 5 and not fenster.Visible and menue.Visible, eingestellt())
	local deutsch = #reste(menue) -- so viele deutsche Wörter stehen auf der Seite
	druck(sprachfeld())
	-- Felder: jede Sprache in ihrem eigenen Namen, dazu „Automatisch“
	local falsch, zahl = {}, 0
	for _, l in Sprache.LISTE do
		local b = feld(l.code)
		if not b or b.Text ~= l.name or not b:GetAttribute("Fest") then table.insert(falsch, l.code) end
	end
	for _, b in raster:GetChildren() do
		if b.ClassName == "TextButton" then zahl += 1 end
	end
	pruefe("Fenster: Ein Tipp öffnet es, das Menü dahinter ist weg; 22 Sprachen in ihrem eigenen Namen und „Automatisch“", fenster.Visible and Wahl.offen and not menue.Visible and #falsch == 0 and zahl == 23 and feld("auto").Text == "Automatisch (wie in Roblox eingestellt)",
		zahl .. " Felder " .. table.concat(falsch, ", "))
	local rand = feld("de"):FindFirstChildOfClass("UIStroke")
	pruefe("Fenster: Ohne eigene Wahl ist „Automatisch“ hervorgehoben, und die Sprache, die dabei herauskommt, hat einen Rand", gewaehlt() == "auto" and rand ~= nil and rand.Thickness > feld("fr"):FindFirstChildOfClass("UIStroke").Thickness, gewaehlt())
	-- Maße: PC vier Spalten, Handy drei, jedes Feld mindestens 40 hoch, nichts überdeckt sich, alles liegt in der Liste
	local function masse(b: number, h: number): (number, number, boolean, boolean, string)
		cam.ViewportSize = M.Vector2.new(b, h)
		M.lauf(0.05)
		local spalten, reihen, niedrig, sauber = {}, {}, math.huge, true
		local felder = {}
		for _, l in Sprache.LISTE do table.insert(felder, feld(l.code)) end
		for i, f in felder do
			local o, g = f.AbsolutePosition, f.AbsoluteSize
			spalten[math.floor(o.X + 0.5)] = true
			reihen[math.floor(o.Y + 0.5)] = true
			niedrig = math.min(niedrig, g.Y)
			for n = i + 1, #felder do
				local o2, g2 = felder[n].AbsolutePosition, felder[n].AbsoluteSize
				if o.X < o2.X + g2.X - 0.5 and o2.X < o.X + g.X - 0.5 and o.Y < o2.Y + g2.Y - 0.5 and o2.Y < o.Y + g.Y - 0.5 then sauber = false end
			end
			if o.X < liste.AbsolutePosition.X or o.X + g.X > liste.AbsolutePosition.X + liste.AbsoluteSize.X - liste.ScrollBarThickness + 0.5 then sauber = false end
		end
		local a = feld("auto")
		niedrig = math.min(niedrig, a.AbsoluteSize.Y)
		if a.AbsolutePosition.Y + a.AbsoluteSize.Y > felder[1].AbsolutePosition.Y + 0.5 then sauber = false end
		-- das Fenster liegt ganz im Bild
		local fo, fg = fenster.AbsolutePosition, fenster.AbsoluteSize
		if fo.X < -0.5 or fo.Y < -0.5 or fo.X + fg.X > b + 0.5 or fo.Y + fg.Y > h + 0.5 then sauber = false end
		local ns = 0
		for _ in spalten do ns += 1 end
		local letzte = felder[#felder]
		local unten = letzte.Position.Y.Offset + letzte.Size.Y.Offset
		local rollt = liste.CanvasSize.Y.Offset > liste.AbsoluteSize.Y + 0.5
		if liste.CanvasSize.Y.Offset < unten then sauber = false end -- auch die letzte Reihe ist zu erreichen
		return ns, niedrig, sauber, rollt, string.format("%d×%d: %d Spalten, Felder %d hoch%s", b, h, ns, niedrig, if rollt then ", rollt" else "")
	end
	local gut, texte = true, {}
	for _, x in { { 1920, 1080, 4 }, { 1280, 720, 4 }, { 1024, 768, 4 }, { 667, 375, 3 }, { 740, 340, 3 }, { 568, 320, 3 }, { 844, 390, 3 } } do
		local ns, niedrig, sauber, rollt, t = masse(x[1], x[2])
		if ns ~= x[3] or niedrig < 40 or not sauber or (x[1] >= 1280 and rollt) then
			gut = false
			t ..= " ✗"
		end
		table.insert(texte, t)
	end
	pruefe("Fenster: PC vier Spalten ohne Rollen, Handy drei Spalten; jedes Feld mindestens 40 Bildpunkte hoch, nichts überdeckt sich, alles ist erreichbar", gut, table.concat(texte, " | "))
	-- am Handy steht die gewählte Sprache gleich im Bild, auch wenn sie ganz unten ist
	cam.ViewportSize = M.Vector2.new(667, 375)
	Wahl.zu()
	setzeTabelle("hi", PROBE)
	Gui.sprache("hi")
	Wahl.auf()
	local hi = feld("hi")
	local oben = hi.Position.Y.Offset + 2 - liste.CanvasPosition.Y
	pruefe("Fenster: Am Handy ist gleich zu der gewählten Sprache gerollt", liste.CanvasPosition.Y > 0 and oben >= 0 and oben + hi.Size.Y.Offset <= liste.AbsoluteSize.Y + 0.5, string.format("gerollt um %d, Feld bei %d bis %d von %d", liste.CanvasPosition.Y, oben, oben + hi.Size.Y.Offset, liste.AbsoluteSize.Y))
	Wahl.zu()
	Gui.sprache("auto")
	cam.ViewportSize = bild0
	M.lauf(0.05)

	-- Wählen: alles wechselt sofort, das Fenster geht zu, das Menü ist wieder da, der Server merkt es sich
	druck(sprachfeld())
	druck(feld("es"))
	local l = reste(menue)
	pruefe("Fenster: Nach der Wahl ist alles sofort umgestellt, das Fenster zu und das Menü wieder da; der Server merkt sie sich",
		Sprache.sprache == "es" and eingestellt() == "Español" and not fenster.Visible and menue.Visible and p.sprache == "es" and #l == 0, Sprache.sprache .. " / " .. eingestellt() .. " / " .. p.sprache .. " " .. table.concat(l, " | "))
	druck(sprachfeld())
	pruefe("Fenster: Die gewählte Sprache ist hervorgehoben, Überschrift und „Automatisch“ sind mit übersetzt", gewaehlt() == "es" and fenster:FindFirstChild("Titel").Text == P("Sprache wählen") and feld("auto").Text == P("Automatisch (wie in Roblox eingestellt)") and feld("fr").Text == "Français",
		gewaehlt() .. " / " .. fenster:FindFirstChild("Titel").Text)
	druck(feld("de"))
	pruefe("Fenster: Zurück auf Deutsch", Sprache.sprache == "de" and p.sprache == "de" and eingestellt() == "Deutsch" and deutsch >= 10 and #reste(menue) == deutsch, p.sprache .. ", " .. #reste(menue) .. " von " .. deutsch .. " Wörtern")
	-- Schließen ohne Wahl: ×
	druck(sprachfeld())
	druck(fenster:FindFirstChild("Zu"))
	pruefe("Fenster: „×“ schließt es, ohne etwas zu ändern", not fenster.Visible and not Wahl.offen and menue.Visible and p.sprache == "de" and Sprache.sprache == "de")
	-- Doppeltipp: Der zweite Tipp landet nicht auf dem Feld, das gerade aufgegangen ist
	Gui.klickZeit = -1
	sprachfeld().Activated:Fire()
	feld("fr").Activated:Fire()
	M.lauf(0.05)
	pruefe("Fenster: Ein Doppeltipp auf den Knopf wählt nicht gleich eine Sprache", fenster.Visible and Sprache.sprache == "de" and p.sprache == "de", Sprache.sprache)
	-- Nie zwei Fenster übereinander; mit dem Menü geht auch dieses Fenster zu
	Gui.deckt("kiste", true)
	local vorKiste = fenster.Visible
	Gui.deckt("kiste", false)
	druck(sprachfeld())
	local wiederAuf = fenster.Visible
	Gui.menu(false)
	pruefe("Fenster: Öffnet sich ein anderes Fenster oder schließt man das Menü, ist es zu", not vorKiste and wiederAuf and not fenster.Visible and not Gui.menuOffen, tostring(vorKiste) .. " / " .. tostring(wiederAuf) .. " / " .. tostring(fenster.Visible))
	pruefe("Fenster: Solange es offen ist, ist die Maus frei", finde(fenster, "MausFrei") ~= nil and finde(fenster, "MausFrei").Modal == true)

	-- Controller
	local eingabe0 = Gui.eingabe
	Gui.eingabe = function() return "pad" end
	Gui.menu(true, "spielen")
	druck(sprachfeld())
	local erst = GuiService.SelectedObject
	local zuText = fenster:FindFirstChild("Zu").Text
	taste(K1.ButtonB)
	local nachB, menueDa, danach = fenster.Visible, Gui.menuOffen and menue.Visible, GuiService.SelectedObject
	local danachGut = danach == sprachfeld()
	druck(sprachfeld())
	druck(feld("fr"))
	local nachWahl = GuiService.SelectedObject
	druck(sprachfeld())
	local gewaehltFr = GuiService.SelectedObject
	pruefe("Controller: Die aktuelle Wahl ist beim Öffnen schon ausgewählt; B schließt nur das Fenster, danach (auch nach einer neuen Wahl) ist wieder das Feld im Menü gewählt", nachWahl ~= nil and nachWahl.Name == "Mehr_sprache" and erst == feld("de") and gewaehltFr == feld("fr") and zuText == "× (B)" and not nachB and menueDa and danachGut,
		tostring(erst and erst.Name) .. " / " .. tostring(gewaehltFr and gewaehltFr.Name) .. " / " .. zuText .. " / " .. tostring(danach and danach.Name) .. " " .. tostring(danachGut) .. " / " .. tostring(nachWahl and nachWahl.Name))
	taste(K1.Escape)
	local nachEsc = fenster.Visible
	taste(K1.ButtonB)
	pruefe("Controller und Tastatur: Auch Esc schließt es; das nächste B schließt dann das Menü", not nachEsc and not Gui.menuOffen, tostring(nachEsc) .. " / " .. tostring(Gui.menuOffen))
	Gui.eingabe = eingabe0
	-- Automatisch: folgt Roblox, auch wenn dort während des Spiels umgestellt wird; eine eigene Wahl bleibt
	Gui.menu(true, "spielen")
	Orte.RobloxLocaleId = "es-mx"
	M.lauf(0.05)
	local eigene = Sprache.sprache
	druck(sprachfeld())
	druck(feld("auto"))
	local a, sa = Sprache.sprache, p.sprache
	Orte.RobloxLocaleId = "de-at"
	M.lauf(0.05)
	pruefe("Automatisch: Es gilt die Einstellung von Roblox, auch wenn sie sich im Spiel ändert; eine eigene Wahl bleibt davon unberührt", eigene == "fr" and a == "es" and sa == "auto" and Sprache.sprache == "de" and p.sprache == "auto" and eingestellt() == "Deutsch",
		eigene .. " / " .. a .. " / " .. sa .. " / " .. Sprache.sprache)
	-- Ist die Roblox-Einstellung nicht zu lesen, zählt das Gebiet des Kontos
	Orte.RobloxLocaleId = ""
	ich.LocaleId = "fr-ca"
	local konto = Wahl.gebiet()
	ich.LocaleId = "xx-yy"
	local fremd = Wahl.gebiet()
	Orte.RobloxLocaleId = "de-de"
	pruefe("Automatisch: Ohne Einstellung zählt das Gebiet des Kontos, Unbekanntes wird Englisch", konto == "fr" and fremd == "en" and Wahl.gebiet() == "de", konto .. " / " .. fremd)
	-- Unsinn ändert nichts
	pruefe("Fenster: Eine Sprache, die es nicht gibt, wird nicht übernommen", not Wahl.setzen("xx") and not Wahl.setzen(nil) and not Wahl.setzen(3) and Wahl.wahl == "auto" and Sprache.sprache == "de")
	Gui.sprache("de")
	fehlerZeigen("Fenster „Sprache wählen“")
end

-- ---------- 7b. Abstimmung am Handy, Taste M ----------
do
	local K1 = M.Enum.KeyCode
	local bild0 = cam.ViewportSize
	-- Unter den sieben Kacheln steht die Beschreibung der Kachel unter dem Zeiger. Sie schrumpft, bis sie passt: Gerechnet wird, wie klein die Schrift in der
	-- längsten Sprache wird (0,56 der Schriftgröße je lateinischem Buchstaben, dazu 5 % für den Umbruch), und ob das Feld ohne Rollen ganz zu sehen ist.
	local function masse(b: number, h: number): (number, number, string, boolean)
		cam.ViewportSize = M.Vector2.new(b, h)
		Gui.menu(false)
		M.lauf(0.1)
		Gui.menu(true, "abstimmung")
		M.lauf(0.05)
		local feld, l = pg:FindFirstChild("Abstimmung", true), pg:FindFirstChild("Beschreibung", true)
		if not feld or not l then return 0, 0, "fehlt", false end
		local kacheln, kleinste, wo = 0, 99, ""
		local gross = l:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize
		for i, w in Gui.stand.wahl or {} do
			local k = feld:FindFirstChild("Wahl" .. i)
			if not k then continue end
			kacheln += 1
			k.MouseEnter:Fire()
			if string.find(l.Text, w.text, 1, true) == nil then return kacheln, 0, "falsche Beschreibung bei " .. w.modus, false end
			for _, code in Sprache.LISTE do
				Sprache.setzen(code.code)
				local lang = Sprache.breite(Sprache.t("Passt zu deiner Aufgabe · " .. w.text)) * 0.56 * 1.05
				local s = gross
				while s > 5 and math.ceil(lang * s / l.AbsoluteSize.X) * s * 1.15 > l.AbsoluteSize.Y do s -= 0.5 end
				if s < kleinste then kleinste, wo = s, w.modus .. " " .. code.code end
			end
			Sprache.setzen("de")
			k.MouseLeave:Fire()
		end
		local f = l:FindFirstAncestorOfClass("ScrollingFrame")
		return kacheln, kleinste, wo, l.AbsolutePosition.Y + l.AbsoluteSize.Y <= f.AbsolutePosition.Y + f.AbsoluteSize.Y + 0.5
	end
	local k1, s1, wo1, ganz1 = masse(568, 320)
	local k2, s2, wo2, ganz2 = masse(1280, 720)
	cam.ViewportSize = bild0
	pruefe("Abstimmung: Die Beschreibung jeder der sieben Spielarten passt in allen 22 Sprachen – am kleinsten Handy mit mindestens 9 Punkten Schrift und ohne Rollen, am PC mit mindestens 12", k1 == 7 and k2 == 7 and s1 >= 9 and s2 >= 12 and ganz1 and ganz2,
		string.format("Handy %.1f (%s), ganz zu sehen %s | PC %.1f (%s), ganz zu sehen %s", s1, wo1, tostring(ganz1), s2, wo2, tostring(ganz2)))
	-- Französische Tastatur: Roblox nennt Tasten nach ihrem Platz auf der englischen. Die Taste mit dem Aufdruck M heißt dort „Semikolon“
	local function tippe(k: any): boolean
		UIS.InputBegan:Fire({ UserInputType = M.Enum.UserInputType.Keyboard, KeyCode = k }, false)
		UIS.InputEnded:Fire({ UserInputType = M.Enum.UserInputType.Keyboard, KeyCode = k }, false)
		M.lauf(0.05)
		return Gui.menuOffen
	end
	Gui.menu(false)
	local vorher = tippe(K1.Semicolon) -- gewöhnliche Tastatur: Die Taste tut nichts
	rawset(UIS, "GetStringForKeyCode", function(_: any, k: any): string return if k == K1.Semicolon then "M" elseif k == K1.M then "," else k.Name end)
	local auf, zu, andere = tippe(K1.Semicolon), tippe(K1.Semicolon), tippe(K1.P)
	local platz = tippe(K1.M)
	rawset(UIS, "GetStringForKeyCode", nil)
	Gui.menu(false)
	pruefe("Taste M: Auch auf einer französischen Tastatur öffnet und schließt die Taste mit dem Aufdruck M das Menü, andere Tasten nicht", not vorher and auf and not zu and not andere and platz,
		tostring(vorher) .. " / " .. tostring(auf) .. " / " .. tostring(zu) .. " / " .. tostring(andere) .. " / " .. tostring(platz))
	fehlerZeigen("Abstimmung am Handy, Taste M")
end

-- ---------- 7c. Bedienung: Controller, Handy, Meldungen, Uhren ----------
do
	local mb: any = finde(pg, "Menue")
	local seiteB: any = finde(mb, "Inhalt")
	local bildB0, eingabeB0 = cam.ViewportSize, Gui.eingabe
	local function geraetB(b: number, h: number)
		cam.ViewportSize = M.Vector2.new(b, h)
		M.lauf(0.05)
	end
	local function matchB(modus: string, mehr: any?): any -- ein eigener Stand mitten im Match (der Server ist noch in der Pause)
		local s = table.clone(standLetzt)
		s.phase, s.modus, s.modusName, s.modusText, s.karte, s.wartet, s.rest, s.ziel, s.ergebnis, s.podest, s.sieger, s.untaetig = "spiel", modus, modus, "", "Werkhalle", false, 100, 20, nil, nil, nil, nil
		s.tafel = { { id = 1, uid = ich.UserId, name = "Tester", k = 3, t = 1, team = 0, farbe = M.Color3.new(1, 1, 1), lebt = true, stufe = 1, punkte = 1250, serie = 0, lv = 12 } }
		s.teams, s.runde, s.zombies, s.stufen = { 0, 0 }, 1, 3, 12
		for k, v in mehr or {} do s[k] = v end
		return s
	end
	local function knoepfeB(): { any }
		local l = {}
		for _, o in seiteB:GetDescendants() do
			if o.ClassName == "TextButton" and not rawget(o, "_weg") then table.insert(l, o) end
		end
		return l
	end
	local function basisB(rep: number): any
		local function seite(): any
			return { hp = 900, mhp = 2000, sh = 0, emp = 0, rep = rep, bau = { { n = 1, lv = 1 }, { n = 0, lv = 1 }, { n = 0, lv = 1 }, { n = 0, lv = 1 } }, raus = false }
		end
		local warum = {}
		for was = 0, 23 do warum[tostring(was)] = "" end
		if rep > 0 then warum["4"] = "warte" end -- Reparatur: So sagt es auch der Server (Raketen.warum)
		return { seiten = { seite(), seite() }, team = 0, schrott = 1234, plus = 14, endspurt = false, funk = { o = 0, c = 1, p = 60 }, raketen = 0, warum = warum, heilen = "", heilPreis = 45 }
	end
	do -- bedienung-1
		local p = Spielstand.von(ich)
		local coins0 = p.coins
		p.coins = 50000
		Spielstand.senden(ich)
		M.lauf(0.05)
		Gui.eingabe = function() return "pad" end
		Gui.menu(false)
		Gui.menu(true, "skins")
		M.lauf(0.05)
		local vorschau: any = finde(mb, "Vorschau")
		local kacheln = {}
		for _, o in seiteB:GetDescendants() do if o.Name == "Kachel" then table.insert(kacheln, o) end end
		druck(kacheln[4])
		local kaufen = finde(vorschau, "Kaufen")
		GuiService.SelectedObject = kaufen
		local vorher = kaufen.Text
		druck(kaufen)
		M.lauf(0.3)
		local jetzt: any = GuiService.SelectedObject
		pruefe("Controller: Nach „Kaufen“ in der Vorschau bleibt der Knopf dort gewählt und springt nicht hinauf zum Reiter", jetzt ~= nil and jetzt ~= kaufen and not rawget(jetzt, "_weg") and jetzt:IsDescendantOf(vorschau),
			vorher .. " → " .. tostring(jetzt and jetzt.Text))
		p.coins = coins0
		Spielstand.senden(ich)
		M.lauf(0.05)
		Gui.menu(false)
		Gui.eingabe = eingabeB0
	end
	do -- bedienung-2
		local stand0 = Gui.stand
		Gui.eingabe = function() return "pad" end
		Gui.menu(false)
		Gui.standNeu(matchB("rk", { rk = basisB(0) }))
		local BM = geladen["client/Basismenue"]
		BM.stand(Gui.stand)
		Gui.menu(true, "rkshop") -- liegt seit dem Umbau am Bildrand: Das Steuerkreuz wählt die Zeile, die erste ist gewählt
		local basis: any = pg:FindFirstChild("Basismenue", true)
		basis = basis and basis:FindFirstChild("Zeile1", true)
		local basisGut = BM.offen and not Gui.menuOffen and BM.wahl == 1 and basis ~= nil and basis:FindFirstChildOfClass("UIStroke").Transparency == 0
		Gui.menu(false)
		Gui.standNeu(stand0)
		Gui.menu(false)
		Gui.eingabe = eingabeB0
		pruefe("Controller: Das Basis-Menü geht mit dem ersten Kauf gewählt auf, nicht mit einem Reiter des Hauptmenüs", basisGut, tostring(basis and basis.Text))
	end
	do -- bedienung-3
		local GL = geladen["client/GestenLeiste"]
		local lobby0 = GL.inLobby
		GL.inLobby = function(): boolean return true end
		Gui.menu(false)
		Gui.eingabe = function() return "pad" end
		GL.zeigen(true)
		local auf = GL.offen
		taste(M.Enum.KeyCode.ButtonB)
		local zu = not GL.offen
		GL.zeigen(false)
		GL.inLobby = lobby0
		Gui.menu(false)
		Gui.eingabe = eingabeB0
		pruefe("Controller: B schließt die Gesten-Leiste (das Steuerkreuz wählt darin nur die Kacheln)", auf and zu, tostring(auf) .. " / " .. tostring(zu))
	end
	do -- bedienung-4
		Gui.zustand(false, true, true)
		local vor = Gui.zustandText.Text
		Gui.tot()
		local tot = Gui.zustandText.Text
		Gui.zustand(true, false)
		Gui.keineWaffe()
		local lobby = Gui.zustandText.Text
		pruefe("Anzeige: Nach dem Tod und in der Lobby steht unter dem Fadenkreuz nicht mehr „geduckt“, „Schild bereit“ oder „STARTSCHUTZ“", vor ~= "" and tot == "" and lobby == "", "„" .. vor .. "“ → „" .. tot .. "“ / „" .. lobby .. "“")
	end
	do -- volles Match mit Bots für Neulinge: elf Zeilen passen am Handy in die Tafel (375 hoch, oben 58 weg, davon 0,8)
		local stand0, klein0 = Gui.stand, Hud.klein
		local s = matchB("dm")
		for i = 1, 11 do
			s.tafel[i] = table.clone(s.tafel[1])
			s.tafel[i].uid, s.tafel[i].id, s.tafel[i].name = 700 + i, i, "Bot" .. i
		end
		Gui.standNeu(s)
		Gui.tafelZeigen(true)
		-- jede Zeile liegt ganz in der Tafel und die Tafel ganz im Bild; gleich für zwei Teams
		local flaeche, alt, falsch = Gui.tafel.Parent, Gui.tafel.Parent.AbsoluteSize, {}
		for _, g in { { 568, 262 }, { 667, 317 }, { 844, 332 }, { 1280, 662 } } do
			for _, art in { "dm", "rk" } do
				s.modus = art
				for i, e in s.tafel do e.team = if art == "rk" then i % 2 else nil end
				rawset(flaeche, "AbsoluteSize", M.Vector2.new(g[1], g[2]))
				Gui.tafelNeu()
				local h, n = Gui.tafel.Size.Y.Offset, 0
				for _, z in geladen["client/Punktetafel"].zeilen() do
					n += 1
					local r = z.rahmen
					if r.Parent.Position.Y.Offset + r.Position.Y.Offset + r.Size.Y.Offset > h then table.insert(falsch, "Zeile ragt hinaus") end
					if r.Size.Y.Offset < 12 or z.name.TextSize < 9 or z.name.Size.X.Offset < 40 then table.insert(falsch, g[1] .. " " .. art .. ": zu klein, Name " .. z.name.Size.X.Offset .. " breit") end
				end
				if n ~= 11 or h > g[2] * 0.9 or Gui.tafel.Size.X.Offset > g[1] then table.insert(falsch, g[1] .. "x" .. g[2] .. " " .. art .. ": " .. n .. " Zeilen, " .. h .. " hoch") end
			end
		end
		rawset(flaeche, "AbsoluteSize", alt)
		Hud.klein = klein0
		pruefe("Punktetafel: Elf Zeilen (acht Spieler, drei Bots) passen am Handy und am PC hinein, auch in zwei Teams", #falsch == 0, table.concat(falsch, " · "))
		Gui.tafelZeigen(false)
		Gui.standNeu(stand0)
		Gui.menu(false)
	end
	do -- bedienung-6
		local stand0 = Gui.stand
		local s = matchB("zm")
		s.tafel[1].name, s.tafel[1].punkte = "MaximilianDerGrosse1", 12345
		s.tafel[2] = table.clone(s.tafel[1])
		s.tafel[2].uid, s.tafel[2].id, s.tafel[2].name, s.tafel[2].punkte = 77, 2, "Rosti", 40
		Gui.standNeu(s)
		Gui.tafelZeigen(true)
		Gui.tafelNeu()
		local lang, kurz = nil :: any, nil :: any
		for _, o in beschriftungen(Gui.tafel) do
			if string.find(o.Text, "MaximilianDerGrosse1", 1, true) then lang = o elseif string.find(o.Text, "Rosti", 1, true) then kurz = o end
		end
		pruefe("Punktetafel: Ein langer Name endet vor den Zahlen (abgeschnitten mit Punkten), er läuft nie hinein", lang ~= nil and kurz ~= nil and lang.TextTruncate == M.Enum.TextTruncate.AtEnd and lang.Position.X.Offset + lang.Size.X.Offset <= geladen["client/Punktetafel"].zeilen()[1].zahlen[1].Position.X.Offset, tostring(lang and lang.Size.X.Offset))
		Gui.tafelZeigen(false)
		Gui.standNeu(stand0)
		Gui.menu(false)
	end
	do -- bedienung-7
		local stand0 = Gui.stand
		local geldB: any = mb:FindFirstChild("Geld")
		geraetB(667, 375)
		Gui.menu(true, "spielen")
		local handyMenue, gross = geldB.Visible, 0
		for _, o in beschriftungen(mb) do if o.Text == "BLECHDUELL" then gross = o.TextSize end end
		Gui.menu(false)
		Gui.standNeu(stand0)
		Gui.menu(false)
		cam.ViewportSize = bildB0
		M.lauf(0.05)
		pruefe("Handy: Am kleinen Bildschirm ist „BLECHDUELL“ 24 statt 28 hoch, Level und Coins stehen daneben", handyMenue and gross == 24, tostring(handyMenue) .. " / " .. gross)
	end
	do -- bedienung-8: das Feld „Sprache“ unter „Mehr“ zeigt den Namen der Sprache, ganz und in einer Zeile
		local vor, l = Sprache.sprache, {}
		for _, g in { { 667, 375 }, { 1280, 720 } } do
			geraetB(g[1], g[2])
			local wer = {}
			for _, x in Sprache.LISTE do
				Gui.sprache(x.code)
				M.lauf(0.02)
				local o: any = sprachfeld():FindFirstChild("Eingestellt")
				if o.Text ~= x.name then table.insert(l, x.code .. ": „" .. o.Text .. "“") end
				if wer[o.Text] then table.insert(l, wer[o.Text] .. " und " .. x.code .. " gleich") end
				wer[o.Text] = x.code
				if Sprache.breite(o.Text) * 0.6 * o.TextSize > o.AbsoluteSize.X then table.insert(l, g[1] .. " " .. x.code .. " zu breit") end
			end
		end
		Gui.sprache(vor)
		cam.ViewportSize = bildB0
		M.lauf(0.05)
		pruefe("Sprachfeld: Am Handy und am PC steht unter der Weltkugel der ganze Name jeder der 22 Sprachen, in einer Zeile, keiner doppelt", #l == 0, table.concat(l, " | "))
	end
	do -- bedienung-9
		local l, gut = {}, true
		for _, g in { { 1280, 720 }, { 1366, 768 }, { 1920, 1080 }, { 1080, 810 } } do
			geraetB(g[1], g[2])
			Gui.menu(false)
			Gui.menu(true, "kisten")
			M.lauf(0.05)
			local y = Hud.teile.meldungen.Position.Y.Offset
			local hoch = math.min(mb:FindFirstChildOfClass("UISizeConstraint").MaxSize.Y, mb.Size.Y.Scale * g[2] + mb.Size.Y.Offset)
			local reiter = math.floor(g[2] / 2 + mb.Position.Y.Offset - hoch / 2 + finde(mb, "Bereich_spielen").AbsolutePosition.Y - mb.AbsolutePosition.Y) -- eine Meldung ist 34 hoch
			if y + 34 > reiter then gut = false end
			table.insert(l, g[1] .. "×" .. g[2] .. ": Meldung bis " .. y + 34 .. ", Reiter ab " .. reiter)
		end
		Gui.menu(false)
		cam.ViewportSize = bildB0
		M.lauf(0.05)
		pruefe("Meldungen: Bei offenem Menü liegen sie auch am PC und Tablet über der Leiste, nicht darauf", gut, table.concat(l, " | "))
	end
	do -- bedienung-10
		local E = geladen["client/Einstieg"]
		local rahmen: any = finde(pg, "SchrittGeschafft")
		local function mit(fertig: boolean): any
			local p = table.clone(Gui.profil)
			p.einsteiger = table.clone(p.einsteiger)
			p.einsteiger.schritte = table.clone(p.einsteiger.schritte)
			p.einsteiger.schritte[4] = table.clone(p.einsteiger.schritte[4])
			p.einsteiger.schritte[4].fertig = fertig
			return p
		end
		Gui.menu(false)
		Gui.menu(true, "kisten")
		M.lauf(8)
		E.neuesProfil(mit(false))
		E.neuesProfil(mit(true))
		M.lauf(0.8)
		local da, y = rahmen.Visible, rahmen.Position.Y
		E.neuesProfil(Gui.profil)
		M.lauf(6)
		Gui.menu(false)
		pruefe("„Schritt geschafft“: Bei offenem Menü erscheint es am unteren Rand und nicht auf den Reitern", da and y.Scale == 1 and y.Offset + 48 <= 0, tostring(da) .. " / " .. tostring(y.Scale) .. " / " .. tostring(y.Offset))
	end
	do -- bedienung-11
		local stand0 = Gui.stand
		Gui.menu(false)
		Gui.standNeu(matchB("rk", { rk = basisB(30) }))
		local BM = geladen["client/Basismenue"]
		BM.stand(Gui.stand)
		BM.zeigen(true, 4)
		for i, z in BM.ABTEILE[4].zeilen do if z.id == "rep" then BM.waehlen(i) end end
		local function uhr(): string
			for _, o in beschriftungen(pg:FindFirstChild("Basismenue", true)) do
				local t = string.match(o.Text, "wieder in (%d+) s")
				if t then return t end
			end
			return "?"
		end
		local a = uhr()
		Gui.standNeu(matchB("rk", { rk = basisB(12) }))
		BM.stand(Gui.stand)
		local b = uhr()
		Gui.menu(false)
		Gui.standNeu(stand0)
		Gui.menu(false)
		pruefe("Basis-Menü: „Reparatur (wieder in … s)“ zählt mit, solange das Menü offen ist", a == "30" and b == "12", a .. " → " .. b)
	end
	do -- bedienung-12
		local p0 = Gui.profil
		local p = table.clone(p0)
		p.geschenk = table.clone(p.geschenk)
		p.geschenk.da, p.geschenk.rest = false, 7200
		Gui.menu(false)
		Gui.profilNeu(p)
		p.geschenk.seit = M.jetzt() - 3600 -- das Profil kam vor einer Stunde
		Gui.menu(true, "kisten")
		local t = string.match(alleTexte(seiteB), "Nächstes Geschenk in ([^\n]+)")
		Gui.menu(false)
		Gui.profilNeu(p0)
		pruefe("Tagesgeschenk: „Nächstes Geschenk in …“ läuft weiter, auch wenn kein neuer Spielstand kommt (wie die Uhr des Tagesshops)", t == "0 h 59 min" or t == "1 h 0 min", tostring(t))
	end
	do -- bedienung-13
		local p0 = Gui.profil
		local function rote(coins: number, gems: number): number
			local p = table.clone(p0)
			p.coins, p.gems = coins, gems
			Gui.profilNeu(p)
			local n = 0
			for _, s in { "pass", "kistenkauf", "tagesshop" } do
				Gui.menu(false)
				Gui.menu(true, s)
				for _, b in knoepfeB() do
					if (string.find(b.Text, "%d Coins$") or string.find(b.Text, "%d Juwelen$")) and b.BackgroundTransparency < 0.5 and b.BackgroundColor3.R > 0.9 and b.BackgroundColor3.G < 0.3 then n += 1 end
				end
			end
			Gui.menu(false)
			return n
		end
		local arm, reichB = rote(0, 0), rote(1e6, 1e4)
		Gui.profilNeu(p0)
		pruefe("Menü: Ein Kaufknopf leuchtet nur rot, wenn man ihn bezahlen kann (Pass+, Titan-Kiste und Angebote wie alle anderen)", arm == 0 and reichB >= 10, "ohne Geld " .. arm .. ", reich " .. reichB)
	end
	do -- bedienung-14
		local p0 = Gui.profil
		local l, gut = {}, true
		for _, da in { false, true } do
			for _, g in { { 667, 375 }, { 1280, 720 } } do
				local p = table.clone(p0)
				p.boxes = { b = 1, g = 0, m = 0, t = 0 }
				p.geschenk = table.clone(p.geschenk)
				p.geschenk.da = da
				geraetB(g[1], g[2])
				Gui.menu(false)
				Gui.profilNeu(p)
				Gui.menu(true, "kisten")
				local sammler, kiste, geschenk = finde(seiteB, "SammlerZeile").LayoutOrder, 999, finde(seiteB, "GeschenkZeile").LayoutOrder
				for _, b in knoepfeB() do if b.Text == "Öffnen" then kiste = b.Parent.LayoutOrder end end
				-- der Tagesshop hat seit dem Umbau seinen eigenen Reiter daneben: Auf dieser Seite wird nichts verkauft
				if kiste > sammler or (da and geschenk > kiste) or finde(seiteB, "ShopKopf") ~= nil or finde(mb, "Seite_tagesshop") == nil then gut = false end
				table.insert(l, geschenk .. "/" .. kiste .. "/" .. sammler)
			end
		end
		Gui.menu(false)
		Gui.profilNeu(p0)
		cam.ViewportSize = bildB0
		M.lauf(0.05)
		pruefe("Seite „Kisten“: Eine Kiste, die bereitliegt, steht ganz oben (ein wartendes Geschenk darüber), der Tagesshop liegt im Reiter daneben", gut, "Plätze Geschenk/Kiste/Sammlung: " .. table.concat(l, "  "))
	end
	do -- bedienung-15
		local gesendet = {}
		local altS, altC = M.meta.METH.FireServer, M.meta.METH.FireClient
		M.meta.METH.FireServer = function(s: any, was: any, ...: any)
			if was == "perk" then table.insert(gesendet, (...)) return end
			return altS(s, was, ...)
		end
		M.meta.METH.FireClient = function(s: any, ...: any) -- der Server ist in der Pause: Sein Stand nähme die Karten gleich wieder weg
			if s.Name == "Stand" then return end
			return altC(s, ...)
		end
		Gui.menu(false)
		local karten = {}
		for i = 1, 2 do karten[i] = { id = geladen["shared/PerkDaten"].LISTE[i].id, n = "Name", d = "Text", farbe = "#ffffff", selten = "Selten", stufe = 1, max = 3 } end
		Gui.klWahl(karten, 20)
		Gui.wahlKarten()[1].Activated:Fire()
		local sofort, offen = #gesendet, Gui.wahlFenster.Visible
		M.lauf(0.7)
		Gui.wahlKarten()[2].Activated:Fire()
		Gui.klWahl(nil)
		M.meta.METH.FireServer, M.meta.METH.FireClient = altS, altC
		Gui.menu(false)
		Gui.klWahl(karten, 20)
		local vorMenue = Gui.wahlFenster.Visible
		Gui.menu(true)
		pruefe("Fähigkeiten-Wahl: Geht das Menü auf, sind die Karten sofort weg und liegen nicht noch bis zu eine Sekunde darüber", vorMenue and not Gui.wahlFenster.Visible, tostring(vorMenue) .. " / " .. tostring(Gui.wahlFenster.Visible))
		local standAlt = Gui.stand
		Gui.stand = { phase = "spiel", modus = "kl", klPhase = "wahl", klWahl = karten, rest = 18 }
		Gui.menu(false)
		local wiederDa = Gui.wahlFenster.Visible
		Gui.menu(true)
		Gui.stand = { phase = "spiel", modus = "kl", klPhase = "kampf", rest = 80 }
		Gui.klWahl(nil)
		Gui.menu(false)
		pruefe("Fähigkeiten-Wahl: Geht das Menü zu, sind die Karten sofort wieder da – ohne laufende Wahl kommt keine", wiederDa and not Gui.wahlFenster.Visible, tostring(wiederDa) .. " / " .. tostring(Gui.wahlFenster.Visible))
		Gui.stand = standAlt
		Gui.klWahl(nil)
		Gui.menu(false)
		pruefe("Fähigkeiten-Wahl: Wer gerade noch springt, lädt oder schießt, wählt nicht aus Versehen – die Karten nehmen erst nach 0,6 s einen Druck an", sofort == 0 and offen and #gesendet == 1 and gesendet[1] == 2,
			"sofort " .. sofort .. ", danach Karte " .. tostring(gesendet[#gesendet]))
	end
	do -- bedienung-16
		local Zi = geladen["shared/Ziele"]
		local alt = Zi.bereit
		Zi.bereit = function(_: any): any return { geschenk = true, kisten = 3, pass = 2, sammler = true, code = true, alle = 8 } end
		Gui.menu(false)
		Gui.menu(true, "spielen")
		local karte = finde(seiteB, "Ziel3")
		local t = ""
		for _, o in beschriftungen(karte) do if string.find(o.Text, "Kisten: 3", 1, true) then t = o.Text end end
		Zi.bereit = alt
		Gui.menu(false)
		local _, n = string.gsub(t, "·", "")
		pruefe("Karte „Liegt für dich bereit“: Unter dem ersten stehen höchstens zwei weitere Dinge, sonst wird die Schrift 7 Bildpunkte klein", n == 1, t)
	end
	do -- bedienung-17
		local E = geladen["client/Einstieg"]
		local zeileZ: any = finde(finde(pg, "NaechstesZiel"), "TextLabel")
		local function zeigt(stimme: boolean): string
			local p = table.clone(Gui.profil)
			p.serie = table.clone(p.serie)
			p.serie.geholt = false
			p.einsteiger = table.clone(p.einsteiger)
			p.einsteiger.naechster = if stimme then 2 else 1
			E.neuesProfil(p)
			M.lauf(0.6)
			return zeileZ.Text
		end
		Gui.menu(false)
		local neuling, danach = zeigt(false), zeigt(true)
		E.neuesProfil(Gui.profil)
		pruefe("Lobby: Wer noch nie abgestimmt hat, liest unten zuerst „Wähle dein erstes Match“, erst danach „Dein Tagesgeschenk wartet“", string.find(neuling, "Nächstes Ziel: ", 1, true) == 1 and string.find(danach, "Dein Tagesgeschenk wartet", 1, true) == 1, neuling .. " → " .. danach)
	end
	do -- bedienung-18
		local p = Spielstand.von(ich)
		local coins0 = p.coins
		local function kaufe(coins: number, welche: number): number -- so oft kommt der Kauf-Ton
			p.coins = coins
			Spielstand.senden(ich)
			M.lauf(0.3)
			Gui.menu(false)
			Gui.menu(true, "skins")
			M.lauf(0.05)
			local kacheln = {}
			for _, o in seiteB:GetDescendants() do if o.Name == "Kachel" then table.insert(kacheln, o) end end
			druck(kacheln[welche])
			M.lauf(0.5)
			local ab, n = #M.gespielt, 0
			druck(finde(finde(mb, "Vorschau"), "Kaufen"))
			M.lauf(0.6)
			for i = ab + 1, #M.gespielt do if M.gespielt[i].name == "kauf" then n += 1 end end
			return n
		end
		local genug, zuWenig = kaufe(50000, 7), kaufe(5, 8)
		p.coins = coins0
		Spielstand.senden(ich)
		M.lauf(0.05)
		Gui.menu(false)
		pruefe("Ton: Ein Kauf klingt genau einmal – und gar nicht, wenn die Coins nicht reichen", genug == 1 and zuWenig == 0, "genug Coins " .. genug .. "-mal, zu wenig " .. zuWenig .. "-mal")
	end
	do -- bedienung-19
		local lebenZ: any, muniZ: any = finde(Hud.teile.leben, "Zahl"), finde(Hud.teile.muni, "Zahl")
		local muniDa = Hud.teile.muni.Visible
		local function umriss(): string return string.format("%.1f %.1f", lebenZ.TextStrokeTransparency, muniZ.TextStrokeTransparency) end
		Hud.leben(20, 100)
		Hud.munition(0, 30, "Blaster")
		local rot = umriss()
		Hud.leben(100, 100)
		Hud.munition(30, 30, "Blaster")
		local weiss = umriss()
		Hud.teile.muni.Visible = muniDa
		local rang = geladen["client/Werk"].umriss(M.Color3.fromRGB(255, 90, 78)) -- „Titanenbrecher“, Level 40 bis 49
		pruefe("Rote Zahl bei wenig Leben und leerem Magazin: kräftiger dunkler Umriss wie bei aller roten Schrift auf Glas, bei weißen Zahlen ein feinerer", rot == "0.2 0.2" and weiss == string.format("%.1f %.1f", geladen["client/Glas"].UMRISS, geladen["client/Glas"].UMRISS) and rang == 0.3, rot .. " / " .. weiss .. " / Rang " .. rang)
	end
	fehlerZeigen("Bedienung")
end

-- ---------- 8. Speichern auf dem Server ----------
do
	local p = Spielstand.von(ich)
	local Aktion = Netz.holen("Aktion")
	local nicht = {}
	for _, l in Sprache.LISTE do
		Aktion:FireServer("sprache", l.code)
		M.lauf(0.05)
		if p.sprache ~= l.code then table.insert(nicht, l.code) end
	end
	Aktion:FireServer("sprache", "auto")
	M.lauf(0.05)
	pruefe("Speichern: Der Server nimmt jede Sprache der Liste und „auto“", #nicht == 0 and p.sprache == "auto", if #nicht > 0 then table.concat(nicht, ", ") else nil)
	Aktion:FireServer("sprache", "pl")
	M.lauf(0.05)
	local durch = {}
	for _, x in { "xx", "DE", "de-de", "", " de", "auto ", "Auto", string.rep("de", 5000), 5, true, 0 / 0, {}, { "de" }, { code = "de" }, M.Vector3.new(1, 2, 3) } :: { any } do
		Aktion:FireServer("sprache", x)
		M.lauf(0.05)
		if p.sprache ~= "pl" then table.insert(durch, tostring(x)) end
		p.sprache = "pl"
	end
	Aktion:FireServer("sprache", nil)
	Aktion:FireServer("sprache")
	M.lauf(0.05)
	fehlerZeigen("Unsinn als Sprache")
	pruefe("Speichern: Unsinn wird nicht angenommen und stört den Server nicht", #durch == 0 and p.sprache == "pl", if #durch > 0 then string.sub(table.concat(durch, ", "), 1, 200) else nil)
	Aktion:FireServer("sprache", "auto")
	-- alte und kaputte Spielstände
	local function kommt(id: number, stand: any): any
		M.lager["u" .. id] = stand
		local s = M.spieler("Alt" .. id, id)
		Sp.PlayerAdded:Fire(s)
		M.lauf(0.3)
		return s
	end
	local function geht(s: any)
		Sp.PlayerRemoving:Fire(s)
		s.Parent = nil
		M.lauf(0.3)
	end
	local ergebnis, soll = {}, { "de", "en", "", "", "", "", "ja", "auto" }
	for i, sprache in { "de", "en", "", "xx", 7, false, "ja", "auto" } :: { any } do
		local s = kommt(2200 + i, { coins = 1000 + i, xp = 0, sprache = if sprache == false then nil else sprache })
		local x = Spielstand.von(s)
		ergebnis[i] = if x and x.coins == 1000 + i then tostring(x.sprache) else "?"
		geht(s)
	end
	pruefe("Speichern: Alte Spielstände („de“, „en“, nichts) gelten weiter, eine unbekannte Sprache zählt wie keine Wahl; die Coins bleiben", table.concat(ergebnis, ",") == table.concat(soll, ","), table.concat(ergebnis, ","))
	local s = kommt(2300, { coins = 5, xp = 0 })
	Spielstand.aktion(s, "sprache", "zh-hant")
	geht(s)
	local gespeichert = M.lager["u2300"].sprache
	s = M.spieler("Alt2300", 2300)
	Sp.PlayerAdded:Fire(s)
	M.lauf(0.3)
	pruefe("Speichern: Beim nächsten Besuch gilt die gewählte Sprache wieder", gespeichert == "zh-hant" and Spielstand.von(s).sprache == "zh-hant", tostring(gespeichert))
	geht(s)
	-- Hinweis an den Geräten der Lobby: Steht er gerade da, wechselt auch er
	local PPS = game:GetService("ProximityPromptService")
	local pr: any = M.Instance.new("ProximityPrompt")
	pr:SetAttribute("AktionDe", "Öffnen")
	pr:SetAttribute("DingDe", "ARSENAL")
	PPS.PromptShown:Fire(pr)
	local de = pr.ActionText .. " " .. pr.ObjectText
	Gui.sprache("es")
	local es = pr.ActionText .. " " .. pr.ObjectText
	Gui.sprache("de")
	local wieder = pr.ActionText .. " " .. pr.ObjectText
	PPS.PromptHidden:Fire(pr)
	Gui.sprache("es")
	local weg = pr.ActionText .. " " .. pr.ObjectText
	Gui.sprache("de")
	pruefe("Wechsel: Auch der Hinweis „Öffnen“ an einem Gerät der Lobby wechselt, solange er zu sehen ist", de == "Öffnen ARSENAL" and es == P("Öffnen") .. " " .. P("ARSENAL") and wieder == de and weg == de, de .. " → " .. es)
	fehlerZeigen("Speichern der Sprache")
end

-- ---------- 9. Ladebild ----------
do
	local L: any = req(game:GetService("ReplicatedFirst"):FindFirstChild("Ladetexte"))
	local falsch = {}
	for _, l in Sprache.LISTE do
		local t = L.TEXTE[l.code]
		if not t or #t ~= #L.TEXTE.de then table.insert(falsch, l.code) end
	end
	pruefe("Ladebild: Texte in allen Sprachen, gleich viele", #falsch == 0 and #L.TEXTE.de >= 5, if #falsch > 0 then "es fehlen: " .. table.concat(falsch, ", ") else #L.TEXTE.de .. " Texte")
	-- dieselben Gebiete wie im Übersetzer; zu jedem steht der richtige Text da
	local function zeigt(gebiet: string): (string, string)
		Orte.RobloxLocaleId = gebiet
		ich:SetAttribute("Bereit", nil)
		skript("first/Ladebild", game:GetService("ReplicatedFirst"))
		M.lauf(0.25)
		local bild = pg:FindFirstChild("Ladebild")
		local texte = {}
		for _, o in beschriftungen(bild) do
			if o.Text ~= "BLECHDUELL" and o.Text ~= "" then table.insert(texte, o.Text) end
		end
		ich:SetAttribute("Bereit", true)
		M.lauf(3)
		local code = Sprache.ausGebiet(gebiet)
		local t = L.TEXTE[code] or {}
		if #texte ~= 2 then return code, #texte .. " Texte" end
		for _, x in texte do
			if not table.find(t, x) then return code, x end
		end
		return code, ""
	end
	falsch = {}
	local gesehen = {}
	for _, g in { "de-de", "en-us", "es-mx", "pt-pt", "id-id", "ms-my", "sv-se", "xx", "", "zh-tw", "zh-cn", "fil-ph", "tl-ph" } do
		local code, x = zeigt(g)
		if L.TEXTE[code] then
			table.insert(gesehen, g .. "=" .. code)
			if x ~= "" then table.insert(falsch, g .. ": " .. x) end
		end
	end
	Orte.RobloxLocaleId = "de-de"
	fehlerZeigen("Ladebild")
	pruefe("Ladebild: Tipp und Status stehen in der Sprache der Roblox-Einstellung da, Unbekanntes auf Englisch", #falsch == 0 and pg:FindFirstChild("Ladebild") == nil, if #falsch > 0 then table.concat(falsch, " | ") else table.concat(gesehen, " "))
end

-- ---------- 10. Tempo und Speicher ----------
do
	-- alle Texte der Liste, alle Satzmuster mit drei verschiedenen Zahlen, dazu Zusammengesetztes, wie es im Spiel steht
	local texte: { string } = {}
	for i, de in K.TEXTE do
		if not istMuster[i] then
			table.insert(texte, de)
			table.insert(texte, "+ " .. de .. " · 1.500 Coins")
			table.insert(texte, '<font color="#ffc23a">' .. de .. "</font>  ►  Rosti")
		end
	end
	for nr, i in K.MUSTER do
		for _, z in { "3", "1.234", "17" } do
			local t = K.TEXTE[i]
			for l = 1, #K.LUECKEN[nr] do
				local a = string.sub(K.LUECKEN[nr], l, l)
				t = string.gsub(t, "{" .. l .. "}", if a == "E" then "1" elseif a == "P" then "12,5 %%" elseif a == "U" then "3:05" elseif a == "Z" then z elseif a == "T" then "Werkhalle" else "Rosti")
			end
			table.insert(texte, t)
		end
	end
	local function messen(code: string): (number, number, number)
		Sprache.setzen("de")
		Sprache.setzen(code)
		local a = os.clock()
		Sprache.t("Skins") -- lädt die Tabelle
		local laden = os.clock() - a
		-- drei Runden, die schnellste zählt: Auf einem beschäftigten Rechner wird sonst dessen Last mitgemessen
		local neu, gemerkt = math.huge, math.huge
		local merken = Sprache.MERKEN
		Sprache.MERKEN = 1e6
		for runde = 1, 3 do
			Sprache.nameMerken("Runde" .. code .. runde) -- leert das Gemerkte
			a = os.clock()
			for _, t in texte do Sprache.t(t) end
			neu = math.min(neu, os.clock() - a)
			a = os.clock()
			for _, t in texte do Sprache.t(t) end
			gemerkt = math.min(gemerkt, os.clock() - a)
		end
		Sprache.MERKEN = merken
		Sprache.setzen("de")
		return laden * 1000, neu * 1000 / #texte, gemerkt * 1000 / #texte
	end
	local gut, zeilen = true, {}
	for _, c in { "es", "en", "de" } do
		local laden, neu, gemerkt = messen(c)
		if neu > 0.05 or gemerkt > 0.003 or laden > 50 then gut = false end
		table.insert(zeilen, string.format("%s: neu %.4f ms, gemerkt %.5f ms, Tabelle laden %.1f ms", c, neu, gemerkt, laden))
	end
	pruefe("Tempo: Ein neuer Text kostet im Mittel höchstens 0,05 ms, ein gemerkter fast nichts", gut, #texte .. " Texte; " .. table.concat(zeilen, "; "))
	-- Speicher: Es bleibt eine begrenzte Zahl von Übersetzungen gemerkt, beim Wechsel keine
	Sprache.setzen("es")
	for i = 1, Sprache.MERKEN + 500 do Sprache.t("Welle " .. i) end
	local viele = Sprache.gemerktZahl()
	Sprache.setzen("fr")
	local nachWechsel = Sprache.gemerktZahl()
	local fr = Sprache.t("Skins")
	Sprache.setzen("de")
	pruefe("Speicher: Höchstens " .. Sprache.MERKEN .. " Übersetzungen bleiben gemerkt; beim Wechsel wird alles vergessen", viele <= Sprache.MERKEN and viele > 0 and nachWechsel == 0 and string.find(fr, "〔", 1, true) ~= nil and Sprache.gemerktZahl() == 0,
		viele .. " → " .. nachWechsel)
	-- Fehlt eine Tabelle, zeigt das Spiel Englisch und meldet es genau einmal
	local datei = ordner:FindFirstChild("es")
	datei.Parent = nil
	local w0 = #M.warnungen
	Sprache.setzen("es")
	local a, b = Sprache.t("Nachladen …"), Sprache.t("Welle 3")
	local meldungen = #M.warnungen - w0
	for _ = 1, meldungen do table.remove(M.warnungen) end
	Sprache.setzen("de")
	datei.Parent = ordner
	Sprache.setzen("es")
	local wieder = Sprache.t("Skins")
	Sprache.setzen("de")
	pruefe("Fehlt eine Tabelle, zeigt das Spiel Englisch statt Deutsch und meldet es genau einmal", a == "Reloading …" and b == "Wave 3" and meldungen == 1 and wieder == P("Skins"), a .. " / " .. b .. " / " .. meldungen)
end

fehlerZeigen("Sprachen")
print(if ok then "Alle " .. n .. " Sprachen-Prüfungen bestanden" else "FEHLER in den Sprachen-Prüfungen")
if not ok then error("Sprachen-Prüfungen fehlgeschlagen") end
