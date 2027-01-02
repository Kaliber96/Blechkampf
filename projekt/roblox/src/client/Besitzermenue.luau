--!strict
-- Seite „Besitzer-Menü“ (Reiter „Profil“, ganz oben): Nur wer vom Server das Merkmal „besitzer“ bekommt, sieht sie. Prüfen und Gutschreiben
-- macht allein der Server (src/server/Besitzer.luau) – wer sich diese Seite erschleicht, bekommt trotzdem nichts.
-- Alle Texte sind fest deutsch (Merkmal „Fest“): Außer dem Besitzer liest sie niemand.
local Seiten = require(script.Parent.Besitzerseiten) -- Unterseiten „Codes“ und „Laden“
local M = {}

local ZEILEN: { { was: string, kopf: string, unter: string, werte: { { t: string, w: any } } } } = {
	{ was = "film", kopf = "Film drehen", unter = "Bots kämpfen allein, du filmst: Klick = nächster Roboter, M = Menü", werte = { { t = "Teams", w = "tdm" }, { t = "Klassik", w = "kl" }, { t = "Jeder gegen jeden", w = "dm" }, { t = "Aus", w = "aus" } } },
	{ was = "messen", kopf = "Leistungstest", unter = "fährt 60 s über die Karte und zeigt eine Tafel zum Abfotografieren; nur in der Lobby und allein auf dem Server", werte = { { t = "Großstadt", w = "stadt" }, { t = "Neon", w = "neon" }, { t = "Tempel", w = "tempel" }, { t = "Raketen", w = "rakete" }, { t = "Zombies", w = "zombie" } } },
	{ was = "coins", kopf = "Coins", unter = "Coins dazugeben", werte = { { t = "+10.000", w = 10000 }, { t = "+100.000", w = 100000 }, { t = "+1.000.000", w = 1000000 } } },
	{ was = "juwelen", kopf = "Juwelen", unter = "Juwelen dazugeben", werte = { { t = "+100", w = 100 }, { t = "+1.000", w = 1000 }, { t = "+10.000", w = 10000 } } },
	{ was = "level", kopf = "Level", unter = "auf dieses Level setzen, auch nach unten", werte = { { t = "1", w = 1 }, { t = "25", w = 25 }, { t = "50", w = 50 }, { t = "100", w = 100 } } },
	{ was = "kisten", kopf = "Kisten", unter = "je Tipp 10 Stück", werte = { { t = "Blech", w = "b" }, { t = "Groß", w = "g" }, { t = "Mega", w = "m" }, { t = "Titan", w = "t" }, { t = "Drache", w = "d" } } },
	{ was = "alles", kopf = "Alles freischalten", unter = "Waffen, Aufsätze, Skins, Hüte, Auren, Schussfarben, Pass+", werte = { { t = "Alles freischalten", w = nil } } },
	{ was = "neuling", kopf = "Wie ein Neuling spielen", unter = "leerer Stand zum Testen; dein echter bleibt gesichert", werte = { { t = "Neuling werden", w = nil } } },
	{ was = "zurueck", kopf = "Echten Stand zurückholen", unter = "alles seit dem ersten Benutzen wird verworfen", werte = { { t = "Zurückholen", w = nil } } },
}
M.ZEILEN = ZEILEN
local FRAGE = { neuling = true, zurueck = true } -- diese beiden fragen nach

