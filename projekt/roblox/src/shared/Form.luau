--!strict
-- Fertige Formen: fünf Netze, die Roblox selbst seit vielen Jahren anbietet (frei, ohne Skripte) – Wolke, Felsbrocken, Blattschopf,
-- Stachelgruppe und Kegel. Daraus entstehen Baumkronen, Büsche, Efeu, Steine, Palmen, Farne, Blüten, Gras, Kristalle und Tannen.
-- Ein Baum daraus sieht aus wie ein Baum und braucht halb so viele Teile wie einer aus Kugeln.
-- Die Größe des Teils ist die Größe der Form (in Studio ausgemessen), darum stimmen alle Rechnungen, die mit Größen arbeiten.
-- Ein Muster (Gras, Holz, Fels) zeigt Roblox auf solchen Formen nicht: glatt lassen oder leuchten lassen.
local F = {}

export type Art = "wolke" | "fels" | "blatt" | "stachel" | "kegel"
type Netz = { id: string, x: number, y: number, z: number, hoch: number } -- Maße bei Maßstab 1; hoch: Mitte der Form, Anteil der Höhe

F.NETZE = {
	wolke = { id = "rbxassetid://1095708", x = 1.3, y = 0.6957, z = 0.8479, hoch = 0 },
	fels = { id = "rbxassetid://1290033", x = 2.0297, y = 1.9782, z = 2.0575, hoch = 0 },
	blatt = { id = "rbxassetid://16659363", x = 1.2699, y = 0.477, z = 1.2975, hoch = 0 },
	stachel = { id = "rbxassetid://1323306", x = 1.3365, y = 2.328, z = 1.3499, hoch = -0.07 },
	kegel = { id = "rbxassetid://1033714", x = 2.0093, y = 0.75, z = 2.0093, hoch = 0 },
} :: { [string]: Netz }

-- Gibt dem Teil p die Form; sie füllt es genau aus
function F.netz(p: BasePart, art: Art): SpecialMesh
	local n = F.NETZE[art]
	local g = p.Size
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.FileMesh
	m.MeshId = n.id
	m.Scale = Vector3.new(g.X / n.x, g.Y / n.y, g.Z / n.z)
	if n.hoch ~= 0 then m.Offset = Vector3.new(0, g.Y * n.hoch, 0) end
	m.Parent = p
	return m
end

return F
