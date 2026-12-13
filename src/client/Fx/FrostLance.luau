-- Ice Lance look (Epic batch 6, Frost + Lance = Beam + Dash + Frost; Source "RightHand", pose "Lance"). "Dash forward
-- with a lance of ice held out in front, leaving a snowy path that slows." Server: Forms/Dash + Lance + Trail (Kind
-- Snow, Effect Slow). Look: the Lance in frost colours with frost mist streaming off the body; the path is Blizzard
-- Dash's snow lane.

local BlizzardDash = require(script.Parent.BlizzardDash)
local Common = require(script.Parent.Common)
local FrostEpic = require(script.Parent.FrostEpic)
local Lance = require(script.Parent.Lance)

local FrostLance = {}
FrostLance.OwnSteps = true -- Fx/Dash routes cast / trail here

FrostLance.charge = Lance.charge
FrostLance.trail = BlizzardDash.trail

function FrostLance.cast(data)
	Lance.cast(data)
	local el, spell = Common.element(data.spell)
	FrostEpic.onBody(data.caster, (spell.DashTime or 0.35) + 0.2, el, 1)
end

FrostLance.hit = FrostEpic.hit

return FrostLance
