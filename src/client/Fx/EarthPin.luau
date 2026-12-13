-- Stone Wall Slam look (Epic batch 8, Earth + Pin = Earth + Hook + Wall; Source "RightHand", pose "Pin"). "Hook your
-- target and slam them into a wall of stone that bursts out of the ground." Server: Forms/Bolt (Pin). Look: the
-- Pin's hook and wall in Earth colours, stone spikes bursting up along the wall's foot with a rock burst; the slam
-- adds a rock burst; the spikes sink when the wall shatters.

local Common = require(script.Parent.Common)
local EarthEpic = require(script.Parent.EarthEpic)
local Kit = require(script.Parent.Kit)
local Pin = require(script.Parent.Pin)

local EarthPin = {}
EarthPin.OwnSteps = true

EarthPin.charge = Pin.charge

function EarthPin.wall(data)
	Pin.wall(data)
	local el, spell = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local budget = Kit.budget.new(cf.Position, Kit.isMine(data.caster))
	local foot = cf * CFrame.new(0, -size.Y / 2, 0)
	local hold = (spell.Pin and spell.Pin.WallTime) or 1.6
	for _, x in ipairs({ -size.X / 2, 0, size.X / 2 }) do
		local p = (foot * CFrame.new(x, 0, 0)).Position
		EarthEpic.spikes(p, cf.UpVector, cf.LookVector, 2, 1.2, el, budget, hold)
	end
	EarthEpic.burst(foot.Position, cf.UpVector, el, 0.8, budget)
end

function EarthPin.slam(data)
	Pin.slam(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	EarthEpic.burst(point, Vector3.yAxis, el, 1, Kit.budget.new(point, Kit.isMine(data.caster)))
	if data.outcome == "hit" then
		EarthEpic.flash({ data.victim }, el)
	end
end

EarthPin.shatter = Pin.shatter
EarthPin.hit = EarthEpic.hit

return EarthPin
