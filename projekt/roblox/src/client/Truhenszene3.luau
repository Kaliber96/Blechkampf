--!strict
-- Besondere Filmteile der EPISCHEN Truhe (Stufe 3, Mega-Kiste): zwei große Kristalle in der Kammer. Alles andere macht der gemeinsame Film.
-- Was hier stehen darf, erklärt Truhenhilfe.luau („Szene“).
local RS = game:GetService("ReplicatedStorage")
local Truhen = require(RS.Shared.Truhen)
local Truhenbau = require(RS.Shared.Truhenbau)
local Truhenhilfe = require(script.Parent.Truhenhilfe)

local S: Truhenhilfe.Szene = {}
function S.kammer(b: Truhenhilfe.Lauf)
	if b.stufe >= 3 then
		Truhenbau.kristalle(b.st.modell, b.ordner :: Folder, {
			{ ort = CFrame.new(Truhen.ORT + Vector3.new(-7.6, -0.7, -8.6)) * CFrame.Angles(0, 0.3, 0.22), hoch = 3.4, dick = 0.62 },
			{ ort = CFrame.new(Truhen.ORT + Vector3.new(7.9, -0.7, -8.2)) * CFrame.Angles(0, 0.7, -0.26), hoch = 2.9, dick = 0.55 },
		}, 1)
	end
end
return S
