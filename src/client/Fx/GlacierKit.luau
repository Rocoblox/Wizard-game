-- Shared pieces of the Glacier Epic family (Epic wave 3: Frost + Earth + a Form; "huge ice spikes burst from the
-- ground", Launch + Slow). Docs/VfxReference/EPIC_WAVES_BRIEF.md. Built on the Rare Glacier (Fx/Glacier.luau) and
-- the pilot Glacier Slam (Fx/GlacierSlam.luau): the same solid crystal meshes (Frost.crystal: GlacierSpike,
-- CrystalSpireB, CrystalShardC, IceChunk; not IceShardSpire: it has no texture and reads as saturated cyan),
-- torn-up stone and dust at the foot, frost and cold mist.
-- What this family adds: the spikes settle as GLACIER ice, not glowing crystal. After the white pop they cool to a
-- pale blue-white, a little see-through, with only a faint inner light (no Neon body, no strong glow), and every
-- spike that bursts out of the ground throws up rock, dirt and dust at its foot.
--
--   GK.spike(name, baseCf, len, wide?, opts?) -> Crystal   one glacier spike, shown (pop, then settles to ice)
--   GK.settle(c)                 turn a crystal that is already shown into glacier ice (blue-white, see-through)
--   GK.foot(pos, normal, size, el, budget, opts?)   rock, dirt, dust and ice chips thrown up where ice bursts out
--   GK.cluster(pos, normal, opts) -> { Crystal }    a cluster bursting up: one big spike and smaller ones round it
--   GK.warn(pos, normal, radius, time, el, budget)  the warning: frost spreads, the ground trembles, pebbles hop
--   GK.release(list, after, el, at, mine)           after `after` s the ice heats and bursts in order (+ safety)
--   GK.row(data)                 SpellStep "spikes" (Forms/GlacierSpikes.luau): a row of clusters bursting in turn
--   GK.groundCharge(data, windUp, opts)   frost creeping over the ground, stones and ice hanging, cold mist
--   GK.heldCharge(data, windUp, opts)     a chunk of glacier ice forming at a point (between / over the hands)
--   GK.palmCharge(data, windUp, opts)     a glacier shard forming in the right palm (Frost.palmCharge)
--   GK.between(char, spellId) / GK.overHands(char, spellId)   where both hands hold the spell
--   GK.hit(point, el, data)      a struck body: ice chips and frost burst off it, it flashes glacier blue

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)

local GK = {}

