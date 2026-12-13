-- Meteor Dash look (Epic batch 7, Earth + Comet = Dash + Earth + Strike; Source "Feet", pose "Comet"). "Fly forward
-- as a meteor and crash with a huge blast that throws everyone into the air." Server: Forms/Dash Comet. Look: the
-- Comet in Earth colours with dust and grit streaming off the body; the crash adds a big rock burst and a ring of
-- stone spikes.

local Comet = require(script.Parent.Comet)
local Common = require(script.Parent.Common)
local EarthEpic = require(script.Parent.EarthEpic)
local Kit = require(script.Parent.Kit)

local EarthComet = {}
EarthComet.OwnSteps = true

EarthComet.charge = Comet.charge

function EarthComet.cast(data)
	Comet.cast(data)
	local el, spell = Common.element(data.spell)
	EarthEpic.onBody(data.caster, (spell.DashTime or 0.4) + 0.15, el, 1.3)
end

function EarthComet.blast(data)
	Comet.blast(data)
	local el = Common.element(data.spell)
	local at: Vector3 = data.ground or data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(at, Kit.isMine(data.caster))
	EarthEpic.burst(at, n, el, 1.5, budget)
	EarthEpic.spikes(at, n, Vector3.zAxis, 5, 1.2, el, budget, 1.1)
	EarthEpic.flash(data.victims, el)
end

EarthComet.hit = EarthEpic.hit

return EarthComet
