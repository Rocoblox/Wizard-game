-- Black Thunder Hook look (Epic batch 12, Black Thunder + Hook). "A whip of black lightning grabs your target and
-- pulls them to you." Server: Forms/Bolt with Pull (copied from Shock Whip). Look: Shock Whip in Black Thunder
-- colours; a short black bolt and a burst of darkness where it catches.

local BK = require(script.Parent.BlackThunderKit)
local Kit = require(script.Parent.Kit)
local ShockWhip = require(script.Parent.ShockWhip)

local BlackThunderHook = {}
BlackThunderHook.OwnSteps = true -- Fx/Bolt draws its flight (make), Fx/Charge its charge, BodyHit its hits

BlackThunderHook.charge = ShockWhip.charge
BlackThunderHook.muzzle = ShockWhip.muzzle
BlackThunderHook.make = ShockWhip.make
BlackThunderHook.step = ShockWhip.step
BlackThunderHook.stop = ShockWhip.stop
BlackThunderHook.late = ShockWhip.late

function BlackThunderHook.impact(data, el, entry)
	ShockWhip.impact(data, el, entry)
	local point: Vector3? = data.point
	if typeof(point) ~= "Vector3" then
		return
	end
	BK.zap(point, el, 0.6, Kit.budget.new(point, Kit.isMine(data.caster)))
end

BlackThunderHook.hit = BK.hit

return BlackThunderHook
