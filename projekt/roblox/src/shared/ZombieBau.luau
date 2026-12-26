--!strict
-- Neue Zombie-Arten ab Welle 31: Bau.luau baut das Skelett (Wellen.ARTEN[art].basis), hier kommen die Teile dazu, an denen man sie von Weitem erkennt.
-- Erkannt werden sie an der Form, nicht nur an der Farbe: Schild vor dem Leib, hohe Rückenflosse, Trommel mit drei Zündkapseln, Mast mit großem Reif.
-- Alles hängt an der Wurzel oder am Leib. Nur der Schild ist zu treffen (er liegt in der Trefferzone des Rumpfs, der Server rechnet ihn von vorn schwächer).
local Z = {}

local FARBE = { [5] = Color3.fromRGB(92, 100, 112), [6] = Color3.fromRGB(150, 74, 30), [7] = Color3.fromRGB(120, 44, 40), [8] = Color3.fromRGB(70, 110, 96) } :: { [any]: Color3 }
function Z.farbe(art: any): Color3? return FARBE[art] end

local STAHL, DUNKEL = Color3.fromRGB(150, 158, 170), Color3.fromRGB(38, 40, 48)
local WEISS = Color3.fromRGB(240, 244, 250)
local ZYL = Enum.PartType.Cylinder
local STEHT = CFrame.Angles(0, 0, math.pi / 2) -- Walze mit senkrechter Achse
local VORN = CFrame.Angles(0, math.pi / 2, 0) -- Walze mit Achse nach vorn

function Z.anziehen(figur: Model, art: any)
	local wurzel = figur.PrimaryPart
	local leib = (figur:FindFirstChild("Bauch") or wurzel) :: BasePart?
	if not wurzel or not leib then return end
	local s = tonumber(figur:GetAttribute("Mass")) or 1
	figur:SetAttribute("ZmArt", art)
	-- Zierteil: hängt am Leib und schwankt mit ihm, stößt nirgends an
	local function zier(name: string, groesse: Vector3, farbe: Color3, ort: CFrame, mat: Enum.Material?, form: Enum.PartType?, an: BasePart?): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Size = groesse * s
		p.Color = farbe
		p.Material = mat or Enum.Material.Metal
		if form then p.Shape = form end
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Massless = true
		local basis = an or leib :: BasePart
		local cf = CFrame.new(ort.Position * s) * ort.Rotation
		p.CFrame = wurzel.CFrame * cf
		local w = Instance.new("Weld")
		w.Part0, w.Part1 = basis, p
		w.C0 = basis.CFrame:Inverse() * p.CFrame
		w.Parent = p
		p.Parent = figur
		return p
	end
	if art == 5 then
		-- Schildträger: eine alte Tür als Schild, heller Rand und zwei Querbänder; der Kopf schaut darüber
		local schild = zier("Schild", Vector3.new(2.5, 2.3, 0.18), STAHL, CFrame.new(0, -0.25, -1.55), Enum.Material.DiamondPlate, nil, wurzel)
		schild.CanQuery = true
		schild.CastShadow = true
		for _, x in { -1, 1 } do zier("Schildrand", Vector3.new(0.16, 2.3, 0.26), WEISS, CFrame.new(1.25 * x, -0.25, -1.57), Enum.Material.SmoothPlastic, nil, wurzel) end
		for _, y in { -1, 1 } do zier("Schildband", Vector3.new(2.5, 0.2, 0.26), DUNKEL, CFrame.new(0, -0.25 + 0.65 * y, -1.58), Enum.Material.Metal, nil, wurzel) end
	elseif art == 6 then
		-- Flitzer: flach, schnell, mit hoher gezackter Rückenflosse
		for i = 0, 2 do zier("Flosse", Vector3.new(0.14, 1.5 - 0.35 * i, 0.5), if i == 1 then WEISS else Color3.fromRGB(255, 132, 40), CFrame.new(0, 1.35 - 0.2 * i, 0.15 + 0.5 * i) * CFrame.Angles(0.45, 0, 0), Enum.Material.SmoothPlastic) end
	elseif art == 7 then
		-- Kettenzünder: drei Zündkapseln auf Stangen rund um das Fass, verbunden mit einem hellen Reif
		zier("Reif", Vector3.new(0.12, 2.5, 2.5), WEISS, CFrame.new(0, 0.95, 0.05) * STEHT, Enum.Material.SmoothPlastic, ZYL)
		for i = 0, 2 do
			local w = i * math.pi * 2 / 3
			zier("Kapsel", Vector3.new(0.5, 0.5, 0.5), Color3.fromRGB(255, 210, 70), CFrame.new(math.sin(w) * 1.25, 1.2, 0.05 + math.cos(w) * 1.25), Enum.Material.Neon, Enum.PartType.Ball)
		end
	elseif art == 8 then
		-- Flicker: Tank auf dem Rücken, darüber ein Mast mit großem stehendem Reif – der höchste Umriss von allen
		zier("Tank", Vector3.new(1.5, 1.0, 1.0), WEISS, CFrame.new(0, 0.45, 0.95) * STEHT, Enum.Material.SmoothPlastic, ZYL)
		zier("Mast", Vector3.new(0.14, 2.2, 0.14), DUNKEL, CFrame.new(0, 2.1, 0.95))
		for i = 0, 5 do
			local w = i * math.pi / 3
			zier("Mastreif", Vector3.new(1, 0.18, 0.18), Color3.fromRGB(70, 230, 160), CFrame.new(math.cos(w) * 0.86, 3.9 + math.sin(w) * 0.86, 0.95) * CFrame.Angles(0, 0, w + math.pi / 2), Enum.Material.Neon)
		end
		zier("Mastauge", Vector3.new(0.2, 0.5, 0.5), WEISS, CFrame.new(0, 3.9, 0.95) * VORN, Enum.Material.Neon, ZYL)
	end
end

return Z
