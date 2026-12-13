-- Comet look (Rare Technique, Bolt + Dash, cast in Arcane, Source "Feet", pose "Comet"; Phase E wave 2).
-- "You fly forward as a bolt and explode at the end" (Wizard Combo Spells §5 row 7). Server: Forms/Dash with
-- Comet (the flight hits nobody; Forms/Comet explodes where the body really ends up).
--
-- Charge (Charge.luau OWN -> Comet.charge): a deep crouch, both fists drawn back at the hips, head down; energy
--   gathers at the feet (rune, rings, sparks drawn into the ground) and a white-hot glow builds round the body.
-- Flight (Fx/Dash.luau Own -> Comet.cast): a star and a ring blown off the ground at the launch, dust and cracks;
--   the body is wrapped in a comet: a see-through cyan nose cone torn into long tongues streaming back (Blender
--   CometNose, kept faint so the body shows through), a white-hot core glow round the chest, a long tail (a thin
--   white trail and a wide blue one), streak lines, cyan embers and navy smoke streaming off, after-images, and
--   a scorched crack ploughed into the ground under the path, cooling to navy.
-- End (SpellStep "blast"): a 0.15 s world dim; the comet shell bursts forward into crystal splinters and a cone of
--   force; the arcane slam with a hex dome of force flattening out (star, ground flash, shock rings, gold ring,
--   crater, dark rocks, dust, crescents, embers); the bodies the server hit flash blue.

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local TechniqueFx = require(script.Parent.TechniqueFx)

local Comet = {}

local WHITE = Arcane.WHITE

local flights: { [Instance]: { stop: () -> () } } = {}

-- ===== charge =====

