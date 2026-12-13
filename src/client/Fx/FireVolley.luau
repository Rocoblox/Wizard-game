-- Fire Rain look (Epic batch 2, Fire + Volley = Fire + Rain + Strike; Source "RightHand", pose "Volley"). "Throw a
-- fan of burning rocks into the air that rain down on the spot you aim at." Server: Forms/Lob with Volley (a fan of
-- small shells, each pounding the ground where it lands). Effect: Burn. Shape word: RAIN. Each rock is the approved
-- Fire Mortar shell (molten core in a black crust, flame trail, smoke tail, heat circle where it lands) at volley
-- size; each landing is a small Fire Mortar blast without the crater.

local FireMortar = require(script.Parent.FireMortar)
local FR = require(script.Parent.FireReactions)
local Kit = require(script.Parent.Kit)

local FireVolley = {}
FireVolley.OwnSteps = true

FireVolley.charge = FireMortar.charge
FireVolley.lob = FireMortar.lob

-- each rock lands in a small fire blast (no world dim: seven of them in a row would flicker the screen)
function FireVolley.land(data)
	FireMortar.finishShot(data)
	local el = require(script.Parent.Common).element(data.spell)
	local point: Vector3 = data.point
	if data.outcome == "blocked" then
		Kit.impact(point, { el = el, normal = data.normal, size = 0.5, sparks = 10, smoke = false })
		return
	end
	Kit.impact(point, {
		el = el,
		normal = data.normal,
		size = 0.8,
		sparks = 18,
		embers = 8,
		mark = "magma",
		markSize = (data.radius or 4) * 1.4,
		markOpts = { coolTime = 1.5 },
		shake = 0.15,
		sound = "OrbImpact",
	})
	if type(data.victims) == "table" then
		for _, v in ipairs(data.victims) do
			if typeof(v) == "Instance" and v:IsA("Model") then
				FR.overlay(v, el.Primary:Lerp(el.Secondary, 0.25))
			end
		end
	end
end

function FireVolley.hit(point: Vector3, el, data)
	FR.overlay(data and data.victim, el.Primary:Lerp(el.Secondary, 0.25))
	Kit.starFlash(point, el.Secondary, 3, 2, { pop = false })
end

return FireVolley
