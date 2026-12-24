--!strict
-- Sprachen: Alle Texte im Code sind deutsch, übersetzt wird erst beim Anzeigen – mit t().
-- Englisch (seit R-0.8) ersetzt im Text jede bekannte Wendung (SprachDaten.luau), wie im Browser-Spiel (dort `tr`): längste zuerst, nur an Wortgrenzen.
-- Alle anderen Sprachen stellen Sätze um; dort gibt es ganze Texte und Satzmuster mit Lücken („Noch {1} Punkte bis Stufe {2}“). Ihre Tabellen
-- stehen im Ordner Sprachen (erzeugt von tools/sprache.py) und werden erst geladen, wenn jemand die Sprache wählt.
-- Eine neue Sprache: hier in LISTE eintragen, tools/sprachen/<kürzel>.json dazulegen, tools/sprache.py laufen lassen.

local S = {}
S.sprache = "de"
-- Kürzel wie bei Roblox. Jede Sprache heißt hier so, wie sie sich selbst nennt: Dann findet man sie auch, wenn gerade eine fremde eingestellt ist.
S.LISTE = {
	{ code = "de", name = "Deutsch" },
	{ code = "en", name = "English" },
	{ code = "es", name = "Español" },
	{ code = "pt", name = "Português" },
	{ code = "fr", name = "Français" },
	{ code = "it", name = "Italiano" },
	{ code = "nl", name = "Nederlands" },
	{ code = "pl", name = "Polski" },
	{ code = "ru", name = "Русский" },
	{ code = "uk", name = "Українська" },
	{ code = "tr", name = "Türkçe" },
	{ code = "id", name = "Bahasa Indonesia" },
	{ code = "ms", name = "Bahasa Melayu" },
	{ code = "vi", name = "Tiếng Việt" },
	{ code = "th", name = "ไทย" },
	{ code = "fil", name = "Filipino" },
	{ code = "ja", name = "日本語" },
	{ code = "ko", name = "한국어" },
	{ code = "zh-hans", name = "简体中文" },
	{ code = "zh-hant", name = "繁體中文" },
	{ code = "ar", name = "العربية" },
	{ code = "hi", name = "हिन्दी" },
}
local namenListe: { [string]: string } = {}
for _, l in S.LISTE do namenListe[l.code] = l.name end

-- Gibt es diese Sprache? (auch der Server prüft damit, was er speichert)
function S.gibt(code: any): boolean
	return type(code) == "string" and namenListe[code] ~= nil
end
function S.name(code: string): string
	return namenListe[code] or code
end

-- Roblox-Gebiete, die anders heißen als unser Kürzel. Alles Übrige findet ausGebiet() über den vorderen Teil („es-mx“ → „es“).
local GEBIET: { [string]: string } = {
	["zh"] = "zh-hans",
	["zh-tw"] = "zh-hant",
	["zh-hk"] = "zh-hant",
	["zh-mo"] = "zh-hant",
	["in"] = "id", -- so hieß Indonesisch früher
	["tl"] = "fil",
}
-- Sprache aus der Roblox-Einstellung des Spielers („de-de“ → Deutsch); was es nicht gibt, wird Englisch
function S.ausGebiet(gebiet: string?): string
	local g: string? = if type(gebiet) == "string" then string.lower(gebiet) else nil
	while g do
		if namenListe[g] then return g end
		if GEBIET[g] then return GEBIET[g] end
		g = string.match(g, "^(.+)[-_]%w*$")
	end
	return "en"
end

-- ---------- Zahlen ----------
-- Im Code stehen sie deutsch: 1.500 und 22,6. Je Sprache die Zeichen für Tausender und Dezimalstelle; wer fehlt, schreibt wie im Deutschen.
local SCHMAL = "\u{202F}" -- schmales geschütztes Leerzeichen: Die Zahl bricht nie um
local ZAHLEN: { [string]: { tausend: string, komma: string } } = {}
for _, c in { "en", "th", "ja", "ko", "zh-hans", "zh-hant", "ar", "hi", "fil", "ms" } do ZAHLEN[c] = { tausend = ",", komma = "." } end
for _, c in { "fr", "pl", "ru", "uk" } do ZAHLEN[c] = { tausend = SCHMAL, komma = "," } end
-- Prozent steht im Code wie im Deutschen: „74 %“. Türkisch setzt das Zeichen davor („%74“), diese hier schreiben es ohne Lücke dahinter („74%“);
-- wer fehlt (Spanisch, Französisch, Englisch), behält das Leerzeichen.
local PROZENT: { [string]: string } = { tr = "davor" }
for _, c in { "pt", "it", "nl", "pl", "ru", "uk", "id", "ms", "vi", "th", "fil", "ja", "ko", "zh-hans", "zh-hant", "ar", "hi" } do PROZENT[c] = "dicht" end

