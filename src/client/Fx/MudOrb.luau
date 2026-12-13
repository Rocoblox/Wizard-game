-- Mud Orb look (Epic batch 14, Mud + Orb). Server: copied from BoulderRoll (same Form). Look: BoulderRoll drawn in
-- Mud colours (Common.element), plus mud from Fx/Water's palette-driven pieces from Fx/MudKit.

local K = require(script.Parent.MudKit)
local Common = require(script.Parent.Common)
local BoulderRoll = require(script.Parent.BoulderRoll)

local MudOrb = {}
MudOrb.OwnSteps = true

MudOrb.charge = BoulderRoll.charge
MudOrb.muzzle = BoulderRoll.muzzle
MudOrb.make = BoulderRoll.make
MudOrb.step = BoulderRoll.step
MudOrb.stop = BoulderRoll.stop

function MudOrb.impact(data, el, entry)
	BoulderRoll.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	local _, spell = Common.element(data.spell)
	K.big(data, point, spell.Explode and spell.Explode.Radius or 8)
end

MudOrb.hit = K.hit

return MudOrb
