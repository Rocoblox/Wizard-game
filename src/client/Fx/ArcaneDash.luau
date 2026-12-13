-- Arcane Dash look (Arcane + Dash, Source "Feet", pose "Dash"; Phase C 2026-12-10). Fighter reel section 2 (the
-- dash strike: a crescent shell in front, after-images, speed lines, ground dust) and 7 (the rush: arching ribbon
-- loops along the path and a straight blue-white lance streak on the ground).
--
-- Charge (Fx/Charge.luau OWN -> ArcaneDash.charge): a small rune flares under the feet, two thin rings tighten
--   round the ankles, streak sparks are pulled down into the feet, a cool glow pools on the floor.
-- Kick-off: a star at the feet, a white ground flash, thin shock rings with a dark twin, dust thrown back.
-- The streak: a thin crescent shell pops up in front of the body and smears back, thin rings arch round the body
--   one after another along the path (a tunnel of loops that fades from the start first), white-to-blue
--   after-images of the body getting thinner as they fade, a body trail, speed lines, and a straight lance of
--   light burnt along the ground that cools from the start of the path to its end. Anyone the body passes
--   flashes cyan.
-- Stop: a star, a crescent swiping forward, streak sparks, a cool dust cloud skidding on, a navy puff.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local ArcaneDash = {}

local WHITE = Arcane.WHITE

local function feetOf(root: BasePart): (Vector3, Vector3, any)
	local look = Ground.find(root.Position, Vector3.yAxis, 6)
	local p = if look then look.position else root.Position - Vector3.new(0, 3, 0)
	return p, if look then look.normal else Vector3.yAxis, look
end

-- ===== charge =====

function ArcaneDash.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el = Common.element(data.spell)
	local lod = Kit.budget.lod(root.Position, Kit.isMine(char))
	local feet, up = feetOf(root)
	local rune = Arcane.sigil(feet, up, 6, { el = el, color = el.Secondary, life = windUp + 0.2, spin = 3 })
	local holder, att = Common.anchor(CFrame.lookAt(feet + up * 0.15, feet + up * 2), windUp + 1)
	holder.Size = Vector3.new(3, 0.2, 3)
	local pull = Common.emitter(att, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.8 }, { 1, 1.6 } }),
		Color = Common.seq(el.Secondary, WHITE),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.08 }, { 1, 0.14 } }),
		Speed = NumberRange.new(-12, -8),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.16),
		Rate = math.floor(70 * lod),
	})
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	local pool = Common.emitter(att, {
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		Color = ColorSequence.new(el.Primary),
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		EmissionDirection = Enum.NormalId.Front,
		Speed = NumberRange.new(0.01),
		Size = NumberSequence.new(5),
		Transparency = Common.nseq({ { 0, 0.55 }, { 1, 0.85 } }),
		Lifetime = NumberRange.new(0.1, 0.14),
		Rate = 28,
	})
	-- two thin rings tightening round the ankles
	for i = 1, 2 do
		Arcane.ring(
			Mesh.up(feet + up * (0.1 + i * 0.25), up),
			2.6 - i * 0.3,
			0.7,
			windUp,
			if i == 1 then WHITE else el.Secondary,
			{
				thick = 1.5,
				alpha = 0.2,
				spin = (if i == 1 then 1 else -1) * 6,
			}
		)
	end
	Kit.starFlash(feet + up * 0.5, el.Secondary, 2, 2, { pop = false, streak = false })
	local done = false
	Kit.every(function(_dt, t)
		if done then
			return false
		end
		if root.Parent then
			local f = feetOf(root)
			holder.CFrame = CFrame.lookAt(f + up * 0.15, f + up * 2)
		end
		if t > windUp + 1 then
			done = true
			pull.Enabled = false
			pool.Enabled = false
			return false
		end
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			pull.Enabled = false
			pool.Enabled = false
			if rune then
				rune:stop()
			end
			if cancelled then
				Kit.sparks(
					feet + up * 0.3,
					10,
					{ el = el, speed = { 6, 14 }, gravity = 40, life = { 0.2, 0.4 }, lod = lod }
				)
				Common.sound("CastFizzle", feet)
			end
		end,
	}
end

-- ===== the dash =====

-- A copy of the body where it is now, white going blue, getting thinner as it fades.
local function afterImage(char: Model, el, life: number)
	local parts = {}
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Transparency < 0.9 and p.Size.Magnitude < 8 then
			local ghost = Common.part({
				Size = p.Size * 1.02,
				CFrame = p.CFrame,
				Color = WHITE,
				Transparency = 0.45,
			})
			table.insert(parts, { part = ghost, size = ghost.Size })
		end
	end
	Kit.every(function(_dt, t)
		local k = t / life
		if k >= 1 then
			for _, g in ipairs(parts) do
				g.part:Destroy()
			end
			return false
		end
		local c = WHITE:Lerp(el.Primary, math.min(k * 2, 1))
		for _, g in ipairs(parts) do
			g.part.Color = c
			g.part.Transparency = 0.45 + 0.55 * k
			g.part.Size = g.size * Vector3.new(1 - 0.6 * k, 1, 1 - 0.6 * k)
		end
		return true
	end)
