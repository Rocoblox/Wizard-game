-- Plasma Dash look (Epic wave 1, Dash + Fire + Lightning: "zip forward, hitting anyone in the path, made of Plasma";
-- Burn, Shock). Server: Forms/Dash.luau ("DashCast") with option EndSlam (Forms/TechniqueKit.endSlam, Fx =
-- "PlasmaDash": where the dash ends the plasma detonates round the caster; SpellStep step "slam"). Brief:
-- Docs/VfxReference/EPIC_WAVES_BRIEF.md. Plasma's palette and pieces (Fx/PlasmaKit.luau), its own shape: the caster
-- becomes a streak of plasma, a body wrapped in crackling current and fire, that lands as a blast.
--
-- In plain words, phase by phase:
--   charge   (pose "PlasmaDash": a low sprinter's crouch, both hands drawn back low at the hips) a plasma ball
--            grows on each hand, arcs crawl up from the ground over the legs, small scorches flicker under the
--            feet.
--   kick-off a white star at the feet, a flat electric ring and a fire puff thrown back, a scorched crack.
--   flight   the body streaks forward wrapped in plasma: arcs crawl over it every frame, amber fire streams off
--            it backwards, a white-to-amber streak and amber after-images trail behind it, arcs lick down to the
--            floor and a scorched line burns along the path.
--   blast    (the new behaviour, server EndSlam) where it stops the plasma detonates round the caster: a plasma
--            blast (radius EndSlam.Radius) with its collapse and second pop, a flat electric ring, forks over the
--            ground and a star scorch. Never at the caster's face: the blast sits at the feet.
--   hit      a body the path or the blast touches: arcs crawl over it with a lick of flame; it flashes amber.
--
-- Interface: PlasmaDash.charge(data, windUp) (Fx/Charge.luau OWN), cast(data) (Fx/Dash.luau OWN_NAMES), slam(data)
-- (SpellStep), hit(point, el, data) (BodyHit via Fx/init.luau).

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local FR = require(script.Parent.FireReactions)
local Shock = require(script.Parent.Shock)
local PK = require(script.Parent.PlasmaKit)

local PlasmaDash = {}

local randomUnit = PK.randomUnit
local LIMBS = {
	"UpperTorso",
	"LowerTorso",
	"Head",
	"RightUpperArm",
	"LeftUpperArm",
	"RightLowerLeg",
	"LeftLowerLeg",
	"RightHand",
	"LeftHand",
}

local function limb(char: Model): BasePart?
	return char:FindFirstChild(LIMBS[math.random(1, #LIMBS)]) :: BasePart?
end

-- ===== charge =====

function PlasmaDash.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el = Common.element(data.spell)
	local right = PK.palmCharge(data, windUp, { r1 = 0.35, arms = { "Right" }, light = false })
	local left = PK.palmCharge(data, windUp, {
		point = function()
			return FR.leftPalm(char, 0.25)
		end,
		r1 = 0.35,
		hands = { "LeftHand" },
		arms = { "Left" },
		sound = "DashCast",
	})
	local done = false
	local nextArc = 0
	Kit.every(function()
		if done or not root.Parent then
			return false
		end
		if os.clock() >= nextArc then -- arcs crawling up from the ground over the legs, small scorches
			nextArc = os.clock() + 0.07
			local g = Ground.find(root.Position, Vector3.yAxis, 6)
			local leg =
				char:FindFirstChild(if math.random() < 0.5 then "RightLowerLeg" else "LeftLowerLeg") :: BasePart?
			if g and leg then
				local from = g.position + randomUnit() * Vector3.new(2, 0, 2) + Vector3.yAxis * 0.2
				PK.crackle(from, leg.Position + randomUnit() * 0.3, el, 0.06, 0.06)
				if math.random() < 0.3 then
					Shock.burn(from, g.normal, 1.2, el, { cool = 0.3, life = 1.2 })
				end
			end
		end
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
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
				Color = el.Primary,
				Material = Enum.Material.ForceField,
			})
			Common.tween(ghost, 0.25, { Transparency = 1, Size = p.Size * 0.9 })
			Common.cleanup(ghost, 0.3)
		end
	end
end

function PlasmaDash.cast(data)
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

	-- kick-off: a white star at the feet, a flat electric ring, a fire puff thrown back, a scorched crack
	Kit.starFlash(feet + Vector3.new(0, 0.8, 0), el.Core, 4, 2, { pop = false, streak = false })
	Shock.ring(feet + Vector3.new(0, 0.1, 0), Vector3.yAxis, 0.8, 5, 0.25, { rim = el.Secondary })
	local _, backAtt =
		Common.anchor(CFrame.lookAt(feet + Vector3.new(0, 0.8, 0), feet + Vector3.new(0, 1, 0) - dir), 2.5)
	Common.burst(
		backAtt,
		Kit.budget.count(5, lod),
		FR.burst({
			Color = Common.seq(el.Secondary, el.Primary),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(40, 20),
			Speed = NumberRange.new(12, 22),
			Drag = 5,
			Size = Common.nseq({ { 0, 1.5 }, { 1, 3.5 } }),
			Transparency = Common.nseq({ { 0, 0.05 }, { 0.6, 0.3 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.3, 0.45),
			LightEmission = 0.45,
		})
	)
	if look then
		Shock.burn(look.position, look.normal, 3, el, { cool = 0.6, life = 2.5, cracks = true })
	end
	Common.sound("DashCast", root)
	Common.sound("ZapStrike", root)

	-- the flight: fire streaming off the body, a streak, after-images, arcs over the body and down to the floor
	local att = Instance.new("Attachment")
	att.Parent = root
	local stream = Common.emitter(
		att,
		FR.flame({
			Color = Common.seq(el.Secondary, el.Primary),
			Rate = 90 * math.max(lod, 0.5),
			Shape = Enum.ParticleEmitterShape.Box,
			EmissionDirection = Enum.NormalId.Back,
			SpreadAngle = Vector2.new(10, 10),
			Speed = NumberRange.new(4, 10),
			Size = Common.nseq({ { 0, 2 }, { 0.5, 1.6 }, { 1, 0.3 } }),
			Transparency = Common.nseq({ { 0, 0.1 }, { 0.6, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.18, 0.26),
			LightEmission = 0.45,
		})
	)
	local glow = Common.emitter(att, {
		Texture = Common.Tex.Glow,
		LockedToPart = true,
		Rate = 25,
		Color = Common.seq(el.Core, el.Secondary),
		Size = NumberSequence.new(6),
		Transparency = Common.nseq({ { 0, 0.6 }, { 1, 1 } }),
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
	streak.Transparency = Common.nseq({ { 0, 0.2 }, { 1, 1 } })
	streak.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.3 } })
	streak.Parent = root
	local light = if lod > 0.3 then Common.light(root, el.Light, 12, 1.4) else nil

	local t0 = os.clock()
	local nextArc, nextGhost, nextGround = 0, 0, 0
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
		if t >= nextArc then -- arcs crawling over the body
			nextArc = t + 0.03
			local a, b = limb(char), limb(char)
			if a and b then
				PK.crackle(a.Position + randomUnit() * 0.3, b.Position + randomUnit() * 0.3, el, 0.06, 0.06)
			end
		end
		if t >= nextGhost then
			nextGhost = t + 0.07
			afterImage(char, el)
		end
		if t >= nextGround then -- arcs to the floor, a scorched line along the path
			nextGround = t + 0.05
			local g = Ground.find(root.Position, Vector3.yAxis, 6)
			if g then
				Shock.burn(g.position, g.normal, 2.2, el, { cool = 0.6, life = 2.5 })
				if lod >= 0.5 and math.random() < 0.6 then
					PK.arc(root.Position, g.position + randomUnit() * Vector3.new(1.5, 0, 1.5), el, 0.3, 0.08)
				end
			end
		end
	end)
end

-- ===== the blast where it ends (the new behaviour, server EndSlam: SpellStep "slam") =====

function PlasmaDash.slam(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	local radius: number = data.radius or 9
	PK.blast(point + n * 0.6, n, el, {
		radius = radius,
		size = 1.15,
		mine = Kit.isMine(data.caster),
		second = true,
		shake = 0.45,
	})
	Shock.ring(point + n * 0.12, n, 1.5, radius, 0.28, { rim = el.Secondary })
	for _, v in ipairs(data.victims or {}) do
		local torso = Shock.torsoOf(v)
		if torso then
			PK.arc(point + n * 1.5, torso.Position, el, 0.35, 0.1)
		end
	end
end

-- ===== a struck body =====

function PlasmaDash.hit(point: Vector3, el, data)
	PK.body(data and data.victim, point, el)
end

return PlasmaDash