local function prozentUmstellen(s: string, art: string): string
	if art == "dicht" then return (string.gsub(s, "(%d) %%", "%1%%")) end
	local davor: any = function(zahl: string, danach: number): string?
		return if string.find(s, "^%d", danach) then nil else "%" .. zahl -- „10 %20“: Das Zeichen gehört schon zur Zahl dahinter
	end
	return (string.gsub(s, "(%d[%d.,]*) ?%%()", davor))
end

-- Umgestellt werden nur echte Tausenderpunkte (1.500, 12.500.000), Dezimalkommas (22,6 und 1.500,5) und das Prozentzeichen.
-- Aufzählungen („1,2,3“), Versionsnummern („0.53.0“, „R-3.2“) und alles in Farbmarken bleibt.
function S.zahlen(s: string, code: string?): string
	local c = code or S.sprache
	local z, p = ZAHLEN[c], PROZENT[c]
	local punkte, prozent = z ~= nil and string.find(s, "%d[.,]%d") ~= nil, p ~= nil and string.find(s, "%d ?%%") ~= nil
	if not punkte and not prozent then return s end
	local function form(zahl: string): string
		local k = string.find(zahl, ",", 1, true)
		local ganz = if k then string.sub(zahl, 1, k - 1) else zahl
		local dezimal = if k then string.sub(zahl, k + 1) else ""
		-- „1,080“ ist schon umgestellt (englische Tausender): Im Deutschen hat hier nie eine Zahl drei Stellen hinter dem Komma
		if string.find(dezimal, "%D") or #dezimal == 3 then return zahl end
		if string.find(ganz, ".", 1, true) then
			local rest = string.gsub(ganz, "%.%d%d%d%f[%D]", "") -- hinter jedem Punkt genau drei Ziffern
			if not string.find(rest, "^%d%d?%d?$") then return zahl end
			ganz = string.gsub(ganz, "%.", z.tausend)
		end
		return if k then ganz .. z.komma .. dezimal else ganz
	end
	local function alles(teil: string): string
		if punkte then teil = string.gsub(teil, "%d[%d.,]*%d", form) end
		return if prozent then prozentUmstellen(teil, p) else teil
	end
	if not string.find(s, "<", 1, true) then return alles(s) end
	return (string.gsub(s, "[^<>]+", function(teil: string): string -- <font color="rgb(1,2)">: Was in den spitzen Klammern steht, ist keine Anzeige
		return if not string.find(teil, "%d") or string.find(s, "<" .. teil .. ">", 1, true) then teil else alles(teil)
	end))
end

-- ---------- Mehrzahl ----------
-- In den Übersetzungen darf hinter einer Zahl „{1:монета|монеты|монет}“ stehen: Es kommt das Wort hin, das zur Zahl in Lücke 1 passt.
-- Polnisch, Russisch und Ukrainisch haben drei Formen (1, 2 bis 4, ab 5), alle anderen zwei (1, ab 2).
local function wortZurZahl(zahl: string, formen: string): string
	local l = string.split(formen, "|")
	local n = tonumber((string.gsub(string.gsub(zahl, "[^%d,]", ""), ",", "."))) or 0 -- „1.500“ ist hier noch deutsch geschrieben
	local einer, zehner = n % 10, n % 100
	local i = 2
	if #l < 3 then
		if n == 1 or (n < 2 and S.sprache == "fr") then i = 1 end -- französisch auch: 0 pièce, 1,5 pièce
	elseif n ~= math.floor(n) then
		i = 2 -- 1,5 монеты
	elseif einer == 1 and zehner ~= 11 then
		i = if S.sprache == "pl" and n ~= 1 then 3 else 1 -- 21 монета, aber 21 monet
	elseif einer < 2 or einer > 4 or (zehner >= 12 and zehner <= 14) then
		i = 3
	end
	return l[i]
end

