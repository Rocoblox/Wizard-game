-- Finding characters that spells can hit: players and training dummies.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Targets = {}

Targets.DUMMY_TAG = "SpellDummy"

-- Every living body (players and dummies).
function Targets.all(): { Model }
	local list = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		if char and Targets.isAlive(char) then
			table.insert(list, char)
		end
	end
	for _, dummy in ipairs(CollectionService:GetTagged(Targets.DUMMY_TAG)) do
		if dummy:IsA("Model") and Targets.isAlive(dummy) then
			table.insert(list, dummy)
		end
	end
	return list
end

function Targets.isAlive(char: Model): boolean
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	return hum ~= nil and root ~= nil and hum.Health > 0 and char.Parent ~= nil
end

-- The character model a part belongs to, if it is a target.
function Targets.fromPart(part: Instance?): Model?
	while part and part ~= workspace do
		if part:IsA("Model") and part:FindFirstChildOfClass("Humanoid") then
			return part
		end
		part = part.Parent
	end
	return nil
end

function Targets.root(char: Model): BasePart?
	return char:FindFirstChild("HumanoidRootPart") :: BasePart?
end

return Targets
