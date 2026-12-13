-- Lightning Dash look (Lightning + Dash, Source "Feet", pose "LightningDash": a spring-loaded crouch, then flung
-- out low like a spearhead). Phase C rebuild (2026-12-10) to the reel bar (fighter_breakdown.md section 7, "rush +
-- ground tear": a huge spark spray, a gold arc shockwave behind, a coil tunnel of loops along the path, a lance
-- streak on the ground, a scorched tear with glowing veins that dies away from the start).
--
--   charge   current crawls over the feet: arcs feet -> floor and leg to leg, sparks spitting round the soles, a
--            jagged ring tightening on the floor under them, a gold glint at the feet just before the zip.
--   leave    frame one: a gold star and a 3D starburst at the feet, a jagged shock ring with a dark edge, the
--            electric splash, streak sparks flung back, a thin gold crescent shockwave behind, dust kicked back, a
--            Lichtenberg burn.
--   zip      the body flashes blue-white and goes half see-through, current arcs limb to limb and down to the
--            ground; a jagged channel snaps along behind it. Its light is small (bodies must not wash out).
--   arrive   a gold star, a starburst, a ring, sparks, a splash, a burn; a body on the path flashes storm-yellow.
--   path     the coil tunnel: a helix of current (CoilTunnel) wrapped round the whole path, white inside blue-white,
--            thinning out from the start end first; a straight blue-white lance streak on the ground along it; the
--            channel re-striking for 0.5 s in a glow sheath, with forks into the ground; Lichtenberg burns every few studs
--            glowing and cooling to dark, from the start end first (the tear dying away from the caster's start).
-- Dash.luau OWN_NAMES: cast(data). Charge.luau OWN: charge(data, windUp).

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Shock = require(script.Parent.Shock)

local LightningDash = {}

local WHITE = Color3.new(1, 1, 1)
local ARC = Shock.ARC
local DUST = Color3.fromRGB(150, 145, 138)

local function feetOf(pos: Vector3)
	local look = Ground.find(pos, Vector3.yAxis, 6)
	if look then
		return look.position, look.normal, look
	end
	return pos - Vector3.new(0, 3, 0), Vector3.yAxis, nil
end

local function footParts(char: Model): { BasePart }
	local out = {}
	for _, n in ipairs({ "RightFoot", "LeftFoot", "RightLowerLeg", "LeftLowerLeg", "Right Leg", "Left Leg" }) do
		local p = char:FindFirstChild(n)
		if p and p:IsA("BasePart") then
			table.insert(out, p)
		end
	end
	return out
end

-- ===== charge: current crawling over the feet =====

function LightningDash.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local lod = Kit.budget.lod(root.Position, Kit.isMine(char))
	local t0 = os.clock()
	local done = false
	local feet = footParts(char)
	local holder, att = Common.anchor(CFrame.new(root.Position), windUp + 2)
	holder.Size = Vector3.new(2.4, 0.2, 2.4)
	local spit = Common.emitter(holder, { -- sparks spitting round the soles
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.8 }, { 1, 1.6 } }),
		Color = Common.seq(WHITE, ARC, el.Primary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.12 }, { 1, 0 } }),
		Speed = NumberRange.new(5, 12),
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(60, 60),
		Acceleration = Vector3.new(0, -40, 0),
		Lifetime = NumberRange.new(0.15, 0.3),
		Rate = 0,
	})
	-- a jagged ring tightening on the floor under the feet
	local ring = Mesh.clone(if Mesh.has("JaggedRing") then "JaggedRing" else "RingThin", {
		Material = Enum.Material.Neon,
		Color = ARC,
		Transparency = 0.3,
	})
	local ringTpl = ring and ring.Size
	local light = if lod > 0.3 then Common.light(holder, ARC, 6, 0.2) else nil
	Common.sound("ZapCharge", root)
	local nextArc, glinted = 0, false
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		if not root.Parent then
			return
		end
		local t = os.clock() - t0
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local fp, fn = feetOf(root.Position)
		holder.CFrame = CFrame.lookAt(fp + fn * 0.15, fp + fn * 0.15 + root.CFrame.LookVector)
			* CFrame.Angles(-math.pi / 2, 0, 0)
		spit.Rate = (40 + 80 * k) * lod
		if ring and ringTpl then
			local r = 2.6 - 1.4 * k
			ring.Size = Vector3.new(ringTpl.X * r / 1.1, ringTpl.Y * 1.5, ringTpl.Z * r / 1.1)
			ring.CFrame = Mesh.up(fp + fn * 0.08, fn) * CFrame.Angles(0, t * 6, 0)
		end
		if light then
			light.Brightness = (0.3 + 0.7 * k) * (0.7 + math.random() * 0.6)
		end
		nextArc -= dt
		if nextArc <= 0 then
			nextArc = 0.04
			if #feet >= 2 then -- leg to leg
				local a, b = feet[math.random(#feet)], feet[math.random(#feet)]
				if a ~= b then
					Common.arc(a.Position, b.Position, WHITE, 0.05, 0.05, nil, 4)
				end
			end
			local f = feet[math.random(math.max(#feet, 1))]
			if f then -- foot down to the floor
				local q = fp + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 3
				Shock.fork(f.Position, q, 0.14, WHITE, 0, 0.05)
				Shock.fork(f.Position, q, 0.3, ARC, 0.55, 0.05)
			end
		end
		if not glinted and k >= 0.7 then
			glinted = true
			Kit.starFlash(fp + fn * 0.8, el.Primary, 2.5, 3, { pop = false })
		end
	end)
	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		conn:Disconnect()
		spit.Enabled = false
		if light then
			light.Enabled = false
		end
		if ring then
			ring:Destroy()
		end
		Common.cleanup(holder, 0.6)
		if cancelled then
			Kit.sparks(att, 8, { color = ARC, speed = { 5, 10 }, gravity = 40, lod = lod })
			Common.sound("CastFizzle", holder.Position)
		end
	end
	return handle
end

-- ===== the dash =====

-- a gold star, a starburst, a jagged ring with a dark edge, sparks and a splash at the feet (leave and arrive)
local function pop(pos: Vector3, normal: Vector3, el, sparkDir: Vector3, budget)
	local at = pos + normal * 1.2
	Kit.starFlash(at, el.Primary, 6, 3)
	Shock.spark(at, 2.8, 2)
	Shock.ring(pos + normal * 0.1, normal, 0.6, 5, 0.25, { dark = el.Dark })
	task.delay(0.035, function()
		Shock.splash(at, 4, budget)
	end)
	task.delay(0.05, function()
		Kit.sparks(at, 26, {
			el = el,
			dir = sparkDir,
			spread = 55,
			speed = { 35, 75 },
			life = { 0.15, 0.4 },
			gravity = 55,
			budget = budget,
		})
	end)
end

-- The coil tunnel wrapped round a straight run a -> b: a white helix inside a blue-white one, full size at once,
-- then THINNER (X/Y shrink) and fading, `delay` seconds after it appears.
local function coil(a: Vector3, b: Vector3, delay: number, life: number)
	local d = b - a
	local len = d.Magnitude
	if len < 2 or not Mesh.has("CoilTunnel") then
		return
	end
	local cf = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, 0, math.random() * math.pi * 2)
	local layers = {}
	for _, spec in ipairs({ { WHITE, 0.05, 1 }, { ARC, 0.55, 1.08 } }) do
		local p = Mesh.clone("CoilTunnel", { Material = Enum.Material.Neon, Color = spec[1], Transparency = spec[2] })
		if p then
			local tpl = p.Size
			local full = Vector3.new(tpl.X * 0.8 * spec[3], tpl.Y * 0.8 * spec[3], len)
			p.Size = full
			p.CFrame = cf
			table.insert(layers, { part = p, full = full, a0 = spec[2] })
		end
	end
	local t0 = os.clock()
	Shock.animate(function(now: number)
		local t = now - t0
		if t >= delay + life then
			for _, l in ipairs(layers) do
				l.part:Destroy()
			end
			return false
		end
		if t > delay then
			local k = (t - delay) / life
			local thin = math.max(1 - k * k, 0.05)
			for _, l in ipairs(layers) do
				-- the loops get thinner by closing in round the path (a coil can't thin its wire alone)
				l.part.Size = Vector3.new(l.full.X * (0.6 + 0.4 * thin), l.full.Y * (0.6 + 0.4 * thin), l.full.Z)
				l.part.Transparency = l.a0 + (1 - l.a0) * k ^ 1.5
			end
		end
		return true
	end)
end

function LightningDash.cast(data)
	local el, spell = Common.element(data.spell)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local dir: Vector3 = data.dir
	local dashTime: number = spell.DashTime
	local startPos = root.Position
	local mine = Kit.isMine(char)
	local budget = Kit.budget.new(startPos, mine)

	-- 1. leaving: star, starburst, ring, sparks flung back, a gold crescent shockwave, dust, a burn
	local feet, normal = feetOf(startPos)
	pop(feet, normal, el, -dir + normal * 0.4, budget)
	local side = dir:Cross(normal)
	side = if side.Magnitude > 1e-3 then side.Unit else Vector3.xAxis
	-- the crescent stands across the path behind the body, bulging back toward the start
	Kit.slash(CFrame.fromMatrix(feet + normal * 2 - dir * 0.5, side, -dir:Cross(side), dir), {
		el = el,
		size = 6,
		time = 0.2,
		hold = 0.15,
		sweep = 0.5,
		drift = -dir * 6,
	})
	Shock.burn(feet, normal, 3.5, el, { cool = 0.8 })
	Kit.flipBurst(feet + normal * 0.6, "DustBurst", 6, {
		Color = ColorSequence.new(DUST),
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(40, 15),
		Speed = NumberRange.new(8, 16),
		Drag = 3,
		Size = Common.nseq({ { 0, 1.5 }, { 1, 4.5 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.12, 0.45 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.8, 1.2),
		LightInfluence = 0,
		LightEmission = 0,
	}, { budget = budget })
	Common.sound("ZapStrike", root)
	Common.sound("DashCast", root)
	Common.shake(0.25, 0.14, startPos, 35)

	-- 2. the body turns to current: a blue-white flash over it, half see-through, crackling
	local glow = Instance.new("Highlight")
	glow.FillColor = ARC
	glow.OutlineColor = WHITE
	glow.FillTransparency = 0.35
	glow.OutlineTransparency = 0
	glow.DepthMode = Enum.HighlightDepthMode.Occluded
	glow.Adornee = char
	glow.Parent = char
	local parts = {}
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
			table.insert(parts, p)
			p.LocalTransparencyModifier = 0.5
		end
	end
	local light = if budget.lod > 0.3 then Common.light(root, ARC, 9, 1.2) else nil
	local center = Instance.new("Attachment")
	center.Parent = root
	local shed = Common.emitter(center, { -- sparks shed off the body
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.8 }, { 1, 1.6 } }),
		Color = Common.seq(WHITE, ARC, el.Primary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.18 }, { 1, 0 } }),
		Speed = NumberRange.new(6, 16),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -35, 0),
		Drag = 3,
		Lifetime = NumberRange.new(0.15, 0.4),
		Shape = Enum.ParticleEmitterShape.Box,
		Rate = 120 * budget.lod,
	})

	local path = { startPos }
	local t0 = os.clock()
	local nextArc = 0
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		if not root.Parent then
			conn:Disconnect()
			return
		end
		local p = root.Position
		if (p - path[#path]).Magnitude > 3 then
			-- the channel snaps along behind the body as it goes and STAYS glowing (playtest: it was 1-2 frames)
			Shock.channel(path[#path], p, { width = 0.6, time = 0.15, sheath = 1.3, afterglow = 0.6, seg = 3 })
			table.insert(path, p)
		end
		nextArc -= dt
		if nextArc <= 0 then
			nextArc = 0.03
			local a = parts[math.random(math.max(#parts, 1))]
			local b = parts[math.random(math.max(#parts, 1))]
			if a and b and a ~= b then
				Common.arc(a.Position, b.Position, WHITE, 0.06, 0.05, nil, 4)
			end
			local g = feetOf(p)
			Shock.fork(p, g + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 3, 0.16, ARC, 0.2, 0.06)
			if light then
				light.Brightness = 0.8 + math.random() * 0.8
			end
		end
		if os.clock() - t0 >= dashTime + 0.06 then
			conn:Disconnect()
			shed.Enabled = false
			local endPos = root.Position
			if (endPos - path[#path]).Magnitude > 0.5 then
				table.insert(path, endPos)
			end
			-- body back to normal
			Common.tween(glow, 0.25, { FillTransparency = 1, OutlineTransparency = 1 })
			task.delay(0.12, function()
				for _, part in ipairs(parts) do
					if part.Parent then
						part.LocalTransparencyModifier = 0
					end
				end
			end)
			if light then
				Common.tween(light, 0.3, { Brightness = 0 })
			end
			task.delay(0.4, function()
				glow:Destroy()
				if light then
					light:Destroy()
				end
				center:Destroy()
			end)

			-- 3. arriving: star, starburst, ring, sparks, splash, a burn, a short floor light
			local efeet, enormal = feetOf(endPos)
			pop(efeet, enormal, el, dir + enormal * 0.4, budget)
			Shock.burn(efeet, enormal, 3, el, { cool = 0.8 })
			Kit.floorLight(efeet, el.Light, 11, 1.6, 0.4, { budget = budget })
			Common.sound("ZapCharge", endPos)
			Common.shake(0.2, 0.12, endPos, 30)
			-- a body on the path flashes storm-yellow (the server decides the hit; this is only the look)
			local mid = (startPos + endPos) / 2
			local half = (endPos - startPos).Magnitude / 2 + spell.HitRadius
			for _, v in ipairs(Shock.near(mid, half, char)) do
				local vr = v.model:FindFirstChild("HumanoidRootPart") :: BasePart?
				if vr then
					local rel = vr.Position - startPos
					local along = math.clamp(rel:Dot(dir), 0, (endPos - startPos).Magnitude)
					if (startPos + dir * along - vr.Position).Magnitude <= spell.HitRadius + 1 then
						Shock.hit(v.model, el, { time = 0.45 })
					end
				end
			end

			-- 4. the path: the coil tunnel, a lance streak on the ground, the channel re-striking, burns
			local first, last = path[1], path[#path]
			coil(first, last, 0.05, 0.35)
			local g0, gn0 = feetOf(first)
			local g1 = feetOf(last)
			Shock.chain(g0 + gn0 * 0.15, g1 + gn0 * 0.15, 0.3, 0.3, { seg = 6, jit = 0.05, flat = true })
			-- the whole path re-strikes for half a second inside a bright glow sheath, then an afterglow
			Shock.channel(first, last, { width = 0.8, time = 0.5, sheath = 1.6, afterglow = 0.4, seg = 5, jit = 0.1 })
			for k = 0, 2 do -- forks from the path down into the ground
				task.delay(k * 0.12, function()
					for _ = 1, math.max(1, math.floor(3 * budget.lod)) do
						local at = first:Lerp(last, math.random())
						local gg = feetOf(at)
						local off = side * (math.random() * 2 - 1) * 3
						Shock.fork(at, gg + off, 0.25, WHITE, 0.1, 0.15)
					end
				end)
			end
			-- burns along the path, glowing and cooling from the start end first
			local total = (last - first).Magnitude
			local n = math.clamp(math.floor(total / 6), 1, 6)
			for i = 1, n do
				local bp = first:Lerp(last, i / (n + 1))
				Shock.burn(bp, Vector3.yAxis, 3, el, { cool = 1 + i * 0.15, life = 3.5 + i * 0.2 })
			end
		end
	end)
end

return LightningDash
