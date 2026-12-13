-- Ice Wall look (Frost + Wall, Source Ground; VFX overhaul phase C, frost reel look:
-- Docs/VfxReference/frost_breakdown.md: crystal formations, "crenellated ice walls", freeze + shatter). No wand:
-- the caster crouches and drives both palms down, and the ground freezes and erupts (CastPose "IceWall").
--
-- In plain words, phase by phase:
--   charge   frost veins creep out over the ground at the feet; a thin double frost line (the telegraph) snaps
--            onto the ground where the wall will stand, ticks along it, cold motes rising off it.
--   rise     the line goes; a white strip flashes along the wall's foot with a star flash and a floor light; then
--            the wall erupts as a packed row of SOLID crystals (tall spires behind, leaning blade clusters in
--            front, shorter at the ends), from the middle outward over ~4 frames, each flashing white and cooling
--            to cyan, lavender streaks off the tips, frost mist hiding where they meet the ground, a frost mark.
--            The whole wall rears up like a wave (WallMove) with a frosted ice core behind the crystals.
--   advance  it slides forward (W-039), scraping frost onto the ground, spraying ice dust and lavender streaks
--            ahead of its foot; cold mist sinks off its top and glints run over it while it stands.
--   crash    (server "WallCrash", W-040) a beat: glowing cracks race over it and every crystal heats to white;
--            then it EXPLODES: a big star flash, a short world dim + FOV kick (Kit.stage), a white ground flash,
--            the crystals themselves are flung out tumbling and pop under mist where they land, a thin shock ring
--            races out to the burst radius, frost mist fills it, a frost mark, small crystals spring up round
--            it and pop one by one later. Everyone caught flashes frost blue (the server freezes them: Fx/Freeze).

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local WallMove = require(script.Parent.WallMove)

local IceWall = {}

local WHITE, ICE, EDGE, LAVENDER = Frost.WHITE, Frost.ICE, Frost.EDGE, Frost.LAVENDER
local CRACK_TIME = 0.15 -- the beat before the burst (server: Crash.Fall)
local LEFTOVER_HOLD = 1.6 -- seconds the small crystals left by the burst stand

-- live walls, by caster and cast number, so WallCrash can find the drawing
local walls: { [string]: any } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

-- the charge telegraph per caster (stopped when the wall rises)
local lines: { [Instance]: { stop: () -> () } } = {}

-- ===== charge: frost creeping out, the wall's line marked on the ground =====

-- A thin double frost line across the wall's foot (Beams: crisp at any size) with ticks; snaps in, and on
-- .stop() thins out in 0.15 s.
local function frostLine(foot: CFrame, width: number, depth: number, el, life: number)
	local holder = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = foot * CFrame.new(0, 0.08, 0) })
	Common.cleanup(holder, life + 0.5)
	local beams: { Beam } = {}
	local function line(a: Vector3, b: Vector3, w: number, color: Color3, alpha: number)
		local a0 = Instance.new("Attachment")
		a0.Position = a
		a0.Parent = holder
		local a1 = Instance.new("Attachment")
		a1.Position = b
		a1.Parent = holder
		local bm = Instance.new("Beam")
		bm.Attachment0 = a0
		bm.Attachment1 = a1
		bm.FaceCamera = true
		bm.Width0 = w
		bm.Width1 = w
		bm.Segments = 1
		bm.LightEmission = 1
		bm.LightInfluence = 0
		bm.Color = ColorSequence.new(color)
		bm.Transparency = NumberSequence.new(alpha)
		bm.Parent = holder
		table.insert(beams, bm)
	end
	local hw, hd = width / 2, depth / 2 + 0.4
	line(Vector3.new(-hw, 0, -hd), Vector3.new(hw, 0, -hd), 0.2, EDGE:Lerp(el.Primary, 0.35), 0.15)
	line(Vector3.new(-hw, 0, hd), Vector3.new(hw, 0, hd), 0.12, el.Primary, 0.4)
	for i = 0, 6 do
		local x = -hw + i / 6 * width
		line(Vector3.new(x, 0, -hd), Vector3.new(x, 0, hd), 0.1, el.Primary, 0.4)
	end
	local _, att = Common.anchor(foot * CFrame.new(0, 0.3, 0), life + 0.5)
	local motes = att.Parent :: BasePart
	motes.Size = Vector3.new(width, 0.2, depth)
	local rise = Common.emitter(motes, {
		Texture = Common.Tex.Spark4,
		Shape = Enum.ParticleEmitterShape.Box,
		Color = Common.seq(WHITE, EDGE),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0 }, { 0.3, 0.3 }, { 1, 0 } }),
		Speed = NumberRange.new(1, 3),
		EmissionDirection = Enum.NormalId.Top,
		Lifetime = NumberRange.new(0.4, 0.6),
		Rate = width * 2,
	})
	local stopping: number? = nil
	local t0 = os.clock()
	Frost.everyFrame(function()
		if not holder.Parent then
			return false
		end
		local now = os.clock()
		if not stopping and now - t0 >= life then
			stopping = now
		end
		if stopping then
			rise.Enabled = false
			local k = math.min((now - stopping) / 0.15, 1)
			for _, bm in ipairs(beams) do
				bm.Width0 *= 1 - k * 0.5
				bm.Width1 = bm.Width0
			end
			if k >= 1 then
				holder:Destroy()
				return false
			end
		end
		return true
	end)
	return {
		stop = function()
			if not stopping then
				stopping = os.clock()
			end
		end,
	}
