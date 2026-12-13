-- Ram look (Rare Technique, Slam + Dash, cast in Arcane, Source "Feet", pose "Ram"; Phase E wave 2).
-- "Charge forward and slam at the end" (Wizard Combo Spells §5 row 13). Server: Forms/Dash with EndSlam (the run
-- shoves anyone in the way aside; TechniqueKit.endSlam slams where it stops).
--
-- Charge (Charge.luau OWN -> Ram.charge): the wizard drops into a sprinter's crouch, shoulder forward; a small rune
--   under the feet, rings tightening round the legs, sparks drawn in; in front of the shoulder a curved shield of
--   hex plates starts to form, faint.
-- The charge run (Fx/Dash.luau Own -> Ram.cast): a star and a burst of dust and cracks at the kick-off; the hex
--   shield snaps solid in front of the body (Blender HexDome turned forward, white-hot rim, cyan plates) with a
--   bow wave of thin crescents peeling off it; the ground is ploughed behind the body (a glowing furrow cooling to
--   navy, dust thrown out to both sides), speed lines, after-images; anyone run into flashes blue with a star.
-- End slam (SpellStep "slam"): the body plants; the shield bursts forward as a cone of force (PressureCone) and
--   shatters into splinters, a gouge is torn into the ground ahead, then the arcane slam (star, flash, shock
--   rings, gold ring, crescents, rocks, dust); the bodies the server hit flash blue.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local TechniqueFx = require(script.Parent.TechniqueFx)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local Ram = {}

local WHITE = Arcane.WHITE

local runs: { [Instance]: { stop: () -> () } } = {}

function Ram.charge(data, windUp: number)
	return TechniqueFx.groundCharge(data, windUp, { sigil = 5, cage = 2.6, rings = 2, height = 0.5 })
end

-- a curved shield of hex plates in front of the body (HexDome turned so its dome bulges forward)
local function shield(el)
	local plates = Arcane.neon("HexDome", el.Secondary, 0.25)
	local rim = Arcane.neon("HexDome", WHITE, 0.55)
	return plates, rim
end

