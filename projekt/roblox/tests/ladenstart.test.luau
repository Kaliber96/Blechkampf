-- ===== Feuerwerk und Matchstart mit der echten Uhr der Lobby (wird von tests/kauf.sh über tests/spielstand.sh gestartet, ECHTER_START=1) =====
local Beleg, Ladenstand = geladen["server/Kaufbeleg"], geladen["server/Ladenstand"]
local FW, Gui = geladen["client/Feuerwerk"], geladen["client/Gui"]
local Aktion = geladen["shared/Netz"].holen("Aktion")
local bild = game:GetService("RunService").RenderStepped
local saetze: { string } = {}
do
	local echt = M.meta.METH.FireClient
	M.meta.METH.FireClient = function(r: any, an: any, a: any, ...)
		if r._p.Name == "Meldung" and an == ich then table.insert(saetze, a) end
		return echt(r, an, a, ...)
	end
end
local function gesagt(teil: string): boolean
	for _, t in saetze do
		if string.find(t, teil, 1, true) then return true end
	end
	return false
end
local function vorrat(): number return Beleg.vorrat(Spielstand.von(ich), "feuerwerk") end
local function alleStimmen()
	Aktion.OnServerEvent:Fire(ich, "stimme", 1)
	Aktion.OnServerEvent:Fire(zweiter, "stimme", 1)
end
local function lauf(sek: number) M.lauf(sek, function() bild:Fire(0.03) end) end
-- bis das Match beginnt; gibt zurück, wie lange es dauerte und ob das Feuerwerk vorher zu Ende war
local function bisMatch(): (number, boolean)
	local ab, fertig = M.jetzt(), false
	while Gui.stand.phase == "pause" and M.jetzt() - ab < 60 do
		lauf(0.1)
		if not FW.laeuft() and Gui.stand.phase == "pause" then fertig = true end
	end
	return M.jetzt() - ab, fertig
end
local function bisPause()
	for _ = 1, 900 do
		if Gui.stand.phase == "pause" then break end
		M.lauf(1)
	end
	M.lauf(2)
end
M.lauf(3)
M.kauf.ware[950] = { PriceInRobux = 5, IsForSale = true }
M.kauf.bezahlt(ich, 950, 5)
M.lauf(1)
pruefe("Die Dauer im Server passt zum Feuerwerk des Spielers", Ladenstand.FEUERWERK_BRAUCHT >= FW.DAUER + 0.4 and Ladenstand.FEUERWERK_BRAUCHT <= FW.DAUER + 1.5)
bisPause()
pruefe("Die Lobby wartet auf die erste Stimme, fünf Stück im Vorrat", Gui.stand.phase == "pause" and Gui.stand.wartet == true and vorrat() == 5 and Ladenstand.rest() == math.huge, vorrat())
-- Alle haben abgestimmt: noch 6 s bis zum Match
alleStimmen()
M.lauf(1)
local rest = Gui.stand.rest
Aktion.OnServerEvent:Fire(ich, "feuerwerk")
lauf(0.4)
pruefe("Alle haben gestimmt, noch rund 6 s: Es wird nicht gezündet, kein Stück geht verloren, freundlicher Satz", rest <= 6 and vorrat() == 5 and not FW.laeuft() and gesagt("Das Match beginnt gleich"), rest .. " s, Vorrat " .. vorrat())
local dauer = bisMatch()
pruefe("… und der Start verschiebt sich dadurch nicht", dauer < 7, dauer)
-- im Match
Aktion.OnServerEvent:Fire(ich, "feuerwerk")
lauf(0.3)
pruefe("Im Match: kein Feuerwerk, kein Stück weg", vorrat() == 5 and not FW.laeuft())
-- Wer während des Matches untätig in der Lobby steht: Das Zünden holte ihn sonst ins Match zurück, und das Stück wäre weg
do
	local Lobby = geladen["server/Lobby"]
	local echt = Lobby.hat
	Lobby.hat = function(): boolean return true end
	Aktion.OnServerEvent:Fire(ich, "feuerwerk")
	lauf(0.3)
	pruefe("Untätig in der Lobby, während die anderen spielen: Es wird nicht gezündet, kein Stück geht verloren", vorrat() == 5)
	Lobby.hat = echt
end
-- In der nächsten Lobby zuerst zünden, dann abstimmen: Es brennt aus, bevor das Match beginnt
bisPause()
Aktion.OnServerEvent:Fire(ich, "feuerwerk")
lauf(0.3)
local an = FW.laeuft()
alleStimmen()
local zeit, fertig = bisMatch()
pruefe("Gezündet und gleich danach abgestimmt: Das Feuerwerk brennt ganz aus, erst dann beginnt das Match (höchstens 13 s später)", an and vorrat() == 4 and fertig and zeit >= FW.DAUER - 0.5 and zeit <= 13, string.format("%.1f s, ausgebrannt %s", zeit, tostring(fertig)))
fehlerZeigen("Feuerwerk und Matchstart")
print(if ok then "Alle " .. n .. " Start-Prüfungen bestanden" else "FEHLER in den Start-Prüfungen")
if not ok then error("Start-Prüfungen fehlgeschlagen") end
