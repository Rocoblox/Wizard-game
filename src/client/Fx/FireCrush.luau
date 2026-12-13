-- Inferno Crush look (Epic batch 3, Fire + Crush = Fire + Hook + Push; Source "BothHands", pose "Crush"). "Pull
-- everyone nearby in with ropes of fire, then slam the ground in a fiery blast that leaves it burning." Server:
-- Forms/Crush with the option Crater. Effect: Burn. Shape word: CRUSH.
-- Charge and pull are the Crush look in fire colours (tethers of fire to every body, rings racing inward); the
-- pulled bodies catch fire while dragged. Slam: Blazing Charge's fire blast (a ring of flame out to the edge) and
-- Fire Mortar's burning crater.

local Common = require(script.Parent.Common)
local Crush = require(script.Parent.Crush)
local FireEpic = require(script.Parent.FireEpic)
local FireMortar = require(script.Parent.FireMortar)
local FireRam = require(script.Parent.FireRam)
local Kit = require(script.Parent.Kit)

local FireCrush = {}
FireCrush.OwnSteps = true

FireCrush.charge = Crush.charge

function FireCrush.pull(data)
	Crush.pull(data)
	local el = Common.element(data.spell)
	if type(data.victims) == "table" then
		for _, v in ipairs(data.victims) do
			FireEpic.onBody(v, (data.time or 0.45) + 0.2, el, 0.8)
		end
	end
end

function FireCrush.slam(data)
	FireRam.slam(data)
	local el, spell = Common.element(data.spell)
	FireMortar.crater(
		data.point,
		data.normal or Vector3.yAxis,
		el,
		spell,
		Kit.budget.new(data.point, Kit.isMine(data.caster))
	)
	Common.shake(0.6, 0.35, data.point, 50)
end

FireCrush.hit = FireEpic.hit

return FireCrush