function Ram.cast(data)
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
	local old = runs[char]
	if old then
		old.stop()
	end

	-- the kick-off
	local look0 = Ground.find(root.Position, Vector3.yAxis, 6)
	local feet = if look0 then look0.position else root.Position - Vector3.new(0, 3, 0)
	local up = if look0 then look0.normal else Vector3.yAxis
	Kit.starFlash(feet + up * 0.8, el.Secondary, 7, 3)
	Common.disc(feet + up * 0.06, up, WHITE, 2, 6, 0.07, 0.1)
	Arcane.ring(Mesh.up(feet + up * 0.08, up), 0.6, 5, 0.26, WHITE, { name = "RingBand", thick = 0.5 })
	for i = 1, 3 do
		local side = Vector3.new(-dir.Z, 0, dir.X) * (i - 2) * 0.8
		TechniqueFx.crackLine(feet, feet - dir * (2 + math.random() * 2) + side, up, el, { width = 0.14, life = 1.1 })
	end
	local dust = if look0 then look0.color:Lerp(Arcane.DUST, 0.6) else Arcane.DUST
	Kit.flipBurst(feet + up * 0.6 - dir, "DustBurst", 8, {
		Color = ColorSequence.new(dust),
		Speed = NumberRange.new(8, 16),
		Drag = 3,
		Size = Common.nseq({ { 0, 1.5 }, { 1, 5 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.12, 0.4 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.8, 1.2),
	}, { budget = budget })
	Common.sound("DashCast", root)

	-- the shield in front of the body
	local plates, rim = shield(el)
	local tpl = plates and plates.Size
	-- the plough: a dust emitter at the feet throwing dirt out to both sides, speed lines on the body
	local _, plowAtt = Common.anchor(CFrame.new(feet), dashTime + 1.5)
	local plow = Common.emitter(plowAtt, {
		Texture = Common.Tex.SmokeFlip or Common.Tex.Smoke,
		Color = ColorSequence.new(dust),
		LightEmission = 0,
		LightInfluence = 0,
		Speed = NumberRange.new(5, 10),
		SpreadAngle = Vector2.new(70, 20),
		Acceleration = Vector3.new(0, 1, 0),
		Size = Common.nseq({ { 0, 1.2 }, { 1, 3.5 } }),
		Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.5, 0.8),
		Rate = if lod >= 0.5 then 60 else 20,
	})
	local center = Instance.new("Attachment")
	center.Parent = root
	local lines = Common.emitter(center, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 3 }, { 1, 3 } }),
		Rate = 100 * lod,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.14 }, { 1, 0.03 } }),
		Speed = NumberRange.new(14, 24),
		Lifetime = NumberRange.new(0.1, 0.18),
		SpreadAngle = Vector2.new(20, 20),
		EmissionDirection = Enum.NormalId.Back,
		Shape = Enum.ParticleEmitterShape.Box,
	})
	local passed: { [Instance]: boolean } = {}
	local prevFurrow = feet
	local prev = root.Position
	local nextGhost, nextBow = 0, 0
	local finished = false
	local function stop()
		if finished then
			return
		end
		finished = true
		if runs[char] and runs[char].stop == stop then
			runs[char] = nil
		end
		plow.Enabled = false
		lines.Enabled = false
		task.delay(0.3, function()
			center:Destroy()
		end)
		if plates then
			plates:Destroy()
		end
		if rim then
			rim:Destroy()
		end
	end
	runs[char] = { stop = stop }
	Kit.every(function(dt, t)
		if finished then
			return false
		end
		if not root.Parent or t > dashTime + 0.6 then
			stop()
			return false
		end
		local now = root.Position
		local look = Ground.find(now, Vector3.yAxis, 6)
		local f = if look then look.position else now - Vector3.new(0, 3, 0)
		local n = if look then look.normal else Vector3.yAxis
		-- the shield, bulging forward in front of the shoulder
		if plates and rim and tpl then
			local s = 2.6 / (tpl.X / 2)
			local pop = math.min(t / 0.05, 1)
			local cf = CFrame.lookAt(now + dir * 2, now + dir * 3) * CFrame.Angles(-math.pi / 2, 0, 0)
			plates.Size = Vector3.new(tpl.X * s, tpl.Y * s * 0.55, tpl.Z * s) * (0.6 + 0.4 * pop)
			plates.CFrame = cf
			rim.Size = plates.Size * 1.02
			rim.CFrame = cf
			plates.Transparency = 0.25 + 0.1 * math.sin(t * 40)
		end
		-- a bow wave: thin crescents peeling off the shield to both sides
		nextBow -= dt
		if nextBow <= 0 and t < dashTime and lod >= 0.5 then
			nextBow = 0.06
			local sgn = if math.random() < 0.5 then -1 else 1
			local side = Vector3.new(-dir.Z, 0, dir.X) * sgn
			local p = now + dir * 2.2 + side * 1.2
			Kit.slash(CFrame.lookAt(p, p + (side - dir * 0.6)) * CFrame.Angles(0, 0, math.rad(80)), {
				el = el,
				color = if math.random() < 0.5 then WHITE else el.Secondary,
				size = 2.6,
				time = 0.16,
				hold = 0.1,
				sweep = sgn * 0.6,
				drift = side * 18 - dir * 10,
			})
		end
		-- the furrow ploughed behind the body
		plowAtt.WorldCFrame = CFrame.lookAt(f + n * 0.3, f + n * 0.3 - dir + n * 0.4)
		if (f - prevFurrow).Magnitude > 2 and t < dashTime + 0.05 then
			TechniqueFx.crackLine(prevFurrow, f, n, el, { width = 0.3, life = 1.4 })
			prevFurrow = f
		end
		-- after-images
		nextGhost -= dt
		if nextGhost <= 0 and t < dashTime and lod >= 0.5 then
			nextGhost = if lod >= 1 then 0.06 else 0.1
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
						Color = WHITE:Lerp(el.Secondary, 0.5),
						Transparency = 0.5,
					})
					Kit.fade(ghost, 0.22, { thin = "XZ" })
				end
			end
		end
		-- anyone the shield runs into (look only; the server decides the shove)
		for _, victim in ipairs(Targets.all()) do
			local vr = victim ~= char and not passed[victim] and Targets.root(victim)
			if vr then
				local ab = now - prev
				local ap = vr.Position - prev
				local k = if ab.Magnitude > 1e-3 then math.clamp(ap:Dot(ab) / ab:Dot(ab), 0, 1) else 0
				if (prev + ab * k - vr.Position).Magnitude <= spell.HitRadius then
					passed[victim] = true
					Kit.hitOverlay(victim, TechniqueFx.overlay(el))
					Kit.starFlash(vr.Position, el.Secondary, 5, 2, { pop = false })
					Kit.sparks(vr.Position, 12, { el = el, dir = dir, spread = 50, budget = budget })
				end
			end
		end
		prev = now
		return true
	end)
end

function Ram.slam(data)
	local el = Common.element(data.spell)
	local char: Model? = data.caster
	local run = char and runs[char]
	if run then
		run.stop()
	end
	local center: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local dir: Vector3 = data.dir
	local r: number = data.radius
	local budget = Kit.budget.new(center, Kit.isMine(char))
	local ahead = center + dir * 2 + normal * 1.5

	-- the shield bursts forward as a cone of force and shatters
	Mesh.play("PressureCone", {
		cf = Mesh.along(ahead, dir), -- tip forward (the mesh's +Y)
		scale = 1.4,
		grow = Vector3.new(2.6, 3.2, 2.6),
		time = 0.28,
		hold = 0.1,
		color = el.Secondary,
		alpha = { 0.3, 1 },
		dark = el.Dark,
	})
	Kit.starFlash(ahead, WHITE, 10, 3)
	Arcane.shatter(ahead, if budget.lod >= 1 then 8 else 4, el, { dir = dir, spread = 0.7, speed = { 22, 42 } })
	Kit.groundMark("gouge", center + dir * r * 0.35, normal, r * 0.9, { el = el, dir = dir })
	Kit.stage({ from = center, hold = 0.12, worldOnly = true, tint = el.Light })
	TechniqueFx.slam(center + dir * 1.5, normal, r, el, {
		budget = budget,
		scale = 1.05,
		victims = data.victims,
		shake = 0.65,
	})
end

return Ram
