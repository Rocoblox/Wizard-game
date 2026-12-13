-- Shadow Wall Slam look (Epic batch 12, Shadow + Pin). Renamed from the approved WaterPin (same steps, same server
-- Form). Look: the base Technique in Shadow colours with Fx/ShadowEpic: bursts of darkness with torn void rifts and
-- shards, columns of darkness erupting, pools of shadow that keep blinding (Crater), dark wisps off bodies.

local Common = require(script.Parent.Common)
local ShadowEpic = require(script.Parent.ShadowEpic)
local Kit = require(script.Parent.Kit)
local Pin = require(script.Parent.Pin)

local ShadowPin = {}
ShadowPin.OwnSteps = true

ShadowPin.charge = Pin.charge

function ShadowPin.wall(data)
	Pin.wall(data)
	local el, spell = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local budget = Kit.budget.new(cf.Position, Kit.isMine(data.caster))
	local foot = cf * CFrame.new(0, -size.Y / 2, 0)
	local hold = (spell.Pin and spell.Pin.WallTime) or 1.6
	for _, x in ipairs({ -size.X / 2, 0, size.X / 2 }) do
		local p = (foot * CFrame.new(x, 0, 0)).Position
		ShadowEpic.spikes(p, cf.UpVector, cf.LookVector, 2, 1.2, el, budget, hold)
	end
	ShadowEpic.burst(foot.Position, cf.UpVector, el, 0.8, budget)
end

function ShadowPin.slam(data)
	Pin.slam(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	ShadowEpic.burst(point, Vector3.yAxis, el, 1, Kit.budget.new(point, Kit.isMine(data.caster)))
	local _, spell = Common.element(data.spell)
	if spell.Crater then
		ShadowEpic.patch(point, el, spell.Crater)
	end
	if data.outcome == "hit" then
		ShadowEpic.flash({ data.victim }, el)
	end
end

ShadowPin.shatter = Pin.shatter
ShadowPin.hit = ShadowEpic.hit

return ShadowPin
