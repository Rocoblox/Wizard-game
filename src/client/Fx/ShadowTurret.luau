-- Shadow Tower look (Epic batch 12, Shadow + Turret). Renamed from the approved EarthTurret (same steps, same server
-- Form). Look: the base Technique in Shadow colours with Fx/ShadowEpic: bursts of darkness with torn void rifts and
-- shards, columns of darkness erupting, pools of shadow that keep blinding (Crater), dark wisps off bodies.

local Common = require(script.Parent.Common)
local ShadowEpic = require(script.Parent.ShadowEpic)
local Kit = require(script.Parent.Kit)
local TechniqueFx = require(script.Parent.TechniqueFx)
local Turret = require(script.Parent.Turret)

local ShadowTurret = {}
ShadowTurret.OwnSteps = true

ShadowTurret.charge = Turret.charge

function ShadowTurret.up(data)
	Turret.up(data)
	local el, spell = Common.element(data.spell)
	local base: Vector3 = data.base
	local normal: Vector3 = data.normal or Vector3.yAxis
	local life = (data.duration or spell.Duration) + 0.3
	local budget = Kit.budget.new(base, Kit.isMine(data.caster))
	ShadowEpic.burst(base, normal, el, 0.8, budget)
	ShadowEpic.spikes(base, normal, Vector3.zAxis, 5, 1.4, el, budget, life)
end

function ShadowTurret.down(data)
	Turret.down(data)
	local el = Common.element(data.spell)
	local base: Vector3? = data.base
	if base then
		ShadowEpic.burst(base, Vector3.yAxis, el, 1.2, Kit.budget.new(base, Kit.isMine(data.caster)))
	end
	ShadowEpic.flash(data.victims, el)
end

function ShadowTurret.shots(data)
	local el, spell = Common.element(data.spell)
	local t = spell.Turret
	TechniqueFx.flyShots(
		data,
		{ speed = t.Speed, range = t.Range + 6, radius = 0.45, make = ShadowEpic.shotMaker(el, 0.5) }
	)
end

function ShadowTurret.shotEnd(data)
	local el = Common.element(data.spell)
	TechniqueFx.endShot(data, el.Secondary)
end

ShadowTurret.hit = ShadowEpic.hit

return ShadowTurret
