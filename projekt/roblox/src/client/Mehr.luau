--!strict
-- Verteiler auf der Seite des Spielers: reicht Stand, Tasten, Bilder und Ereignisse an die Zusatz-Module weiter. Ein Fehler darin hält das Spiel nie auf.
-- Was ein Modul haben darf (alles freiwillig):
--   start(Gui)                     einmal, wenn die Anzeige steht
--   stand(vor, s)                  neuer Stand; s.mehr gehört der laufenden Spielart, s.privat der privaten Runde, s.regeln den Regeln
--   effekt(art, e)                 Ereignis vom Server; Kennung beginnt mit „rk_“, „kl_“, „tdm_“ oder „pr_“
--   taste(k) → true                Taste gedrückt (nur ohne Menü und Textfeld); true = verbraucht. E und Y sind im Raketenkrieg vergeben,
--                                  dort gilt F und Steuerkreuz rechts; in den anderen Spielarten E und Y
--   bild(dt, cam, wurzel)          jedes Bild, nach Kamera und Waffe; wurzel = nil: kein eigener Roboter
local M = {}
M.fehler = 0
local NAMEN = { "Rkmehrbild", "Klmehrbild", "Tdmmehrbild", "Modusmenue", "Privatmenue", "Minikarte", "Faehigkeiten" }
local module: { any } = {}
local gewarnt = -math.huge

local function ruf(m: any, name: string, ...: any): any
	local f = m[name]
	if not f then return nil end
	local ok, wert = pcall(f, ...)
	if ok then return wert end
	M.fehler += 1
	if os.clock() - gewarnt > 10 then
		gewarnt = os.clock()
		warn("[Blechduell] Mehr " .. name .. ":", wert)
	end
	return nil
end

function M.start(gui: any)
	for _, name in NAMEN do
		local ok, m = pcall(function() return (require :: any)(script.Parent:FindFirstChild(name)) end)
		if ok then
			table.insert(module, m)
			ruf(m, "start", gui)
		else
			warn("[Blechduell] Mehr " .. name .. " fehlt:", m)
		end
	end
end
function M.stand(vor: any, s: any)
	for _, m in module do ruf(m, "stand", vor, s) end
end
function M.effekt(art: any, e: any)
	for _, m in module do ruf(m, "effekt", art, e) end
end
function M.taste(k: Enum.KeyCode): boolean
	for _, m in module do
		if ruf(m, "taste", k) == true then return true end
	end
	return false
end
function M.bild(dt: number, cam: Camera, wurzel: BasePart?)
	for _, m in module do ruf(m, "bild", dt, cam, wurzel) end
end

return M
