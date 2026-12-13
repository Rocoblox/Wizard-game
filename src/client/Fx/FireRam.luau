-- Blazing Charge look (Epic batch 2, Fire + Ram = Dash + Fire + Push; Source "Feet", pose "Ram"). "Charge forward
-- wrapped in fire, leaving a burning path, and end with a fiery blast." Server: Forms/Dash with Trail (Kind "Fire")
-- and EndSlam. Effect: Burn. Shape word: CHARGE. The charge, the dash and the line of fire are the approved Blaze
-- Dash (Fx/BlazeDash.luau); the end slam is a fire blast with a ring of flame racing out to its edge.

local Common = require(script.Parent.Common)
local FR = require(script.Parent.FireReactions)
local BlazeDash = require(script.Parent.BlazeDash)
local Kit = require(script.Parent.Kit)
local Arcane = require(script.Parent.Arcane)
local Mesh = require(script.Parent.Mesh)

local FireRam = {}
FireRam.OwnSteps = true

FireRam.charge = BlazeDash.charge
FireRam.cast = BlazeDash.cast
FireRam.trail = BlazeDash.trail

-- the end of the charge: a fire blast, a ring of flame out to the edge, soot
function FireRam.slam(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius or 10
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	Kit.impact(point, {
		el = el,
		normal = normal,
		size = 1.1,
		budget = budget,
		sparks = 30,
		embers = 14,
		mark = "magma",
		markSize = r * 1.3,
		shake = 0.5,
		sound = "SlamImpact",
	})
	Arcane.ring(Mesh.up(point + normal * 0.15, normal), 1, r, 0.28, el.Secondary, { thick = 1.6 })
	Kit.flipBurst(
		point + normal,
		"FireBurstHD",
		if budget.lod >= 1 then 10 else 5,
		FR.burst({
			Color = Common.seq(el.Core, el.Secondary, el.Primary),
			Speed = NumberRange.new(r * 1.6, r * 2.2),
			SpreadAngle = Vector2.new(85, 8),
			EmissionDirection = Enum.NormalId.Top,
			Size = Common.nseq({ { 0, 2.4 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.3, 0.45),
		}),
		{ budget = budget }
	)
	if type(data.victims) == "table" then
		for _, v in ipairs(data.victims) do
			if typeof(v) == "Instance" and v:IsA("Model") then
				FR.overlay(v, el.Primary:Lerp(el.Secondary, 0.25))
			end
		end
	end
end

function FireRam.hit(point: Vector3, el, data)
	FR.overlay(data and data.victim, el.Primary:Lerp(el.Secondary, 0.25))
	Kit.starFlash(point, el.Secondary, 3, 2, { pop = false })
end

return FireRam
