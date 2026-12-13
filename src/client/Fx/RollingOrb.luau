-- Rolling Orb look (Rare Technique, Orb + Dash, cast in Arcane, Source "Chest", pose "RollingOrb"; Phase E wave 2).
-- "You roll forward inside an orb, knocking players aside" (Wizard Combo Spells §5 row 22). Server: Forms/Dash (the
-- plain dash: everyone near the path is hit once and knocked aside); the body is moved like any dash.
--
-- Charge (Charge.luau OWN -> RollingOrb.charge): the wizard hunches, arms crossed over the chest; a white-hot knot
--   forms at the chest (Arcane charge), and three thin rings spin round the whole body, closing in: the orb's
--   frame being drawn round them.
-- Roll (Fx/Dash.luau Own -> RollingOrb.cast): a star at the chest and a ring kicked out over the floor; the orb
--   snaps round the body: the Blender "RollerShell" lattice globe (thin rods, studded equator band), a see-through
--   cyan copy over a fainter white one, ROLLING (turning about its axle at the speed it travels); a soft glow
--   inside, fading copies of the shell left behind (motion blur), sparks grinding off the contact point, a thin
--   glowing groove cut into the ground behind it, dust thrown out to both sides, thin crescents peeling off its
--   front; anyone it rolls into flashes blue (look only; the server decides the hit).
-- End: the orb bursts outward and thins away, crystal splinters, a star, thin shock rings, a navy puff.

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local TechniqueFx = require(script.Parent.TechniqueFx)

local RollingOrb = {}

local WHITE = Arcane.WHITE
local R = 3.3 -- studs: the orb's radius (the body fits inside)

local rolls: { [Instance]: { stop: () -> () } } = {}

local function chest(char: Model, _r: number): Vector3?
	local torso = char:FindFirstChild("UpperTorso") :: BasePart?
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if torso and root then
		return torso.Position + root.CFrame.LookVector * 0.9
	end
	return Common.castPoint(char, "RollingOrb")
end

function RollingOrb.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local base = Arcane.palmCharge(data, windUp, { size = 0.5, rings = 2, cage = 1.4, point = chest })
	if not base or not root then
		return base
	end
	-- the orb's frame drawn round the body, closing in
	local done = false
	local frame = Arcane.gyro({
		count = 3,
		colors = { WHITE, Common.element(data.spell).Secondary, Arcane.GOLD },
		radius = R * 1.5,
		alpha = 0.75,
		spin = 4,
		centre = function()
			return if done or not root.Parent then nil else root.Position
		end,
	})
	Kit.every(function(_dt, t)
		if done then
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		frame.radius = R * (1.5 - 0.45 * k)
		frame.alpha = 0.75 - 0.25 * k
		return t < windUp + 1.5
	end)
	return {
		position = base.position,
		stop = function(cancelled: boolean)
			done = true
			base.stop(cancelled)
			if cancelled then
				frame.stop()
			else
				frame.burst(R * 1.05, 0.08) -- snaps onto the orb
			end
		end,
	}
end

local function shell(name: string, color: Color3, alpha: number): MeshPart?
	local p = Arcane.neon(name, color, alpha)
	if p then
		local s = (2 * R) / p.Size.Y
		p.Size *= s
	end
	return p
end

