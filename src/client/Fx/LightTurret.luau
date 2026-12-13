-- Holy Tower look (Epic batch 11, Light + Turret). Renamed from the approved EarthTurret (same steps, same server
-- Form). Look: the base Technique in Light colours with bursts of holy light (white-hot star, a column of light,
-- white and gold rings, a flat flare of rays, gold sparkles), pillars of light from the sky where Earth had stone
-- spikes, gold sparkles rising off bodies (Fx/LightEpic).

local Common = require(script.Parent.Common)
local LightEpic = require(script.Parent.LightEpic)
local Kit = require(script.Parent.Kit)
local TechniqueFx = require(script.Parent.TechniqueFx)
local Turret = require(script.Parent.Turret)

local LightTurret = {}
LightTurret.OwnSteps = true

LightTurret.charge = Turret.charge

function LightTurret.up(data)
	Turret.up(data)
	local el, spell = Common.element(data.spell)
	local base: Vector3 = data.base
	local normal: Vector3 = data.normal or Vector3.yAxis
	local life = (data.duration or spell.Duration) + 0.3
	local budget = Kit.budget.new(base, Kit.isMine(data.caster))
	LightEpic.burst(base, normal, el, 0.8, budget)
	LightEpic.spikes(base, normal, Vector3.zAxis, 5, 1.4, el, budget, life)
end

function LightTurret.down(data)
	Turret.down(data)
	local el = Common.element(data.spell)
	local base: Vector3? = data.base
	if base then
		LightEpic.burst(base, Vector3.yAxis, el, 1.2, Kit.budget.new(base, Kit.isMine(data.caster)))
	end
	LightEpic.flash(data.victims, el)
end

function LightTurret.shots(data)
	local el, spell = Common.element(data.spell)
	local t = spell.Turret
	TechniqueFx.flyShots(
		data,
		{ speed = t.Speed, range = t.Range + 6, radius = 0.45, make = LightEpic.shotMaker(el, 0.5) }
	)
end

function LightTurret.shotEnd(data)
	local el = Common.element(data.spell)
	TechniqueFx.endShot(data, el.Secondary)
end

LightTurret.hit = LightEpic.hit

return LightTurret
