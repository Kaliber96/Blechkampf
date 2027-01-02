-- ===== Zuschauen nach dem Tod, am echten Server mit dem Spieler-Teil des Ersten =====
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
local cam = workspace.CurrentCamera
local function drueck(taste: string?, art: string?)
	UIS.InputBegan:Fire({ UserInputType = M.Enum.UserInputType[art or "Keyboard"], KeyCode = M.Enum.KeyCode[taste or "Unknown"] }, false)
end
local function bis(f: () -> any, sek: number): boolean
	local ab = M.jetzt()
	while M.jetzt() - ab < sek do
		if f() then return true end
		M.lauf(0.05)
	end
	return f() and true or false
end
local function wer(nr: any): any
	for _, k in Kampf.liste do if k.id == nr then return k end end
	return nil
end
local function gegner(k: any): any
	for _, q in Kampf.liste do if q ~= k and q.lebt and q.wurzel and (k.team == nil or q.team ~= k.team) then return q end end
	return nil
end
local function karte(): any
	local g = ich.PlayerGui:FindFirstChild("Zuschauen")
	return if g and g.Enabled then g:FindFirstChild("Karte") else nil
end
local function fallen(): any -- der eigene Roboter wird von einem Gegner zerstört
	local k = Kampf.von(ich)
	bis(function() k = Kampf.von(ich) return k ~= nil and k.lebt and k.wurzel ~= nil and gegner(k) ~= nil end, 20)
	local von = gegner(k)
	-- Der Gegner steht ein Stück weg, sonst gibt es keinen Blick auf ihn
	if von then Kampf.tot(k, von, false, true) end
	M.lauf(0.1)
	return k
end
local function match(modus: string): boolean
	if Gui.menuOffen then Gui.menu(false) end
	local nr = ({ dm = 1, tdm = 2, gg = 3, bz = 4, kl = 5, rk = 6, zm = 7 } :: any)[modus]
	Aktion.OnServerEvent:Fire(ich, "stimme", nr)
	return bis(function() return stand[ich] and stand[ich].phase == "spiel" and stand[ich].modus == modus and Kampf.von(ich) ~= nil and Kampf.von(ich).lebt end, 60)
end
local function ende()
	for _, k in Kampf.liste do if k.spieler then k.k = 999 end end
	Aktion.OnServerEvent:Fire(ich, "verlassen")
	M.lauf(1)
end

for _, m in { "tdm", "dm", "rk" } do
	local an = match(m)
	pruefe(m .. ": Match läuft mit eigenem Roboter", an, stand[ich] and stand[ich].modus)
	if not an then continue end
	M.lauf(2)
	pruefe(m .. ": Mit eigenem Roboter ist nichts vom Zuschauen zu sehen", karte() == nil and not Zu.aktiv)
	local k = fallen()
	pruefe(m .. ": Gleich nach dem Tod steht die Karte mit „Vorige“ und „Nächste“ da", karte() ~= nil and karte():FindFirstChild("Voriger") ~= nil and karte():FindFirstChild("Naechster") ~= nil)
	local filmte = Zu.aktiv
	drueck(nil, "MouseButton1")
	M.lauf(0.05)
	pruefe(m .. ": Wer im Augenblick des Todes noch schießt, wechselt nicht aus Versehen", not Zu.will and Zu.aktiv == filmte)
	drueck("Right")
	M.lauf(0.1)
	local a = wer(Zu.nr)
	pruefe(m .. ": Pfeiltaste: Die Kamera springt sofort zu einem anderen Roboter", Zu.aktiv and a ~= nil and a.lebt and a ~= k and (cam.CFrame.Position - a.wurzel.Position).Magnitude < 14, a and (cam.CFrame.Position - a.wurzel.Position).Magnitude)
	pruefe(m .. ": Die Karte nennt ihn beim Namen", a ~= nil and Zu.name == a.name and karte() ~= nil and karte().Wer.Text == a.name, Zu.name)
	local gesehen, fremd = {}, 0
	for _ = 1, 12 do
		local knopf = karte() and karte():FindFirstChild("Naechster")
		if not knopf or k.lebt then break end
		knopf.Activated:Fire()
		M.lauf(0.04)
		local q = wer(Zu.nr)
		if q then
			gesehen[q.id] = true
			if k.team ~= nil and q.team ~= k.team then fremd += 1 end
		end
	end
	local n = 0
	for _ in gesehen do n += 1 end
	pruefe(m .. ": Der Knopf geht alle durch", n >= 2, n .. " verschiedene")
	if m ~= "dm" then pruefe(m .. ": Nur das eigene Team – die Gegner verrät die Kamera nicht", fremd == 0 and n > 0, fremd .. " Gegner") end
	local vor = Zu.nr
	karte().Voriger.Activated:Fire()
	M.lauf(0.04)
	pruefe(m .. ": „Vorige“ geht zurück", Zu.nr ~= vor and wer(Zu.nr) ~= nil)
	local wieder = bis(function() return Kampf.von(ich) ~= nil and Kampf.von(ich).lebt end, 20)
	M.lauf(0.3)
	pruefe(m .. ": Mit dem neuen Leben ist die Kamera wieder beim eigenen Roboter und die Karte weg", wieder and not Zu.aktiv and not Zu.will and karte() == nil and cam.CameraType == M.Enum.CameraType.Custom)
	-- Ohne Wunsch bleibt es wie bisher: erst der Blick auf den Gegner
	fallen()
	M.lauf(0.3)
	pruefe(m .. ": Wer nichts drückt, sieht wie bisher den, der ihn erwischt hat", not Zu.will and not Zu.aktiv)
	bis(function() return Kampf.von(ich) ~= nil and Kampf.von(ich).lebt end, 20)
	ende()
	bis(function() return stand[ich].phase == "pause" end, 30)
end
fehlerZeigen("Zuschauen")
