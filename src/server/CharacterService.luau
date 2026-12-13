-- Sets up every player's body when it spawns: health, ragdoll joints, and death when knocked off the edge of
-- the world. No wand any more (W-042): spells come out of the hands, fists or a conjured weapon
-- (Config.Spells Source, shared/Modules/CastPoint).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Targets = require(Shared.Modules.Targets)
local RagdollService = require(script.Parent.RagdollService)

local CharacterService = {}

local function onCharacter(char: Model)
	local hum = char:WaitForChild("Humanoid", 10) :: Humanoid?
	if not hum then
		return
	end
	hum.MaxHealth = Config.Combat.MaxHealth
	hum.Health = Config.Combat.MaxHealth
	RagdollService.prepare(char)
end

function CharacterService.start()
	Players.RespawnTime = Config.Combat.RespawnTime
	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(onCharacter)
		if player.Character then
			onCharacter(player.Character)
		end
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		player.CharacterAdded:Connect(onCharacter)
		if player.Character then
			task.spawn(onCharacter, player.Character)
		end
	end

	-- falling off the edge kills (W-020)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.25 then
			return
		end
		acc = 0
		for _, char in ipairs(Targets.all()) do
			local root = Targets.root(char)
			if root and root.Position.Y < Config.Combat.FallDeathHeight then
				char:FindFirstChildOfClass("Humanoid").Health = 0
			end
		end
	end)
end

return CharacterService