-- ---------- Namen von Spielern und Bots ----------
-- Sie werden nie übersetzt, auch wenn sie wie ein Wort aus dem Spiel heißen. Text.luau meldet jeden Namen, bevor er irgendwo steht.
local namen: { [string]: boolean } = {}
local gemerkt: { [string]: string } = {}
local gemerktZahl = 0
local gemerktFuer = ""
S.MERKEN = 4000 -- so viele fertige Übersetzungen bleiben höchstens im Speicher
local function vergessen()
	gemerkt = {}
	gemerktZahl = 0
end
function S.nameMerken(name: any)
	if type(name) ~= "string" or name == "" or namen[name] then return end
	namen[name] = true
	-- in farbiger Schrift stehen „&“ und „<“ umschrieben (Hud.luau)
	namen[(string.gsub(string.gsub(name, "&", "&amp;"), "<", "&lt;"))] = true
	vergessen() -- Übersetzungen von vorher kannten den Namen noch nicht
end

-- ---------- Buchstaben ----------
-- Zeichen, das an der Byte-Stelle i beginnt: Buchstabe? (ASCII oder lateinische Sonderbuchstaben wie ä, ß, é – nicht „–“, „·“, „…“)
local function buchstabeAb(s: string, i: number): boolean
	local b = string.byte(s, i)
	if not b then return false end
	if b < 128 then return (b >= 65 and b <= 90) or (b >= 97 and b <= 122) end
	if b >= 0xC3 and b <= 0xC9 then
		local c = string.byte(s, i + 1) or 0
		return not (b == 0xC3 and (c == 0x97 or c == 0xB7)) -- × und ÷ sind keine Buchstaben
	end
	return false
end

-- Zeichen, das an der Byte-Stelle i endet: Buchstabe oder Ziffer?
local function wortVor(s: string, i: number): boolean
	local b = string.byte(s, i)
	if not b then return false end
	if b < 128 then return (b >= 48 and b <= 57) or (b >= 65 and b <= 90) or (b >= 97 and b <= 122) end
	local a = i
	while a > 1 and b >= 0x80 and b < 0xC0 do
		a -= 1
		b = string.byte(s, a)
	end
	return buchstabeAb(s, a)
end

-- Steht ein Wort darin? (Farbmarken, Ziffern und Zeichen wie „★ 12 · 3“ zählen nicht)
local function hatWort(s: string): boolean
	if string.find(s, "<", 1, true) then s = string.gsub(s, "<[^<>]*>", "") end
	return string.find(s, "%a") ~= nil or string.find(s, "[\196-\201]") ~= nil or string.find(s, "\195[\128-\150\152-\182\184-\191]") ~= nil
end

-- ---------- Englisch: einzelne Wendungen ----------
local EN: { [string]: string } = {}
local index: { [number]: { string } }? = nil

local function bauen(): { [number]: { string } }
	EN = require(script.Parent.SprachDaten).EN -- erst hier: Wer Deutsch spielt (und der Server) braucht die Tabelle nie
	local ix: { [number]: { string } } = {}
	for k in EN do
		if k ~= "" then
			local b = string.byte(k)
			ix[b] = ix[b] or {}
			table.insert(ix[b], k)
		end
	end
	for _, l in ix do
		table.sort(l, function(a: string, b: string): boolean
			return if #a ~= #b then #a > #b else a < b
		end)
	end
	return ix
end

-- Nachgesehen wird nach den ersten beiden Bytes: Dann bleiben an jeder Stelle nur wenige Wendungen übrig (Listen entstehen, wenn sie gebraucht werden)
local paare: { [number]: { string } } = {}
local function anfaenge(ix: { [number]: { string } }, a: number, b: number): { string }
	local l: { string } = {}
	for _, k in ix[a] or {} do
		if #k == 1 or string.byte(k, 2) == b then table.insert(l, k) end -- bleibt in der Reihenfolge: längste zuerst
	end
	paare[a * 256 + b] = l
	return l
end

