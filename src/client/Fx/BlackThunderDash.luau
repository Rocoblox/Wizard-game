-- Black Thunder Dash look (Epic batch 12, Black Thunder + Dash). "Zip forward as black lightning, hitting anyone in
-- your path." Server: Forms/Dash (copied from Lightning Dash). Look: Lightning Dash in Black Thunder colours; a black
-- bolt cracks down where you leave and another where you arrive.

local BK = require(script.Parent.BlackThunderKit)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local LightningDash = require(script.Parent.LightningDash)

local BlackThunderDash = {}
BlackThunderDash.OwnSteps = true -- Fx/Dash routes cast here; BodyHit its hits

BlackThunderDash.charge = LightningDash.charge

function BlackThunderDash.cast(data)
	local el, spell = Common.element(data.spell)
	local char: Model? = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local start = root and root.Position
	LightningDash.cast(data)
	if not (root and start) then
		return
	end
	local budget = Kit.budget.new(start, Kit.isMine(char))
	BK.zap(start, el, 0.8, budget)
	task.delay((spell.DashTime or 0.18) + 0.05, function()
		if root.Parent then
			BK.zap(root.Position, el, 0.8, budget)
		end
	end)
end

BlackThunderDash.hit = BK.hit

return BlackThunderDash
