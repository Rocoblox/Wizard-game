-- Thunder Wall Slam look (Epic batch 11, Lightning + Pin). Renamed from the approved EarthPin (same steps, same
-- server Form). Look: the base Technique in Lightning colours with lightning strikes (spark, forks over the ground,
-- jagged shock ring, scorch), bolts from the sky where Earth had stone spikes, current crawling over hit bodies
-- (Fx/LightningEpic).

local Common = require(script.Parent.Common)
local LightningEpic = require(script.Parent.LightningEpic)
local Kit = require(script.Parent.Kit)
local Pin = require(script.Parent.Pin)

local LightningPin = {}
LightningPin.OwnSteps = true

LightningPin.charge = Pin.charge

function LightningPin.wall(data)
	Pin.wall(data)
	local el, spell = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local budget = Kit.budget.new(cf.Position, Kit.isMine(data.caster))
	local foot = cf * CFrame.new(0, -size.Y / 2, 0)
	local hold = (spell.Pin and spell.Pin.WallTime) or 1.6
	for _, x in ipairs({ -size.X / 2, 0, size.X / 2 }) do
		local p = (foot * CFrame.new(x, 0, 0)).Position
		LightningEpic.spikes(p, cf.UpVector, cf.LookVector, 2, 1.2, el, budget, hold)
	end
	LightningEpic.burst(foot.Position, cf.UpVector, el, 0.8, budget)
end

function LightningPin.slam(data)
	Pin.slam(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	LightningEpic.burst(point, Vector3.yAxis, el, 1, Kit.budget.new(point, Kit.isMine(data.caster)))
	if data.outcome == "hit" then
		LightningEpic.flash({ data.victim }, el)
	end
end

LightningPin.shatter = Pin.shatter
LightningPin.hit = LightningEpic.hit

return LightningPin
