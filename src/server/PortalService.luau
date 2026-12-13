-- The battleground portal in the hub (W-018, built in Blender by Tools/Portal, placed by Tools/SpawnAlley).
-- Walking into the swirl sends you to the arena's arrival shrine. The server decides the teleport;
-- the spinning, sparks, light and sound are drawn on each player's own screen (client/PortalClient).
--
-- The portal's trigger is an invisible marker part with Kind = "portal_trigger" and a Vector3 attribute
-- "size" (width, height, depth). This script makes it a touch box.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)

local PortalService = {}

local cfg = Config.Hub.Portal
local lastSent: { [Player]: number } = {}

-- where a player arrives: the arena's ArrivalPoint part (Tools/Arena), else Config.Arena's offset
local function arrival(): CFrame
	local arena = workspace:FindFirstChild("Arena")
	local point = arena and arena:FindFirstChild("ArrivalPoint", true)
	local at = if point and point:IsA("BasePart")
		then point.Position + Vector3.new(0, 2, 0)
		else Config.Arena.Origin + Config.Arena.ArrivalOffset
	-- face north, toward the fight floor
	return CFrame.lookAt(at, at + Vector3.new(0, 0, -10))
end

local function send(player: Player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return
	end
	local now = os.clock()
	if lastSent[player] and now - lastSent[player] < cfg.Cooldown then
		return
	end
	lastSent[player] = now
	char:PivotTo(arrival())
end

local function setupTrigger(part: BasePart)
	if part:GetAttribute("PortalReady") then
		return
	end
	part:SetAttribute("PortalReady", true)
	local size = part:GetAttribute("size")
	if typeof(size) == "Vector3" then
		part.Size = size
	end
	part.CanTouch = true
	part.CanCollide = false
	part.CanQuery = false
	part.Transparency = 1
	part.Touched:Connect(function(hit)
		local char = hit:FindFirstAncestorOfClass("Model")
		local player = char and Players:GetPlayerFromCharacter(char)
		if player then
			send(player)
		end
	end)
end

function PortalService.start()
	-- the alley is saved in the place; the trigger markers are already there when the server starts
	for _, d in workspace:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Kind") == "portal_trigger" then
			setupTrigger(d)
		end
	end
	Players.PlayerRemoving:Connect(function(p)
		lastSent[p] = nil
	end)
end

return PortalService
