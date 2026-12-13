-- Thunder Vortex look (Epic batch 11, Lightning + Vortex; Source "RightHand"). "Throw a crackling storm that pulls
-- everyone in and zaps them, then explodes." Server: Forms/Vortex. Look: the Vortex in Lightning colours; while it
-- holds, arcs leap inward from its edge to its heart and the ground under it crackles; the end is a big strike.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local LightningEpic = require(script.Parent.LightningEpic)
local Shock = require(script.Parent.Shock)
local Vortex = require(script.Parent.Vortex)

local LightningVortex = {}
LightningVortex.OwnSteps = true

local storms: { [string]: boolean } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

LightningVortex.charge = Vortex.charge
LightningVortex.fire = Vortex.fire

function LightningVortex.hold(data)
	Vortex.hold(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local radius: number = data.radius or 16
	local time: number = data.time or 2.5
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	local k = key(data)
	storms[k] = true
	LightningEpic.spikes(point, Vector3.yAxis, Vector3.zAxis, 2, 1, el, budget, time)
	local t0 = os.clock()
	local nextArc = 0
	Shock.animate(function()
		local t = os.clock() - t0
		if not storms[k] or t > time then
			storms[k] = nil
			return false
		end
		if t >= nextArc then
			nextArc = t + (if budget.lod >= 0.5 then 0.07 else 0.15)
			local a = math.random() * math.pi * 2
			local from = point + Vector3.new(math.cos(a) * radius, (math.random() - 0.3) * 4, math.sin(a) * radius)
			Shock.chain(from, point, 0.22, 0.1)
		end
		return true
	end)
end

LightningVortex["end"] = function(data)
	Vortex["end"](data)
	storms[key(data)] = nil
	if data.blocked then
		return
	end
	local el = Common.element(data.spell)
	local feet, n = LightningEpic.ground(data.point)
	LightningEpic.burst(feet, n, el, 1.3, Kit.budget.new(feet, Kit.isMine(data.caster)))
end

LightningVortex.hit = LightningEpic.hit

return LightningVortex
