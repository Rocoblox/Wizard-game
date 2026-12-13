-- Crystal Dash look (Epic batch 14, Crystal + Dash). Server: copied from Burrow (same Form). Look: Burrow drawn in
-- Crystal colours (Common.element), plus the Rare Crystal's crystal cluster and glinting sparkles from Fx/CrystalKit.

local K = require(script.Parent.CrystalKit)
local Burrow = require(script.Parent.Burrow)

local CrystalDash = {}
CrystalDash.OwnSteps = true

CrystalDash.charge = Burrow.charge
CrystalDash.burrowDown = Burrow.burrowDown

function CrystalDash.burrowUp(data)
	Burrow.burrowUp(data)
	local point: Vector3? = data.point
	if typeof(point) == "Vector3" then
		K.big(data, point, data.radius or 6)
	end
end

function CrystalDash.cast(data)
	Burrow.cast(data)
end

CrystalDash.hit = K.hit

return CrystalDash
