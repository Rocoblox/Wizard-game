-- Whirlwind Tower look (Epic batch 9, Wind + Turret). "Build a spinning whirlwind that shoots wind blades at nearby
-- players." Server: Forms/Turret + Collapse. Look: the Turret in Wind colours wrapped in a whirlwind for its life;
-- the shots are wind blades; a big gust when it falls.

local Common = require(script.Parent.Common)
local WindEpic = require(script.Parent.WindEpic)
local Kit = require(script.Parent.Kit)
local TechniqueFx = require(script.Parent.TechniqueFx)
local Turret = require(script.Parent.Turret)

local WindTurret = {}
WindTurret.OwnSteps = true

WindTurret.charge = Turret.charge

function WindTurret.up(data)
	Turret.up(data)
	local el, spell = Common.element(data.spell)
	local base: Vector3 = data.base
	local normal: Vector3 = data.normal or Vector3.yAxis
	local life = (data.duration or spell.Duration) + 0.3
	local budget = Kit.budget.new(base, Kit.isMine(data.caster))
	WindEpic.burst(base, normal, el, 0.8, budget)
	WindEpic.spikes(base, normal, Vector3.zAxis, 5, 1.4, el, budget, life)
end

function WindTurret.down(data)
	Turret.down(data)
	local el = Common.element(data.spell)
	local base: Vector3? = data.base
	if base then
		WindEpic.burst(base, Vector3.yAxis, el, 1.2, Kit.budget.new(base, Kit.isMine(data.caster)))
	end
	WindEpic.flash(data.victims, el)
end

function WindTurret.shots(data)
	local el, spell = Common.element(data.spell)
	local t = spell.Turret
	TechniqueFx.flyShots(
		data,
		{ speed = t.Speed, range = t.Range + 6, radius = 0.45, make = WindEpic.shotMaker(el, 0.5) }
	)
end

function WindTurret.shotEnd(data)
	local el = Common.element(data.spell)
	TechniqueFx.endShot(data, el.Secondary)
end

WindTurret.hit = WindEpic.hit

return WindTurret
