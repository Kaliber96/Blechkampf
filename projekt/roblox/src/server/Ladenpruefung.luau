--!strict
-- Übersicht „Laden“ im Besitzer-Menü: Welche Artikel aus Verkauf.luau haben eine Nummer, welche sind an, und kennt Roblox die Nummer?
-- Nur lesen: Hier wird nichts geändert und nichts verkauft. Gefragt wird Roblox erst, wenn der Besitzer auf „Bei Roblox nachsehen“ tippt.
local MarketplaceService = game:GetService("MarketplaceService")
local RS = game:GetService("ReplicatedStorage")
local Verkauf = require(RS.Shared.Verkauf)

local P = {}
P.PAUSE = 30 -- so oft darf neu gefragt werden (Sekunden)

type Antwort = { s: string, name: string?, preis: number?, verkauf: boolean?, fremd: boolean? } -- s: „da“ oder „nein“
local antwort: { [string]: Antwort } = {}
local zuletzt = -1e9
local fragt = false

-- Warum ein Artikel aus ist (Satz aus Verkauf.pruefen), nil = kein Fehler
local function grund(id: string): string?
	local vorn = "Artikel „" .. id .. "“ bleibt aus: "
	for _, f in Verkauf.fehler do
		if string.sub(f, 1, #vorn) == vorn then return string.sub(f, #vorn + 1) end
	end
	return nil
end
function P.uebersicht(): any
	local l = {}
	for _, a in Verkauf.ARTIKEL do
		local w = antwort[a.id]
		table.insert(l, { id = a.id, n = a.n, art = a.art, nummer = a.nummer, an = Verkauf.an(a.id), angebot = a.angebot ~= false, grund = grund(a.id),
			gesperrt = a.id == "passplus" and Verkauf.PASS_PLUS_SPERRE, roblox = w })
	end
	return { artikel = l, fragt = fragt, gefragt = zuletzt > -1e9 and not fragt }
end
-- Alle Nummern der Reihe nach bei Roblox nachsehen; fertig() danach
function P.nachsehen(fertig: () -> ()): boolean
	if fragt or os.clock() - zuletzt < P.PAUSE then return false end
	fragt = true
	zuletzt = os.clock()
	task.spawn(function()
		table.clear(antwort)
		for _, a in Verkauf.ARTIKEL do
			local nr = a.nummer
			if type(nr) ~= "number" or not (nr > 0) or nr ~= math.floor(nr) or (a.art ~= "pass" and a.art ~= "produkt") then continue end
			local ok, x = pcall(function(): any
				return (MarketplaceService :: any):GetProductInfoAsync(nr, if a.art == "pass" then Enum.InfoType.GamePass else Enum.InfoType.Product)
			end)
			if ok and type(x) == "table" then
				-- Gehört der Pass einem anderen Konto? Dann ginge das Geld dorthin. (Bei Gruppen und Produkten steht es nicht immer da: dann nichts behaupten)
				local von = if type(x.Creator) == "table" then x.Creator else nil
				local wem = if von then tonumber(von.CreatorTargetId) or tonumber(von.Id) else nil
				antwort[a.id] = { s = "da", name = if type(x.Name) == "string" then string.sub(x.Name, 1, 60) else nil, preis = tonumber(x.PriceInRobux),
					verkauf = if type(x.IsForSale) == "boolean" then x.IsForSale else nil,
					fremd = if wem and wem > 0 and game.CreatorId > 0 then wem ~= game.CreatorId else nil }
			else
				antwort[a.id] = { s = "nein" }
			end
		end
		fragt = false
		fertig()
	end)
	return true
end

return P
