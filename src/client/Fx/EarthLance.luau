-- Stone Lance look (Epic batch 7, Earth + Lance = Beam + Dash + Earth; Source "RightHand", pose "Lance"). "Dash
-- forward with a lance of stone held out in front, throwing aside anyone in the way." Server: Forms/Dash + Lance.
-- Look: the Lance in Earth colours with dust and grit streaming off the body, a rock burst where it stops.

local Common = require(script.Parent.Common)
local EarthEpic = require(script.Parent.EarthEpic)
local Kit = require(script.Parent.Kit)
local Lance = require(script.Parent.Lance)

local EarthLance = {}
EarthLance.OwnSteps = true -- Fx/Dash routes cast here

EarthLance.charge = Lance.charge

function EarthLance.cast(data)
	Lance.cast(data)
	local el, spell = Common.element(data.spell)
	local time = (spell.DashTime or 0.35) + 0.05
	EarthEpic.onBody(data.caster, time + 0.15, el, 1)
	local char: Model? = data.caster
	task.delay(time, function()
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local at = root.Position - Vector3.new(0, 3, 0)
			EarthEpic.burst(at, Vector3.yAxis, el, 0.7, Kit.budget.new(at, Kit.isMine(char)))
		end
	end)
end

EarthLance.hit = EarthEpic.hit

return EarthLance
