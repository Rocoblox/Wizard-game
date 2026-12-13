-- The Punch (W-054): a short swish in front of the fist, and when it lands a hard impact: a white-hot flash,
-- a sharp shock ring facing the punch, streak sparks flying on, a thud and a little camera shake for the
-- one who was hit. Arcane colours (electric blue, no pink, W-027).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)
local Common = require(script.Parent.Common)

local Punch = {}

local look = Config.Spells.Elements.Arcane

function Punch.hit(data)
	local point: Vector3 = data.point
	local dir: Vector3 = data.dir or Vector3.zAxis
	local caster = data.caster
	-- the swish: a thin fading arc of air just past the fist
	local from = Common.castPoint(caster, data.spell) or point
	Common.sound("PunchSwing", from)
	if not data.landed then
		Common.disc(from + dir * 1.5, dir, look.Secondary, 0.6, 2.4, 0.18, 0.55)
		return
	end
	local cf = CFrame.lookAt(point, point + dir)
	local anchor, att = Common.anchor(cf, 1.2)
	Common.flash(point, look.Core, 0.6, 3.2, 0.12)
	Common.flash(point, look.Primary, 1.2, 4.5, 0.22, 0.35)
	Common.ring(att, Common.seq(look.Core, look.Secondary), 1, 7, 0.25, 0)
	Common.sparks(att, 18, {
		Color = Common.seq(look.Core, look.Secondary),
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(45, 45),
		Speed = NumberRange.new(35, 70),
		Lifetime = NumberRange.new(0.12, 0.3),
		LightEmission = 1,
	})
	Common.light(anchor, look.Primary, 12, 4, 0.25)
	Common.sound("PunchHit", point)
	local me = Players.LocalPlayer.Character
	if me then
		local root = me:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and (root.Position - point).Magnitude < 4 and caster ~= me then
			Common.shake(0.45, 0.22) -- I was the one punched
		elseif caster == me then
			Common.shake(0.18, 0.1)
		end
	end
end

return Punch
