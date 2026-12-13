-- Flame Harpoon look (Epic batch 2, Fire + Harpoon = Fire + Hook + Strike; Source "RightHand", pose "Harpoon").
-- "Throw a long rope of fire that drags your target to you. They burst into flames and burn anyone next to them."
-- Server: Forms/Bolt with Pull (the drag) and Splatter (everyone near the caught body is burned). Effect: Burn.
-- Shape word: ROPE. The rope and its catch are the approved Fire Whip (Fx/FireWhip.luau); on a catch the body
-- also bursts in a ring of flame (the Splatter), sized to the Splatter radius.

local Common = require(script.Parent.Common)
local FR = require(script.Parent.FireReactions)
local FireWhip = require(script.Parent.FireWhip)
local Kit = require(script.Parent.Kit)
local Arcane = require(script.Parent.Arcane)
local Mesh = require(script.Parent.Mesh)

local FireHarpoon = {}
FireHarpoon.OwnSteps = true

FireHarpoon.charge = FireWhip.charge
FireHarpoon.muzzle = FireWhip.muzzle
FireHarpoon.make = FireWhip.make
FireHarpoon.step = FireWhip.step
FireHarpoon.stop = FireWhip.stop
FireHarpoon.late = FireWhip.late

function FireHarpoon.impact(data, el, entry)
	FireWhip.impact(data, el, entry)
	local victim: Model? = data.victim
	if data.fizzle or data.outcome == "blocked" or not victim then
		return
	end
	-- the caught body bursts into flame, burning those next to it (the Splatter)
	local _, spell = Common.element(data.spell)
	local r = (spell.Splatter and spell.Splatter.Radius) or 6
	local at: Vector3 = data.point
	local feet, n = FR.ground(at, 8)
	Kit.impact(
		at,
		{ el = el, size = 0.9, sparks = 24, embers = 12, mark = "magma", markSize = r * 1.2, victim = victim }
	)
	Arcane.ring(Mesh.up(feet + n * 0.15, n), 1, r, 0.3, el.Secondary, { thick = 1.4 })
	Kit.flipBurst(
		feet + n,
		"FireBurstHD",
		6,
		FR.burst({
			Color = Common.seq(el.Core, el.Secondary, el.Primary),
			Speed = NumberRange.new(r * 1.5, r * 2.2),
			SpreadAngle = Vector2.new(80, 10),
			EmissionDirection = Enum.NormalId.Top,
			Size = Common.nseq({ { 0, 2 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.3, 0.45),
		})
	)
	Common.sound("FlameCast", at)
end

function FireHarpoon.hit(point: Vector3, el, data)
	FR.overlay(data and data.victim, el.Primary:Lerp(el.Secondary, 0.25))
	Kit.starFlash(point, el.Secondary, 3, 2, { pop = false })
end

return FireHarpoon
