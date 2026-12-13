-- Laser Gate look (Rare Technique, Beam + Wall, cast in Arcane, Source "Ground", pose "LaserGate"; Phase E wave 2).
-- "A gate of beams that hurts anyone walking through" (Wizard Combo Spells §5 row 15). Server: Forms/Wall with
-- Solid = false and the Gate option -> Forms/LaserGate (anyone inside it is bitten every Gate.Every seconds and
-- pushed back out). Like every wall it slides forward first (W-039, Fx/WallMove) and ends with a crash (W-040):
-- its beams snap forward onto the ground in front. Drawn from "WallUp" / "WallCrash" (Fx/Wall.luau Own) and the
-- bites from "SpellStep" "zap".
--
-- Charge (Charge.luau OWN -> LaserGate.charge): energy gathering at the feet (TechniqueFx.groundCharge), both hands
--   pressed down toward the ground.
-- Up: at both ends of the gate a dark crystal pylon (Blender TechPylon: a six-sided navy crystal with collar rings
--   and emitter prongs, a see-through cyan copy over it for the edge glow) bursts up out of the floor under a star,
--   rocks and dust; a thin white line glows on the ground between them. A beat later four rows of laser beams snap
--   on between the pylons' white emitter nodes (white core, cyan rim, wide soft blue halo: thin, so the gate never
--   fills the camera), with an arc jumping across as each connects; a thin scan line sweeps back and forth over
--   the gate; sparks drip from the nodes. The beams tremble; the pylons' glow breathes toward navy. While it slides
--   forward each pylon cuts a glowing track in the floor that cools to dark.
-- Bite (SpellStep "zap"): the row nearest the body flares white and thick for a tenth of a second, an arc jumps
--   from the nearest node to the body, a star and sparks on it, a zap sound.
-- Crash (WallCrash): every row flares white, then the rows fly forward and down onto the ground in front like
--   thrown blades and burn lines into it (white -> blue -> dark), shock rings and sparks along the strip; the
--   pylons flash white and shatter into faceted shards, a navy puff.
-- Bodies hit flash blue at most once a second (server "BodyHit" -> LaserGate.hit).

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local TechniqueFx = require(script.Parent.TechniqueFx)
local WallMove = require(script.Parent.WallMove)

local LaserGate = {}

local WHITE = Arcane.WHITE
local ROWS = { 0.16, 0.39, 0.62, 0.85 } -- beam rows, as fractions of the height from the bottom

type Row = { y: number, a0: Attachment, a1: Attachment, beams: { Beam } }
local gates: { [string]: any } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

-- ===== charge =====

function LaserGate.charge(data, windUp: number)
	return TechniqueFx.groundCharge(data, windUp, { sigil = 6, rings = 2, cage = 3 })
end

-- ===== up =====