end

function IceWall.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el, spell = Common.element(data.spell)
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	look = if look.Magnitude > 0.1 then look.Unit else Vector3.zAxis
	local spot = root.Position + look * (spell.Distance or 7)
	local g, n = Frost.groundUnder(spot + Vector3.new(0, 4, 0), char, 18)
	local foot = CFrame.lookAt(g, g + look) -- -Z = forward, like the server's wall frame
	local old = lines[char]
	if old then
		old.stop()
	end
	lines[char] = frostLine(foot, spell.Width or 14, spell.Thickness or 1.6, el, windUp + 0.4)
	-- frost veins creeping out over the ground at the feet, toward the line
	local feet = Frost.groundUnder(root.Position, char)
	local plate =
		Common.part({ Size = Vector3.new(2, 0.05, 2), CFrame = Mesh.up(feet + n * 0.05, n), Transparency = 1 })
	local veins = Instance.new("Decal")
	veins.Face = Enum.NormalId.Top
	veins.Texture = Common.Tex.CrackAGlow or Common.Tex.CrackA or ""
	veins.Color3 = EDGE
	veins.Transparency = 0.4
	veins.Parent = plate
	Common.tween(plate, windUp, { Size = Vector3.new(8, 0.05, 8) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	Common.cleanup(plate, windUp + 2)
	Common.sound("ShardCast", root)
	local done = false
	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		Common.tween(veins, if cancelled then 0.3 else 1.5, { Transparency = 1 }, Enum.EasingStyle.Sine)
		if cancelled then
			local l = lines[char]
			if l then
				l.stop()
				lines[char] = nil
			end
			Frost.puff(feet + Vector3.new(0, 0.5, 0), 3, 1, nil)
		end
	end
	return handle
end

-- ===== the wall =====

type Piece = { c: Frost.Crystal, rel: CFrame, x: number }

-- Where every crystal stands, in the wall's foot frame (Y up, -Z forward, X along the width).
local function layout(
	w: number,
	h: number,
	t: number
): { { name: string, rel: CFrame, len: number, wide: number, x: number } }
	local out = {}
	local function taper(x: number): number
		local u = math.abs(x) / (w / 2)
		return 1 - 0.5 * u ^ 2.5
	end
	-- back row: tall spires
	local nBack = math.max(math.floor(w / 1.4), 4)
	for i = 1, nBack do
		local x = ((i - 0.5) / nBack - 0.5) * w + (math.random() - 0.5) * 0.5
		local lean = CFrame.Angles(math.rad(-4 + math.random() * 10), 0, math.rad((math.random() - 0.5) * 16))
		table.insert(out, {
			name = "CrystalSpireB",
			rel = CFrame.new(x, -0.3, t * 0.2) * lean * CFrame.Angles(0, math.random() * 6.3, 0),
			len = h * taper(x) * (0.85 + math.random() * 0.22),
			wide = 0.85,
			x = x,
		})
	end
	-- front row: blade clusters leaning toward the front (the way it will advance)
	local nFront = math.max(math.floor(w / 1.8), 3)
	for i = 1, nFront do
		local x = ((i - 0.5) / nFront - 0.5) * w * 0.94 + (math.random() - 0.5) * 0.6
		local lean = CFrame.Angles(math.rad(-(8 + math.random() * 14)), 0, math.rad((math.random() - 0.5) * 24))
		table.insert(out, {
			name = "CrystalArm",
			rel = CFrame.new(x, -0.3, -t * 0.35) * lean * CFrame.Angles(0, (math.random() - 0.5) * 0.8, 0),
			len = h * taper(x) * (0.55 + math.random() * 0.2),
			wide = 1.25,
			x = x,
		})
	end
	-- the ends: short shards splaying out sideways
	for _, side in ipairs({ -1, 1 }) do
		for j = 1, 2 do
			table.insert(out, {
				name = "CrystalShardC",
				rel = CFrame.new(side * (w / 2 + 0.2), -0.2, (j - 1.5) * t)
					* CFrame.Angles(0, 0, -side * math.rad(30 + j * 12)),
				len = h * (0.25 + math.random() * 0.12),
				wide = 2.2,
				x = side * w / 2,
			})
		end
	end
	return out
end

function IceWall.up(data)
	local el = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local duration: number = data.duration
	local w, h, t = size.X, size.Y, size.Z
	local caster = data.caster
	local mine = Kit.isMine(caster)
	local budget = Kit.budget.new(cf.Position, mine)
	local m = WallMove.new(data)
	local bottom = cf * CFrame.new(0, -h / 2, 0)

	local l = caster and lines[caster]
	if l then
		l.stop()
		lines[caster] = nil
	end

	-- the frosted ice core behind the crystals (fills the gaps; rears and advances with the wall)
	local core = Common.part({
		Size = Vector3.new(w * 0.9, h * 0.72, t * 0.55),
		CFrame = cf * CFrame.new(0, -h * 0.14, t * 0.1),
		Color = ICE:Lerp(EDGE, 0.25),
		Material = Enum.Material.Ice,
		Transparency = 1,
	})
	m.add(core)
	local anchor = Common.part({ Size = Vector3.one * 0.2, CFrame = cf, Transparency = 1 })
	m.add(anchor) -- keeps WallMove's loop (lean + advance) running for the whole wall

	-- f0: a white strip flashes along the foot, a star flash, the floor light
	local strip = Common.part({
		Size = Vector3.new(w + 1, 0.08, t + 1),
		CFrame = bottom * CFrame.new(0, 0.06, 0),
		Color = WHITE,
		Material = Enum.Material.Neon,
	})
	Frost.afterFrames(2, function()
		strip.Color = EDGE
		strip.Transparency = 0.45
		strip.Size = Vector3.new(w + 2, 0.06, t + 2.4)
	end)
	Frost.afterFrames(4, function()
		strip:Destroy()
	end)
	Kit.starFlash(cf.Position - cf.UpVector * (h * 0.2), el.Primary, w * 0.55, 3)
	Kit.floorLight(bottom.Position, el.Light, w * 0.9, 2, 0.6, { budget = budget, reach = 6 })
	Common.sound("WallUp", cf.Position)
	Common.sound("ShardImpact", cf.Position)
	Common.shake(0.25, 0.2, cf.Position, 40)

	-- the crystals: erupting from the middle outward over ~4 frames
	local pieces: { Piece } = {}
	local spots = layout(w, h, t)
	local tips: { { pos: Vector3, out: Vector3 } } = {}
	for _, s in ipairs(spots) do
		local frame = 1 + math.floor(math.abs(s.x) / (w / 2) * 3 + 0.5)
		Frost.afterFrames(frame, function()
			local foot = m.vis() * CFrame.new(0, -h / 2, 0)
			local c = Frost.crystal(s.name, foot * s.rel, s.len, s.wide)
			if c then
				Frost.grow(c)
				table.insert(pieces, { c = c, rel = s.rel, x = s.x })
				if #tips < 10 and math.random() < 0.5 then
					local tipCf = foot * s.rel * CFrame.new(0, s.len, 0)
					table.insert(tips, { pos = tipCf.Position, out = tipCf.UpVector })
				end
			end
		end)
	end
	Frost.afterFrames(3, function()
		core.Transparency = 0.15
		-- lavender speed streaks off the tips as they shoot up
		local per = math.max(math.floor(budget:take("particles", 30) / math.max(#tips, 1)), 1)
		local jobs = {}
		for _, tp in ipairs(tips) do
			table.insert(jobs, { cf = CFrame.lookAt(tp.pos, tp.pos + tp.out), n = per })
		end
		Frost.emitAlong({
			Texture = Common.Tex.Square,
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			Color = Common.seq(WHITE, LAVENDER),
			LightEmission = 1,
			Squash = Common.nseq({ { 0, 3 }, { 1, 2 } }),
			Size = Common.nseq({ { 0, 0.22 }, { 1, 0 } }),
			Speed = NumberRange.new(40, 70),
			Drag = 8,
			SpreadAngle = Vector2.new(14, 14),
			EmissionDirection = Enum.NormalId.Front,
			Lifetime = NumberRange.new(0.15, 0.28),
		}, jobs, 3)
		-- frost mist hiding the foot, along the whole width
		local mistJobs = {}
		local n = 6
		local per2 = math.max(math.floor(budget:take("particles", 30) / n), 1)
		for i = 1, n do
			local x = ((i - 0.5) / n - 0.5) * w
			table.insert(mistJobs, { cf = bottom * CFrame.new(x, 0.6, 0), n = per2 })
		end
		Frost.emitAlong(
			Frost.mist({
				Size = Common.nseq({ { 0, 2 }, { 1, 4.5 } }),
				Speed = NumberRange.new(0.5, 2.5),
				SpreadAngle = Vector2.new(80, 80),
				EmissionDirection = Enum.NormalId.Top,
				Lifetime = NumberRange.new(1.2, 1.8),
			}),
			mistJobs,
			3
		)
	end)
	task.delay(0.04, function()
		Kit.groundMark(
			"frost",
			bottom.Position,
			Vector3.yAxis,
			w * 0.9,
			{ el = el, budget = budget, life = duration + 1 }
		)
	end)

	-- every frame: the crystals ride the wall (rear, lean, advance); the advance scrapes frost
	local holder =
		Common.part({ Size = Vector3.new(w, 0.4, t), CFrame = cf * CFrame.new(0, h / 2 - 0.5, 0), Transparency = 1 })
	local mist = Common.emitter(
		holder,
		Frost.mist({
			Shape = Enum.ParticleEmitterShape.Box,
			LightEmission = 0.2,
			LightInfluence = 0.5,
			Size = Common.nseq({ { 0, h * 0.18 }, { 1, h * 0.4 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.7 }, { 1, 1 } }),
			Speed = NumberRange.new(0.3, 1),
			Acceleration = Vector3.new(0, -3.5, 0),
			Lifetime = NumberRange.new(1.4, 1.8),
			Rate = math.floor(w * 0.5 * budget.lod + 0.5),
		})
	)
	local glints = Common.emitter(
		holder,
		Frost.glitterProps({
			Shape = Enum.ParticleEmitterShape.Box,
			Rate = math.floor(w * 0.6 * budget.lod + 0.5),
			Speed = NumberRange.new(0),
			Size = Common.nseq({ { 0, 0 }, { 0.5, 0.6 }, { 1, 0 } }),
			Lifetime = NumberRange.new(0.3, 0.5),
		})
	)
	Common.cleanup(holder, duration + 3)
	local state = {
		m = m,
		el = el,
		pieces = pieces,
		core = core,
		anchor = anchor,
		emitters = { mist, glints },
		w = w,
		h = h,
		t = t,
		crashed = false,
	}
	local nextScrape = 0.15
	Frost.everyFrame(function(dt, tt)
		if state.crashed or not anchor.Parent then
			return false
		end
		local vis = m.vis()
		local foot = vis * CFrame.new(0, -h / 2, 0)
		for _, pc in ipairs(pieces) do
			if pc.c.part.Parent then
				pc.c.setBase(foot * pc.rel)
			end
		end
		holder.CFrame = vis * CFrame.new(0, h * 0.35, 0)
		nextScrape -= dt
		if m.moving() and nextScrape <= 0 and tt > 0.2 then
			nextScrape = 0.3
			local front = m.cf() * CFrame.new(0, -h / 2, -t / 2 - 0.4)
			Kit.groundMark("frost", m.cf().Position - Vector3.new(0, h / 2, 0), Vector3.yAxis, w * 0.55, {
				el = el,
				life = 2.4,
			})
			local _, a = Common.anchor(front * CFrame.new(0, 0.3, 0) * CFrame.Angles(math.rad(25), 0, 0), 1)
			local sprayHolder = a.Parent :: BasePart
			sprayHolder.Size = Vector3.new(w, 0.3, 0.3)
			Common.burst(sprayHolder, math.floor(10 * budget.lod + 0.5), {
				Texture = Common.Tex.Shard,
				Orientation = Enum.ParticleOrientation.VelocityParallel,
				Color = Common.seq(WHITE, LAVENDER),
				LightEmission = 0.8,
				Size = Common.nseq({ { 0, 0.3 }, { 1, 0.05 } }),
				Speed = NumberRange.new(14, 24),
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(40, 25),
				Acceleration = Vector3.new(0, -30, 0),
				Lifetime = NumberRange.new(0.25, 0.4),
			})
		end
		return true
	end)

	local k = key(data)
	walls[k] = state
	-- safety: if the server's crash never comes, the wall pops apart by itself
	task.delay(duration + 2, function()
		if walls[k] == state then
			walls[k] = nil
			state.crashed = true
			mist.Enabled = false
			glints.Enabled = false
			local list = {}
			for _, pc in ipairs(pieces) do
				table.insert(list, pc.c)
			end
			Frost.popInOrder(list, 0.02, el, Kit.budget.new(cf.Position, mine))
			core:Destroy()
			anchor:Destroy()
		end
	end)
	return state
end

-- ===== the crash =====

-- A jagged glowing crack drawn on the core's face, growing from `from` in `dir` (wall space X/Y) in steps.
local function crack(core: BasePart, from: Vector2, dir: Vector2, len: number, faceZ: number)
	local pos = from
	local steps = 4
	for i = 1, steps do
		task.delay((i - 1) * (CRACK_TIME / steps), function()
			if not core.Parent then
				return
			end
			local d = (dir + Vector2.new((math.random() - 0.5) * 0.9, (math.random() - 0.5) * 0.9)).Unit
			local seg = len / steps * (0.7 + math.random() * 0.6)
			local nxt = pos + d * seg
			local mid = (pos + nxt) / 2
			local angle = math.atan2(d.Y, d.X)
			for _, side in ipairs({ faceZ, -faceZ }) do
				local line = Common.part({
					Size = Vector3.new(seg, 0.1, 0.05),
					Color = WHITE,
					Material = Enum.Material.Neon,
					CFrame = core.CFrame * CFrame.new(mid.X, mid.Y, side) * CFrame.Angles(0, 0, angle),
				})
				Common.cleanup(line, CRACK_TIME + 0.05)
			end
			pos = nxt
		end)
	end
end

-- A crystal flung out of the burst: flies on a real arc, tumbling, shrinking a little, and pops under mist
-- where it comes down (or after a moment).
local function fling(c: Frost.Crystal, vel: Vector3, groundY: number, el, budget)
	local p = c.part
	local spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 12
	local v = vel
	local size0 = p.Size
	Frost.everyFrame(function(dt, tt)
		if not p.Parent then
			return false
		end
		v -= Vector3.new(0, 80 * dt, 0)
		local cf = p.CFrame
		local pos = cf.Position + v * dt
		p.CFrame = CFrame.new(pos) * (cf - cf.Position) * CFrame.Angles(spin.X * dt, spin.Y * dt, spin.Z * dt)
		p.Size = size0 * (1 - math.min(tt / 1.4, 1) * 0.4)
		if (pos.Y <= groundY + 0.3 and v.Y < 0) or tt > 1.3 then
			Kit.removeInOrder({ p }, 0, "ice", { el = el, color = ICE, core = EDGE, budget = budget })
			return false
		end
		return true
	end)
end

-- data = { caster, spell, seq, cframe, size, fall, reach, burst }
function IceWall.crash(data, _state)
	local k = key(data)
	local st = walls[k]
	walls[k] = nil
	local el = if st then st.el else Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local w, h, t = size.X, size.Y, size.Z
	local burst: number = data.burst or math.max(w, h)
	local caster = data.caster
	local mine = Kit.isMine(caster)
	local center = cf.Position

	-- 1. the beat: cracks race over the core, every crystal heats to white, a creak
	if st then
		st.crashed = true
		for _, e in ipairs(st.emitters) do
			e.Enabled = false
		end
		local core: BasePart = st.core
		if core.Parent then
			core.CFrame = cf * CFrame.new(0, -h * 0.14, t * 0.1)
			for _ = 1, 5 do
				local from = Vector2.new((math.random() - 0.5) * w * 0.3, (math.random() - 0.5) * h * 0.3)
				local a = math.random() * math.pi * 2
				crack(core, from, Vector2.new(math.cos(a), math.sin(a)), math.max(w, h) * 0.5, core.Size.Z / 2 + 0.03)
			end
			Common.tween(core, CRACK_TIME, { Color = EDGE })
		end
		for _, pc in ipairs(st.pieces) do
			Frost.heatUp(pc.c, CRACK_TIME)
		end
	end
	Common.sound("ShardCast", center)

	-- 2. the explosion
	task.delay(CRACK_TIME, function()
		local budget = Kit.budget.new(center, mine)
		local g, gn, found = Frost.groundUnder(center, nil, h)
		local groundY = if found then g.Y else center.Y - h / 2
		local gp = Vector3.new(center.X, groundY, center.Z)
		local up = if found then gn else Vector3.yAxis

		Kit.stage({ from = center, hold = 0.12, tint = el.Light })
		Kit.starFlash(center, el.Primary, burst * 1.2, 3)
		Frost.groundFlash(gp, up, burst * 1.2)
		Kit.floorLight(gp, el.Light, burst * 1.8, 2.4, 0.8, { budget = budget, reach = 8 })
		Common.sound("WallBreak", center)
		Common.sound("ShardImpact", center)
		Common.shake(0.6, 0.35, center, burst * 4)

		-- the crystals themselves are flung out (outward + up), the core is gone under a white flash
		if st then
			if st.core.Parent then
				local blink = st.core:Clone()
				blink.Material = Enum.Material.Neon
				blink.Color = WHITE
				blink.Transparency = 0
				blink.Parent = Common.Folder
				Frost.afterFrames(2, function()
					blink:Destroy()
				end)
				st.core:Destroy()
			end
			st.anchor:Destroy()
			for _, pc in ipairs(st.pieces) do
				local c = pc.c
				if c.part.Parent then
					c.shell.Transparency = 1
					local off = c.part.Position - center
					off = Vector3.new(off.X, 0, off.Z)
					local out = if off.Magnitude > 0.2 then off.Unit else cf.LookVector
					out = (out + cf.LookVector * (math.random() - 0.3) * 0.8).Unit
					local vel = out * (16 + math.random() * 16) + Vector3.new(0, 18 + math.random() * 16, 0)
					fling(c, vel, groundY, el, budget)
				end
			end
		end

		-- the thin shock ring racing out to the burst's reach, mist filling it, streaks and chips
		Mesh.play("RingThin", {
			cf = Mesh.up(gp + up * 0.12, up),
			scale = Vector3.new(w * 0.3, 3, w * 0.3),
			grow = Vector3.new(burst / (w * 0.3), 0.3, burst / (w * 0.3)),
			time = 0.4,
			hold = 0.2,
			color = WHITE,
			colorTo = ICE,
			alpha = { 0, 1 },
		})
		local _, att = Common.anchor(CFrame.new(center), 3)
		local blast = att.Parent :: BasePart
		blast.Size = Vector3.new(w, h, t + 1)
		Common.burst(
			blast,
			budget:take("particles", 40),
			Frost.mist({
				Size = Common.nseq({ { 0, 3 }, { 1, burst * 0.55 } }),
				Transparency = Common.nseq({ { 0, 0.3 }, { 0.5, 0.55 }, { 1, 1 } }),
				Speed = NumberRange.new(burst * 0.8, burst * 1.4),
				Drag = 3,
				Acceleration = Vector3.new(0, -1.5, 0),
				Lifetime = NumberRange.new(1.1, 1.6),
			})
		)
		Frost.streaks(center, 30, { spread = 180, speed = { 50, 95 }, life = { 0.15, 0.3 }, budget = budget })
		Frost.chips(att, budget:take("particles", 30), {
			SpreadAngle = Vector2.new(180, 180),
			Speed = NumberRange.new(18, 36),
			Size = Common.nseq({ { 0, 0.8 }, { 1, 0.1 } }),
			Acceleration = Vector3.new(0, -35, 0),
		})
		Common.burst(
			blast,
			budget:take("particles", 40),
			Frost.glitterProps({
				Speed = NumberRange.new(burst * 0.5, burst * 1.2),
				Drag = 3,
				Lifetime = NumberRange.new(0.8, 1.5),
			})
		)

		-- the ground: frost mark and sheen, small crystals springing up round the blast
		Kit.groundMark("frost", gp, up, burst * 2, { el = el, budget = budget, life = LEFTOVER_HOLD + 2 })
		Frost.frostSheet(gp, up, burst * 2.2, LEFTOVER_HOLD + 2.2, el)
		local left: { Frost.Crystal } = {}
		local nLeft = 10
		for i = 1, nLeft do
			local a = (i / nLeft) * math.pi * 2 + math.random() * 0.4
			local o = Frost.outDir(up, a)
			local dist = burst * (0.35 + math.random() * 0.5)
			local d = (o * 0.6 + up).Unit
			Frost.afterFrames(2 + math.floor(dist / burst * 4), function()
				local base = gp + o * dist
				local bg, bn, ok = Frost.groundUnder(base + up * 3, nil, 8)
				local c = Frost.crystal(
					if i % 3 == 0 then "CrystalSpireB" else "CrystalShardC",
					Mesh.along((if ok then bg else base) - bn * 0.2, (d + bn * 0.3).Unit, math.random() * 6),
					1.2 + math.random() * 1.3,
					if i % 3 == 0 then 0.7 else 1.8
				)
				if c then
					Frost.grow(c)
					table.insert(left, c)
				end
			end)
		end
		task.delay(LEFTOVER_HOLD, function()
			Frost.popInOrder(left, 0.04, el, Kit.budget.new(center, mine))
		end)

		-- everyone caught flashes frost blue (the server freezes them; Fx/Freeze draws the ice)
		Frost.hitNear(center, burst + 1.5, caster, el)
	end)
end

return IceWall
