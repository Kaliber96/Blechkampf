-- ===== Ende des Raketenkriegs =====
-- Zwei Menschen, je einer in jedem Team. 1,2 s vor dem Ende der Spielzeit fällt der Kern, 1 s danach geht der Sieger.
M.studio = true
workspace:SetAttribute("TestModus", "rk")
workspace:SetAttribute("PauseStart", 3)
local RD = holen("shared/RaketenDaten")
holen("shared/Regeln") -- setzt die Spielzeit auf 6 Minuten; erst danach gilt die kurze
RD.ZEIT = 25 -- nur hier: ein kurzes Match
local Sp = game:GetService("Players")
skript("server/Main", sv)
local Kampf, Spielstand, RKs, Netz = geladen["server/Kampf"], geladen["server/Spielstand"], geladen["server/Raketen"], geladen["shared/Netz"]
M.karte = function() return geladen["server/Karten"].ordner end
local ich, gast = M.spieler("Tester", 1001, true), M.spieler("Gast", 1002, false)
for _, sp in { ich, gast } do Sp.PlayerAdded:Fire(sp) end
local stand: any = nil
Netz.holen("Stand").OnClientEvent:Connect(function(s) stand = s end)
skript("client/Main", cl)
local t0 = M.jetzt()
while not (stand and stand.phase == "spiel") and M.jetzt() - t0 < 60 do M.lauf(0.25) end
pruefe("Kurzer Raketenkrieg mit zwei Menschen beginnt", stand ~= nil and stand.phase == "spiel" and stand.modus == "rk" and RKs.rest() < 26, stand and stand.modus)
for _, k in Kampf.liste do
	if k.bot then k.stunBis, k.rk.kaufAb = 1e9, 1e9 end -- die Bots halten still
end
local k, ander = Kampf.von(gast), Kampf.von(ich)
while RKs.rest() > 1.2 do
	M.lauf(0.1)
	k.stillSek, ander.stillSek = 0, 0
end
local p = Spielstand.von(gast)
local siege = p.st.wins or 0
k.start, k.k, k.d = M.jetzt() - 300, 6, 900 -- fünf Minuten gespielt (ein Match unter der Mindestzeit zählt nie als Sieg)
RKs.kernSchaden(RKs.seiten[2 - k.team], 1e9, k)
local fiel = M.jetzt()
-- Schaden nach der Entscheidung: Alle sehen dem Kern zu, keiner kann sich wehren
ander.schutzBis = 0
local hp = ander.hp
Kampf.schaden(ander, 20, k, false, nil)
pruefe("Kern gefallen: Während alle zusehen, nimmt niemand mehr Schaden", ander.hp == hp, "Leben " .. hp .. " → " .. ander.hp)
M.lauf(1)
Sp.PlayerRemoving:Fire(gast)
gast.Parent = nil
pruefe("Der Sieger geht, während der Kern noch explodiert: Der Sieg zählt", (p.st.wins or 0) == siege + 1, "Siege +" .. (p.st.wins or 0) - siege)
while stand.phase == "spiel" and M.jetzt() - fiel < 8 do M.lauf(0.05) end
local dauer = M.jetzt() - fiel
pruefe("Der Kern fällt 1,2 s vor Schluss: Alle sehen trotzdem ganze 2,8 s zu", dauer >= 2.6 and dauer <= 3.4 and RKs.siegerTeam == k.team, string.format("%.1f s", dauer))
fehlerZeigen("Ende des Raketenkriegs")
print(if ok then "rkende: alle " .. n .. " Prüfungen bestanden" else "rkende: FEHLER")
if not ok then error("rkende: nicht alle Prüfungen bestanden", 0) end
