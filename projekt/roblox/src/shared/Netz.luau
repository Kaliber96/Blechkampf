-- Leitungen zwischen Server und Spielern. Der Server legt sie an, die Spieler warten darauf.
local RS = game:GetService("ReplicatedStorage")
local Run = game:GetService("RunService")

local N = {}
-- Schuss: Spieler → Server.  Aktion: Spieler → Server (kaufen, ausrüsten, Code, Abstimmung, nachladen).
-- Effekt, Stand, Profil, Waffe, Meldung, Kiste (Inhalt einer geöffneten Kiste): Server → Spieler.
N.NAMEN = { "Schuss", "Aktion", "Effekt", "Stand", "Profil", "Waffe", "Meldung", "Kiste" }

function N.anlegen()
	local f: Instance = RS:FindFirstChild("Netz") or Instance.new("Folder")
	f.Name = "Netz"
	f.Parent = RS
	for _, n in N.NAMEN do
		if not f:FindFirstChild(n) then
			local e = Instance.new("RemoteEvent")
			e.Name = n
			e.Parent = f
		end
	end
end

function N.holen(name: string): RemoteEvent
	if Run:IsServer() then
		N.anlegen()
		return (RS:FindFirstChild("Netz") :: Instance):FindFirstChild(name) :: RemoteEvent
	end
	return RS:WaitForChild("Netz"):WaitForChild(name) :: RemoteEvent
end

return N
