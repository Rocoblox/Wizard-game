-- Wind Wall Slam look (Epic batch 10, Wind + Pin). "Hook your target and slam them into a wall of wind." Server:
-- Forms/Bolt Pin. Look: the Pin in Wind colours; whirlwinds along the wall foot, a gust on the slam.

local Common = require(script.Parent.Common)
local WindEpic = require(script.Parent.WindEpic)
local Kit = require(script.Parent.Kit)
local Pin = require(script.Parent.Pin)

local WindPin = {}
WindPin.OwnSteps = true

WindPin.charge = Pin.charge

function WindPin.wall(data)
	Pin.wall(data)
	local el, spell = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local budget = Kit.budget.new(cf.Position, Kit.isMine(data.caster))
	local foot = cf * CFrame.new(0, -size.Y / 2, 0)
	local hold = (spell.Pin and spell.Pin.WallTime) or 1.6
	for _, x in ipairs({ -size.X / 2, 0, size.X / 2 }) do
		local p = (foot * CFrame.new(x, 0, 0)).Position
		WindEpic.spikes(p, cf.UpVector, cf.LookVector, 2, 1.2, el, budget, hold)
	end
	WindEpic.burst(foot.Position, cf.UpVector, el, 0.8, budget)
end

function WindPin.slam(data)
	Pin.slam(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	WindEpic.burst(point, Vector3.yAxis, el, 1, Kit.budget.new(point, Kit.isMine(data.caster)))
	if data.outcome == "hit" then
		WindEpic.flash({ data.victim }, el)
	end
end

WindPin.shatter = Pin.shatter
WindPin.hit = WindEpic.hit

return WindPin
