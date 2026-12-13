-- Storm Beam look (Epic batch 11, Lightning + Sky Beam = Beam + Lightning + Rain; Source "RightHand", pose
-- "SkyBeam"). "Call down a beam of lightning from the sky and steer it." Server: Forms/SkyBeam. Look: the Sky Beam
-- in Lightning colours; arcs crackling out from its foot every moment, a strike every 6 studs of its path.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local LightningEpic = require(script.Parent.LightningEpic)
local Shock = require(script.Parent.Shock)
local SkyBeam = require(script.Parent.SkyBeam)

local LightningSkyBeam = {}
LightningSkyBeam.OwnSteps = true

local last: { [string]: Vector3 } = {}
local lastArc: { [string]: number } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

LightningSkyBeam.charge = SkyBeam.charge

function LightningSkyBeam.warn(data)
	SkyBeam.warn(data)
	last[key(data)] = nil
end

function LightningSkyBeam.move(data)
	SkyBeam.move(data)
	local el = Common.element(data.spell)
	local p: Vector3? = data.point
	if typeof(p) ~= "Vector3" then
		return
	end
	local spot, n = LightningEpic.ground(p + Vector3.new(0, 1, 0))
	if os.clock() - (lastArc[key(data)] or 0) > 0.07 then
		lastArc[key(data)] = os.clock()
		local a = math.random() * math.pi * 2
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		Shock.bolt(spot + n * 0.3, spot + n * 0.3 + d * (2.5 + math.random() * 3), 0.2, 0.09, true)
	end
	local prev = last[key(data)]
	if not prev or (Vector3.new(spot.X - prev.X, 0, spot.Z - prev.Z)).Magnitude >= 6 then
		last[key(data)] = spot
		LightningEpic.burst(spot, n, el, 0.6, Kit.budget.new(spot, Kit.isMine(data.caster)))
	end
end

function LightningSkyBeam.stop(data)
	SkyBeam.stop(data)
	last[key(data)] = nil
	lastArc[key(data)] = nil
end

LightningSkyBeam.hit = LightningEpic.hit

return LightningSkyBeam
