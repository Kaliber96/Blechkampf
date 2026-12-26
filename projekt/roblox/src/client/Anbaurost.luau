--!strict
-- Anbaurost: eigene Anbauten der Karten Containerhafen und Schrottplatz (Kantenschutz an Kisten, Sperrholz, Planen, Schutt, Laub …). Anbau.luau ruft die Funktion mit dem Namen
-- der Karte auf, wenn ihr Bild einen Eintrag „anbau“ hat (Vorrat an Teilen je Stufe). Das Werkzeug erklärt shared/Bildart.luau (Anbauzeug).
-- Beispiel:  A["Name der Karte"] = function(h: Bildart.Anbauzeug)
--   for _, t in h.bloecke do
--     if t.Name ~= "Kiste" then continue end
--     for _, s in h.seiten(t) do
--       if h.platz() < 1 or not h.weiter() then return end
--       h.teil(Vector3.new(s.b, 0.3, 0.08), s.cf * CFrame.new(0, s.h / 2 - 0.15, 0.04), Color3.fromRGB(90, 92, 94), Enum.Material.Metal)
local Bildart = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Bildart"))

local A = {} :: Bildart.Eigenbau

return A
