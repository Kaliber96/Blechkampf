--!strict
-- Wie die Einstellungen einer Runde heißen und wie ihre Werte aussehen (deutsch, übersetzt wird beim Anzeigen). Gebraucht vom Menü am Portal,
-- von der Seite „Eigene Regeln“ und vom Server, wenn er ansagt, was gilt. Die Felder selbst stehen in Regelfelder.luau.
local RS = game:GetService("ReplicatedStorage")
local D: any = require(RS.Shared.Daten)
local Felder = require(RS.Shared.Regelfelder)

local M = {}
M.MODI = { dm = "Deathmatch", tdm = "Team-Deathmatch", gg = "Gun Game", bz = "Blitz", kl = "Klassik", rk = "Raketenkrieg", zm = "Zombies" } :: { [string]: string }
M.NAMEN = { modus = "Spielart", karte = "Karte", spieler = "Plätze für Spieler", bots = "Zahl der Bots", kaempfer = "Kämpfer auf dem Feld", runden = "Runden hintereinander", wellen = "Letzte Welle", botStaerke = "Stärke der Bots", zeit = "Länge der Runde", ziel = "Punkte zum Sieg", extras = "Extras der Spielart",
	teams = "Teams einteilen", teamGroesse = "Kämpfer je Team", teamTreffbar = "Eigenes Team treffbar", waffen = "Erlaubte Waffen", leben = "Leben", tempo = "Tempo", sprung = "Sprungkraft", schwerkraft = "Schwerkraft",
	schaden = "Schaden", nachladen = "Dauer des Nachladens", munition = "Magazin", nurKopf = "Nur Kopftreffer zählen", wieder = "Wartezeit nach dem Tod", karten = "Karten je Wahl", startKarten = "Fähigkeiten zum Start",
	besonders = "Sonderrunden", ring = "Schrottring", startSchrott = "Schrott zum Start", einkommen = "Schrott-Einkommen", kern = "Leben des Kerns", raketen = "Erlaubte Raketen", startWelle = "Erste Welle",
	tdmNeu = "Extras im Einzelnen", klNeu = "Extras im Einzelnen", rkNeu = "Extras im Einzelnen", haerte = "Härte der Zombies", bosse = "Bosse in den Wellen",
	waffenArt = "Waffenart", heilen = "Von selbst heilen", rkArt = "Wer gegen wen", rkPreis = "Preis der Raketen", wetter = "Wetter", zmTempo = "Tempo der Zombies", zmStart = "Punkte zum Start", zmPreise = "Preise", zmStrom = "Strom von Anfang an" } :: { [string]: string }
local WIE, AN, AUS = "Wie immer", "An", "Aus"
local WERT = {
	karte = { [0] = "Zufall" }, kaempfer = { [0] = WIE }, wellen = { [0] = "Ohne Ende" }, bots = { [-1] = WIE }, botStaerke = { [0] = "Passend zu euch", "Leicht", "Mittel", "Schwer" }, zeit = { [0] = WIE }, ziel = { [0] = WIE }, teamGroesse = { [0] = WIE },
	wieder = { [0] = WIE }, karten = { [0] = WIE }, teams = { koennen = "Nach Können", zufall = "Zufall", waehlen = "Selbst wählen" },
	munition = { normal = "Normal", halb = "Halb so groß", doppelt = "Doppelt so groß", endlos = "Ohne Ende" }, besonders = { nie = "Keine Sonderrunden", manchmal = "Ab und zu", immer = "Jede Runde" },
	bosse = { normal = "Normal", keine = "Ohne Bosse", oft = "Viele Bosse" },
	waffenArt = { alle = "Alle", leicht = "Pistolen", sturm = "Gewehre", schrot = "Schrot", scharf = "Scharfschütze", rakete = "Raketenwerfer" },
	heilen = { normal = WIE, keine = "Gar nicht", langsam = "Langsam", schnell = "Schnell" }, rkArt = { team = "Team gegen Team", alle = "Alle gegen alle" }, zmStart = { [0] = WIE },
} :: { [string]: { [any]: string } }
local PROZENT = { leben = true, tempo = true, sprung = true, schwerkraft = true, schaden = true, nachladen = true, einkommen = true, kern = true, haerte = true, rkPreis = true, zmTempo = true, zmPreise = true } :: { [string]: boolean }

-- modus: dann steht bei „Wie immer“ dabei, was das in dieser Spielart heißt
function M.wertName(id: string, v: any, modus: string?): string
	local f = Felder.VON[id]
	local immer = if modus and v == 0 and Felder.IMMER[modus] then Felder.IMMER[modus][id] else nil
	if immer then return WIE .. " (" .. (if id == "zeit" then string.format("%d:%02d", immer // 60, immer % 60) else tostring(immer)) .. ")" end
	local fest = WERT[id] and WERT[id][v]
	if fest then return fest end
	if id == "modus" then return M.MODI[v] end
	if id == "karte" then return D.KARTEN[v].n end
	if f.art == "schalter" then return if v then AN else AUS end
	if f.art == "mehrere" then
		if v == true then return "Alle erlaubt" end
		local n = 0
		for _ in v do n += 1 end
		return n .. " / " .. #(f.liste :: { any })
	end
	if PROZENT[id] then return v .. " %" end
	if id == "zeit" then return string.format("%d:%02d", v // 60, v % 60) end
	if id == "wieder" then return v .. " s" end
	return tostring(v)
end

return M
