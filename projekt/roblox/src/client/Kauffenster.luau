--!strict
-- Kaufen gegen Robux, Teil des Spielers: Preise von Roblox und das Kauffenster von Roblox. Genutzt von Laden.luau und Kaufkarte.luau (Pass+).
-- Der Preis steht nirgends im Spiel: Er ist nicht in jedem Land gleich, darum fragt ihn jeder Rechner selbst ab. Ohne Antwort gibt es keine Zahl.
-- Freigeschaltet wird hier nichts. Das macht allein der Server (Kauf.luau, Kaufbeleg.luau).
--
-- Solange das Fenster von Roblox offen ist, gilt G.kaufOffen: Die Maus ist frei, und es wird nicht geschossen (Main.client.luau).
-- Das endet mit dem Signal von Roblox, mit der Menü-Taste, mit einem Tipp neben das Fenster und spätestens nach K.FRIST Sekunden.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Verkauf = require(RS.Shared.Verkauf)
local Netz = require(RS.Shared.Netz)
local W = require(script.Parent.Werk)
local neu = W.neu

local K = {}
K.FRIST = 60
K.WIEDER = { 5, 15, 60 } -- Preis nicht bekommen: so viele Sekunden später noch einmal
K.GILT = 300 -- so lange gilt ein Preis, bevor beim nächsten Öffnen neu gefragt wird

export type Preis = { zahl: number?, verkauft: boolean, um: number, laedt: boolean } -- zahl nil = noch unbekannt; verkauft false: Roblox sagt, er ist nicht im Verkauf
local spieler = Players.LocalPlayer
local G: any = nil
local preise: { [string]: Preis } = {}
local hoerer: { (string) -> () } = {} -- wollen wissen, wenn ein Preis da ist (Karten ändern dann nur den Knopf)
local decke: ScreenGui? = nil
local fensterNr = 0
local offenId: string? = nil

local function preisVon(id: string): Preis
	local da = preise[id]
	if da then return da end
	local p: Preis = { zahl = nil, verkauft = true, um = -1e9, laedt = false }
	preise[id] = p
	return p
end
K.preis = preisVon
function K.vergessen(id: string)
	preise[id] = nil
end
function K.beiPreis(f: (string) -> ())
	table.insert(hoerer, f)
end
function K.preisLaden(id: string)
	local p, a = preisVon(id), Verkauf.artikel(id)
	if p.laedt or not a or not Verkauf.an(id) or os.clock() - p.um < K.GILT then return end
	p.laedt = true
	task.spawn(function()
		local fehler = 0
		while preise[id] == p do
			local ok, x = pcall(function(): any
				return MarketplaceService:GetProductInfoAsync(a.nummer, if a.art == "produkt" then Enum.InfoType.Product else Enum.InfoType.GamePass)
			end)
			if ok and type(x) == "table" then
				local n = x.PriceInRobux
				p.verkauft = x.IsForSale ~= false
				p.zahl = if p.verkauft and type(n) == "number" and n > 0 then n else nil
				break
			end
			fehler += 1
			task.wait(K.WIEDER[math.min(fehler, #K.WIEDER)])
		end
		p.um, p.laedt = os.clock(), false
		for _, f in hoerer do f(id) end
	end)
end

-- ---------- Das Fenster von Roblox ----------
function K.zu()
	fensterNr += 1
	offenId = nil
	G.kaufOffen = false
	if decke then decke.Enabled = false end
end
-- Der Server hat zugestimmt. Nur, solange er die Seite noch vor sich hat: Beginnt inzwischen das Match, taucht mitten im Kampf kein Fenster auf
local function auf(id: string)
	local a = Verkauf.artikel(id)
	if not a or not Verkauf.angeboten(id) or G.kaufOffen or not G.menuOffen or G.reiter ~= (if id == "passplus" then "pass" else "laden") then return end
	fensterNr += 1
	local nr = fensterNr
	G.kaufOffen = true
	offenId = id
	if not decke then
		-- Schließt sich das Menü (das Match beginnt), hält diese Fläche die Maus frei. Sie liegt unter allem anderen; ein Tipp darauf beendet den Zustand
		local d = neu("ScreenGui", { AutoLocalize = false, Name = "BlechduellKauf", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = -5, Enabled = false }, spieler:WaitForChild("PlayerGui"))
		local f: TextButton = neu("TextButton", { Name = "MausFrei", Text = "", Modal = true, Selectable = false, AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, d)
		f.Activated:Connect(K.zu)
		decke = d
	end
	(decke :: ScreenGui).Enabled = true
	task.delay(K.FRIST, function()
		if fensterNr == nr then K.zu() end
	end)
	local ok = pcall(function()
		if a.art == "produkt" then MarketplaceService:PromptProductPurchase(spieler, a.nummer) else MarketplaceService:PromptGamePassPurchase(spieler, a.nummer) end
	end)
	if not ok then
		K.zu()
		G.meldung("Das Kauffenster geht gerade nicht auf. Versuch es gleich noch einmal.", false)
	end
end

function K.start(g: any)
	G = g
	if not Verkauf.verkauft() then return end
	Netz.holen("Effekt").OnClientEvent:Connect(function(art: any, e: any)
		if art == "kauf" and type(e) == "table" and type(e.id) == "string" then auf(e.id) end
	end)
	local function fertig(art: string, nummer: any)
		if offenId and Verkauf.vonNummer(art, nummer) == offenId then K.zu() end
	end
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(_, nummer: any) fertig("pass", nummer) end)
	MarketplaceService.PromptProductPurchaseFinished:Connect(function(_, nummer: any) fertig("produkt", nummer) end)
end

return K