GK.WHITE = Color3.new(1, 1, 1)
GK.STONE = Color3.fromRGB(96, 102, 110) -- cold rock
GK.DUST = Color3.fromRGB(150, 150, 148) -- dust and dirt thrown up
GK.ICE = Color3.fromRGB(206, 236, 250) -- the faint inner light of glacier ice (pale blue-white)
GK.GLOW = 0.55 -- emissive the ice settles at (the Rares' crystals sit at 1.6: glacier ice is much darker)
GK.CLEAR = 0.22 -- how see-through the settled ice is

-- ===== the ice =====

-- Turn a shown crystal into glacier ice over ~0.25 s: the inner light fades to a faint pale blue-white and the ice
-- becomes a little see-through.
function GK.settle(c)
	Kit.every(function(_dt, t)
		if not c.part.Parent then
			return false
		end
		local k = math.min(t / 0.25, 1)
		c.part.Transparency = GK.CLEAR * k
		c.glow(Frost.EMIT_HOLD + (GK.GLOW - Frost.EMIT_HOLD) * k, Color3.fromRGB(90, 195, 240):Lerp(GK.ICE, k))
		return k < 1
	end)
end

-- One glacier spike: Frost.crystal + its pop (white flash, overshoot), then it settles to glacier ice.
-- opts: settle (size share), quiet (true: no settle, for pieces that pop again at once)
function GK.spike(name: string, baseCf: CFrame, len: number, wide: number?, opts: any?)
	local o = opts or {}
	local c = Frost.crystal(name, baseCf, len, wide)
	if not c then
		return nil
	end
	Frost.grow(c, { lavender = false, settle = o.settle })
	if not o.quiet then
		task.delay(0.3, function()
			GK.settle(c)
		end)
	end
	return c
end

-- Where ice bursts out of the ground: rock and dirt thrown up, a dust kick, ice chips, a gouge in the ground.
-- size ~1 for a cluster, ~2 for a giant spike. opts: dir (thrown mostly this way), rocks (count), mark (false = no
-- gouge)
function GK.foot(pos: Vector3, normal: Vector3, size: number, el, budget, opts: any?)
	local o = opts or {}
	local look = Kit.findGround(pos, normal, 6)
	Earth.debris(pos, normal, o.rocks or math.floor(2 + size * 2), {
		look = look,
		size = { 0.3 * size, 0.75 * size },
		speed = { 4 * size, 11 * size },
		up = { 14 + 4 * size, 24 + 6 * size },
		dir = o.dir,
		budget = budget,
	})
	Kit.flipBurst(pos + normal * 0.4, "DustBurst", math.max(1, math.floor(size + 0.5)), {
		Color = ColorSequence.new(GK.DUST),
		Size = Common.nseq({ { 0, 1.4 * size }, { 1, 3.4 * size } }),
		Speed = NumberRange.new(3 * size, 7 * size),
		SpreadAngle = Vector2.new(60, 60),
		Lifetime = NumberRange.new(0.5, 0.8),
	}, { budget = budget })
	local _, att = Common.anchor(Mesh.up(pos + normal * 0.5, normal), 1.5)
	-- dirt clods (small dark specks thrown up with the rock)
	Common.burst(att, math.max(2, math.floor(8 * size * budget.lod)), {
		Texture = Common.Tex.Specs,
		Color = ColorSequence.new(Color3.fromRGB(70, 66, 62)),
		LightEmission = 0,
		LightInfluence = 1,
		Size = Common.nseq({ { 0, 0.35 }, { 1, 0.2 } }),
		Speed = NumberRange.new(8 * size, 16 * size),
		SpreadAngle = Vector2.new(40, 40),
		EmissionDirection = Enum.NormalId.Top,
		Acceleration = Vector3.new(0, -60, 0),
		Lifetime = NumberRange.new(0.5, 0.8),
	})
	Frost.chips(att, budget:take("particles", math.floor(8 * size)), {
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(60, 60),
		Speed = NumberRange.new(8 * size, 16 * size),
	})
	if o.mark ~= false then
		Kit.groundMark("gouge", pos, normal, 2.5 * size, { el = el, coolTime = 1, budget = budget })
	end
end

-- A cluster bursting up at pos: one big spike (len, leaning `elev` degrees up from the ground toward `dir`, or
-- straight up) and `n` smaller ones leaning out round it. opts: len, n, wide, elev, dir, mesh, small, size (foot),
-- budget, el. Returns the crystals and the main spike's tip.
function GK.cluster(pos: Vector3, normal: Vector3, opts: any): ({ any }, Vector3?)
	local el = opts.el
	local budget = opts.budget
	local len: number = opts.len or 6
	local made = {}
	local mainDir = normal
	if opts.dir then
		local e = math.rad(opts.elev or 70)
		local flatDir = (opts.dir - normal * opts.dir:Dot(normal))
		if flatDir.Magnitude > 1e-3 then
			mainDir = (flatDir.Unit * math.cos(e) + normal * math.sin(e)).Unit
		end
	end
	local main = GK.spike(
		opts.mesh or "GlacierSpike",
		Mesh.along(pos - normal * 0.6, mainDir, math.random() * 6.28),
		len,
		opts.wide or 1
	)
	if main then
		table.insert(made, main)
	end
	local n: number = opts.n or 3
	if budget and budget.lod < 0.5 then
		n = math.max(1, math.floor(n / 2))
	end
	local spin = math.random() * math.pi * 2
	for i = 1, n do
		local a = spin + i / n * math.pi * 2 + (math.random() - 0.5) * 0.5
		local out = Frost.outDir(normal, a)
		local e = math.rad(45 + math.random() * 20)
		local d = (out * math.cos(e) + normal * math.sin(e)).Unit
		local c = GK.spike(
			if i % 2 == 0 then "CrystalShardC" else (opts.small or "CrystalSpireB"),
			Mesh.along(pos + out * (0.6 + math.random() * 0.6) - normal * 0.4, d, math.random() * 6.28),
			len * (0.35 + math.random() * 0.2),
			if i % 2 == 0 then 1.3 else 0.9
		)
		if c then
			table.insert(made, c)
		end
	end
	GK.foot(pos, normal, opts.size or 1, el, budget, { dir = opts.dir })
	return made, if main then main.tip() else nil
end

-- The warning before ice bursts out at pos: frost spreading over `radius`, the ground trembling (dust, pebbles
-- hopping), a cold light growing. Lasts `time` s (the frost stays a little longer).
function GK.warn(pos: Vector3, normal: Vector3, radius: number, time: number, el, budget)
	Kit.groundMark("frost", pos, normal, radius * 2, { el = el, life = time + 1.6, budget = budget })
	local light = Kit.floorLight(pos, el.Light, radius * 1.6, 1.6, 0.5, { grow = time, budget = budget })
	local look = Kit.findGround(pos, normal, 6)
	local beats = if time > 0.35 then 2 else 1
	for k = 1, beats do
		task.delay(time * (k / (beats + 1)), function()
			Kit.flipBurst(pos + normal * 0.4, "DustBurst", 1, {
				Color = ColorSequence.new(GK.DUST),
				Size = Common.nseq({ { 0, 1.2 }, { 1, 2.8 } }),
				Speed = NumberRange.new(1.5, 4),
				SpreadAngle = Vector2.new(70, 70),
				Lifetime = NumberRange.new(0.4, 0.6),
			}, { budget = budget })
			if look then
				Earth.debris(pos, normal, 2, {
					look = look,
					size = { 0.2, 0.45 },
					speed = { 2, 5 },
					up = { 6, 11 },
					rest = 0.3,
					budget = budget,
				})
			end
		end)
	end
	return light
end

-- After `after` s, the ice heats to white and bursts one by one in the order it rose; a safety clean-up later.
function GK.release(list: { any }, after: number, el, at: Vector3, mine: boolean?)
	task.delay(after, function()
		Frost.popInOrder(list, 0.02, el, Kit.budget.new(at, mine))
		Common.sound("WallBreak", at)
	end)
	task.delay(after + 3, function()
		for _, c in ipairs(list) do
			if c.part.Parent then
				c.part:Destroy()
			end
		end
	end)
end

-- ===== SpellStep "spikes": a row of clusters (Forms/GlacierSpikes.luau) =====

-- data: caster, spell, spots, times, dir, reach, kind ("beam": leaning out along the line; "trail": leaning after
-- the dasher, shorter, like a wake)
function GK.row(data)
	local el = Common.element(data.spell)
	local spots: { Vector3 } = data.spots or {}
	local times: { number } = data.times or {}
	if #spots == 0 then
		return
	end
	local dir: Vector3 = data.dir or Vector3.zAxis
	local reach: number = data.reach or 3
	local trail = data.kind == "trail"
	local mine = Kit.isMine(data.caster)
	local budget = Kit.budget.new(spots[1], mine)
	local made = {}
	-- the warning: frost races along the line, each spot frosting a moment before it bursts
	for i, p in ipairs(spots) do
		local lead = math.min(times[i] or 0, 0.3)
		task.delay(math.max((times[i] or 0) - lead, 0), function()
			Kit.groundMark("frost", p, Vector3.yAxis, reach * 2.2, { el = el, life = lead + 2.4, budget = budget })
			if i % 2 == 1 then
				Kit.flipBurst(p + Vector3.new(0, 0.4, 0), "DustBurst", 1, {
					Color = ColorSequence.new(GK.DUST),
					Size = Common.nseq({ { 0, 1 }, { 1, 2.4 } }),
					Speed = NumberRange.new(1.5, 3),
					Lifetime = NumberRange.new(0.35, 0.5),
				}, { budget = budget })
			end
		end)
	end
	Common.sound("PillarWarn", spots[1])
	local last = 0
	for i, p in ipairs(spots) do
		local at = times[i] or 0
		last = math.max(last, at)
		task.delay(at, function()
			local side = dir:Cross(Vector3.yAxis)
			side = if side.Magnitude > 1e-3 then side.Unit else Vector3.xAxis
			local jitter = side * ((math.random() - 0.5) * 1.2)
			local list = GK.cluster(p + jitter, Vector3.yAxis, {
				el = el,
				budget = budget,
				len = if trail then 4.4 + math.random() * 1.2 else 5.6 + math.random() * 1.6,
				n = if trail then 2 else 3,
				dir = dir,
				elev = if trail then 58 + math.random() * 12 else 64 + math.random() * 14,
				size = 0.9,
			})
			for _, c in ipairs(list) do
				table.insert(made, c)
			end
			if i == 1 or i % 3 == 0 then
				Kit.starFlash(p + Vector3.new(0, 2, 0), el.Secondary, 4, 2, { pop = false })
				Common.sound("ShardImpact", p)
			end
			if i == 1 then
				Common.sound("PillarRise", p)
				Common.shake(if mine then 0.3 else 0.15, 0.25, p, 40)
			end
		end)
	end
	-- the row stands a moment with cold mist off it, then bursts in the order it rose
	task.delay(last + 0.1, function()
		local a, b = spots[1], spots[#spots]
		local mid = (a + b) / 2
		local len = (b - a).Magnitude + 4
		local box = Common.part({
			Size = Vector3.new(4, 2, len),
			CFrame = CFrame.lookAt(mid + Vector3.new(0, 1.5, 0), mid + Vector3.new(0, 1.5, 0) + dir),
			Transparency = 1,
		})
		Common.cleanup(box, 2.5)
		local curl = Common.emitter(
			box,
			Frost.mist({
				LightEmission = 0.25,
				Size = Common.nseq({ { 0, 1.2 }, { 1, 3 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.75 }, { 1, 1 } }),
				Speed = NumberRange.new(0.3, 1),
				Acceleration = Vector3.new(0, -1, 0),
				Lifetime = NumberRange.new(0.9, 1.3),
				Rate = math.max(budget:take("particles", 16), 1),
			})
		)
		task.delay(1, function()
			curl.Enabled = false
		end)
	end)
	GK.release(made, last + 1.1, el, spots[1], mine)
end

-- ===== charges =====

-- the point between both palms
function GK.between(char: Model, spellId: string): Vector3?
	local r = FR.palm(char, spellId, 0.3)
	local l = FR.leftPalm(char, 0.3)
	if r and l then
		return (r + l) * 0.5
	end
	return Common.castPoint(char, spellId)
end

-- a point just over both raised hands
function GK.overHands(char: Model, spellId: string): Vector3?
	local p = GK.between(char, spellId)
	return if p then p + Vector3.new(0, 1.2, 0) else nil
end

-- A glacier shard forming in the open right palm (Frost.palmCharge with a glacier spike and a chip of ice).
-- opts: len (the shard's length, default 1.4), alongAim (the shard points where the caster faces)
function GK.palmCharge(data, windUp: number, opts: any?)
	local o = opts or {}
	local len = o.len or 1.4
	return Frost.palmCharge(data, windUp, {
		alongAim = o.alongAim,
		formAt = 0.3,
		pieces = {
			{ name = "GlacierSpike", rel = CFrame.new(0, -len * 0.3, 0), length = len, wide = 0.8 },
			{ name = "IceChunk", rel = CFrame.new(0.15, -len * 0.25, 0.1) * CFrame.Angles(0.6, 0.3, 0), length = 0.5 },
		},
		grow = function(k: number): number
			return 0.6 + 0.4 * k
		end,
	})
end

-- A chunk of glacier ice forming at a point that follows the hands (opts.point(char) -> Vector3?): cold motes drawn
-- in, mist sinking off it, the chunk growing from opts.from to opts.size studs, stones hanging round it with
-- opts.stones. Returns { stop(cancelled) }.
function GK.heldCharge(data, windUp: number, opts: any)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local p0 = opts.point(char)
	if not p0 then
		return nil
	end
	local mine = Kit.isMine(char)
	local budget = Kit.budget.new(p0, mine)
	local holder, att = Common.anchor(CFrame.new(p0), windUp + 2)
	local size: number = opts.size or 1.6
	local chunk = Frost.crystal("IceChunk", CFrame.new(p0), size, 1)
	if chunk then
		Frost.grow(chunk, { lavender = false, settle = opts.from or 0.3 })
		task.delay(0.3, function()
			GK.settle(chunk)
		end)
	end
	local motes = Common.emitter(att, {
		Texture = Common.Tex.Spark4,
		Color = Common.seq(GK.WHITE, Frost.EDGE),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0 }, { 0.3, 0.25 }, { 1, 0.06 } }),
		Speed = NumberRange.new(-10, -6),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.24, 0.3),
		Rate = math.max(budget:take("particles", 30) / math.max(windUp, 0.1), 1),
		LockedToPart = true,
	})
	motes.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	local mist = Common.emitter(
		att,
		Frost.mist({
			LightEmission = 0.15,
			LightInfluence = 0.6,
			Size = Common.nseq({ { 0, 0.6 }, { 1, 2 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.65 }, { 1, 1 } }),
			Speed = NumberRange.new(0.3, 1),
			Acceleration = Vector3.new(0, -4, 0),
			Lifetime = NumberRange.new(0.5, 0.8),
			Rate = 10,
		})
	)
	local light = if budget:take("lights", 1) > 0 then Common.light(holder, el.Light, 8, 0.3) else nil
	local stones: { BasePart } = {}
	for i = 1, (opts.stones or 0) do
		local s = Mesh.clone("Rock" .. math.random(1, 4), { Material = Enum.Material.Slate, Color = GK.STONE })
		if s then
			s.Size = s.Size * (0.14 + math.random() * 0.08)
			s:SetAttribute("A", i / opts.stones * math.pi * 2)
			table.insert(stones, s)
		end
	end
	Common.sound("ShardCast", holder)
	local t0 = os.clock()
	local done = false
	local spin = Mesh.randomTurn()
	Kit.every(function(_dt, t)
		if done or Common.cancelledSince(char, t0) then
			return false
		end
		local p = char.Parent and opts.point(char)
		if not p then
			return true
		end
		local k = math.min(t / windUp, 1)
		holder.CFrame = CFrame.new(p)
		if chunk and chunk.part.Parent and t > 0.32 then
			chunk.place((opts.from or 0.3) + (1 - (opts.from or 0.3)) * k)
		end
		if chunk and chunk.part.Parent then
			chunk.setBase(CFrame.new(p - Vector3.new(0, size * chunk.k * 0.5, 0)) * CFrame.Angles(0, t * 1.5, 0) * spin)
		end
		if light then
			light.Brightness = 0.3 + 0.9 * k
		end
		for _, s in ipairs(stones) do
			if s.Parent then
				local a = (s:GetAttribute("A") :: number) + t * 2.2
				local r = size * 0.9 + 0.4
				s.CFrame = CFrame.new(p + Vector3.new(math.cos(a) * r, math.sin(t * 3 + a) * 0.25, math.sin(a) * r))
					* s.CFrame.Rotation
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
			motes.Enabled = false
			mist.Enabled = false
			Common.cleanup(holder, 1)
			if light then
				Common.tween(light, 0.2, { Brightness = 0 })
			end
			if chunk and chunk.part.Parent then
				if cancelled then
					Kit.removeInOrder({ chunk.part }, 0, "ice", { el = el, color = Frost.ICE, core = Frost.EDGE })
					Common.sound("CastFizzle", holder)
				else
					chunk.part:Destroy() -- released: the spell's own release covers the swap
				end
			end
			for _, s in ipairs(stones) do
				Common.tween(s, 0.3, { Transparency = 1 })
				Common.cleanup(s, 0.35)
			end
		end,
	}