local endet: { [string]: boolean } = {}
local function endetMitBuchstabe(k: string): boolean
	local e = endet[k]
	if e == nil then
		local b = string.byte(k, #k)
		e = wortVor(k, #k) and not (b >= 48 and b <= 57)
		endet[k] = e
	end
	return e
end

-- Deutsch → Englisch
function S.uebersetzen(s: string): string
	if not string.find(s, "[A-Za-z\128-\255]") then return S.zahlen(s, "en") end
	local ix = index or bauen()
	index = ix
	local teile: { string } = {}
	local i, n, roh = 1, #s, 1
	while i <= n do
		local b, b2 = string.byte(s, i, i + 1)
		local l = paare[b * 256 + (b2 or 0)] or anfaenge(ix, b, b2 or 0)
		local treffer: string? = nil
		-- Wendungen, die mit einem Buchstaben oder einer Ziffer beginnen, gelten nur am Wortanfang (" nötig" darf direkt hinter einer Zahl stehen)
		if l[1] and not (wortVor(s, i - 1) and ((b >= 48 and b <= 57) or buchstabeAb(s, i))) then
			for _, k in l do
				-- hinter einer Wendung, die mit einem Buchstaben endet, darf kein Buchstabe folgen ("Hut „" darf direkt vor einem Namen stehen)
				if string.sub(s, i, i + #k - 1) == k and not (buchstabeAb(s, i + #k) and endetMitBuchstabe(k)) then
					treffer = k
					break
				end
			end
		end
		if treffer then
			if roh < i then table.insert(teile, string.sub(s, roh, i - 1)) end
			table.insert(teile, EN[treffer])
			i += #treffer
			roh = i
		else
			i += 1
		end
	end
	if roh == 1 then return S.zahlen(s, "en") end
	if roh <= n then table.insert(teile, string.sub(s, roh)) end
	return S.zahlen(table.concat(teile), "en") -- zuletzt: Eine Wendung darf mitten in einer Zahl beginnen („2.500 Abschüsse“ kennt die Tabelle als „500 Abschüsse“)
end

-- Namen in farbiger Schrift (Abschuss-Liste, Punktetafel) bleiben auch auf Englisch stehen
local function englisch(s: string): string
	if next(namen) == nil or not string.find(s, "<", 1, true) then return S.uebersetzen(s) end
	local weg: { string } = {}
	local r = S.uebersetzen((string.gsub(s, ">([^<>]+)<", function(x: string): string
		if not namen[x] then return ">" .. x .. "<" end
		table.insert(weg, x)
		return ">\1<"
	end)))
	if #weg == 0 then return r end
	local nr = 0
	return (string.gsub(r, "\1", function(): string
		nr += 1
		return weg[nr]
	end))
end

-- ---------- Alle anderen Sprachen: ganze Texte und Satzmuster ----------
type Muster = {
	vor: string, -- das Muster als Luau-Suchmuster
	such: string, -- längstes festes Stück: Fehlt es im Text, passt das Muster sicher nicht (schneller Vortest)
	erst: number?, -- erstes Byte, wenn das Muster mit festem Text beginnt
	ziffer: boolean, -- beginnt mit einer Zahl
	reihe: { string }, -- Nummern der Lücken in der Reihenfolge des deutschen Textes
	arten: { string }, -- dazu ihre Arten (Buchstaben wie in Schluessel.luau)
	ziel: string,
	formen: boolean, -- im Ziel steht ein Wort, das sich nach einer Zahl richtet: {1:…|…}
}
type Tafel = { ganz: { [string]: string }, gleich: { [string]: boolean }, muster: { Muster }, nach: { [number]: { Muster } }, woerter: { { string } } }
local tafel: Tafel? = nil
local tafelFuer = ""

local LUECKE: { [string]: string } = { Z = "(%d[%d.,]*)", E = "(1)", P = "(%d[%d.,]*%s?%%)", U = "(%d+:%d%d)" }

local function musterBauen(de: string, ziel: string, arten: string): Muster
	local vor, such, erst = "^", "", nil :: number?
	local reihe: { string }, art: { string } = {}, {}
	for fest, nr in string.gmatch(de .. "{}", "(.-){(%d?)}") do
		if #fest > #such then such = fest end
		vor ..= string.gsub(fest, "%p", "%%%0")
		if nr and nr ~= "" then
			local n = tonumber(nr) or 1
			local a = string.sub(arten, n, n)
			table.insert(reihe, nr)
			table.insert(art, a)
			vor ..= LUECKE[a] or "(..-)"
		end
	end
	if string.sub(de, 1, 1) ~= "{" then erst = string.byte(de) end
	return { vor = vor .. "$", such = such, erst = erst, ziffer = erst == nil and LUECKE[art[1]] ~= nil, reihe = reihe, arten = art, ziel = ziel, formen = string.find(ziel, "{%d:") ~= nil }
end

local function laden(code: string): Tafel?
	local ordner = script.Parent and script.Parent:FindFirstChild("Sprachen")
	local schluessel, datei = ordner and ordner:FindFirstChild("Schluessel"), ordner and ordner:FindFirstChild(code)
	if not schluessel or not datei then return nil end
	local holen: any = require -- welche Datei es ist, steht erst zur Laufzeit fest
	local K: any, L: { string } = holen(schluessel), holen(datei)
	local t: Tafel = { ganz = {}, gleich = {}, muster = {}, nach = {}, woerter = {} }
	for i, de in K.TEXTE :: { string } do t.ganz[de] = S.zahlen(L[i], code) end -- auch feste Zahlen im Text („für 2.500 Coins“) stehen, wie es die Sprache schreibt
	for n, i in K.MUSTER :: { number } do
		t.ganz[K.TEXTE[i]] = nil
		t.muster[n] = musterBauen(K.TEXTE[i], L[i], K.LUECKEN[n])
	end
	for n, i in K.WOERTER :: { number } do t.woerter[n] = { K.TEXTE[i], L[i] } end
	for _, w in K.GLEICH :: { string } do t.gleich[w] = true end
	return t
end

-- Welche Muster kommen für einen Text in Frage, der mit diesem Byte beginnt? (in der Reihenfolge der Schlüsselliste)
local function anfang(t: Tafel, b: number): { Muster }
	local l = t.nach[b]
	if not l then
		l = {}
		local ziffer = b >= 48 and b <= 57
		for _, m in t.muster do
			if m.erst == b or (m.erst == nil and (ziffer or not m.ziffer)) then table.insert(l, m) end
		end
		t.nach[b] = l
	end
	return l
end

-- Diese Namen vergibt das Spiel selbst; sie werden auch dort übersetzt, wo sonst Spielernamen stehen
local FIGUREN: { [string]: boolean } = { Schlurfer = true, Krabbler = true, ["Zünder"] = true, Koloss = true, ["Schrottkönig"] = true, Zombie = true, Bot = true }
local TEAMS: { [string]: boolean } = { ["Team Rot"] = true, ["Team Blau"] = true, Niemand = true, Unentschieden = true }
function S.figur(name: string): boolean
	return FIGUREN[name] == true
end
-- Zeichen, die vor oder hinter einem Text stehen und dort bleiben
local VORN: { [string]: boolean } = {}
for _, z in { "•", "★", "◆", "✓", "⚙", "●", "○", "◇", "–", "+", " ", "\n" } do VORN[z] = true end
local HINTEN: { [string]: boolean } = { ["✓"] = true, ["★"] = true, ["◆"] = true }
local TRENNER = { " + ", ", ", ": ", " – " }
-- Diese Sprachen haben für Aufzählungen („Große Kiste, Skin geschenkt“) ein eigenes Komma
local KOMMA: { [string]: string } = { ja = "、", ["zh-hans"] = "、", ["zh-hant"] = "、", ar = "، " }

local offen: { string }? = nil -- nur für S.untersuchen(): Stücke, für die nichts gefunden wurde
local stueck: (t: Tafel, s: string, streng: boolean, tiefe: number) -> string?

-- Satzmuster anwenden. Was in den Lücken steht, wird selbst übersetzt; ist es unbekannt, passt das Muster nicht.
local function mitMuster(t: Tafel, s: string, tiefe: number): string?
	for _, m in anfang(t, string.byte(s)) do
		if not string.find(s, m.such, 1, true) then continue end
		local a, b, c, d = string.match(s, m.vor)
		if not a then continue end
		local werte: { [string]: string }, roh: { [string]: string } = {}, {}
		local gut = true
		for i, x in { a, b, c, d } :: { string } do
			local art = m.arten[i]
			local r: string? = x
			if art == "Z" or art == "P" then
				r = S.zahlen(x)
			elseif art ~= "E" and art ~= "U" then
				if string.find(x, "^ ") or string.find(x, " $") or string.find(x, "[\n|]") or string.find(x, "  ", 1, true) or string.find(x, " · ", 1, true) then
					r = nil
				elseif art == "N" or art == "M" then
					local kern = if string.find(x, "<", 1, true) then string.gsub(x, "<[^<>]*>", "") else x
					local e = if FIGUREN[kern] or (art == "M" and TEAMS[kern]) then t.ganz[kern] else nil
					if e and not namen[kern] then
						local von, bis = string.find(x, kern, 1, true)
						r = string.sub(x, 1, (von :: number) - 1) .. e .. string.sub(x, (bis :: number) + 1)
					end
				elseif string.find(x, "<", 1, true) then
					r = nil
				else
					r = stueck(t, x, true, tiefe + 1)
				end
			end
			if not r then
				gut = false
				break
			end
			werte[m.reihe[i]] = r
			roh[m.reihe[i]] = x
		end
		if gut then
			local ziel = m.ziel
			if m.formen then
				local wort: any = function(nr: string, formen: string): string
					return wortZurZahl(roh[nr] or "", formen)
				end
				ziel = string.gsub(ziel, "{(%d):([^{}]*)}", wort)
			end
			return (string.gsub(ziel, "{(%d)}", werte))
		end
	end
	return nil
end

-- Letzter Ausweg für ein unbekanntes Stück: Kennt es die englische Tabelle, lieber ganz Englisch als Deutsch; sonst wenigstens die häufigsten Wörter
local function notfalls(t: Tafel, s: string): string
	if offen then table.insert(offen, s) end
	local en = S.uebersetzen(s)
	if en ~= S.zahlen(s, "en") then return en end
	for _, w in t.woerter do
		local ab = 1
		while true do
			local von, bis = string.find(s, w[1], ab, true)
			if not von or not bis then break end
			ab = bis + 1
			if not (wortVor(s, von - 1) and not string.find(s, "^%d", von - 1)) and not buchstabeAb(s, ab) then
				s = string.sub(s, 1, von - 1) .. w[2] .. string.sub(s, ab)
				ab = von + #w[2]
			end
		end
	end
	return S.zahlen(s)
end

-- Ein Text oder ein Stück davon. streng = nur, wenn alles bekannt ist (sonst nil).
stueck = function(t: Tafel, s: string, streng: boolean, tiefe: number): string?
	if not hatWort(s) then return S.zahlen(s) end
	-- 1. ganzer Text. Ein Stück, das genau wie jemand auf dem Server heißt, ist sein Name; eine ganze Beschriftung („Karte“) ist keiner,
	-- denn wo nur ein Name steht, trägt sie das Merkmal „Fest“.
	local name = namen[s]
	local r: string? = t.ganz[s]
	if r and not (name and tiefe > 0) then return r end
	if name or t.gleich[s] then return s end
	-- Leerzeichen und Umbrüche außen
	if string.find(s, "^[ \n]") or string.find(s, "[ \n]$") then
		local vorn, kern, hinten = string.match(s, "^([ \n]*)(.-)([ \n]*)$")
		r = stueck(t, kern :: string, streng, tiefe)
		return if r then (vorn :: string) .. r .. (hinten :: string) else nil
	end
	if tiefe > 8 then return if streng then nil else notfalls(t, s) end
	-- 2. Satzmuster, vor dem Zerlegen: Sie wissen, welche Zeichen zum Satz gehören
	r = mitMuster(t, s, tiefe)
	if r then return r end
	-- 3. Zeichen vorn und hinten
	if not string.find(s, "^%+%d") and not string.find(s, "^–%d") then
		local i = 1
		while true do
			local b = string.byte(s, i) or 0
			local l = if b < 0xC0 then 1 elseif b < 0xE0 then 2 elseif b < 0xF0 then 3 else 4
			if not VORN[string.sub(s, i, i + l - 1)] then break end
			i += l
		end
		if i > 1 then
			r = stueck(t, string.sub(s, i), streng, tiefe + 1)
			return if r then string.sub(s, 1, i - 1) .. r else nil
		end
	end
	do
		local i = #s
		while HINTEN[string.sub(s, i - 2, i)] do i -= 3 end -- alle drei sind drei Bytes lang
		if i < #s then
			while string.byte(s, i) == 32 or string.byte(s, i) == 10 do i -= 1 end
			r = stueck(t, string.sub(s, 1, i), streng, tiefe + 1)
			return if r then r .. string.sub(s, i + 1) else nil
		end
	end
	-- 4. Harte Trenner: Dazwischen steht immer etwas Eigenes
	local x = s
	if string.find(x, "<", 1, true) then x = string.gsub(x, "<[^<>]*>", "\1%0\1") end
	if string.find(x, "\n", 1, true) then x = string.gsub(x, "\n", "\1\n\1") end
	if string.find(x, "·", 1, true) then x = string.gsub(x, " *· *", "\1%0\1") end
	if string.find(x, "|", 1, true) then x = string.gsub(x, " *| *", "\1%0\1") end
	if string.find(x, "  ", 1, true) then x = string.gsub(x, "   *", "\1%0\1") end
	if x ~= s then
		local teile = string.split(x, "\1")
		for i, y in teile do
			if y ~= "" and string.byte(y) ~= 60 then
				r = stueck(t, y, streng, tiefe + 1)
				if not r then return nil end
				teile[i] = r
			end
		end
		return table.concat(teile)
	end
	-- 5. Klammer um alles
	local innen = string.match(s, "^%((.*)%)$")
	if innen then
		r = stueck(t, innen, streng, tiefe + 1)
		return if r then "(" .. r .. ")" else nil
	end
	-- 6. Weiche Trenner: nur, wenn danach alles bekannt ist
	for _, tr in TRENNER do
		if string.find(s, tr, 1, true) then
			local teile = string.split(s, tr)
			local gut = true
			for i, y in teile do
				local ende = if i == #teile then "" elseif tr == ", " then KOMMA[S.sprache] or tr else tr
				if y == "" then
					teile[i] = ende
				else
					local e = if ende == ": " then t.ganz[y .. ":"] else nil
					if e then
						teile[i] = e .. " "
					else
						r = stueck(t, y, true, tiefe + 1)
						if not r then
							gut = false
							break
						end
						teile[i] = r .. ende
					end
				end
			end
			if gut then return table.concat(teile) end
		end
	end
	-- 7. „Name (Zusatz)“ und „Name 2“
	local a, b = string.match(s, "^(.-) (%([^()]*%))$")
	if a and b then
		local ra = stueck(t, a, true, tiefe + 1)
		local rb = ra and stueck(t, b, true, tiefe + 1)
		if ra and rb then return ra .. " " .. rb end
	end
	a, b = string.match(s, "^(.-)( %d[%d.,/]*)$")
	if not a then a, b = string.match(s, "^(.-)( ×%d[%d.,/]*)$") end
	if a and b then
		r = stueck(t, a, true, tiefe + 1)
		if r then return r .. S.zahlen(b) end
	end
	return if streng then nil else notfalls(t, s)
end

local function holeTafel(): Tafel?
	if tafelFuer ~= S.sprache then
		tafelFuer = S.sprache
		tafel = laden(S.sprache)
		if not tafel then warn("[Blechduell] Sprache ohne Tabelle: " .. S.sprache .. " – es wird Englisch gezeigt") end
	end
	return tafel
end

-- Text in der gewählten Sprache
function S.t(s: string): string
	local sprache = S.sprache
	if sprache == "de" or s == "" then return s end
	if gemerktFuer ~= sprache then
		gemerktFuer = sprache
		vergessen()
	end
	local r = gemerkt[s]
	if r then return r end
	if sprache == "en" then
		r = englisch(s)
	else
		local t = holeTafel()
		-- Geschützte Leerzeichen gelten beim Suchen wie gewöhnliche
		r = if t then stueck(t, (string.gsub(s, "\u{A0}", " ")), false, 0) :: string else englisch(s)
	end
	if gemerktZahl >= S.MERKEN then vergessen() end
	gemerkt[s] = r :: string
	gemerktZahl += 1
	return r :: string
end

-- Für die Prüfungen: Übersetzung und dazu alle Stücke, für die es nichts gibt (nicht aus dem Gemerkten)
function S.untersuchen(s: string): (string, { string })
	local l: { string } = {}
	offen = l
	vergessen()
	local r = S.t(s)
	offen = nil
	return r, l
end
function S.gemerktZahl(): number return gemerktZahl end

-- Andere Sprache wählen. Die Beschriftungen stellt danach Text.luau um.
function S.setzen(sprache: string)
	if not S.gibt(sprache) or sprache == S.sprache then return end
	S.sprache = sprache
	vergessen()
	tafel, tafelFuer = nil, "" -- die alte Tabelle wird frei
end

-- Ungefähre Breite eines Textes, gezählt in lateinischen Buchstaben: Chinesische, japanische und koreanische Zeichen sind fast doppelt so breit
function S.breite(s: string): number
	if not utf8.len(s) then return #s end
	local n = 0
	for _, c in utf8.codes(s) do
		n += if c < 0x1100 then 1 elseif c >= 0x2E80 or c <= 0x11FF then 1.8 else 1
	end
	return n
end

return S
