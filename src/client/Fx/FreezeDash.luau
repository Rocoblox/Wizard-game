-- Freeze Dash look (Epic wave 3, Frost + Water + Dash: "zip forward, hitting anyone in the path, made of Freeze";
-- Freeze). Server: Forms/Dash.luau with Trail { Effect = "Freeze" } ("DashTrail": the path stays a frozen streak that
-- freezes whoever steps on it). Epic waves brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Freeze's palette and recipe
-- (Fx/FreezeKit.luau), its own shape: the caster skims forward on a rush of water that freezes under his feet.
--
-- In plain words, phase by phase:
--   charge   (pose "FreezeDash": a low crouch, palms pushed back and down) water wells up round the feet, drops
--            leaping, white frost creeping over it.
--   kick-off a star at the feet, a splash of water blasted back, a ring of frost racing out over the floor.
--   ride     a rush of water churning at the feet, freezing streaks and spray flung back, frost glitter left hanging,
--            a cold glow round the legs; anyone in the path flashes ice blue and jagged ice crystals grow over it (the Freeze status, W-041).
--   streak   (DashTrail) the path freezes behind him: plates of clear ice laid along it, frost, a few crystals at its
--            edges, glints, for Trail.Time s; whoever is frozen on it gets the Freeze crystals. Then it cracks and thaws.
--   hit      freezing spray off the body; it flashes ice blue and jagged ice crystals grow over it (the Freeze status, W-041).
--
-- Interface: charge (Fx/Charge.luau OWN), cast / trail (Fx/Dash.luau Own), hit (BodyHit).

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Water = require(script.Parent.Water)
local FK = require(script.Parent.FreezeKit)

local FreezeDash = {}

-- ===== charge: water wells up round the feet and starts to freeze =====

function FreezeDash.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local g = Ground.find(root.Position, Vector3.yAxis, 8)
	local feet = if g then g.position else root.Position - Vector3.new(0, 3, 0)
	local back = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	back = if back.Magnitude > 1e-3 then -back.Unit else Vector3.zAxis
	return FK.groundCharge(data, windUp, {
		points = function()
			local side = back:Cross(Vector3.yAxis)
			return {
				feet + back * 1.2 + side * 0.9,
				feet + back * 1.2 - side * 0.9,
				feet + back * 2.4,
				feet + side * 1.6,
				feet - side * 1.6,
			}
		end,
		light = feet + Vector3.new(0, 0.5, 0),
		lightRange = 9,
		frost = 4,
	})
end

-- ===== the dash =====

