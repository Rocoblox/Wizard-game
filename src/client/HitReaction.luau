-- What your own body does when the server says you were hit (you own your body's physics):
--   Ragdoll  go floppy and fly with the given speed
--   Fling    already floppy: add more speed
--   Push     a short shove, staying on your feet
--   GetUp    stand back up

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Ragdoll = require(Shared.Modules.Ragdoll)

local HitReaction = {}

local player = Players.LocalPlayer

local function parts()
	local char = player.Character
	if not char then
		return nil, nil
	end
	return char:FindFirstChildOfClass("Humanoid"), char:FindFirstChild("HumanoidRootPart") :: BasePart?
end

function HitReaction.start()
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("HitReaction")
	remote.OnClientEvent:Connect(function(kind, velocity, time, spin)
		local hum, root = parts()
		if not hum or not root then
			return
		end
		if kind == "Ragdoll" then
			Ragdoll.enterPhysics(hum)
			root.AssemblyLinearVelocity = velocity
			root.AssemblyAngularVelocity = if typeof(spin) == "Vector3"
				then spin
				else Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 6
		elseif kind == "Steer" then -- carried limp by something (Wind Orb, wind carry): held on its path
			Ragdoll.steer(root, velocity, if typeof(spin) == "Vector3" then spin else nil)
		elseif kind == "Fling" then
			root.AssemblyLinearVelocity += velocity
		elseif kind == "Push" then
			local att = root:FindFirstChild("RootAttachment") :: Attachment?
			if not att then
				return
			end
			local lv = Instance.new("LinearVelocity")
			lv.Attachment0 = att
			lv.MaxForce = 1e6
			lv.VectorVelocity = velocity
			lv.RelativeTo = Enum.ActuatorRelativeTo.World
			lv.Parent = root
			task.delay(math.max(time or 0.15, 0.05), function()
				lv:Destroy()
			end)
		elseif kind == "GetUp" then
			if hum.Health > 0 then
				Ragdoll.exitPhysics(hum, Config.Combat.Ragdoll.GetUpLift)
			end
		end
	end)
end

return HitReaction
