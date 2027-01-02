-- ===== Graffiti-Prüfungen (siehe graffiti.sh) =====
-- Gesprühte Bestien: die Motive (client/GraffitiBilder1–3) für Boden und Lobby, und dass an keiner Wand mehr ein Bild hängt. Jede Prüfung der Motive ist
-- eine Funktion, die Fehler auflistet, und läuft zweimal: am echten Spiel und an etwas absichtlich
-- Kaputtem („Gegenprobe“). Findet sie den eingebauten Fehler nicht, ist sie selbst rot.
local Karten, D, Raum = holen("server/Karten"), holen("shared/Daten"), holen("server/Raum")
local Lei, Zier = holen("client/Leistung"), holen("client/Zierwerk")
local function vielleicht(pfad: string): any -- am alten Stand gibt es diese Module noch nicht
	local ok, m = pcall(holen, pfad)
	return if ok then m else nil
end
local G, Bau = vielleicht("client/Graffiti"), vielleicht("client/GraffitiBau")
local RunService = game:GetService("RunService")
local V, C = M.Vector3.new, M.CFrame

local gut, schlecht = 0, 0
local function pruefe(was: string, ok: boolean, mehr: string?)
	if ok then gut += 1 else schlecht += 1 end
	print((if ok then "  ✓ " else "  ✗ ") .. was .. (if mehr and mehr ~= "" then "  (" .. mehr .. ")" else ""))