end

-- Frost creeping over the ground round `opts.center(char)` (default the feet) out to opts.radius, stones and ice
-- chips torn off the floor hanging round it, cold mist sinking off the body, the ground trembling, a cold floor
-- light growing. opts.points (optional) = function(char) -> { Vector3 }: extra spots that frost and tremble (a
-- wall's line). Returns { stop(cancelled) }.
function GK.groundCharge(data, windUp: number, opts: any?)
	local o = opts or {}
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el = Common.element(data.spell)
	local mine = Kit.isMine(char)
	local budget = Kit.budget.new(root.Position, mine)
	local feet, normal = Frost.groundUnder(root.Position, char)
	local center: Vector3 = if o.center then o.center(char) or feet else feet
	local radius: number = o.radius or 6
	local t0 = os.clock()
	Kit.groundMark("frost", center, normal, radius * 2, { el = el, life = windUp + 1.2, budget = budget })
	local spots: { Vector3 } = if o.points then o.points(char) else {}
	for _, p in ipairs(spots) do
		Kit.groundMark("frost", p, normal, 4, { el = el, life = windUp + 1.4, budget = budget })
	end
	local floaters: { BasePart } = {}
	local n = math.max(2, math.floor((o.floaters or 6) * budget.lod + 0.5))
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + math.random() * 0.4
		local from = center + Frost.outDir(normal, a) * (1.6 + math.random() * 1.8)
		local isIce = i % 2 == 0
		local p = if isIce
			then Mesh.clone("IceChunk", { Material = Enum.Material.Glass, Color = el.Secondary, Transparency = 0.25 })
			else Mesh.clone("Rock" .. math.random(1, 4), { Material = Enum.Material.Slate, Color = GK.STONE })
		if p then
			p.Size = p.Size * (if isIce then 0.4 else 0.16 + math.random() * 0.1)
			p.CFrame = CFrame.new(from) * Mesh.randomTurn()
			p:SetAttribute("Home", from)
			p:SetAttribute("Rise", 0.8 + math.random() * 1.6)
			table.insert(floaters, p)
		end
	end
	local att = Instance.new("Attachment")
	att.Parent = root
	local mist = Common.emitter(
		att,
		Frost.mist({
			Rate = 10,
			LightEmission = 0.2,
			Size = Common.nseq({ { 0, 1 }, { 1, 2.4 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.7 }, { 1, 1 } }),
			Speed = NumberRange.new(1, 2),
			Acceleration = Vector3.new(0, -3, 0),
			SpreadAngle = Vector2.new(180, 180),
			Lifetime = NumberRange.new(0.6, 0.9),
		})
	)
	local light = Kit.floorLight(center, el.Light, radius * 1.6, 1.6, 0.45, { budget = budget, grow = windUp })
	Common.sound("SlamCharge", root)
	local done = false
	Kit.every(function(_dt, t)
		if done or Common.cancelledSince(char, t0) then
			return false
		end
		local k = math.min(t / windUp, 1)
		for _, p in ipairs(floaters) do
			if p.Parent then
				local home: Vector3 = p:GetAttribute("Home")
				local rise: number = p:GetAttribute("Rise")
				local shake = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 0.14 * k
				p.CFrame = CFrame.new(home + normal * (rise * (1 - (1 - k) ^ 2)) + shake) * p.CFrame.Rotation
			end
		end
		return true
	end)
	task.delay(windUp * 0.5, function()
		if done then
			return
		end
		for i, p in ipairs(if #spots > 0 then spots else { center }) do
			if i % 2 == 1 then
				Kit.flipBurst(p + normal * 0.4, "DustBurst", 1, {
					Color = ColorSequence.new(GK.DUST),
					Size = Common.nseq({ { 0, 1.3 }, { 1, 3 } }),
					Speed = NumberRange.new(2, 4),
					SpreadAngle = Vector2.new(70, 70),
					Lifetime = NumberRange.new(0.45, 0.6),
				}, { budget = budget })
			end
		end
	end)
	return {
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			mist.Enabled = false
			Common.cleanup(att, 1)
			Kit.popLight(light, cancelled)
			if cancelled then
				Common.sound("CastFizzle", center)
			end
			for _, p in ipairs(floaters) do -- dropped (cancel) or hurled into the ground (release)
				local from = p.Position
				local down = if cancelled then 0.45 else 0.1
				Common.tween(
					p,
					down,
					{ CFrame = CFrame.new(from - normal * 2.2) * p.CFrame.Rotation },
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.In
				)
				Common.tween(p, down, { Transparency = 1 })
				Common.cleanup(p, down + 0.05)
			end
		end,
	}
end

-- ===== a struck body =====

function GK.hit(point: Vector3, el, data)
	local budget = Kit.budget.new(point, false)
	local _, att = Common.anchor(CFrame.new(point), 1.5)
	Frost.chips(att, budget:take("particles", 10), {
		Speed = NumberRange.new(8, 16),
		SpreadAngle = Vector2.new(180, 180),
		Size = Common.nseq({ { 0, 0.5 }, { 1, 0.1 } }),
	})
	Frost.puff(point, 2, 1.8, budget)
	FR.overlay(data and data.victim, el.Primary)
end

return GK
