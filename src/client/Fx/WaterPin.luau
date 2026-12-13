-- Water Wall Slam look (Epic batch 9, Water + Pin). "Hook your target and slam them into a wall of water that bursts
-- out of the ground." Server: Forms/Bolt Pin + Crater. Look: the Pin in Water colours; fountains along the wall foot,
-- a big splash and a soaking puddle on the slam.

local Common = require(script.Parent.Common)
local WaterEpic = require(script.Parent.WaterEpic)
local Kit = require(script.Parent.Kit)
local Pin = require(script.Parent.Pin)

local WaterPin = {}
WaterPin.OwnSteps = true

WaterPin.charge = Pin.charge

function WaterPin.wall(data)
	Pin.wall(data)
	local el, spell = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local budget = Kit.budget.new(cf.Position, Kit.isMine(data.caster))
	local foot = cf * CFrame.new(0, -size.Y / 2, 0)
	local hold = (spell.Pin and spell.Pin.WallTime) or 1.6
	for _, x in ipairs({ -size.X / 2, 0, size.X / 2 }) do
		local p = (foot * CFrame.new(x, 0, 0)).Position
		WaterEpic.spikes(p, cf.UpVector, cf.LookVector, 2, 1.2, el, budget, hold)
	end
	WaterEpic.burst(foot.Position, cf.UpVector, el, 0.8, budget)
end

function WaterPin.slam(data)
	Pin.slam(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	WaterEpic.burst(point, Vector3.yAxis, el, 1, Kit.budget.new(point, Kit.isMine(data.caster)))
	local _, spell = Common.element(data.spell)
	if spell.Crater then
		WaterEpic.patch(point, el, spell.Crater)
	end
	if data.outcome == "hit" then
		WaterEpic.flash({ data.victim }, el)
	end
end

WaterPin.shatter = Pin.shatter
WaterPin.hit = WaterEpic.hit

return WaterPin