function RollingOrb.cast(data)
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
	local old = rolls[char]
	if old then
		old.stop()
	end
	local side = Vector3.new(-dir.Z, 0, dir.X)

	-- the kick-off
	local look0 = Ground.find(root.Position, Vector3.yAxis, 6)
	local feet = if look0 then look0.position else root.Position - Vector3.new(0, 3, 0)
	local up0 = if look0 then look0.normal else Vector3.yAxis
	local c0 = chest(char, 0) or root.Position
	Kit.starFlash(c0, el.Secondary, 8, 3)
	Arcane.ring(Mesh.up(feet + up0 * 0.08, up0), 1, 7, 0.3, WHITE, { name = "RingBand", thick = 0.5 })
	task.delay(0.04, function()
		Arcane.ring(Mesh.up(feet + up0 * 0.1, up0), 1, 5.5, 0.32, el.Secondary, { thick = 2, alpha = 0.2 })
	end)
	local dust = if look0 then look0.color:Lerp(Arcane.DUST, 0.6) else Arcane.DUST
	Kit.flipBurst(feet + up0 * 0.6 - dir * 1.5, "DustBurst", 8, {
		Color = ColorSequence.new(dust),
		Speed = NumberRange.new(8, 15),
		Drag = 3,
		Size = Common.nseq({ { 0, 1.5 }, { 1, 5 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.12, 0.4 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.8, 1.2),
	}, { budget = budget })
	Common.sound("OrbCast", root)
	Common.sound("DashCast", root)

	-- the orb: a see-through cyan lattice over a fainter white one (no solid Neon, no pale glass ball)
	local outer = shell("RollerShell", el.Secondary, 0.6)
	local inner = shell("RollerShell", WHITE, 0.78)
	if inner then
		inner.Size *= 0.96
	end
	local fallbackRings = nil
	if not outer then -- no kit: a cage of spinning rings round the body
		fallbackRings = Arcane.gyro({
			count = 3,
			colors = { WHITE, el.Secondary, el.Secondary },
			radius = R,
			alpha = 0.4,
			spin = 9,
			centre = function()
				return if root.Parent then root.Position else nil
			end,
		})
	end
	local holder, att = Common.anchor(CFrame.new(root.Position), dashTime + 2)
	local glow = Common.emitter(att, {
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		LockedToPart = true,
		Rate = 14,
		Color = Common.seq(el.Secondary, el.Primary),
		Size = NumberSequence.new(R * 2.2),
		Transparency = Common.nseq({ { 0, 0.82 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.12, 0.16),
	})
	local motes = Common.emitter(att, {
		Texture = Common.Tex.Specs,
		Rate = 40 * lod,
		Color = Common.seq(WHITE, el.Secondary),
		Size = Common.nseq({ { 0, 0.25 }, { 1, 0 } }),
		Speed = NumberRange.new(2, 5),
		SpreadAngle = Vector2.new(180, 180),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.2, 0.4),
	})
	holder.Size = Vector3.one * R * 1.8
	local light = if lod > 0.3 then Common.light(holder, el.Light, 12, 1.1) else nil
	-- the contact point: sparks grinding off backwards, dust thrown out to both sides
	local _, contact = Common.anchor(CFrame.new(feet), dashTime + 2)
	local grind = Common.emitter(contact, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 3 }, { 1, 2 } }),
		Color = Common.seq(WHITE, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.14 }, { 1, 0.03 } }),
		Speed = NumberRange.new(20, 38),
		SpreadAngle = Vector2.new(30, 12),
		Acceleration = Vector3.new(0, -50, 0),
		Lifetime = NumberRange.new(0.12, 0.3),
		Rate = 110 * lod,
	})
	local plow = Common.emitter(contact, {
		Texture = Common.Tex.SmokeFlip or Common.Tex.Smoke,
		Color = ColorSequence.new(dust),
		LightEmission = 0,
		LightInfluence = 0,
		Speed = NumberRange.new(4, 9),
		SpreadAngle = Vector2.new(80, 15),
		Acceleration = Vector3.new(0, 1, 0),
		Size = Common.nseq({ { 0, 1.2 }, { 1, 3.5 } }),
		Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.5, 0.8),
		Rate = if lod >= 0.5 then 45 else 15,
	})

	local angle = 0
	local prev = root.Position
	local prevGroove = feet
	local passed: { [Instance]: boolean } = {}
	local nextBlur, nextBow = 0, 0
	local finished = false
	local function stop(burst: boolean)
		if finished then
			return
		end
		finished = true
		rolls[char] = nil
		glow.Enabled = false
		motes.Enabled = false
		grind.Enabled = false
		plow.Enabled = false
		if light then
			Kit.fade(light, 0.2)
		end
		if fallbackRings then
			fallbackRings.burst(R * 1.6, 0.2)
		end
		local at = holder.Position
		if burst then
			-- the orb bursts outward and thins away
			for _, p in ipairs({ outer, inner }) do
				if p and p.Parent then
					local s0 = p.Size
					local cf0 = p.CFrame
					local a0 = p.Transparency
					Kit.every(function(_dt, t)
						local k = t / 0.18
						if k >= 1 or not p.Parent then
							p:Destroy()
							return false
						end
						p.Size = s0 * (1 + 0.45 * (1 - (1 - k) ^ 3))
						p.CFrame = cf0
						p.Transparency = a0 + (1 - a0) * k
						return true
					end)
				end
			end
			Kit.starFlash(at, el.Secondary, 9, 3)
			Arcane.shatter(
				at,
				if lod >= 1 then 9 else 4,
				el,
				{ dir = dir + Vector3.yAxis * 0.4, spread = 1, speed = { 14, 30 } }
			)
			local g = Ground.find(at, Vector3.yAxis, 6)
			if g then
				Arcane.shockRings(g.position, g.normal, 6, el, 0.3)
			end
			Kit.flipBurst(
				att,
				"SmokeRoll",
				3,
				Arcane.smoke(el.Dark, {
					Size = Common.nseq({ { 0, 2 }, { 1, 4.5 } }),
					Speed = NumberRange.new(2, 5),
					Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.6, 0.9),
				}),
				{ budget = budget }
			)
			Common.sound("WallBreak", at)
		else
			if outer then
				outer:Destroy()
			end
			if inner then
				inner:Destroy()
			end
		end
	end
	rolls[char] = {
		stop = function()
			stop(false)
		end,
	}
	Kit.every(function(dt, t)
		if finished then
			return false
		end
		if not root.Parent then
			stop(false)
			return false
		end
		if t >= dashTime + 0.05 then
			stop(true)
			return false
		end
		local now = root.Position
		local moved = (now - prev):Dot(dir)
		angle += moved / R
		local centre = now + Vector3.new(0, 0.3, 0)
		local cf = CFrame.lookAt(centre, centre + dir) * CFrame.Angles(-angle, 0, 0)
		if outer then
			outer.CFrame = cf
		end
		if inner then
			inner.CFrame = cf * CFrame.Angles(0.4, 0, 0)
		end
		holder.CFrame = CFrame.new(centre)
		local look = Ground.find(now, Vector3.yAxis, 7)
		local f = if look then look.position else now - Vector3.new(0, 3, 0)
		local n = if look then look.normal else Vector3.yAxis
		contact.WorldCFrame = CFrame.lookAt(f + n * 0.2, f + n * 0.2 - dir + n * 0.35)
		-- a thin glowing groove cut behind it
		if (f - prevGroove).Magnitude > 2 then
			TechniqueFx.crackLine(prevGroove, f, n, el, { width = 0.18, life = 1.2 })
			prevGroove = f
		end
		-- motion blur: fading copies of the shell left behind
		nextBlur -= dt
		if nextBlur <= 0 and outer and lod >= 0.5 then
			nextBlur = 0.06
			local ghost = shell("RollerShell", el.Secondary, 0.82)
			if ghost then
				ghost.CFrame = cf
				Kit.fade(ghost, 0.2)
			end
		end
		-- thin crescents peeling off its front, low, to both sides
		nextBow -= dt
		if nextBow <= 0 and lod >= 0.5 then
			nextBow = 0.07
			local sgn = if math.random() < 0.5 then -1 else 1
			local p = f + n * 0.8 + dir * (R * 0.8) + side * sgn * R * 0.6
			Kit.slash(CFrame.lookAt(p, p + (side * sgn - dir * 0.5)) * CFrame.Angles(0, 0, math.rad(80)), {
				el = el,
				color = if math.random() < 0.5 then WHITE else el.Secondary,
				size = 2.4,
				time = 0.15,
				hold = 0.1,
				sweep = sgn * 0.6,
				drift = side * sgn * 16 - dir * 8,
			})
		end
		TechniqueFx.pathFlash(char, prev, now, spell.HitRadius, passed, el, dir, budget)
		prev = now
		return true
	end)
end

return RollingOrb
