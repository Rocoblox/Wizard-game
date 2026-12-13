-- Stone Tower look (Epic batch 7, Earth + Turret; Source "Ground", pose "Turret"). "Raise a stone tower that
-- throws rocks at nearby players, then crumbles and hits anyone close." Server: Forms/Turret + option Collapse.
-- Look: the Turret in Earth colours wrapped in a stack of stone spikes round its foot, dust trickling off; it
-- throws tumbling rocks; at the end the stone sinks in a rock burst.

local Common = require(script.Parent.Common)
local EarthEpic = require(script.Parent.EarthEpic)
local Kit = require(script.Parent.Kit)
local TechniqueFx = require(script.Parent.TechniqueFx)
local Turret = require(script.Parent.Turret)

local EarthTurret = {}
EarthTurret.OwnSteps = true

EarthTurret.charge = Turret.charge

function EarthTurret.up(data)
	Turret.up(data)
	local el, spell = Common.element(data.spell)
	local base: Vector3 = data.base
	local normal: Vector3 = data.normal or Vector3.yAxis
	local life = (data.duration or spell.Duration) + 0.3
	local budget = Kit.budget.new(base, Kit.isMine(data.caster))
	EarthEpic.burst(base, normal, el, 0.8, budget)
	EarthEpic.spikes(base, normal, Vector3.zAxis, 5, 1.4, el, budget, life)
end

function EarthTurret.down(data)
	Turret.down(data)
	local el = Common.element(data.spell)
	local base: Vector3? = data.base
	if base then
		EarthEpic.burst(base, Vector3.yAxis, el, 1.2, Kit.budget.new(base, Kit.isMine(data.caster)))
	end
	EarthEpic.flash(data.victims, el)
end

function EarthTurret.shots(data)
	local el, spell = Common.element(data.spell)
	local t = spell.Turret
	TechniqueFx.flyShots(
		data,
		{ speed = t.Speed, range = t.Range + 6, radius = 0.45, make = EarthEpic.shotMaker(el, 0.5) }
	)
end

function EarthTurret.shotEnd(data)
	local el = Common.element(data.spell)
	TechniqueFx.endShot(data, el.Secondary)
end

EarthTurret.hit = EarthEpic.hit

return EarthTurret