end
local function kurz(l: { string }): string return #l .. ": " .. table.concat(l, "; ", 1, math.min(5, #l)) end
-- Meldet eine Prüfung mit ihren Gegenproben: fehler = am echten Spiel gefunden (muss leer sein), proben = { { Name des eingebauten Fehlers, gefundene Fehler, Suchwort } }
local function doppelt(was: string, fehler: { string }, proben: { { any } }, mehr: string?)
	local blind = {}
	for _, p in proben do
		local da = false
		for _, s in p[2] do da = da or string.find(s, p[3], 1, true) ~= nil end
		if not da then table.insert(blind, p[1]) end
	end
	pruefe(was, #fehler == 0 and #blind == 0, if #fehler > 0 then kurz(fehler) elseif #blind > 0 then "Gegenprobe nicht gefunden: " .. table.concat(blind, ", ") else (if mehr then mehr .. "; " else "") .. #proben .. (if #proben == 1 then " Gegenprobe" else " Gegenproben"))
end

-- Diese Wörter dürfen an den Wänden und auf den Tafeln stehen (hart, kurz, in jeder Sprache verständlich), auch auf zwei Zeilen verteilt
local WORTE = { "RAGE", "KILLZONE", "NO MERCY", "BOOM", "DANGER", "WAR", "K.O.", "SCRAP", "DOOM", "BLECH" }
local ERLAUBT: { [string]: boolean } = {}
for _, w in WORTE do
	ERLAUBT[w] = true
	for teil in string.gmatch(w, "%S+") do ERLAUBT[teil] = true end
end
local function erlaubt(t: string): boolean return ERLAUBT[t] == true or not string.find(t, "%w") end -- ohne Buchstaben und Ziffern: Sprühstaub aus Punkten

-- ---------- 1. Die Motive ----------
local function zutaten(teile: { any }, da: { [string]: boolean }, worte: { string })
	for _, t in teile do
		da[t[1]] = true
		if t[1] == "wort" or t[1] == "schriftzug" then table.insert(worte, t[2]) end
		if t[1] == "gruppe" then
			if t.nebel then da.nebel = true end
			if t.kontur then da.kontur = true end
			zutaten(t.teile or t[2] or {}, da, worte)
		end
	end
end
local function motivFehler(m: any): { string }
	local l: { string } = {}
	local function f(s: string) table.insert(l, "„" .. tostring(m.n) .. "“ " .. s) end
	if type(m.n) ~= "string" or m.n == "" then f("ohne Namen") return l end
	if type(m.b) ~= "number" or type(m.h) ~= "number" or m.b / m.h < 0.6 or m.b / m.h > 2.6 then f("Seitenverhältnis passt an keine Wand") return l end
	if type(m.teile) ~= "table" or #m.teile == 0 then f("ohne Bausteine") return l end
	local da: { [string]: boolean }, worte: { string } = {}, {}
	zutaten(m.teile, da, worte)
	for _, z in { "nebel", "spritzer", "laeufer", "kontur" } do
		if not da[z] then f("ohne " .. z .. ": wirkt gedruckt statt gesprüht") end
	end
	for _, w in worte do
		if not erlaubt(w) then f("verbotenes Wort „" .. w .. "“") end
	end
	local ok, plan = pcall(Bau.plan, m)
	if not ok then f("rechnet nicht: " .. tostring(plan)) return l end
	for _, q in Bau.hinaus(plan) do f(string.format("ragt hinaus: Baustein %s (%s) um %.1f", tostring(q[1]), tostring(q[2]), q[7])) end
	local vorher = 0
	for stufe = 1, 3 do
		for _, satz in G.saetze(m) do
			if not G.FARBEN[satz] then f("Farbsatz „" .. satz .. "“ gibt es nicht") continue end
			local malt, bild, zahl = pcall(G.malen, plan, G.FARBEN[satz], stufe)
			if not malt then f("malt nicht: " .. tostring(bild)) break end
			local n = #bild:GetChildren()
			if n ~= zahl then f("zählt falsch: " .. n .. " statt " .. zahl) end
			if n > G.HOECHST[stufe] then f(string.format("zu viele Teile: %d auf Stufe %d (erlaubt %d)", n, stufe, G.HOECHST[stufe])) end
			if stufe == 1 and n < 15 then f("Kern fast leer: nur " .. n .. " Teile, auf der Leuchttafel wäre kaum etwas zu sehen") end
			if n < vorher then f("hat auf Stufe " .. stufe .. " weniger Teile als darunter") end
			for _, e in bild:GetDescendants() do
				if e.ClassName == "TextLabel" then
					if e:GetAttribute("Fest") ~= true then f("Schrift ohne „Fest“ würde übersetzt") end
					if not erlaubt(e.Text) then f("verbotenes Wort „" .. e.Text .. "“") end
					if e.TextSize > 100 then f("Schrift größer als 100 Punkte") end
				elseif e.ClassName == "ImageLabel" then
					if e.Image ~= G.BILD.schein and e.Image ~= G.BILD.rauch then f("fremdes Bild " .. tostring(e.Image)) end
				elseif e.ClassName == "Path2D" and #(e:GetControlPoints()) > 100 then
					f("Kurve mit über 100 Punkten")
				end
			end
			vorher = n
			bild:Destroy()
		end
	end
	-- zweimal gerechnet = zweimal dasselbe (jeder Spieler sieht das gleiche Bild)
	local plan2 = Bau.plan(m)
	if #plan2.teile ~= #plan.teile then f("wird jedes Mal anders") else
		for i = 1, #plan.teile, 7 do
			local a, b = plan.teile[i], plan2.teile[i]
			if math.abs(a.x - b.x) + math.abs(a.y - b.y) + math.abs(a.r - b.r) > 1e-6 then f("wird jedes Mal anders") break end
		end
	end
	return l
end
-- Ein gesundes Motiv, das wir für die Gegenproben kaputt machen
local function probe(name: string, aendern: (m: any) -> ()): any
	local m: any = { n = name, b = 100, h = 60, farben = "pink", teile = {
		{ "nebel", 50, 30, 25, 18 },
		{ "gruppe", kontur = 1.2, schatten = { 2, 2 }, nebel = 5, teile = { { "vieleck", { 20, 45, 30, 12, 44, 30, 60, 8, 66, 34, 84, 18, 72, 50, 46, 42 } }, { "zug", { 16, 50, 0.3, 40, 40, 4, 80, 48, 0.3 }, zacken = { 3, 5 } } } },
		{ "laeufer", 50, 42, 10, 1 }, { "spritzer", 50, 30, 24, 10 }, { "glanz", 40, 24, 8, 30, 1 },
	} }
	aendern(m)
	return m
end
if G then
	local fehler: { string }, zeilen: { string }, namen: { [string]: boolean } = {}, {}, {}
	for _, m in G.motive() do
		for _, s in motivFehler(m) do table.insert(fehler, s) end
		if namen[m.n] then table.insert(fehler, "Name „" .. m.n .. "“ gibt es doppelt") end
		namen[m.n] = true
		local ok, plan = pcall(Bau.plan, m)
		if ok then table.insert(zeilen, string.format("%s %d/%d/%d", m.n, plan.zahl[1], plan.zahl[2], plan.zahl[3])) end
	end
	local gesund = motivFehler(probe("Gesund", function() end))
	if #gesund > 0 then table.insert(fehler, "Das gesunde Probemotiv fällt durch: " .. kurz(gesund)) end
	local function kaputt(name: string, such: string, aendern: (m: any) -> ()): { any } return { name, motivFehler(probe(name, aendern)), such } end
	doppelt("Motive: jedes baut ohne Fehler, hält die Höchstzahl je Stufe, liegt in seiner Fläche, ist gesprüht (Nebel, Läufer, Spritzer, Kontur) und sagt nur erlaubte Wörter", fehler, {
		kaputt("unbekannter Baustein", "nicht", function(m) table.insert(m.teile, { "herzchen", 50, 30, 10 }) end),
		kaputt("unbekannte Farbe", "malt nicht", function(m) m.teile[3].f = "lila" end),
		kaputt("ragt hinaus", "ragt hinaus", function(m) table.insert(m.teile, { "vieleck", { 90, 20, 118, 30, 90, 40 } }) end),
		kaputt("zu viele Teile", "zu viele Teile", function(m) for i = 1, 60 do table.insert(m.teile, { "kreis", 20 + i, 30, 1 }); table.insert(m.teile, { "kasten", 20 + i, 20, 3, 3, i }) end end),
		kaputt("verbotenes Wort", "verbotenes Wort", function(m) table.insert(m.teile, { "wort", "24H", 50, 30, 12 }) end),
		kaputt("verbotener Schriftzug", "verbotenes Wort", function(m) table.insert(m.teile, { "schriftzug", "GO!", 50, 30, 12 }) end),
		kaputt("glatt wie ein Aufkleber", "gedruckt", function(m) table.remove(m.teile, 4) end),
		kaputt("falscher Farbsatz", "gibt es nicht", function(m) m.gut = { "rosa" } end),
		kaputt("leerer Kern", "Kern fast leer", function(m) m.teile[2].st = 3 end),
	}, #G.motive() .. " Motive (Teile auf Leuchttafel/Mittel/Hoch): " .. table.concat(zeilen, ", "))
	-- „Fest“: eigene Gegenprobe, weil der Maler es selbst setzt
	local plan = Bau.plan(probe("Wort", function(m) table.insert(m.teile, { "wort", "DOOM", 50, 30, 12 }) end))
	local bild = G.malen(plan, G.FARBEN.pink, 3)
	local mit, ohne = 0, 0
	for _, e in bild:Clone():GetDescendants() do
		if e.ClassName == "TextLabel" then
			if e:GetAttribute("Fest") then mit += 1 else ohne += 1 end
		end
	end
	pruefe("Motive: Auch in der Kopie eines Bildes trägt jede Schrift „Fest“ (sonst würde „DOOM“ übersetzt)", mit >= 2 and ohne == 0, mit .. " Schriften")
else
	pruefe("Motive: Es gibt gesprühte Motive", false, "client/Graffiti fehlt")
end
if NUR_MOTIVE then
	print(gut .. " Graffiti-Prüfungen bestanden, " .. schlecht .. " fehlgeschlagen (nur die Motive)")
	if schlecht > 0 then error("FEHLER in der Graffiti-Prüfung") end
	return
end

-- ---------- 2. Die Wände ----------
-- Wunsch des Besitzers (2.1.2027): keine Wand-Sticker und keine Graffitis mehr. Auf keiner Karte und keiner Grafikstufe hängt ein gemaltes Bild, eine
-- Fratze, ein Krallenhieb, ein Banner oder eine Schrift an einer Wand. Die Bestien auf dem Boden (Kartenmitte, Teamseiten) bleiben.
local VERBOTEN: { [string]: boolean } = { Tafelschrift = true, Dachschrift = true, Laufschrift = true, Containerschild = true, Frachtschild = true, Reklameschrift = true, Grossbild = true, Bildkante = true, Wandschrift = true, Leuchttafel = true, Relief = true }
local function bilder(o: any, f: (string) -> ())
	for _, t in o:GetDescendants() do
		if VERBOTEN[t.Name] then f(t.Name) end
		if t:IsA("BasePart") and (t:GetAttribute("Graffiti") ~= nil or t:GetAttribute("Wappen") ~= nil) then f("Träger für ein Bild: " .. t.Name) end
		if t.ClassName == "SurfaceGui" and (t.Name == "Wappen" or t.Name == "Graffiti") then
			local a = t.Adornee or t.Parent
			if a and a:IsA("BasePart") then
				local n = a.CFrame:VectorToWorldSpace(if t.Face == M.Enum.NormalId.Top or t.Face == M.Enum.NormalId.Bottom then M.Vector3.new(0, 1, 0) elseif t.Face == M.Enum.NormalId.Left or t.Face == M.Enum.NormalId.Right then M.Vector3.new(1, 0, 0) else M.Vector3.new(0, 0, 1))
				if math.abs(n.Y) < 0.9 then f("Bild an der Wand: " .. a.Name) end
			end
		end
	end
end
do
	local fehler: { string }, n, boden = {}, 0, 0
	for i = 1, 20 do
		for _, stufe in { 3, 2 } do
			Lei.stufe = stufe
			local m = Karten.bauen(i)
			Zier.pruefen()
			for _ = 1, 400 do
				if Zier.fertig then break end
				M.lauf(0.25)
			end
			n += 1
			bilder(workspace, function(was: string) table.insert(fehler, m.n .. " (Stufe " .. stufe .. "): " .. was) end)
			for _, t in workspace:GetDescendants() do if t.ClassName == "SurfaceGui" and t.Name == "Wappen" then boden += 1 end end
			Karten.abbauen()
			Zier.pruefen()
		end
	end
	local gefangen = 0
	local p = M.inst("Part", "Fassade") p:SetAttribute("Graffiti", 1) p.Parent = workspace
	local q = M.inst("Part", "Tafelschrift") q.Parent = workspace
	bilder(workspace, function() gefangen += 1 end)
	p:Destroy() q:Destroy()
	pruefe("Wände: Auf keiner Karte hängt ein Graffiti, ein Sticker, eine Fratze, ein Banner oder eine Schrift an der Wand", #fehler == 0 and gefangen == 2 and n > 0, if #fehler > 0 then kurz(fehler) else n .. " Karten und Stufen, " .. boden .. " Bilder auf dem Boden; Gegenprobe " .. gefangen .. " von 2")
	local MW = holen("client/Mauerwerk")
	local dinge: { string } = {}
	local WEG: { [string]: boolean } = { krallen = true, einschuesse = true, saegeblatt = true, klingen = true, hornschaedel = true, maeander = true, leiterbahn = true, kumiko = true, anker = true, teppich = true, plakate = true, blattrelief = true, stoffbahn = true, aufgerissen = true }
	local function schau(wo: string, l: any) for _, d in l do if WEG[d.n] then table.insert(dinge, wo .. ": " .. d.n) end end end
	for w, e in MW.WELT do schau(w, e.dinge) end
	for w, e in MW.HAUS do schau(w, e.dinge) end
	for w, e in MW.BILD do
		for _, k in { "welt", "haus" } do if e[k] then schau(w, e[k].dinge) end end
		for _, x in e.nach or {} do schau(w, x.dinge) end
	end
	pruefe("Wände: Auch der Wandschmuck jedes Spielers kennt keine Krallen, Plakate, Schädel und Teppiche mehr", #dinge == 0, kurz(dinge))
end
pruefe("Nichts benutzt, was echtes Roblox ablehnt (Eigenschaft, Wert, Klasse, Enum)", #M.verboten == 0, if #M.verboten > 0 then #M.verboten .. "x, z. B. " .. table.concat(M.verboten, " | ", 1, math.min(3, #M.verboten)) else "")
print(gut .. " Graffiti-Prüfungen bestanden, " .. schlecht .. " fehlgeschlagen")
if schlecht > 0 then error("FEHLER in der Graffiti-Prüfung") end