-- W: neu, zeile, knopf, inhalt, senden, G, FARBE, FETT, NORMAL
function M.seite(W: any)
	local G = W.G
	local p = G.profil
	if not p or not p.besitzer then return end
	local function schrift(eltern: any, t: string, y: number, h: number, groesse: number, farbe: Color3, font: Enum.Font): any
		local l = W.neu("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, y), Size = UDim2.new(1, -24, 0, h), Text = "", TextSize = groesse, Font = font,
			TextColor3 = farbe, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 12 })
		l:SetAttribute("Fest", true)
		l.Text = t
		l.Parent = eltern
		return l
	end
	local kopf = W.zeile(-1, 58)
	kopf.Name = "BesitzerKopf"
	schrift(kopf, "Besitzer-Menü", 6, 22, 18, W.AKZENT, W.FETT)
	schrift(kopf, if p.besitzerAktiv then "Dein echter Stand ist gesichert. Bis du ihn zurückholst, stehst du in keiner Bestenliste." else "Nur du siehst das. Beim ersten Benutzen wird dein echter Stand gesichert.", 30, 20, 13, W.GRAU, W.NORMAL).TextScaled = false
	if Seiten.seite(W, schrift) then return end
	for nr, Z in ZEILEN do
		if Z.was ~= "zurueck" or p.besitzerAktiv then
			local z = W.zeile(nr, 92)
			z.Name = "Besitzer_" .. Z.was
			schrift(z, Z.kopf, 5, 20, 16, W.WEISS, W.FETT)
			schrift(z, Z.unter, 25, 17, 12, W.GRAU, W.NORMAL)
			local n = #Z.werte
			for i, x in Z.werte do
				local b: any
				b = W.knopf(z, "", if FRAGE[Z.was] then W.BG2 else W.AKZENT, function()
					if FRAGE[Z.was] and G.besitzerFrage ~= Z.was then
						G.besitzerFrage = Z.was
						b.Text = "Wirklich? Nochmal tippen"
						return
					end
					G.besitzerFrage = nil
					W.senden("besitzer", Z.was, x.w)
				end)
				b:SetAttribute("Fest", true)
				b.Text = if G.besitzerFrage == Z.was then "Wirklich? Nochmal tippen" else x.t
				b.Position = UDim2.new((i - 1) / n, if i == 1 then 10 else 4, 0, 48)
				b.Size = UDim2.new(1 / n, if n == 1 then -20 elseif i == 1 or i == n then -14 else -8, 0, 36)
				b.ZIndex = 13
			end
		end
	end
	-- Lernende Bots (src/server/Lernen.luau): lernen von selbst, hier steht nur, wie weit sie sind
	local l = p.lernen
	if not l then return end
	local z = W.zeile(#ZEILEN + 1, 92)
	z.Name = "Besitzer_lernen"
	schrift(z, if l.an then "Lernende Bots" else "Lernende Bots (Lernen ist aus)", 5, 20, 16, W.WEISS, W.FETT)
	schrift(z, "Gelernt aus " .. l.matches .. (if l.matches == 1 then " Match, " else " Matches, ") .. l.stile .. (if l.stile == 1 then " Spielstil gilt" else " Spielstile gelten")
		.. (if not l.speicher then ". Kein Speicher: gilt nur, bis der Server endet" elseif l.privat then ". Privater Server: Hier wird nicht gelernt" else ""), 25, 17, 12, W.GRAU, W.NORMAL)
	for i, x in { { t = if l.an then "Lernen ausschalten" else "Lernen einschalten" }, { t = "Gelerntes löschen" } } do
		local b: any
		b = W.knopf(z, "", if i == 1 then W.AKZENT else W.BG2, function()
			if i == 1 then
				G.besitzerFrage = nil
				W.senden("besitzer", "lernen", not l.an)
			elseif G.besitzerFrage ~= "lernenWeg" then
				G.besitzerFrage = "lernenWeg"
				b.Text = "Wirklich? Nochmal tippen"
			else
				G.besitzerFrage = nil
				W.senden("besitzer", "lernenWeg")
			end
		end)
		b:SetAttribute("Fest", true)
		b.Text = if i == 2 and G.besitzerFrage == "lernenWeg" then "Wirklich? Nochmal tippen" else x.t
		b.Position = UDim2.new((i - 1) / 2, if i == 1 then 10 else 4, 0, 48)
		b.Size = UDim2.new(0.5, -14, 0, 36)
		b.ZIndex = 13
	end
end

return M
