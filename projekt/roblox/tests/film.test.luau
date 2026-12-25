-- ===== Film drehen (Besitzer-Menü), am echten Server mit dem Spieler-Teil des Ersten =====
workspace:SetAttribute("PauseStart", nil)
local Sp = game:GetService("Players")
local spiel: any = M.game
M.studio = false
spiel._p.CreatorId, spiel._p.CreatorType = 2001, M.Enum.CreatorType.User
workspace.CurrentCamera.ViewportSize = M.Vector2.new(1280, 720)
local stand: { [any]: any } = {}
do
	local alt = M.meta.METH.FireClient
	M.meta.METH.FireClient = function(self: any, sp: any, a: any, ...)
		if self.Name == "Stand" then stand[sp] = a end
		return alt(self, sp, a, ...)
	end
end
skript("server/Main", sv)
local Kampf, Netz, Karten, Besitzer = geladen["server/Kampf"], geladen["shared/Netz"], geladen["server/Karten"], geladen["server/Besitzer"]
M.karte = function() return Karten.ordner end
local Aktion = Netz.holen("Aktion")
local function dazu(name: string, id: number, lokal: boolean?): any
	local sp = M.spieler(name, id, lokal == true)
	Sp.PlayerAdded:Fire(sp)
	return sp
end
local ich = dazu("Eins", 2001, true)
skript("client/Main", cl)
M.lauf(0.5)
local Gui, Zu = geladen["client/Gui"], geladen["client/Zuschauen"]
local UIS = game:GetService("UserInputService")
local function film(sp: any, w: any)
	Aktion.OnServerEvent:Fire(sp, "besitzer", "film", w)
	M.lauf(0.6)
end
local function zahl(): (number, number)
	local m, b = 0, 0
	for _, k in Kampf.liste do
		if k.spieler then m += 1 elseif k.bot then b += 1 end
	end
	return m, b
end
local function tode(): number
	local n = 0
	for _, k in Kampf.liste do n += k.t end
	return n
end
local function sichtbar(): string
	local l = {}
	for _, g in ich.PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g.Enabled then table.insert(l, g.Name) end
	end
	table.sort(l)
	return table.concat(l, ",")
end
local function menueZu()
	if Gui.menuOffen then Gui.menu(false) end
	M.lauf(0.3)
end

-- 1) Nur der Besitzer, nur erlaubte Werte
do
	spiel._p.CreatorId = 999
	film(ich, "tdm")
	local fremd = ich:GetAttribute("Film")
	spiel._p.CreatorId = 2001
	film(ich, "zm") film(ich, 5) film(ich, nil)
	pruefe("Film: Fremde und unbekannte Werte ändern nichts", fremd == nil and ich:GetAttribute("Film") == nil and stand[ich].phase == "pause", tostring(fremd) .. " " .. stand[ich].phase)
end

-- 2) Teams: startet sofort, Bots kämpfen allein
local vorher = sichtbar()
film(ich, "tdm")
menueZu()
M.lauf(3)
do
	local m, b = zahl()
	pruefe("Film Teams: Match läuft ohne eigenen Roboter, sechs Bots", stand[ich].phase == "spiel" and stand[ich].modus == "tdm" and m == 0 and b == 6 and geladen["client/Waffe"].figur() == nil, stand[ich].phase .. " " .. stand[ich].modus .. " " .. m .. "/" .. b)
	pruefe("Film Teams: Kamera folgt einem Roboter, keine Anzeige und kein Mauszeiger im Bild", Zu.aktiv and Zu.filmt and sichtbar() == "" and UIS.MouseIconEnabled == false, sichtbar())
	local nr = Zu.nr
	UIS.InputBegan:Fire({ UserInputType = M.Enum.UserInputType.MouseButton1, KeyCode = M.Enum.KeyCode.Unknown }, false)
	pruefe("Film Teams: Klick wechselt zum nächsten Roboter", nr ~= nil and Zu.nr ~= nr, tostring(nr) .. " → " .. tostring(Zu.nr))
	M.lauf(45)
	pruefe("Film Teams: Nach 45 s läuft es noch, und die Bots treffen einander", stand[ich].phase == "spiel" and tode() > 0, stand[ich].phase .. ", Tode " .. tode())
	Gui.menu(true)
	M.lauf(0.3)
	local mitMenue = sichtbar()
	pruefe("Film Teams: Im Menü sind die Anzeigen wieder da", string.find(mitMenue, "Blechduell", 1, true) ~= nil and UIS.MouseIconEnabled == true, mitMenue)
	menueZu()
end

-- 3) Aus: Er spielt wieder mit
film(ich, "aus")
do
	local m, b = zahl()
	pruefe("Film aus: eigener Roboter da, ein Bot macht Platz, Anzeigen zurück", m == 1 and b == 5 and not Zu.filmt and string.find(sichtbar(), "Blechduell", 1, true) ~= nil and ich:GetAttribute("Film") == nil, m .. "/" .. b .. " " .. sichtbar())
end

-- 4) Mitten im Match filmen, dann bis zum Ende: Danach ist der Film von selbst aus
film(ich, "tdm")
do
	local m, b = zahl()
	pruefe("Film mitten im Match: Roboter weg, Bot springt ein", m == 0 and b == 6 and stand[ich].phase == "spiel", m .. "/" .. b)
	for _, k in Kampf.liste do
		if k.team == 0 then k.k = 60 break end
	end
	M.lauf(1)
	for _ = 1, 40 do
		if stand[ich].phase == "pause" then break end
		M.lauf(1)
	end
	M.lauf(1)
	pruefe("Film zu Ende: zurück in der Lobby, Film aus, Anzeigen da", stand[ich].phase == "pause" and ich:GetAttribute("Film") == nil and ich.Character ~= nil and sichtbar() ~= "", stand[ich].phase .. " " .. sichtbar())
end

-- 5) Klassik: mehrere Runden nur mit Bots
film(ich, "kl")
menueZu()
do
	local runde, lief = 0, true
	for _ = 1, 240 do
		M.lauf(1)
		if stand[ich].phase ~= "spiel" then break end
		runde = stand[ich].runde
		if runde >= 3 then break end
	end
	lief = stand[ich].phase == "spiel"
	local m = zahl()
	pruefe("Film Klassik: Die Bots spielen mehrere Runden von selbst weiter", lief and stand[ich].modus == "kl" and runde >= 3 and m == 0, stand[ich].modus .. " Runde " .. runde)
end

-- 6) Ein Zweiter ist da: Sein Match und seine Anzeigen bleiben
do
	film(ich, "aus")
	local zwei = dazu("Zwei", 2002)
	M.lauf(1)
	film(zwei, "tdm")
	pruefe("Film: Der zweite Spieler darf nicht filmen und spielt mit", zwei:GetAttribute("Film") == nil and Kampf.von(zwei) ~= nil)
	film(ich, "dm")
	pruefe("Film mit anderen: Ihr Match läuft unverändert weiter", stand[zwei].phase == "spiel" and stand[zwei].modus == "kl" and Kampf.von(zwei) ~= nil and Kampf.von(ich) == nil, stand[zwei].modus)
end
fehlerZeigen("Film")
print(if ok then "film: alle " .. n .. " Prüfungen bestanden" else "film: FEHLER")
if not ok then error("film: nicht alle Prüfungen bestanden", 0) end
