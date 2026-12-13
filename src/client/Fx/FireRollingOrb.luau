-- Rolling Fireball look (Epic batch 3, Fire + Rolling Orb = Dash + Fire + Orb; Source "Chest", pose "RollingOrb").
-- "Roll forward inside a giant fireball, knocking players aside and leaving a trail of fire." Server: Forms/Dash
-- with Trail (Kind "Fire"). Effect: Burn. Shape word: ROLL.
-- The roll is the Rolling Orb look in fire colours (the lattice globe snapping round the body and rolling, a groove
-- cut behind it, bursting at the end); on top, the globe is a ball of fire: flames pour off it all round and
-- embers spray from its back. The line of fire left behind is Blaze Dash's (trail).

local BlazeDash = require(script.Parent.BlazeDash)
local Common = require(script.Parent.Common)
local FireEpic = require(script.Parent.FireEpic)
local Flame = require(script.Parent.Flame)
local FR = require(script.Parent.FireReactions)
local Kit = require(script.Parent.Kit)
local RollingOrb = require(script.Parent.RollingOrb)

local FireRollingOrb = {}
FireRollingOrb.OwnSteps = true -- Fx/Dash routes cast / trail here

FireRollingOrb.charge = RollingOrb.charge
FireRollingOrb.trail = BlazeDash.trail

function FireRollingOrb.cast(data)
	RollingOrb.cast(data)
	local el, spell = Common.element(data.spell)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local time = (spell.DashTime or 0.55) + 0.1
	local lod = Kit.budget.lod(root.Position, Kit.isMine(char))
	local ball =
		Common.part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 6.5, Transparency = 1, CFrame = root.CFrame })
	local fx = {
		Common.emitter(
			ball,
			Flame.fire({
				Color = Common.seq(el.Core, el.Secondary, el.Primary),
				Shape = Enum.ParticleEmitterShape.Sphere,
				ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
				Rate = 70 * lod + 20,
				Speed = NumberRange.new(1, 3),
				Size = Common.nseq({ { 0, 2.6 }, { 1, 0.5 } }),
				Lifetime = NumberRange.new(0.2, 0.32),
				LightEmission = 0.6,
			})
		),
		Common.emitter(ball, FR.embers(el, { Rate = 20 * lod, Speed = NumberRange.new(4, 10) })),
	}
	local light = Common.light(ball, el.Light, 16, 2.5)
	Common.sound("FlameCast", root.Position)
	Kit.every(function(_dt, t)
		if t > time or not root.Parent then
			for _, e in ipairs(fx) do
				e.Enabled = false
			end
			light.Enabled = false
			Common.cleanup(ball, 0.6)
			return false
		end
		ball.CFrame = CFrame.new(root.Position)
		return true
	end)
end

FireRollingOrb.hit = FireEpic.hit

return FireRollingOrb
