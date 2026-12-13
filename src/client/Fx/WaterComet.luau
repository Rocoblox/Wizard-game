-- Tidal Dash look (Epic batch 8, Water + Comet = Dash + Water + Strike; Source "Feet", pose "Comet"). "Fly forward
-- as a rushing wave and crash in a big splash, leaving a trail of puddles." Server: Forms/Dash Comet + Trail (Kind
-- Water, Effect Soaked). Look: the Comet in Water colours with water spraying off the body; the crash adds a big
-- splash; the path is a line of puddles (WaterEpic.trail).

local Comet = require(script.Parent.Comet)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local WaterEpic = require(script.Parent.WaterEpic)

local WaterComet = {}
WaterComet.OwnSteps = true

WaterComet.charge = Comet.charge
WaterComet.trail = WaterEpic.trail -- (Fx/Dash only draws a module's own trail)

function WaterComet.cast(data)
	Comet.cast(data)
	local el, spell = Common.element(data.spell)
	WaterEpic.onBody(data.caster, (spell.DashTime or 0.4) + 0.15, el, 1.4)
end

function WaterComet.blast(data)
	Comet.blast(data)
	local el = Common.element(data.spell)
	local at: Vector3 = data.ground or data.point
	WaterEpic.burst(at, data.normal or Vector3.yAxis, el, 1.5, Kit.budget.new(at, Kit.isMine(data.caster)))
	WaterEpic.flash(data.victims, el)
end

WaterComet.hit = WaterEpic.hit

return WaterComet
