-- Steam Dash look (Epic wave 1, Fire + Frost + Dash: "Zip forward, hitting anyone in the path, made of Steam"; Burn,
-- Blind). Server: Forms/Dash.luau ("DashCast", "DashTrail"; Trail with Kind "Steam" and Effect Burn: a trail of
-- scalding steam hangs along the path and burns whoever stands in it). Epic waves brief
-- (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Steam's palette and recipe (Fx/SteamKit.luau), its own shape: the caster
-- is shot forward like a piston by a blast of steam from the feet, wrapped in a hissing shroud, and leaves a long
-- bank of steam behind.
--
-- In plain words, phase by phase:
--   charge   (pose "SteamDash": a low crouch, weight on the back foot, both palms pushed back and down) vents hiss
--            open round the feet: thin orange-glowing cracks, steam seeping and coughing up faster and faster.
--   kick-off a warm star at the feet, a hard blast of steam thrown back, a thin ring racing over the floor, the
--            ground wet and dark.
--   flight   the caster rides a roaring jet: white streaks blasting back from the feet, a shroud of rolling vapour
--            round the body with the heat glowing orange low in it, a wake of white vapour left hanging, droplets
--            spraying off.
--   victims  (BodyHit) a body it runs into is scalded: steam bursts off it and it flashes the heat orange.
--   stop     a burst of steam venting out to both sides and forward, droplets, a short warm floor light.
--   trail    (DashTrail) a low bank of scalding steam hangs along the path for Trail.Time seconds (the white fog for
--            whoever stands in it, but never round the caster at its end), then lifts away.
--
-- Interface: SteamDash.charge(data, windUp) (Fx/Charge.luau OWN), cast(data) / trail(data) (Fx/Dash.luau OWN_NAMES),
-- SteamDash.hit(point, el, data) (BodyHit via Fx/init.luau).

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local SK = require(script.Parent.SteamKit)

local SteamDash = {}

-- ===== charge: vents hissing open round the feet =====

function SteamDash.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local g = Ground.find(root.Position, Vector3.yAxis, 8)
	local feet = if g then g.position else root.Position - Vector3.new(0, 3, 0)
	local back = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	back = if back.Magnitude > 1e-3 then -back.Unit else Vector3.zAxis
	return SK.groundCharge(data, windUp, {
		points = function()
			local side = back:Cross(Vector3.yAxis)
			return {
				feet + back * 1.2 + side * 0.8,
				feet + back * 1.2 - side * 0.8,
				feet + back * 2.4,
				feet + side * 1.6,
				feet - side * 1.6,
			}
		end,
		light = feet + Vector3.new(0, 0.5, 0),
		lightRange = 9,
		crack = 1.8,
	})
end

-- ===== the dash =====

function SteamDash.cast(data)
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
	local time = spell.DashTime

	-- kick-off: a warm star, a hard blast of steam thrown back, a thin ring racing over the floor
	Kit.starFlash(feet + Vector3.new(0, 0.8, 0), el.Light, 3.5, 2, { pop = false, streak = false })
	Mesh.play("RingThin", {
		cf = Mesh.up(feet + Vector3.new(0, 0.15, 0), Vector3.yAxis),
		scale = Vector3.new(0.8, 4, 0.8),
		grow = Vector3.new(4.5, 0.15, 4.5),
		time = 0.3,
		hold = 0.1,
		color = el.Secondary,
		alpha = { 0.15, 1 },
	})
	local _, backAtt = Common.anchor(CFrame.lookAt(feet + Vector3.new(0, 0.8, 0), feet + Vector3.new(0, 1, 0) - dir), 3)
	Kit.flipBurst(
		backAtt,
		"SmokeRoll",
		8,
		SK.vapour(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(35, 20),
			Speed = NumberRange.new(18, 30),
			Drag = 3.5,
			Size = Common.nseq({ { 0, 2 }, { 1, 6 } }),
			Transparency = Common.nseq({ { 0, 0.2 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.7, 1),
		}),
		{ budget = budget }
	)
	SK.jet(feet + Vector3.new(0, 0.6, 0), -dir, el, 1.6, lod)
	if look then
		Ground.scorch(look.position, look.normal, 4, 2.5, 0.55)
	end
	Common.sound("DashCast", root)
	Common.sound("CloudCast", root)

	-- the flight: a roaring jet from the feet, a shroud of vapour round the body
	local legs = Instance.new("Attachment")
	legs.Position = Vector3.new(0, -2.4, 0.4)
	legs.CFrame = CFrame.lookAt(legs.Position, legs.Position + Vector3.new(0, 0, 1)) -- facing back (root space)
	legs.Parent = root
	local center = Instance.new("Attachment")
	center.Parent = root
	local list: { ParticleEmitter } = {}
	table.insert(
		list,
		Common.emitter(legs, { -- white streaks blasting back from the feet
			Texture = Common.Tex.SmokeSim or Common.Tex.Smoke,
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			Squash = Common.nseq({ { 0, 2.6 }, { 1, 1.4 } }),
			Color = Common.seq(el.Core, el.Secondary),
			LightEmission = 0.25,
			LightInfluence = 0.3,
			Rate = 60 * math.max(lod, 0.4),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(12, 12),
			Speed = NumberRange.new(30, 45),
			Drag = 4,
			Size = Common.nseq({ { 0, 0.8 }, { 1, 3 } }),
			Transparency = Common.nseq({ { 0, 0.25 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.25, 0.4),
		})
	)
	table.insert(
		list,
		Common.emitter( -- the shroud of rolling vapour round the body
			center,
			SK.vapour(el, {
				LockedToPart = true,
				Shape = Enum.ParticleEmitterShape.Sphere,
				ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
				Rate = 30 * math.max(lod, 0.5),
				Speed = NumberRange.new(0.5, 1.5),
				Size = Common.nseq({ { 0, 2 }, { 1, 3.4 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.45 }, { 0.7, 0.6 }, { 1, 1 } }),
				RotSpeed = NumberRange.new(-120, 120),
				Lifetime = NumberRange.new(0.2, 0.3),
			})
		)
	)
	table.insert(list, SK.heatGlow(legs, el, 4, 18, true))
	table.insert(
		list,
		Common.emitter( -- the wake left hanging
			center,
			SK.vapour(el, {
				Rate = 40 * math.max(lod, 0.4),
				Speed = NumberRange.new(0.5, 2),
				SpreadAngle = Vector2.new(180, 180),
				Acceleration = Vector3.new(0, 1.5, 0),
				Size = Common.nseq({ { 0, 2 }, { 1, 5 } }),
				Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.6, 0.9),
			})
		)
	)
	table.insert(list, Common.emitter(center, SK.droplets(el, { Rate = 30 * lod, Speed = NumberRange.new(4, 10) })))
	budget:take("emitters", #list)

	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t > time + 0.05 or not root.Parent then
			conn:Disconnect()
			for _, e in ipairs(list) do
				e.Enabled = false
			end
			Common.cleanup(legs, 1.5)
			Common.cleanup(center, 1.5)
			SteamDash.stop(data, root.Position, dir, el, budget)
		end
	end)
end

-- the stop: steam venting out to both sides and forward, droplets, a short warm floor light
function SteamDash.stop(_data, at: Vector3, dir: Vector3, el, budget)
	local look = Ground.find(at, Vector3.yAxis, 6)
	local p = if look then look.position else at - Vector3.new(0, 3, 0)
	local side = dir:Cross(Vector3.yAxis)
	if side.Magnitude > 1e-3 then
		side = side.Unit
		for _, s in ipairs({ side, -side, dir }) do
			SK.jet(p + Vector3.new(0, 0.8, 0), (s + Vector3.yAxis * 0.2).Unit, el, 1.2, budget.lod)
		end
	end
	local _, att = Common.anchor(CFrame.new(at), 2)
	Common.burst(att, Kit.budget.count(14, budget.lod), SK.droplets(el, { Speed = NumberRange.new(6, 14) }))
	Kit.floorLight(p, el.Light, 10, 0.9, 0.4, { budget = budget })
	Common.sound("BodyLand", at)
end

-- ===== the steam trail (DashTrail): a low bank of scalding steam along the path =====

function SteamDash.trail(data)
	local el = Common.element(data.spell)
	local a: Vector3, b: Vector3 = data.from, data.to
	local along = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local len = along.Magnitude
	if len < 1 then
		return
	end
	local mid = a:Lerp(b, 0.5)
	local budget = Kit.budget.new(mid, Kit.isMine(data.caster))
	SK.bank(el, mid, {
		cf = CFrame.lookAt(mid, mid + along),
		width = data.width or 6,
		length = len,
		height = 6,
		duration = data.time or 3,
		budget = budget,
		noFogNear = b, -- the caster stands at its end: never fog him
	})
end

-- ===== a struck body =====

function SteamDash.hit(point: Vector3, el, data)
	SK.hit(point, el, data)
end

return SteamDash
