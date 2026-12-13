-- Arcane Wall look (Arcane + Wall, Source "Ground", pose "Wall"; Phase C 2026-12-10). A barrier of crystalline
-- arcane light: a hex lattice of thin white-cyan lines in a faint glassy face, framed by white-hot edges, with a
-- row of crystals along its foot. The solid wall, its advance (W-039), damage and crash hit are the server's
-- (Forms/Wall.luau); this only draws them. WallMove carries the parts (advance, rearing wave, fall).
--
-- Charge (Fx/Charge.luau OWN -> ArcaneWall.charge): a rune line draws itself across the floor where the wall
--   will rise, small stars running along it, energy pulled down into the line, the hands glowing.
-- Rise: three stars along the line, the ground splits with glowing cracks, and the wall surges up full height in
--   0.18 s (white-hot top edge leading), crystals bursting up along its foot under a flash, motes and small 4-point
--   glints rising over its face, a slow hum of the lattice.
-- Crash (server "WallCrash"): it rears, topples forward and slams flat; a star along the landing line, the lattice
--   and the crystals shatter into crystal shards flying up and out, thin shock rings, the ground cracks, cool dust
--   and a navy puff, anyone under it flashing cyan, embers drifting off.

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local WallMove = require(script.Parent.WallMove)

local ArcaneWall = {}

local WHITE = Arcane.WHITE

-- ===== charge: the rune line on the floor =====

