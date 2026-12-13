-- Black Thunder Beam look (Epic batch 12, Black Thunder + Beam). "Fire a beam of black lightning, held for a moment."
-- Server: Forms/Beam (copied from Lightning Beam). Look: Lightning Beam in Black Thunder colours; while it is held,
-- short black bolts crack down along its line.

local BK = require(script.Parent.BlackThunderKit)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local LightningBeam = require(script.Parent.LightningBeam)

local BlackThunderBeam = {}
BlackThunderBeam.OwnSteps = true -- Fx/Beam's Own table routes cast here; BodyHit its hits

BlackThunderBeam.charge = LightningBeam.charge

function BlackThunderBeam.cast(data)
	LightningBeam.cast(data)
	local el, spell = Common.element(data.spell)
	local char: Model? = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local time: number = spell.BeamTime or 1.5
	local range: number = spell.Range or 60
	local budget = Kit.budget.new(root.Position, Kit.isMine(char))
	for i = 1, 4 do
		task.delay(time * (i - 0.5) / 4, function()
			if not root.Parent then
				return
			end
			local look = root.CFrame.LookVector
			local flat = Vector3.new(look.X, 0, look.Z).Unit
			BK.zap(root.Position + flat * range * (0.25 + 0.2 * i) * 0.6, el, 0.7, budget)
		end)
	end
end

BlackThunderBeam.hit = BK.hit

return BlackThunderBeam
