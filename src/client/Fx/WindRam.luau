-- Gale Charge look (Epic batch 10, Wind + Ram). "Charge forward and slam at the end, while gusts burst up along the
-- path behind you." Server: Forms/Dash + EndSlam + Spikes. Look: the Ram in Wind colours with wind round the body;
-- the slam adds a gust; the spikes are a row of gusts (WindEpic.row).

local Common = require(script.Parent.Common)
local WindEpic = require(script.Parent.WindEpic)
local Kit = require(script.Parent.Kit)
local Ram = require(script.Parent.Ram)

local WindRam = {}
WindRam.OwnSteps = true -- Fx/Dash routes cast here; the slam and the spikes come by SpellStep

WindRam.charge = Ram.charge

function WindRam.cast(data)
	Ram.cast(data)
	local el, spell = Common.element(data.spell)
	WindEpic.onBody(data.caster, (spell.DashTime or 0.4) + 0.15, el, 1)
end

function WindRam.slam(data)
	Ram.slam(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	WindEpic.burst(point, normal, el, (data.radius or 10) / 7, Kit.budget.new(point, Kit.isMine(data.caster)))
	WindEpic.flash(data.victims, el)
end

WindRam.spikes = WindEpic.row
WindRam.hit = WindEpic.hit

return WindRam