function ArcaneWall.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el, spell = Common.element(data.spell)
	local lv = root.CFrame.LookVector
	local fwd = Vector3.new(lv.X, 0, lv.Z)
	fwd = if fwd.Magnitude > 1e-3 then fwd.Unit else Vector3.zAxis
	local at = root.Position + fwd * spell.Distance
	local look = Ground.find(at, Vector3.yAxis, 8)
	local base = if look then look.position else at - Vector3.new(0, 3, 0)
	local cf = CFrame.lookAt(base + Vector3.new(0, 0.06, 0), base + Vector3.new(0, 0.06, 0) + fwd)
	local w = spell.Width
	-- the line traces itself from the middle out to both ends
	local line = Common.part({ Size = Vector3.new(0.05, 0.06, 0.12), CFrame = cf, Color = WHITE })
	local glow =
		Common.part({ Size = Vector3.new(0.05, 0.04, 0.6), CFrame = cf, Color = el.Secondary, Transparency = 0.5 })
	local holder, att = Common.anchor(cf, windUp + 1)
	local pull = Common.emitter(att, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.6 }, { 1, 1.6 } }),
		Color = Common.seq(el.Secondary, WHITE),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.08 }, { 1, 0.14 } }),
		Speed = NumberRange.new(-9, -6),
		Shape = Enum.ParticleEmitterShape.Box,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.2),
		Rate = 60,
	})
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	holder.Size = Vector3.new(w, 3, 1.5)
	holder.CFrame = cf * CFrame.new(0, 1.5, 0)
	local done = false
	local nextStar = 0
	Kit.every(function(dt, t)
		if done then
			return false
		end
		local k = math.clamp(t / math.max(windUp * 0.7, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		line.Size = Vector3.new(math.max(w * e, 0.05), 0.06, 0.12)
		glow.Size = Vector3.new(math.max(w * e, 0.05), 0.04, 0.6 + 0.4 * math.sin(t * 25))
		nextStar -= dt
		if nextStar <= 0 then
			nextStar = 0.06
			local x = (if math.random() < 0.5 then -1 else 1) * w * e * 0.5
			Kit.starFlash((cf * CFrame.new(x, 0.2, 0)).Position, el.Secondary, 1.6, 2, { pop = false, streak = false })
		end
		if t > windUp + 1 then
			done = true
		end
		return true
	end)
	local function clear()
		done = true
		pull.Enabled = false
		Common.tween(line, 0.15, { Transparency = 1 })
		Common.tween(glow, 0.15, { Transparency = 1 })
		Common.cleanup(line, 0.2)
		Common.cleanup(glow, 0.2)
	end
	task.delay(windUp + 1.2, clear)
	return {
		stop = function(cancelled: boolean)
			if done then
				return
			end
			clear()
			if cancelled then
				Common.sound("CastFizzle", base)
			end
		end,
	}
end

-- ===== the wall =====

function ArcaneWall.up(data)
	local el = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local duration: number = data.duration
	local budget = Kit.budget.new(cf.Position, Kit.isMine(data.caster))
	local lod = budget.lod
	local m = WallMove.new(data)
	local w, h, t = size.X, size.Y, size.Z
	local bottom = cf * CFrame.new(0, -h / 2, 0)
	local life = duration + 4
	local state = { mover = m }

	-- the rise: three stars along the line, glowing cracks, the burning line on the ground
	for _, x in ipairs({ -w * 0.33, 0, w * 0.33 }) do
		Kit.starFlash((bottom * CFrame.new(x, 0.6, 0)).Position, el.Secondary, 5, 3, { pop = x == 0 })
	end
	for _, x in ipairs({ -w * 0.25, w * 0.25 }) do
		local p = (bottom * CFrame.new(x, 0, 0)).Position
		local look = Ground.find(p, Vector3.yAxis, 4)
		if look then
			Ground.crack(
				look.position,
				look.normal,
				w * 0.5,
				{ glow = el.Primary, glowCore = WHITE, glowTime = 0.9, life = duration }
			)
		end
	end
	local line = Common.part({ Size = Vector3.new(w, 0.12, 0.35), CFrame = bottom, Color = el.Core })
	m.add(line, true)
	Common.cleanup(line, life)

	-- the wall: a faint glassy face (SmoothPlastic, not ForceField: that hides particles behind it), the hex
	-- lattice, white-hot edges
	local face = Common.part({
		Size = Vector3.new(w, 0.1, t),
		CFrame = bottom,
		Color = el.Primary,
		Material = Enum.Material.SmoothPlastic,
		Transparency = 0.82,
	})
	local inner = Common.part({ -- (SmoothPlastic: a Neon fill made the whole wall bloom white in the first test)
		Size = Vector3.new(w * 0.98, 0.1, t * 0.25),
		CFrame = bottom,
		Color = el.Secondary,
		Material = Enum.Material.SmoothPlastic,
		Transparency = 0.92,
	})
	-- the crystal slab (Blender "CrystalPanel": faceted faces, a jagged crystal top edge, crystals at its foot); with
	-- it the plain face only tints the inside
	-- (test 2026-12-10: the wall read as a flat glowing white panel; now a see-through crystal: the lit, flat-shaded
	-- slab shows its facets, the lattice is a faint cyan line work, only the edges are white-hot)
	local slab = Mesh.clone("CrystalPanel", {
		Material = Enum.Material.SmoothPlastic,
		Color = el.Primary:Lerp(el.Secondary, 0.45),
		Transparency = 0.62,
		Reflectance = 0.25,
		CFrame = bottom,
	})
	if slab then
		face.Transparency = 0.93
	end
	local HEX_A = 0.78 -- the lattice: faint, so the bodies behind stay visible
	local hex = Arcane.neon("HexPanel", el.Secondary, HEX_A)
	local hexWhite = if lod >= 0.5 then Arcane.neon("HexPanel", WHITE, 1) else nil -- only flares on the crash
	local edges = {}
	for _, spec in ipairs({
		{ CFrame.new(-w / 2, 0, 0), Vector3.new(0.12, 1, t * 0.6) },
		{ CFrame.new(w / 2, 0, 0), Vector3.new(0.12, 1, t * 0.6) },
		{ CFrame.new(0, 0, 0), Vector3.new(w + 0.12, 0.12, t * 0.6) },
	}) do
		local e = Common.part({ Size = spec[2], CFrame = bottom * spec[1], Color = WHITE })
		table.insert(edges, { part = e, offset = spec[1], size = spec[2] })
	end
	-- crystals along its foot, leaning out of the wall both ways
	local crystals = {}
	local nC = if lod >= 1 then 9 elseif lod >= 0.5 then 6 else 3
	for i = 1, nC do
		local c =
			Arcane.neon("CrystalShardC", if i % 3 == 0 then WHITE else el.Secondary, if i % 3 == 0 then 0 else 0.15)
		if c then
			local x = ((i - 0.5) / nC - 0.5) * w * 0.95
			local side = if i % 2 == 0 then 1 else -1
			local s = 0.7 + math.random() * 0.7
			c.Size *= s
			table.insert(crystals, {
				part = c,
				off = CFrame.new(x, 0, 0)
					* CFrame.Angles(side * (0.35 + math.random() * 0.3), math.random() * 6, (math.random() - 0.5) * 0.5)
					* CFrame.new(0, c.Size.Y * 0.3, 0),
			})
		end
	end
	local all = { face, inner }
	for _, p in ipairs({ hex, hexWhite, slab }) do
		if p then
			table.insert(all, p)
		end
	end
	for _, e in ipairs(edges) do
		table.insert(all, e.part)
	end
	for _, c in ipairs(crystals) do
		table.insert(all, c.part)
	end
	for _, p in ipairs(all) do
		Common.cleanup(p, life)
	end
	local function setHeight(k: number)
		local hh = math.max(h * k, 0.1)
		bottom = m.vis() * CFrame.new(0, -h / 2, 0)
		local mid = bottom * CFrame.new(0, hh / 2, 0)
		face.Size = Vector3.new(w, hh, t)
		face.CFrame = mid
		inner.Size = Vector3.new(w * 0.98, hh, t * 0.25)
		inner.CFrame = mid
		if slab then -- its jagged top rises a little above the wall's height
			slab.Size = Vector3.new(w, hh * 1.1, t * 1.6)
			slab.CFrame = bottom * CFrame.new(0, hh * 0.55, 0)
		end
		if hex then
			hex.Size = Vector3.new(w * 0.97, hh * 0.97, math.max(t * 0.3, 0.12))
			hex.CFrame = mid
		end
		if hexWhite then
			hexWhite.Size = Vector3.new(w * 0.97, hh * 0.97, math.max(t * 0.15, 0.08))
			hexWhite.CFrame = mid
		end
		for i, e in ipairs(edges) do
			if i < 3 then
				e.part.Size = Vector3.new(e.size.X, hh, e.size.Z)
				e.part.CFrame = mid * e.offset
			else
				e.part.CFrame = bottom * CFrame.new(0, hh, 0)
			end
		end
		for _, c in ipairs(crystals) do
			c.part.CFrame = bottom * CFrame.new(0, -0.4 + 0.4 * k, 0) * c.off
		end
	end
	setHeight(0)

	-- motes and small 4-point glints rising over its face
	local rising = Common.emitter(face, {
		Texture = Common.Tex.Specs,
		Rate = 30 * lod,
		Color = Common.seq(el.Core, el.Secondary),
		Size = Common.nseq({ { 0, 0.2 }, { 1, 0 } }),
		Speed = NumberRange.new(0.5, 1.5),
		Acceleration = Vector3.new(0, 5, 0),
		Lifetime = NumberRange.new(0.6, 1.1),
		SpreadAngle = Vector2.new(180, 180),
	})
	local glints = Common.emitter(face, {
		Texture = Common.Tex.StarFlash4 or Common.Tex.Spark4,
		Rate = 6 * lod,
		Color = Common.seq(WHITE, el.Secondary),
		Size = Common.nseq({ { 0, 0 }, { 0.3, 0.7 }, { 1, 0 } }),
		Lifetime = NumberRange.new(0.25, 0.4),
		Rotation = NumberRange.new(-10, 10),
	})
	local light = Common.light(face, el.Light, math.min(w, 14), 1.4)

	local grown = false
	local crystalsPopped = false
	Kit.every(function(_dt, age)
		if not face.Parent then
			return false
		end
		if not grown then
			local k = math.clamp(age / 0.18, 0, 1)
			setHeight(1 - (1 - k) ^ 3)
			if not crystalsPopped and k >= 0.5 then
				crystalsPopped = true
				for _, c in ipairs(crystals) do -- each crystal pops in under its own small flash
					Kit.starFlash(c.part.Position, el.Secondary, 2, 2, { pop = false, streak = false })
				end
				Kit.sparks((bottom * CFrame.new(0, h, 0)).Position, 18, {
					el = el,
					color = el.Secondary,
					dir = Vector3.yAxis,
					spread = 60,
					speed = { 25, 50 },
					life = { 0.15, 0.3 },
					gravity = 40,
					budget = budget,
				})
			end
			if k >= 1 then
				grown = true
				for _, p in ipairs(all) do
					m.add(p, false, true)
				end
			end
		end
		if not state.crashed then
			local hum = math.sin(age * 8)
			if hex then
				hex.Transparency = HEX_A + hum * 0.05
			end
			light.Brightness = 0.8 + hum * 0.2
		end
		return true
	end)
	Common.sound("WallUp", cf.Position)

	-- the crash
	function state.crash(d)
		if state.crashed then
			return
		end
		state.crashed = true
		if not grown then
			grown = true
			setHeight(1)
			for _, p in ipairs(all) do
				m.add(p, false, true)
			end
		end
		-- it charges up as it rears: lattice brighter
		if hex then
			Common.tween(hex, 0.15, { Transparency = 0.35 })
		end
		if hexWhite then
			Common.tween(hexWhite, 0.15, { Transparency = 0.6 })
		end
		m.crash(d, function()
			rising.Enabled = false
			glints.Enabled = false
			local zone, zw, zl = WallMove.zone(d)
			local g = Ground.find(zone.Position + Vector3.new(0, 1, 0), Vector3.yAxis, 5)
			local up = if g then g.normal else Vector3.yAxis
			local at = if g then g.position + up * 0.1 else zone.Position
			-- a star along the landing line, a white ground flash, thin rings racing out
			for _, x in ipairs({ -zw * 0.3, 0, zw * 0.3 }) do
				Kit.starFlash((zone * CFrame.new(x, 0.8, 0)).Position, el.Secondary, 7, 3, { pop = x == 0 })
			end
			Arcane.shockRings(at, up, math.max(zw, zl) * 0.75, el, 0.34)
			Kit.floorLight(at, el.Light, 14, 2.4, 0.5, { budget = budget })
			-- anyone under it flashes cyan (look only; the server decides the hit)
			Arcane.overlayNear(at, math.max(zw, zl) * 0.6, data.caster, el.Secondary, 0)
			-- the lattice and crystals shatter into crystal shards flying up and out
			local nShards = if lod >= 1 then 16 elseif lod >= 0.5 then 9 else 4
			for _ = 1, nShards do -- faceted crystal pieces (Blender LanceShard set; CrystalShardC without it)
				local pos = (zone * CFrame.new((math.random() - 0.5) * zw, 0.5, (math.random() - 0.5) * zl)).Position
				Arcane.shatter(pos, 1, el, { dir = up, spread = 0.5, speed = { 12, 28 }, scale = 1.1, time = 0.8 })
			end
			local _, att = Common.anchor(zone * CFrame.new(0, 0.4, 0) * CFrame.Angles(-math.pi / 2, 0, 0), 2.5)
			task.delay(0.035, function()
				Kit.flipBurst(att, "ElectricSplash", 3, {
					Color = Common.seq(WHITE, el.Secondary),
					Size = Common.nseq({ { 0, 5 }, { 1, 8 } }),
					Lifetime = NumberRange.new(0.1, 0.14),
					Speed = NumberRange.new(0),
					Brightness = 3,
				}, { budget = budget })
			end)
			task.delay(0.06, function()
				Kit.sparks(att, 30, {
					el = el,
					color = el.Secondary,
					spread = 70,
					dir = up,
					speed = { 30, 60 },
					life = { 0.2, 0.4 },
					gravity = 50,
					budget = budget,
				})
			end)
			if g then
				for _, x in ipairs({ -zw * 0.3, zw * 0.3 }) do
					local p = (zone * CFrame.new(x, 0, 0)).Position
					Ground.crack(p, up, zl * 0.7, { glow = el.Primary, glowCore = WHITE, glowTime = 0.8, life = 2.5 })
				end
				local dust = g.color:Lerp(Arcane.DUST, 0.6)
				Kit.flipBurst(att, "DustBurst", 10, {
					Color = ColorSequence.new(dust),
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(80, 80),
					Speed = NumberRange.new(8, 16),
					Drag = 3,
					Size = Common.nseq({ { 0, 2.5 }, { 1, 7 } }),
					Transparency = Common.nseq({ { 0, 1 }, { 0.12, 0.45 }, { 1, 1 } }),
					Lifetime = NumberRange.new(1, 1.4),
					LightInfluence = 0,
				}, { budget = budget })
			end
			Kit.flipBurst(
				att,
				"SmokeRoll",
				4,
				Arcane.smoke(el.Dark, {
					Size = Common.nseq({ { 0, 2 }, { 1, 5 } }),
					Speed = NumberRange.new(2, 5),
					Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.8, 1.1),
				}),
				{ budget = budget }
			)
			task.delay(0.25, function()
				Kit.flipBurst(
					att,
					"EmberSpecks",
					14,
					Arcane.embers(el, {
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(70, 70),
						Speed = NumberRange.new(3, 8),
						Acceleration = Vector3.new(0, 3, 0),
						Lifetime = NumberRange.new(0.8, 1.4),
					}),
					{ budget = budget }
				)
			end)
			for _, p in ipairs(all) do
				p:Destroy() -- gone on the landing frame, under the stars and shards
			end
			Common.tween(line, 0.3, { Transparency = 1 })
			Common.shake(0.5, 0.3, zone.Position, 45)
			Common.sound("WallBreak", zone.Position)
		end)
	end
	return state
end

function ArcaneWall.crash(data, state)
	if state and state.crash then
		state.crash(data)
	end
end

return ArcaneWall