function Comet.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local base = TechniqueFx.groundCharge(data, windUp, { sigil = 6, cage = 2.8, rings = 2, height = 1.2 })
	if not base then
		return nil
	end
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local att = nil
	local glow = nil
	if root then
		att = Instance.new("Attachment")
		att.Parent = root
		glow = Common.emitter(att, { -- a white-hot glow building round the body
			Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
			LockedToPart = true,
			Rate = 16,
			Color = Common.seq(el.Secondary, el.Primary),
			Size = NumberSequence.new(3),
			Transparency = Common.nseq({ { 0, 0.85 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.12, 0.16),
		})
	end
	local done = false
	Kit.every(function(_dt, t)
		if done or not glow then
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		glow.Size = NumberSequence.new(3 + 3 * k)
		glow.Transparency = Common.nseq({ { 0, 0.85 - 0.3 * k }, { 1, 1 } })
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			done = true
			base.stop(cancelled)
			if att then
				att:Destroy()
			end
		end,
		position = base.position,
	}
end

-- ===== the flight =====

function Comet.cast(data)
	local el, spell = Common.element(data.spell)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local dir: Vector3 = data.dir
	local dashTime: number = spell.DashTime
	local budget = Kit.budget.new(root.Position, Kit.isMine(char))
	local lod = budget.lod
	local old = flights[char]
	if old then
		old.stop()
	end

	-- the launch
	local look0 = Ground.find(root.Position, Vector3.yAxis, 6)
	local feet = if look0 then look0.position else root.Position - Vector3.new(0, 3, 0)
	local up = if look0 then look0.normal else Vector3.yAxis
	Kit.starFlash(feet + up * 1, el.Secondary, 8, 3)
	Common.disc(feet + up * 0.06, up, WHITE, 2, 7, 0.08, 0.15)
	Arcane.ring(Mesh.up(feet + up * 0.08, up), 0.6, 6, 0.28, WHITE, { name = "RingBand", thick = 0.5 })
	Arcane.ring(Mesh.up(feet + up * 0.1, up), 0.5, 4.5, 0.34, Arcane.GOLD, { thick = 1.4, alpha = 0.2 })
	for i = 1, 4 do
		local a = (i / 4) * math.pi * 2 + math.random() * 0.6
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		TechniqueFx.crackLine(feet, feet + d * (2 + math.random() * 2), up, el, { width = 0.14, life = 1.2 })
	end
	local dust = if look0 then look0.color:Lerp(Arcane.DUST, 0.6) else Arcane.DUST
	Kit.flipBurst(feet + up * 0.6, "DustBurst", 8, {
		Color = ColorSequence.new(dust),
		Speed = NumberRange.new(8, 16),
		Drag = 3,
		Size = Common.nseq({ { 0, 1.5 }, { 1, 5 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.12, 0.4 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.8, 1.2),
	}, { budget = budget })
	Common.sound("DashCast", root)
	Common.sound("BoltCast", root)

	-- the comet round the body: a faint nose cone with tongues streaming back, a hot glow at the chest
	local nose = Arcane.neon("CometNose", el.Secondary, 0.7)
	local inner = Arcane.neon("CometNose", WHITE, 0.82)
	local tpl = nose and nose.Size
	local center = Instance.new("Attachment")
	center.Parent = root
	local glow = Common.emitter(center, {
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		LockedToPart = true,
		Rate = 24,
		Color = Common.seq(el.Secondary, el.Primary),
		Size = NumberSequence.new(5.5),
		Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.1, 0.14),
	})
	local lines = Common.emitter(center, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 3 }, { 1, 3 } }),
		Rate = 110 * lod,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.14 }, { 1, 0.03 } }),
		Speed = NumberRange.new(16, 28),
		Lifetime = NumberRange.new(0.1, 0.2),
		SpreadAngle = Vector2.new(15, 15),
		EmissionDirection = Enum.NormalId.Back,
		Shape = Enum.ParticleEmitterShape.Box,
	})
	local embers = Common.emitter(
		center,
		Arcane.embers(el, {
			Rate = 40 * lod,
			EmissionDirection = Enum.NormalId.Back,
			SpreadAngle = Vector2.new(25, 25),
			Speed = NumberRange.new(4, 10),
			Lifetime = NumberRange.new(0.4, 0.8),
			LockedToPart = false,
		})
	)
	local smoke = if lod >= 0.5
		then Common.emitter(
			center,
			Arcane.smoke(el.Dark, {
				Rate = 30,
				EmissionDirection = Enum.NormalId.Back,
				Speed = NumberRange.new(2, 5),
				Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
				Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.5, 0.8),
			})
		)
		else nil
	-- the tail: a thin white trail and a wide blue one off the body
	local trails = {}
	for _, spec in ipairs({
		{ 0.6, 0.18, Common.seq(el.Core, el.Secondary), 0 },
		{ 2.6, 0.35, Common.seq(el.Secondary, el.Primary, el.Dark), 0.45 },
	}) do
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, spec[1] / 2, 0)
		a0.Parent = root
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -spec[1] / 2, 0)
		a1.Parent = root
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Lifetime = spec[2]
		tr.FaceCamera = true
		tr.LightEmission = 1
		tr.Color = spec[3]
		tr.Transparency = Common.nseq({ { 0, spec[4] }, { 1, 1 } })
		tr.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0 } })
		tr.Parent = root
		table.insert(trails, { tr, a0, a1 })
	end

	local finished = false
	local prevFurrow = feet
	local nextGhost = 0
	local function stop()
		if finished then
			return
		end
		finished = true
		if flights[char] and flights[char].stop == stop then
			flights[char] = nil
		end
		glow.Enabled = false
		lines.Enabled = false
		embers.Enabled = false
		if smoke then
			smoke.Enabled = false
		end
		for _, tr in ipairs(trails) do
			tr[1].Enabled = false
		end
		task.delay(1, function()
			center:Destroy()
			for _, tr in ipairs(trails) do
				tr[1]:Destroy()
				tr[2]:Destroy()
				tr[3]:Destroy()
			end
		end)
		if nose then
			Kit.fade(nose, 0.12, { thin = "XZ" })
		end
		if inner then
			Kit.fade(inner, 0.12, { thin = "XZ" })
		end
	end
	flights[char] = { stop = stop }
	Kit.every(function(dt, t)
		if finished then
			return false
		end
		if not root.Parent or t > dashTime + 0.5 then
			stop()
			return false
		end
		local now = root.Position
		-- the comet shell round the body, nose a little ahead of the chest
		if nose and inner and tpl then
			local s = 3.4 / tpl.X -- about 3.4 studs across: wraps the chest and shoulders
			local pop = math.min(t / 0.05, 1)
			local cf = CFrame.lookAt(now + dir * 0.6, now + dir * 2) * CFrame.Angles(0, 0, t * 6)
			nose.Size = tpl * s * (0.7 + 0.3 * pop)
			nose.CFrame = cf * CFrame.new(0, 0, nose.Size.Z * 0.15)
			inner.Size = nose.Size * 0.82
			inner.CFrame = nose.CFrame
			nose.Transparency = 0.68 + 0.06 * math.sin(t * 40)
		end
		-- a scorched crack ploughed under the path
		local look = Ground.find(now, Vector3.yAxis, 7)
		if look and (look.position - prevFurrow).Magnitude > 2.5 and t < dashTime + 0.05 then
			TechniqueFx.crackLine(prevFurrow, look.position, look.normal, el, { width = 0.24, life = 1.3 })
			prevFurrow = look.position
		end
		-- after-images, sparser than a dash: it is one streak of light
		nextGhost -= dt
		if nextGhost <= 0 and t < dashTime and lod >= 0.5 then
			nextGhost = if lod >= 1 then 0.08 else 0.12
			for _, p in ipairs(char:GetDescendants()) do
				if
					p:IsA("BasePart")
					and p.Name ~= "HumanoidRootPart"
					and p.Transparency < 0.9
					and p.Size.Magnitude < 8
				then
					local ghost = Common.part({
						Size = p.Size * 1.02,
						CFrame = p.CFrame,
						Color = el.Secondary:Lerp(el.Primary, 0.4),
						Transparency = 0.6,
					})
					Kit.fade(ghost, 0.2, { thin = "XZ" })
				end
			end
		end
		return true
	end)
