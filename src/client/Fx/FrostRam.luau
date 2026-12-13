-- Ice Charge look (Epic batch 6, Frost + Ram = Dash + Frost + Push; Source "Feet", pose "Ram"). "Charge forward and
-- slam at the end, while ice spikes burst up along the path behind you." Server: Forms/Dash + EndSlam + Spikes
-- (Forms/GlacierSpikes). Look: the Ram's shield charge in frost colours with frost mist streaming off the body; the
-- slam adds an ice burst; the spikes are Glacier Dash's ice spikes.

local Common = require(script.Parent.Common)
local FrostEpic = require(script.Parent.FrostEpic)
local GlacierKit = require(script.Parent.GlacierKit)
local Kit = require(script.Parent.Kit)
local Ram = require(script.Parent.Ram)

local FrostRam = {}
FrostRam.OwnSteps = true -- Fx/Dash routes cast here; the slam and the spikes come by SpellStep

FrostRam.charge = Ram.charge

function FrostRam.cast(data)
	Ram.cast(data)
	local el, spell = Common.element(data.spell)
	FrostEpic.onBody(data.caster, (spell.DashTime or 0.4) + 0.15, el, 1)
end

function FrostRam.slam(data)
	Ram.slam(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	FrostEpic.burst(point, normal, el, (data.radius or 10) / 7, Kit.budget.new(point, Kit.isMine(data.caster)))
	FrostEpic.flash(data.victims, el)
end

FrostRam.spikes = GlacierKit.row
FrostRam.hit = FrostEpic.hit

return FrostRam
