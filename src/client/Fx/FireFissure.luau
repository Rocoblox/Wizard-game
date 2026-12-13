-- Lava Crack look (Epic batch 3, Fire + Fissure = Beam + Fire + Push; Source "Ground", pose "Fissure"). "A glowing
-- crack races along the ground, then erupts in a line of fire that keeps burning." Server: Forms/Fissure with the
-- option Crater (burning patches along the line). Effect: Burn. Shape word: CRACK.
-- Charge and the racing crack (SpellStep "crack") are the Fissure look in fire colours (a white-hot crack with an
-- orange glow, slabs heaving up beside it). Burst (SpellStep "burst"): the world dims for a beat; the whole line
-- erupts in a row of fire bursts and tall jets of flame, molten sparks thrown up, black smoke rolling off it; then
-- the line keeps burning in patches as long as the server's Crater.

local Common = require(script.Parent.Common)
local FireEpic = require(script.Parent.FireEpic)
local Fissure = require(script.Parent.Fissure)
local Flame = require(script.Parent.Flame)
local FR = require(script.Parent.FireReactions)
local Kit = require(script.Parent.Kit)

local FireFissure = {}
FireFissure.OwnSteps = true

local SOOT = Color3.fromRGB(30, 24, 22)

FireFissure.charge = Fissure.charge
FireFissure.crack = Fissure.crack

function FireFissure.burst(data)
	local el, spell = Common.element(data.spell)
	local points: { Vector3 } = data.points or {}
	local normals: { Vector3 } = data.normals or {}
	local width: number = data.width or 5
	if #points == 0 then
		return
	end
	local mid = points[math.ceil(#points / 2)]
	local budget = Kit.budget.new(mid, Kit.isMine(data.caster))
	local lod = budget.lod
	Kit.stage({ from = mid, hold = 0.1, worldOnly = true, world = 0.2, tint = el.Light })
	Common.shake(0.5, 0.3, mid, 50)
	Common.sound("SlamImpact", mid)
	Common.sound("FlameCast", mid)
	local every = if lod >= 1 then 1 elseif lod >= 0.5 then 2 else 3
	for i = 1, #points, every do
		local p, n = points[i], normals[i] or Vector3.yAxis
		task.delay((i - 1) * 0.008, function()
			Kit.flipBurst(
				p + n * 1.5,
				"FireBurstHD",
				2,
				FR.burst({
					Color = Common.seq(el.Core, el.Secondary, el.Primary),
					Size = Common.nseq({ { 0, width * 0.7 }, { 1, width * 0.4 } }),
					Speed = NumberRange.new(6, 12),
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(15, 15),
					Lifetime = NumberRange.new(0.35, 0.5),
				}),
				{ budget = budget }
			)
			local holder = Common.part({
				Size = Vector3.new(width * 0.6, 0.3, width * 0.6),
				Transparency = 1,
				CFrame = CFrame.new(p + n * 0.3),
			})
			local jet = Common.emitter(
				holder,
				Flame.fire({
					Shape = Enum.ParticleEmitterShape.Box,
					Color = Flame.HOT,
					Size = Common.nseq({ { 0, 2.5 }, { 0.5, 4 }, { 1, 2.5 } }),
					Transparency = Common.nseq({ { 0, 0.05 }, { 0.7, 0.3 }, { 1, 1 } }),
					Speed = NumberRange.new(14, 22),
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(6, 6),
					Lifetime = NumberRange.new(0.4, 0.55),
					Rate = 20,
					LightEmission = 0.5,
				})
			)
			task.delay(0.35, function()
				jet.Enabled = false
				Common.cleanup(holder, 1)
			end)
			if i % (every * 3) == 1 then
				Kit.groundMark("magma", p, n, width * 1.3, { el = el, coolTime = 2 })
				Kit.sparks(
					p + n,
					8,
					{ el = el, speed = { 14, 28 }, gravity = 50, life = { 0.4, 0.7 }, budget = budget }
				)
				if lod >= 0.5 then
					Kit.flipBurst(
						p + n * 2,
						"SmokeRoll",
						2,
						FR.smoke(SOOT, { Speed = NumberRange.new(3, 6) }),
						{ budget = budget }
					)
				end
			end
		end)
	end
	Kit.floorLight(mid, el.Light, math.min(#points * 1.5, 20), 2, 0.8, { budget = budget })
	local c = spell.Crater
	if c then
		local gap = math.max(c.Radius * 1.8, 2)
		local lastAt: Vector3? = nil
		for _, p in ipairs(points) do
			if not lastAt or (p - lastAt).Magnitude >= gap then
				lastAt = p
				FireEpic.patch(p, el, c)
			end
		end
	end
	FireEpic.flash(data.victims, el)
end

FireFissure.hit = FireEpic.hit

return FireFissure
