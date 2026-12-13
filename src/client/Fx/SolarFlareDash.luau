-- Solar Flare Dash look (Epic wave 2, Dash + Fire + Light: "zip forward, hitting anyone in the path, made of Solar
-- Flare"; Burn, Blind). Server: Forms/Dash.luau ("DashCast") with option EndSlam (Forms/TechniqueKit.endSlam, Fx =
-- "SolarFlareDash": where the dash ends, the Reaction's own "huge bright fire burst around you" goes off round the
-- caster, never hurting him; SpellStep step "slam"). Brief: Docs/VfxReference/EPIC_WAVES_BRIEF.md. Solar Flare's
-- palette and pieces (Fx/SolarKit.luau), its own shape: the caster becomes a streak of sunfire, a body wrapped in
-- gold flame, and lands as a flare.
--
-- In plain words, phase by phase:
--   charge   (pose "SolarFlareDash": a low sprinter's crouch, both hands drawn back low at the hips) a small sun on
--            each hand, embers lifting off the ground round the feet.
--   kick-off a short gold star at the feet, a thin gold ring, a fire puff thrown back, a scorch.
--   flight   the body streaks forward wrapped in gold sunfire: flame streams off it backwards, a white-to-orange
--            streak and gold after-images trail behind it, a scorched
--            line burns along the path.
--   flare    (the new behaviour, server EndSlam) where it stops, the flare goes off round the caster: a short world
--            dim, a capped star at the feet (never in the caster's face), sun rays, a ring of fire racing out to
--            EndSlam.Radius, soft prominences of fire arching up, sparks, embers, a sun scorch.
--   hit      a body the path or the flare touches: gold fire licks up it; it flashes sun orange (once a second).
--
-- Interface: SolarFlareDash.charge(data, windUp) (Fx/Charge.luau OWN), cast(data) (Fx/Dash.luau OWN_NAMES),
-- slam(data) (SpellStep), hit(point, el, data) (BodyHit via Fx/init.luau).

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)
local SK = require(script.Parent.SolarKit)

local SolarFlareDash = {}

-- ===== charge =====

function SolarFlareDash.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el = Common.element(data.spell)
	local right = SK.charge(data, windUp, { r1 = 0.32, loops = 1, light = false })
	local left = SK.charge(data, windUp, {
		point = function()
			return FR.leftPalm(char, 0.25)
		end,
		r1 = 0.32,
		loops = 1,
		sound = "DashCast",
	})
	local emb
	local g = Ground.find(root.Position, Vector3.yAxis, 6)
	if g then
		local pad = Common.part({
			Size = Vector3.new(4, 0.2, 4),
			CFrame = CFrame.new(g.position + g.normal * 0.2),
			Transparency = 1,
		})
		Common.cleanup(pad, windUp + 1.5)
		emb = Common.emitter(
			pad,
			FR.embers(el, {
				Rate = 18,
				EmissionDirection = Enum.NormalId.Top,
				Speed = NumberRange.new(2, 5),
				Lifetime = NumberRange.new(0.4, 0.8),
			})
		)
	end
	local done = false
	return {
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			if emb then
				emb.Enabled = false
			end
			if right then
				right.stop(cancelled)
			end
			if left then
				left.stop(cancelled)
			end
		end,
	}
end

-- ===== the dash =====

local function afterImage(char: Model, el)
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Transparency < 0.9 and p.Size.Magnitude < 8 then
			local ghost = Common.part({
				Size = p.Size,
				CFrame = p.CFrame,
				Color = el.Secondary,
				Material = Enum.Material.ForceField,
			})
			Common.tween(ghost, 0.25, { Transparency = 1, Size = p.Size * 0.9 })
			Common.cleanup(ghost, 0.3)
		end
	end
end

function SolarFlareDash.cast(data)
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

	-- kick-off: a short gold star at the feet, a thin gold ring, a fire puff thrown back, a scorch
	SK.flash(feet + Vector3.new(0, 0.8, 0), el, 3.5, 2, { pop = false, streak = false })
	Mesh.play("RingThin", {
		cf = Mesh.up(feet + Vector3.new(0, 0.1, 0), Vector3.yAxis),
		scale = Vector3.new(1, 3, 1),
		grow = Vector3.new(4, 0.2, 4),
		time = 0.25,
		hold = 0,
		color = el.Secondary,
		alpha = { 0, 1 },
	})
	local _, backAtt =
		Common.anchor(CFrame.lookAt(feet + Vector3.new(0, 0.8, 0), feet + Vector3.new(0, 1, 0) - dir), 2.5)
	Common.burst(
		backAtt,
		Kit.budget.count(5, lod),
		FR.burst({
			Color = ColorSequence.new(SK.HOT, el.Primary),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(40, 20),
			Speed = NumberRange.new(12, 22),
			Drag = 5,
			Size = Common.nseq({ { 0, 1.5 }, { 1, 3.5 } }),
			Transparency = Common.nseq({ { 0, 0.05 }, { 0.6, 0.3 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.3, 0.45),
			LightEmission = 0.5,
		})
	)
	if look then
		Kit.groundMark("magma", look.position, look.normal, 3, { el = el, budget = budget, coolTime = 1.6 })
	end
	Common.sound("DashCast", root)
	Common.sound("FlameCast", root)

	-- the flight: sunfire streaming off the body, a streak, after-images
	local att = Instance.new("Attachment")
	att.Parent = root
	local stream = Common.emitter(
		att,
		FR.flame({
			Color = Common.seq(el.Core, el.Secondary, el.Primary),
			Rate = 90 * math.max(lod, 0.5),
			Shape = Enum.ParticleEmitterShape.Box,
			EmissionDirection = Enum.NormalId.Back,
			SpreadAngle = Vector2.new(10, 10),
			Speed = NumberRange.new(4, 10),
			Size = Common.nseq({ { 0, 2 }, { 0.5, 1.6 }, { 1, 0.3 } }),
			Transparency = Common.nseq({ { 0, 0.1 }, { 0.6, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.18, 0.26),
			LightEmission = 0.5,
		})
	)
	local glow = Common.emitter(att, {
		Texture = Common.Tex.Glow,
		LockedToPart = true,
		Rate = 25,
		Color = Common.seq(el.Secondary, el.Primary),
		Size = NumberSequence.new(5.5),
		Transparency = Common.nseq({ { 0, 0.62 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.08, 0.12),
	})
	budget:take("emitters", 2)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 1.4, 0)
	a0.Parent = root
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -1.6, 0)
	a1.Parent = root
	local streak = Instance.new("Trail")
	streak.Attachment0 = a0
	streak.Attachment1 = a1
	streak.Lifetime = 0.22
	streak.FaceCamera = true
	streak.LightEmission = 1
	streak.Color = Common.seq(el.Core, el.Secondary, el.Primary)
	streak.Transparency = Common.nseq({ { 0, 0.25 }, { 1, 1 } })
	streak.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.3 } })
	streak.Parent = root
	local light = if lod > 0.3 then Common.light(root, el.Light, 12, 1.3) else nil

	local t0 = os.clock()
	local nextGhost, nextGround = 0, 0
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t > time + 0.05 or not root.Parent then
			conn:Disconnect()
			stream.Enabled = false
			glow.Enabled = false
			streak.Enabled = false
			Common.cleanup(att, 1)
			Common.cleanup(a0, 0.4)
			Common.cleanup(a1, 0.4)
			Common.cleanup(streak, 0.4)
			if light then
				Kit.fade(light, 0.3)
			end
			return
		end
		if t >= nextGhost then
			nextGhost = t + 0.07
			afterImage(char, el)
		end
		if t >= nextGround then -- a scorched line along the path
			nextGround = t + 0.06
			local g = Ground.find(root.Position, Vector3.yAxis, 6)
			if g then
				Kit.groundMark("magma", g.position, g.normal, 2.2, { el = el, coolTime = 1.6 })
			end
		end
	end)
end

-- ===== the flare where it ends (the new behaviour, server EndSlam: SpellStep "slam") =====

function SolarFlareDash.slam(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	local radius: number = data.radius or 10
	SK.flare(point + n * 0.5, n, el, {
		radius = radius,
		size = 1.25,
		mine = Kit.isMine(data.caster),
		dim = true,
		shake = 0.45,
	})
	for _, v in ipairs(data.victims or {}) do
		local torso = (v:FindFirstChild("UpperTorso") or v:FindFirstChild("HumanoidRootPart")) :: BasePart?
		if torso then
			SK.ray(point + n * 1.2, torso.Position, el, { width = 0.3, life = 0.16, lick = false })
		end
	end
end

-- ===== a struck body =====

function SolarFlareDash.hit(point: Vector3, el, data)
	SK.body(data and data.victim, point, el)
end

return SolarFlareDash