end

function ArcaneDash.cast(data)
	local el, spell = Common.element(data.spell)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local dir: Vector3 = data.dir
	local budget = Kit.budget.new(root.Position, Kit.isMine(char))
	local lod = budget.lod
	local feet, up, look = feetOf(root)
	local start = feet

	-- the kick-off
	Kit.starFlash(feet + up * 0.8, el.Secondary, 6, 3)
	Common.disc(feet + up * 0.06, up, WHITE, 2, 6, 0.07, 0.1)
	Arcane.ring(Mesh.up(feet + up * 0.08, up), 0.6, 5, 0.26, WHITE, { name = "RingBand", thick = 0.5 })
	Arcane.ring(Mesh.up(feet + up * 0.08, up), 0.6, 4.2, 0.36, el.Dark, {
		name = "RingBand",
		thick = 0.7,
		alpha = 0.35,
		material = Enum.Material.SmoothPlastic,
	})
	local dust = if look then look.color:Lerp(Arcane.DUST, 0.6) else Arcane.DUST
	Kit.flipBurst(feet + up * 0.6, "DustBurst", 8, {
		Color = ColorSequence.new(dust),
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(35, 15),
		Speed = NumberRange.new(10, 18),
		Drag = 3,
		Size = Common.nseq({ { 0, 1.5 }, { 1, 5 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.12, 0.4 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.8, 1.2),
		LightInfluence = 0,
	}, { budget = budget }) -- (flipBurst at a Vector3 emits all round; the drag keeps it low)
	-- the crescent shell popping up in front of the body and smearing back
	do
		local p = root.Position + dir * 2.2
		local faceN = dir:Cross(Vector3.yAxis).Unit
		local cf = CFrame.fromMatrix(p, dir, Vector3.yAxis) -- Y up: lies flat, bulging forward
		local _ = faceN
		Kit.slash(cf * CFrame.Angles(0, -math.pi / 2, 0), {
			el = el,
			color = el.Secondary,
			size = 5,
			time = 0.2,
			hold = 0.2,
			sweep = 0,
			drift = dir * 40,
		})
		Kit.slash(cf * CFrame.Angles(0, -math.pi / 2, 0) * CFrame.Angles(0, 0, math.pi / 2), {
			el = el,
			color = WHITE,
			size = 4,
			time = 0.18,
			hold = 0.2,
			sweep = 0,
			drift = dir * 40,
			darkCopy = false,
		})
	end

	-- the body trail and speed lines
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 1.2, 0)
	a0.Parent = root
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -1.6, 0)
	a1.Parent = root
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.22
	trail.LightEmission = 1
	trail.Color = Common.seq(el.Core, el.Secondary, el.Primary)
	trail.Transparency = Common.nseq({ { 0, 0.25 }, { 1, 1 } })
	trail.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.2 } })
	trail.Parent = root
	local center = Instance.new("Attachment")
	center.Parent = root
	local lines = Common.emitter(center, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 3 }, { 1, 3 } }),
		Rate = 110 * lod,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.14 }, { 1, 0.03 } }),
		Speed = NumberRange.new(12, 22),
		Lifetime = NumberRange.new(0.1, 0.18),
		SpreadAngle = Vector2.new(20, 20),
		EmissionDirection = Enum.NormalId.Back,
		Shape = Enum.ParticleEmitterShape.Box,
	})
	local light: PointLight? = nil
	if budget:take("lights", 1) > 0 then
		light = Common.light(root, el.Light, 10, 1.6)
	end
	Common.sound("DashCast", root)

	local passed: { [Instance]: boolean } = {}
	local prev = root.Position
	local nextGhost, nextLoop = 0, 0
	local loops = 0
	local finished = false
	Kit.every(function(dt, t)
		if finished then
			return false
		end
		if not root.Parent then
			finished = true
			return false
		end
		local now = root.Position
		-- anyone the body passes flashes cyan (look only; the server decides the hit)
		for _, victim in ipairs(Targets.all()) do
			local vr = victim ~= char and not passed[victim] and Targets.root(victim)
			if vr then
				local ab = now - prev
				local ap = vr.Position - prev
				local k = if ab.Magnitude > 1e-3 then math.clamp(ap:Dot(ab) / ab:Dot(ab), 0, 1) else 0
				if (prev + ab * k - vr.Position).Magnitude <= spell.HitRadius then
					passed[victim] = true
					Kit.hitOverlay(victim, el.Secondary)
					Kit.starFlash(vr.Position, el.Secondary, 4, 2, { pop = false })
				end
			end
		end
		prev = now
		if t < spell.DashTime then
			nextGhost -= dt
			if nextGhost <= 0 then
				nextGhost = if lod >= 1 then 0.05 else 0.09
				afterImage(char, el, 0.28)
			end
			-- thin rings arching round the body along the path (the tunnel of loops)
			nextLoop -= dt
			if nextLoop <= 0 and lod >= 0.5 then
				nextLoop = 0.035
				loops += 1
				Arcane.ring(
					Mesh.up(now, dir, loops * 0.7),
					2.6,
					3.1,
					0.3,
					if loops % 2 == 0 then el.Secondary else WHITE,
					{
						thick = 2,
						alpha = 0.15,
					}
				)
			end
			return true
		end
		-- the stop
		finished = true
		lines.Enabled = false
		trail.Enabled = false
		if light then
			Common.tween(light, 0.2, { Brightness = 0 })
		end
		task.delay(0.4, function()
			for _, o in ipairs({ a0, a1, trail, center, light }) do
				if o then
					o:Destroy()
				end
			end
		end)
		local stopFeet, stopUp, stopLook = feetOf(root)
		Kit.starFlash(now + dir * 1.5, el.Secondary, 5, 2)
		local cf = CFrame.fromMatrix(now + dir * 1.8, dir, Vector3.yAxis)
		Kit.slash(cf * CFrame.Angles(0, -math.pi / 2, 0) * CFrame.Angles(0, 0, 0.3), {
			el = el,
			color = el.Secondary,
			size = 5.5,
			time = 0.22,
			hold = 0.1,
			sweep = 0.9,
		})
		Kit.sparks(now, 22, {
			el = el,
			color = el.Secondary,
			dir = dir,
			spread = 40,
			speed = { 35, 70 },
			life = { 0.15, 0.3 },
			gravity = 30,
			budget = budget,
		})
		local dust2 = if stopLook then stopLook.color:Lerp(Arcane.DUST, 0.6) else Arcane.DUST
		local _, datt = Common.anchor(CFrame.lookAt(stopFeet + stopUp * 0.6, stopFeet + stopUp * 0.6 + dir), 2)
		Kit.flipBurst(datt, "DustBurst", 8, {
			Color = ColorSequence.new(dust2),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(50, 20),
			Speed = NumberRange.new(8, 14),
			Drag = 3,
			Size = Common.nseq({ { 0, 1.5 }, { 1, 5 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.12, 0.4 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.9, 1.3),
			LightInfluence = 0,
		}, { budget = budget })
		Kit.flipBurst(
			datt,
			"SmokeRoll",
			2,
			Arcane.smoke(el.Dark, {
				Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
				Speed = NumberRange.new(1, 3),
				Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.6, 0.8),
			}),
			{ budget = budget }
		)
		-- the lance of light burnt along the ground, cooling from the start of the path to its end
		local flatEnd = Vector3.new(stopFeet.X, start.Y, stopFeet.Z)
		local along = flatEnd - start
		local len = along.Magnitude
		if len > 2 then
			local segs = if lod >= 1 then 8 else 4
			for i = 1, segs do
				local a = start + along * ((i - 1) / segs)
				local b = start + along * (i / segs)
				local ga = Ground.find((a + b) / 2, up, 4)
				local mid = if ga then ga.position + ga.normal * 0.05 else (a + b) / 2
				local seg = Common.part({
					Size = Vector3.new(0.35, 0.06, len / segs + 0.1),
					CFrame = CFrame.lookAt(mid, mid + along),
					Color = WHITE,
				})
				local glow = Common.part({
					Size = Vector3.new(1.2, 0.04, len / segs + 0.1),
					CFrame = CFrame.lookAt(mid, mid + along) * CFrame.new(0, -0.01, 0),
					Color = el.Secondary,
					Transparency = 0.55,
				})
				Common.tween(seg, 0.25, { Color = el.Secondary })
				task.delay(0.15 + i * 0.07, function()
					Common.tween(
						seg,
						0.35,
						{ Size = Vector3.new(0.02, 0.06, seg.Size.Z), Color = el.Dark, Transparency = 1 }
					)
					Common.tween(glow, 0.3, { Size = Vector3.new(0.05, 0.04, glow.Size.Z), Transparency = 1 })
				end)
				Common.cleanup(seg, 0.6 + i * 0.07)
				Common.cleanup(glow, 0.6 + i * 0.07)
			end
			Ground.scorch(start + along / 2, up, math.min(len * 0.5, 8), 3, 0.4)
		end
		return false
	end)
end

return ArcaneDash