function LaserGate.up(data)
	local el = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local duration: number = data.duration or 4
	local w, h = size.X, size.Y
	local m = WallMove.new(data)
	local life = duration + 6
	local budget = Kit.budget.new(cf.Position, Kit.isMine(data.caster))
	local lod = budget.lod
	local parts: { BasePart } = {}
	local function keep(p: BasePart?, onGround: boolean?): BasePart?
		if p then
			m.add(p, onGround)
			table.insert(parts, p)
			Common.cleanup(p, life)
		end
		return p
	end
	local state: any = { mover = m, crashed = false, alive = true, rows = {} :: { Row }, nodes = {}, pylons = {} }
	gates[key(data)] = state

	-- the glowing line on the ground between the pylons
	local bottom = cf * CFrame.new(0, -h / 2, 0)
	local line = keep(
		Common.part({
			Size = Vector3.new(0.2, 0.08, 0.2),
			CFrame = bottom * CFrame.new(0, 0.05, 0),
			Color = WHITE,
			Transparency = 0.2,
		}),
		true
	) :: BasePart
	Common.tween(line, 0.15, { Size = Vector3.new(w, 0.08, 0.2) }, Enum.EasingStyle.Quad)
	task.delay(0.4, function()
		if line.Parent then
			Common.tween(line, 0.8, { Color = el.Primary, Transparency = 0.45 })
		end
	end)

	-- the pylons bursting up at both ends
	local xs = { -w / 2, w / 2 }
	for i, x in ipairs(xs) do
		local foot = (bottom * CFrame.new(x, 0, 0)).Position
		local body = Mesh.clone("TechPylon", {
			Material = Enum.Material.SmoothPlastic,
			Color = Arcane.ROCK:Lerp(el.Dark, 0.5),
			Transparency = 0,
		})
		local glow = Arcane.neon("TechPylon", el.Secondary, 0.65)
		local tpl = body and body.Size
		if body and tpl then
			local s = h / tpl.Y
			local turn = CFrame.Angles(0, (i - 1) * math.pi + 0.3, 0)
			body.Size = tpl * s
			body.CFrame = cf * CFrame.new(x, 0, 0) * turn
			keep(body)
			if glow then
				glow.Size = tpl * s * 1.03
				glow.CFrame = body.CFrame
				keep(glow)
			end
		end
		state.pylons[i] = { body = body, glow = glow }
		-- emitter nodes on the inner face, one per beam row
		local inward = if x < 0 then 1 else -1
		for r, f in ipairs(ROWS) do
			local node = keep(Common.part({
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * 0.45,
				CFrame = cf * CFrame.new(x + inward * 0.55, -h / 2 + h * f, 0),
				Color = WHITE,
			})) :: BasePart
			state.nodes[i] = state.nodes[i] or {}
			state.nodes[i][r] = node
		end
		-- the burst out of the ground
		Kit.starFlash(foot + Vector3.new(0, 1, 0), el.Secondary, 7, 3)
		Arcane.ring(Mesh.up(foot + Vector3.new(0, 0.1, 0), Vector3.yAxis), 0.5, 3.5, 0.3, WHITE, { alpha = 0.15 })
		local g = Kit.findGround(foot + Vector3.new(0, 1, 0), Vector3.yAxis, 4)
		if g then
			local darkLook = table.clone(g)
			darkLook.color = g.color:Lerp(Arcane.ROCK, 0.6)
			Mesh.throwRocks(g.position, g.normal, 1.2, darkLook, if lod >= 1 then 5 else 2, 0.6)
			local _, dustAtt = Common.anchor(CFrame.lookAt(g.position + g.normal * 0.4, g.position + g.normal * 2), 2)
			Kit.flipBurst(dustAtt, "DustBurst", 5, {
				Color = ColorSequence.new(g.color:Lerp(Arcane.DUST, 0.6)),
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(80, 80),
				Speed = NumberRange.new(6, 12),
				Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
				Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.6, 0.9),
			}, { budget = budget })
		end
	end
	Common.sound("WallUp", cf.Position)
	local light = Kit.floorLight(bottom.Position, el.Light, math.min(w, 14), 1.4, duration + 0.6, { budget = budget })

	-- the beams snap on a beat later
	task.delay(0.12, function()
		if not state.alive or state.crashed then
			return
		end
		for r, f in ipairs(ROWS) do
			local n0, n1 = state.nodes[1] and state.nodes[1][r], state.nodes[2] and state.nodes[2][r]
			if n0 and n1 then
				local a0 = Instance.new("Attachment")
				a0.Parent = n0
				local a1 = Instance.new("Attachment")
				a1.Parent = n1
				local beams = Kit.beam(a0, a1, { el = el, width = 0.13, halo = 5, brightness = 2.5 })
				table.insert(state.rows, { y = -h / 2 + h * f, a0 = a0, a1 = a1, beams = beams })
				Kit.starFlash(n0.Position, el.Secondary, 2.5, 2, { pop = false })
				Kit.starFlash(n1.Position, el.Secondary, 2.5, 2, { pop = false })
				if lod >= 0.5 then
					Common.arc(n0.Position, n1.Position, WHITE, 0.08, 0.08, 1.2, 8)
				end
			end
		end
		Common.sound("BeamFire", cf.Position)
	end)
	-- sparks dripping from the nodes
	local drips = {}
	if lod >= 0.5 then
		for i = 1, 2 do
			local node = state.nodes[i] and state.nodes[i][#ROWS]
			if node then
				table.insert(
					drips,
					Common.emitter(node, {
						Texture = Common.Tex.Square,
						Orientation = Enum.ParticleOrientation.VelocityParallel,
						Squash = Common.nseq({ { 0, 2.5 }, { 1, 1.5 } }),
						Color = Common.seq(WHITE, el.Secondary),
						LightEmission = 1,
						Brightness = 2,
						Size = Common.nseq({ { 0, 0.09 }, { 1, 0 } }),
						Speed = NumberRange.new(2, 6),
						SpreadAngle = Vector2.new(50, 50),
						Acceleration = Vector3.new(0, -40, 0),
						Lifetime = NumberRange.new(0.3, 0.6),
						Rate = 10,
					})
				)
			end
		end
	end
	-- the scan line sweeping over the gate
	local scan = Common.part({ Size = Vector3.new(0.1, 0.1, 0.1), CFrame = cf, Transparency = 1 })
	local s0 = Instance.new("Attachment")
	s0.Position = Vector3.new(0, h * 0.46, 0)
	s0.Parent = scan
	local s1 = Instance.new("Attachment")
	s1.Position = Vector3.new(0, -h * 0.46, 0)
	s1.Parent = scan
	local scanBeams = Kit.beam(s0, s1, { el = el, width = 0.06, halo = 4, alpha = 0.35 })
	Common.cleanup(scan, life)

	-- live: tremble, breathe, scan, scorch tracks while sliding
	local lastFoot: { Vector3? } = { nil, nil }
	local nextTrack = 0
	Kit.every(function(dt, t)
		if not state.alive or not scan.Parent then
			return false
		end
		if state.crashed then
			Kit.fade(scanBeams, 0.1)
			for _, e in ipairs(drips) do
				e.Enabled = false
			end
			return false
		end
		local breath = 0.5 + 0.5 * math.sin(t * 2.4)
		for _, row in ipairs(state.rows) do
			local wv = 0.13 * (0.85 + 0.2 * math.random())
			for j, b in ipairs(row.beams) do
				local mult = if j == 1 then 1 elseif j == 2 then 2 else 5
				b.Width0 = wv * mult
				b.Width1 = wv * mult
			end
		end
		for _, p in ipairs(state.pylons) do
			if p.glow then
				p.glow.Color = el.Secondary:Lerp(el.Primary:Lerp(el.Dark, 0.4), breath)
				p.glow.Transparency = 0.62 + 0.2 * breath
			end
		end
		local x = math.sin(t * 3.2) * (w / 2 - 0.8)
		scan.CFrame = m.vis() * CFrame.new(x, 0, 0)
		nextTrack -= dt
		if nextTrack <= 0 and m.moving() then
			nextTrack = 0.1
			for i, px in ipairs(xs) do
				local p = (m.cf() * CFrame.new(px, -h / 2, 0)).Position
				local g = Kit.findGround(p + Vector3.new(0, 1, 0), Vector3.yAxis, 4)
				if g then
					local prev = lastFoot[i]
					if prev and (g.position - prev).Magnitude > 0.6 then
						TechniqueFx.crackLine(prev, g.position, g.normal, el, { width = 0.25, life = 1.6 })
					end
					lastFoot[i] = g.position
				end
			end
		end
		return true
	end)

	-- a bite (SpellStep "zap")
	function state.zap(d)
		if state.crashed then
			return
		end
		local point: Vector3 = d.point
		local local_ = m.vis():PointToObjectSpace(point)
		local best, bestD = nil, math.huge
		for _, row in ipairs(state.rows) do
			local dd = math.abs(row.y - local_.Y)
			if dd < bestD then
				best, bestD = row, dd
			end
		end
		if best then
			local row = best
			for j, b in ipairs(row.beams) do
				b.Color = ColorSequence.new(if j == 1 then WHITE else el.Secondary:Lerp(WHITE, 0.5))
			end
			local hold = os.clock()
			Kit.every(function(_dt, _t)
				local k = (os.clock() - hold) / 0.1
				for j, b in ipairs(row.beams) do
					local mult = (if j == 1 then 1 elseif j == 2 then 2 else 5) * (if k < 1 then 2.6 else 1)
					b.Width0 = 0.13 * mult
					b.Width1 = 0.13 * mult
				end
				if k >= 1 then
					for j, b in ipairs(row.beams) do
						b.Color = ColorSequence.new(if j == 1 then WHITE else el.Secondary)
					end
					return false
				end
				return true
			end)
		end
		-- an arc from the nearest node to the body
		local nearest, nd = nil, math.huge
		for i = 1, 2 do
			for _, node in ipairs(state.nodes[i] or {}) do
				local dd = (node.Position - point).Magnitude
				if dd < nd then
					nearest, nd = node, dd
				end
			end
		end
		if nearest then
			Common.arc(nearest.Position, point, WHITE, 0.07, 0.08, 0.8, 5)
			Common.arc(nearest.Position, point, el.Secondary, 0.18, 0.07, 0.8, 5)
		end
		Kit.starFlash(point, el.Secondary, 3.5, 2)
		Kit.sparks(point, 10, { el = el, speed = { 15, 35 }, gravity = 30 })
		Common.sound("ZapStrike", point)
	end

	-- the crash (WallCrash): the rows fly forward onto the ground in front like thrown blades
	function state.crash(d)
		if state.crashed then
			return
		end
		state.crashed = true
		local fall: number = d.fall or 0.3
		local reach: number = d.reach or h
		local frame = m.vis()
		m.stop()
		local fwd = frame.LookVector
		local flat = Vector3.new(fwd.X, 0, fwd.Z)
		flat = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.new(0, 0, -1)
		-- every row flares white
		for _, row in ipairs(state.rows) do
			for _, b in ipairs(row.beams) do
				b.Color = ColorSequence.new(WHITE)
			end
		end
		Common.sound("BeamFire", frame.Position)
		-- each row becomes a flying bar between two anchors
		local bars = {}
		for r, row in ipairs(state.rows) do
			local pa, pb = row.a0.WorldPosition, row.a1.WorldPosition
			local ha, aa = Common.anchor(CFrame.new(pa), fall + 1)
			local hb, ab = Common.anchor(CFrame.new(pb), fall + 1)
			local beams = Kit.beam(aa, ab, { el = el, width = 0.2, halo = 5, brightness = 3 })
			for _, b in ipairs(row.beams) do
				b:Destroy()
			end
			local landAt = (r - 0.5) / #ROWS * reach + 1
			table.insert(bars, { ha = ha, hb = hb, pa = pa, pb = pb, beams = beams, land = landAt })
		end
		-- the pylons flash white and shatter
		for _, p in ipairs(state.pylons) do
			for _, part in ipairs({ p.body, p.glow }) do
				if part then
					part.Material = Enum.Material.Neon
					part.Color = WHITE
					part.Transparency = 0.2
				end
			end
		end
		task.delay(0.06, function()
			for _, p in ipairs(state.pylons) do
				local at = if p.body then p.body.Position else frame.Position
				Arcane.shatter(at, if lod >= 1 then 6 else 3, el, {
					dir = flat + Vector3.yAxis * 0.5,
					spread = 0.9,
					speed = { 12, 26 },
					scale = 0.8,
				})
				for _, part in ipairs({ p.body, p.glow }) do
					if part then
						part:Destroy()
					end
				end
			end
			for _, part in ipairs(parts) do
				if part.Parent then
					Kit.fade(part, 0.25)
				end
			end
		end)
		local t0 = os.clock()
		Kit.every(function(_dt, _t)
			local k = math.clamp((os.clock() - t0) / fall, 0, 1)
			local e = k * k
			for _, bar in ipairs(bars) do
				local function at(p0: Vector3): Vector3
					local g = Kit.findGround(p0 + flat * bar.land, Vector3.yAxis, 20)
					local target = if g then g.position + Vector3.new(0, 0.2, 0) else p0 + flat * bar.land
					return p0:Lerp(target, e)
				end
				bar.ha.CFrame = CFrame.new(at(bar.pa))
				bar.hb.CFrame = CFrame.new(at(bar.pb))
			end
			if k >= 1 then
				-- they land: burnt lines, rings and sparks along the strip
				local budget2 = Kit.budget.new(frame.Position, Kit.isMine(data.caster))
				local zone = WallMove.zone(d)
				for _, bar in ipairs(bars) do
					local a, b = bar.ha.Position, bar.hb.Position
					local mid = (a + b) / 2
					TechniqueFx.crackLine(a, b, Vector3.yAxis, el, { width = 0.4, life = 2 })
					Kit.starFlash(mid + Vector3.new(0, 0.5, 0), el.Secondary, 5, 2, { pop = false })
					Kit.sparks(mid, 10, {
						el = el,
						dir = Vector3.yAxis,
						spread = 70,
						speed = { 20, 45 },
						gravity = 50,
						budget = budget2,
					})
					Kit.fade(bar.beams, 0.15)
					Common.cleanup(bar.ha, 0.3)
					Common.cleanup(bar.hb, 0.3)
				end
				Arcane.shockRings(zone.Position, Vector3.yAxis, math.max(w, reach) * 0.55, el, 0.3)
				Kit.flipBurst(
					zone.Position + Vector3.new(0, 0.5, 0),
					"SmokeRoll",
					5,
					Arcane.smoke(el.Dark, {
						Speed = NumberRange.new(3, 7),
						Size = Common.nseq({ { 0, 2 }, { 1, 5 } }),
						Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
						Lifetime = NumberRange.new(0.7, 1),
					}),
					{ budget = budget2 }
				)
				Common.sound("WallBreak", zone.Position)
				Common.sound("ZapStrike", zone.Position)
				Common.shake(0.4, 0.3, zone.Position, 45)
				if light then
					Kit.fade(light, 0.3)
				end
				state.alive = false
				if gates[key(data)] == state then
					gates[key(data)] = nil
				end
				return false
			end
			return true
		end)
	end
	return state
end

function LaserGate.crash(data, state)
	if state and state.crash then
		state.crash(data)
	end
end

-- a bite (server Forms/LaserGate -> SpellStep "zap")
function LaserGate.zap(data)
	local state = gates[key(data)]
	if state and state.zap then
		state.zap(data)
	end
end

function LaserGate.hit(point: Vector3, el, data)
	TechniqueFx.bodyHit(point, el, data, 1)
end

return LaserGate