function FreezeDash.cast(data)
	local el, spell = Common.element(data.spell)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local dir: Vector3 = data.dir
	local look = Ground.find(root.Position, Vector3.yAxis, 6)
	local feet = if look then look.position else root.Position - Vector3.new(0, 3, 0)
	local budget = Kit.budget.new(root.Position, Kit.isMine(char, nil))
	local lod = budget.lod
	local time: number = spell.DashTime

	-- kick-off: a star, a splash blasted back, a ring of frost racing out over the floor
	Kit.starFlash(feet + Vector3.new(0, 0.8, 0), el.Core, 3.5, 2, { pop = false, streak = false })
	Mesh.play("RingThin", {
		cf = Mesh.up(feet + Vector3.yAxis * 0.12, Vector3.yAxis),
		scale = Vector3.new(0.8, 0.6, 0.8),
		grow = Vector3.new(5, 0.3, 5),
		time = 0.3,
		hold = 0,
		color = FK.FROST,
		alpha = { 0.2, 1 },
	})
	local _, backAtt =
		Common.anchor(CFrame.lookAt(feet + Vector3.new(0, 0.8, 0), feet + Vector3.new(0, 1.3, 0) - dir), 3)
	Water.drops(backAtt, Kit.budget.count(14, lod), el, {
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(25, 15),
		Speed = NumberRange.new(18, 30),
	})
	Water.splash(feet + Vector3.new(0, 1, 0), 1, el, { Size = NumberSequence.new(3.2) }, budget)
	Common.sound("DashCast", root)
	Common.sound("SplashCast", root)

	-- the ride: a rush of water churning at the feet, freezing streaks flung back, glitter left hanging
	local legs = Instance.new("Attachment")
	legs.Position = Vector3.new(0, -2.4, 0.4)
	legs.CFrame = CFrame.lookAt(legs.Position, legs.Position + Vector3.new(0, 0.3, 1)) -- facing back (root space)
	legs.Parent = root
	local center = Instance.new("Attachment")
	center.Position = Vector3.new(0, -1, 0)
	center.Parent = root
	local list: { ParticleEmitter } = {}
	table.insert(
		list,
		Common.emitter(
			legs,
			FK.iceStreak(el, {
				Rate = 60 * math.max(lod, 0.4),
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(16, 10),
				Speed = NumberRange.new(24, 36),
				Acceleration = Vector3.new(0, -FK.G * 0.5, 0),
				Lifetime = NumberRange.new(0.3, 0.45),
			})
		)
	)
	table.insert(
		list,
		Common.emitter(
			legs,
			Kit.flip("WaterSplash", { -- spray churning at the feet
				LockedToPart = true,
				Color = Common.seq(el.Core, el.Secondary),
				LightEmission = 0.25,
				LightInfluence = 0.45,
				Rate = 28,
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(30, 30),
				Speed = NumberRange.new(1, 3),
				Size = Common.nseq({ { 0, 2 }, { 1, 3 } }),
				Transparency = Common.nseq({ { 0, 0.3 }, { 0.7, 0.5 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.18, 0.26),
				Rotation = NumberRange.new(-20, 20),
				RotSpeed = NumberRange.new(0),
			})
		)
	)
	table.insert(
		list,
		Common.emitter(legs, { -- a cold glow round the legs
			Texture = Common.Tex.Glow,
			LockedToPart = true,
			Rate = 16,
			Color = Common.seq(el.Light, el.Primary),
			LightEmission = 0.8,
			Size = NumberSequence.new(3.4),
			Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.1, 0.15),
		})
	)
	table.insert(
		list,
		Common.emitter(
			center,
			Frost.glitterProps({ -- frost glitter left hanging in the air
				Rate = 40 * lod,
				Speed = NumberRange.new(0.5, 2),
				Lifetime = NumberRange.new(0.5, 0.9),
			})
		)
	)
	budget:take("emitters", #list)

	local t0 = os.clock()
	local nextFrost = 0
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t >= nextFrost and root.Parent then -- frost forming on the wet path at once (the streak follows)
			nextFrost = t + 0.07
			local g = Ground.find(root.Position, Vector3.yAxis, 6)
			if g then
				Water.sheen(g.position, g.normal, 3, 1.2, el)
			end
		end
		if t > time + 0.05 or not root.Parent then
			conn:Disconnect()
			for _, e in ipairs(list) do
				e.Enabled = false
			end
			Common.cleanup(legs, 1.5)
			Common.cleanup(center, 1.5)
		end
	end)
end

-- ===== the frozen streak (DashTrail) =====

function FreezeDash.trail(data)
	local el = Common.element(data.spell)
	local a: Vector3, b: Vector3 = data.from, data.to
	local time: number = data.time or 3.5
	local width: number = data.width or 4
	local mine = Kit.isMine(data.caster)
	local budget = Kit.budget.new(a:Lerp(b, 0.5), mine)
	FK.frozenStreak(a, b, width, time, el, budget)
	Kit.floorLight(a:Lerp(b, 0.5), el.Light, math.min((b - a).Magnitude * 0.6, 18), 0.9, time, { budget = budget })
	Common.sound("ShardCast", a:Lerp(b, 0.5))
end

-- ===== a struck body =====

function FreezeDash.hit(point: Vector3, el, data)
	FK.hit(point, el, data)
end

return FreezeDash
