-- Rock Charge look (Epic batch 7, Earth + Ram = Dash + Earth + Push; Source "Feet", pose "Ram"). "Charge forward and
-- slam at the end, while stone spikes burst up along the path behind you." Server: Forms/Dash + EndSlam + Spikes
-- (Forms/GlacierSpikes). Look: the Ram's shield charge in Earth colours with dust off the body; the slam adds a rock
-- burst; the spikes are stone (EarthEpic.row).

local Common = require(script.Parent.Common)
local EarthEpic = require(script.Parent.EarthEpic)
local Kit = require(script.Parent.Kit)
local Ram = require(script.Parent.Ram)

local EarthRam = {}
EarthRam.OwnSteps = true -- Fx/Dash routes cast here; the slam and the spikes come by SpellStep

EarthRam.charge = Ram.charge

function EarthRam.cast(data)
	Ram.cast(data)
	local el, spell = Common.element(data.spell)
	EarthEpic.onBody(data.caster, (spell.DashTime or 0.4) + 0.15, el, 1)
end

function EarthRam.slam(data)
	Ram.slam(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	EarthEpic.burst(point, normal, el, (data.radius or 10) / 7, Kit.budget.new(point, Kit.isMine(data.caster)))
	EarthEpic.flash(data.victims, el)
end

EarthRam.spikes = EarthEpic.row
EarthRam.hit = EarthEpic.hit

return EarthRam
