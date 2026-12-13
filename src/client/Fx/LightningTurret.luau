-- Tesla Tower look (Epic batch 10, Lightning + Turret). "Build a crackling tower that zaps nearby players with
-- sparks." Server: Forms/Turret + Collapse. Look: the Turret in Lightning colours, struck by a bolt as it rises and
-- crackling with arcs round its foot for its life; the shots are spark balls; a strike when it falls.

local Common = require(script.Parent.Common)
local LightningEpic = require(script.Parent.LightningEpic)
local Kit = require(script.Parent.Kit)
local TechniqueFx = require(script.Parent.TechniqueFx)
local Turret = require(script.Parent.Turret)

local LightningTurret = {}
LightningTurret.OwnSteps = true

LightningTurret.charge = Turret.charge

function LightningTurret.up(data)
	Turret.up(data)
	local el, spell = Common.element(data.spell)
	local base: Vector3 = data.base
	local normal: Vector3 = data.normal or Vector3.yAxis
	local life = (data.duration or spell.Duration) + 0.3
	local budget = Kit.budget.new(base, Kit.isMine(data.caster))
	LightningEpic.burst(base, normal, el, 0.8, budget)
	LightningEpic.spikes(base, normal, Vector3.zAxis, 5, 1.4, el, budget, life)
end

function LightningTurret.down(data)
	Turret.down(data)
	local el = Common.element(data.spell)
	local base: Vector3? = data.base
	if base then
		LightningEpic.burst(base, Vector3.yAxis, el, 1.2, Kit.budget.new(base, Kit.isMine(data.caster)))
	end
	LightningEpic.flash(data.victims, el)
end

function LightningTurret.shots(data)
	local el, spell = Common.element(data.spell)
	local t = spell.Turret
	TechniqueFx.flyShots(
		data,
		{ speed = t.Speed, range = t.Range + 6, radius = 0.45, make = LightningEpic.shotMaker(el, 0.5) }
	)
end

function LightningTurret.shotEnd(data)
	local el = Common.element(data.spell)
	TechniqueFx.endShot(data, el.Secondary)
end

LightningTurret.hit = LightningEpic.hit

return LightningTurret
