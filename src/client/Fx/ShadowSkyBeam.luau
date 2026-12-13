-- Void Beam Strike look (Epic batch 12, Shadow + Sky Beam; shared template). "Call down a beam of darkness from the
-- sky and steer it. It leaves pools of shadow that keep you blind." Server: Forms/SkyBeam + Crater (Blind). Look: the
-- Sky Beam in Shadow colours; a burst of darkness and a pool of shadow every Crater.Radius*1.2 studs of its path.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local SkyBeam = require(script.Parent.SkyBeam)
local ShadowEpic = require(script.Parent.ShadowEpic)

local ShadowSkyBeam = {}
ShadowSkyBeam.OwnSteps = true

local last: { [string]: Vector3 } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

ShadowSkyBeam.charge = SkyBeam.charge

function ShadowSkyBeam.warn(data)
	SkyBeam.warn(data)
	last[key(data)] = nil
end

function ShadowSkyBeam.move(data)
	SkyBeam.move(data)
	local el, spell = Common.element(data.spell)
	local p: Vector3? = data.point
	if typeof(p) ~= "Vector3" then
		return
	end
	local spot, n = ShadowEpic.ground(p + Vector3.new(0, 1, 0))
	local gap = if spell.Crater then spell.Crater.Radius * 1.2 else 6
	local prev = last[key(data)]
	if not prev or (Vector3.new(spot.X - prev.X, 0, spot.Z - prev.Z)).Magnitude >= gap then
		last[key(data)] = spot
		local budget = Kit.budget.new(spot, Kit.isMine(data.caster))
		ShadowEpic.burst(spot, n, el, 0.6, budget)
		if spell.Crater and ShadowEpic.patch then
			ShadowEpic.patch(spot, el, spell.Crater)
		end
	end
end

function ShadowSkyBeam.stop(data)
	SkyBeam.stop(data)
	last[key(data)] = nil
end

ShadowSkyBeam.hit = ShadowEpic.hit

return ShadowSkyBeam