end

-- ===== the explosion =====

function Comet.blast(data)
	local el = Common.element(data.spell)
	local char: Model? = data.caster
	local f = char and flights[char]
	if f then
		f.stop()
	end
	local point: Vector3 = data.point
	local ground: Vector3 = data.ground or point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local dir: Vector3 = data.dir or Vector3.zAxis
	local r: number = data.radius or 10
	local budget = Kit.budget.new(point, Kit.isMine(char))
	Kit.stage({ from = point, hold = 0.15, worldOnly = true, tint = el.Light })
	-- the shell bursts forward: a cone of force and crystal splinters
	Mesh.play("PressureCone", {
		cf = Mesh.along(point + dir * 1.5, dir),
		scale = 1.3,
		grow = Vector3.new(2.4, 3, 2.4),
		time = 0.26,
		hold = 0.1,
		color = el.Secondary,
		alpha = { 0.35, 1 },
		dark = el.Dark,
	})
	Kit.starFlash(point + dir, WHITE, 12, 3)
	Arcane.shatter(
		point + dir,
		if budget.lod >= 1 then 9 else 5,
		el,
		{ dir = dir + normal * 0.4, spread = 0.9, speed = { 22, 44 } }
	)
	TechniqueFx.slam(ground, normal, r, el, {
		budget = budget,
		scale = 1.1,
		dome = true,
		victims = data.victims,
		shake = 0.7,
		sound = "SlamImpact",
	})
	Kit.groundMark("gouge", ground + dir * r * 0.3, normal, r * 0.8, { el = el, dir = dir })
	Common.sound("OrbImpact", point)
end

return Comet
