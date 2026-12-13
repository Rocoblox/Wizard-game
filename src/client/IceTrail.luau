-- Ice Slide's slippery trail (Combo Spells twist): while your feet are on an ice strip (the server puts
-- invisible "IceTrail" markers in workspace.SpellTrails), you keep sliding the way you were going and steer
-- only slowly (the strip's Grip: how much of your walking you get back each frame, at 60 fps).
-- Movement is yours (your computer owns your body), so this runs here, for you only.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local IceTrail = {}

local function onIce(pos: Vector3): BasePart?
	local folder = workspace:FindFirstChild("SpellTrails")
	if not folder then
		return nil
	end
	for _, strip in ipairs(folder:GetChildren()) do
		if strip:IsA("BasePart") and strip.Name == "IceTrail" then
			local p = strip.CFrame:PointToObjectSpace(pos)
			if math.abs(p.X) <= strip.Size.X / 2 and math.abs(p.Z) <= strip.Size.Z / 2 and p.Y >= -1 and p.Y <= 5 then
				return strip
			end
		end
	end
	return nil
end

function IceTrail.start()
	local slide: Vector3? = nil
	RunService.Heartbeat:Connect(function(dt)
		local char = Players.LocalPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not hum or not root or hum.Health <= 0 or root.Anchored or char:GetAttribute("Ragdolled") then
			slide = nil
			return
		end
		local strip = onIce(root.Position)
		if not strip then
			slide = nil
			return
		end
		local v = root.AssemblyLinearVelocity
		local flatV = Vector3.new(v.X, 0, v.Z)
		if not slide then
			slide = flatV -- you keep the speed you came onto the ice with
		end
		local want = hum.MoveDirection * hum.WalkSpeed
		local grip = strip:GetAttribute("Grip") or 0.04
		local k = 1 - (1 - grip) ^ (dt * 60)
		slide = (slide :: Vector3):Lerp(want, k)
		root.AssemblyLinearVelocity = Vector3.new((slide :: Vector3).X, v.Y, (slide :: Vector3).Z)
	end)
end

return IceTrail
