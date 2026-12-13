-- Frost Cage look (Epic, Element + Technique: Frost + Rain + Wall, Source "RightHand", pose "FrostCage"; Epic pilot
-- 2026-12-10). "Walls drop from the sky around the target, in Frost. Adds Slow." Server: Forms/Cage (a square
-- marks the spot for Warning seconds, four walls fall and stab into the ground round it: real solid parts, with a
-- solid lid and floor, that box in whoever is inside; then W-040: they topple inward onto whoever is still there),
-- option Chill: the cold slows everyone inside again every second. Frost's look language (Fx/Frost.luau): clear
-- cyan ice with near-white edges, frost mist as the cover, a cold navy as the dark neighbour, glints.
--
-- Charge (Charge.luau OWN -> charge): the right arm rises overhead; cold gathers in the palm (Frost.palmCharge:
--   sparkle motes pulled in, cold breath sinking off the hand), a small ice crystal pops in on the palm.
-- Warning (SpellStep "cast"): frost spreads over the ground where the cage will land (a white frost sheet, a
--   faint navy stain) and cold mist creeps in round its edge; high above, four walls of jagged ice bars (Blender
--   "EpicIceBars", clear ice with a thin white-cyan rim) form out of a mist puff each, faint, and hang there.
-- Fall: they drop (faster and faster) and stab into the ground on the warning's last frame: a star at each foot,
--   ice chips and mist thrown out, shards, a cold world dim (short), the bodies inside flash ice blue. A lid of ice
--   bars caps it (the server's solid lid).
-- Standing: the ice glows a little and the glow breathes down toward the Dark navy; mist sinks off the bars and
--   pools on the floor inside; frost motes glint; the floor stays frosted.
-- Chill: every second a breath of cold mist rolls through the inside (the Slow being given again).
-- Crash (SpellStep "crash", W-040): the ice heats white, cracks and the walls tip inward together and burst into
--   ice chunks over the middle: a star, shards, a mist cloud, a frost ring over the ground; whoever is inside
--   flashes blue. A frost stain is left on the ground.

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Targets = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Modules.Targets)

local FrostCage = {}

local WHITE = Color3.new(1, 1, 1)
local SKY = 22 -- studs above their landing spot the walls form

type Piece = { ice: BasePart, rim: BasePart?, off: CFrame }
type State = {
	frames: { CFrame }, -- each wall's standing frame (centre), LookVector toward the middle
	lid: CFrame,
	pieces: { { Piece } },
	drop: number,
	lean: number,
	h: number,
	half: number,
	gone: boolean,
	crashed: boolean,
	emitters: { ParticleEmitter },
}
local states: { [Instance]: { [number]: State } } = setmetatable({}, { __mode = "k" }) :: any

-- the same four frames as the server (Forms/Cage.walls)
local function frames(base: CFrame, half: number, height: number): { CFrame }
	local list = {}
	for k = 0, 3 do
		local turn = base * CFrame.Angles(0, k * math.pi / 2, 0)
		local at = turn * CFrame.new(0, height / 2, -half)
		table.insert(list, CFrame.lookAt(at.Position, at.Position - turn.LookVector))
	end
	return list
end

-- one panel of ice bars, size = (width, height, thickness), its centre at cf
local function iceBars(cf: CFrame, size: Vector3, el): Piece?
	local ice = Mesh.clone("EpicIceBars", {
		Material = Enum.Material.Glass,
		Color = Frost.ICE,
		Transparency = 1,
	})
	if not ice then
		local p = Common.part({ Size = size, CFrame = cf, Color = Frost.ICE, Transparency = 1 })
		p.Material = Enum.Material.Ice
		return { ice = p, off = CFrame.identity }
	end
	ice.Size = Vector3.new(size.X, size.Y, size.Z * 1.6)
	ice.CFrame = cf
	ice.CastShadow = false
	local rim = Mesh.clone("EpicIceBars", { Material = Enum.Material.Neon, Color = el.Secondary, Transparency = 1 })
	if rim then
		rim.Size = ice.Size * Vector3.new(1.01, 1.01, 1.08)
		rim.CFrame = cf
	end
	return { ice = ice, rim = rim, off = CFrame.identity }
end

local function place(s: State)
	for i, f in ipairs(s.frames) do
		-- tip inward about the wall's foot (lean < 0 = toward the middle)
		local foot = f * CFrame.new(0, -s.h / 2, 0)
		local cf = foot * CFrame.Angles(s.lean, 0, 0) * CFrame.new(0, s.h / 2, 0) + Vector3.new(0, s.drop, 0)
		for _, p in ipairs(s.pieces[i] or {}) do
			p.ice.CFrame = cf * p.off
			if p.rim then
				p.rim.CFrame = cf * p.off
			end
		end
	end
	local lidPieces = s.pieces[5]
	if lidPieces and s.lean == 0 then
		for _, p in ipairs(lidPieces) do
			p.ice.CFrame = s.lid * p.off + Vector3.new(0, s.drop, 0)
			if p.rim then
				p.rim.CFrame = p.ice.CFrame
			end
		end
	end
end

local function allPieces(s: State): { Piece }
	local out = {}
	for _, list in ipairs(s.pieces) do
		for _, p in ipairs(list) do
			table.insert(out, p)
		end
	end
	return out
end

-- ===== charge =====

function FrostCage.charge(data, windUp: number)
	return Frost.palmCharge(data, windUp, {
		pieces = { { name = "IceChunk", rel = CFrame.new(0, 0.3, 0), length = 0.6 } },
		motes = 30,
	})
end

-- ===== the warning and the fall =====

function FrostCage.cast(data)
	local el = Common.element(data.spell)
	local char: Model? = data.caster
	local base: CFrame = data.base
	local half: number = data.half
	local h: number = data.height
	local t: number = data.thick
	local warning: number = data.warning or 0.8
	local fall: number = data.fall or 0.3
	local duration: number = data.duration or 3
	local center = base.Position
	local budget = Kit.budget.new(center, Kit.isMine(char))
	local lod = budget.lod
	local g = Kit.findGround(center + Vector3.yAxis, Vector3.yAxis, 6)
	local up = if g then g.normal else Vector3.yAxis
	local landAt = warning + fall
	local life = landAt + duration + 3

	-- the telegraph: frost spreading where it will land, mist creeping in round the edge
	Kit.groundMark("frost", center, up, half * 2.6, { el = el, life = landAt + duration + 1.5, budget = budget })
	local edge = Common.part({
		Size = Vector3.new(half * 2.2, 0.2, half * 2.2),
		CFrame = base + up * 0.4,
		Transparency = 1,
	})
	local creep = Common.emitter(
		edge,
		Frost.mist({
			Size = Common.nseq({ { 0, 1.5 }, { 1, 3.5 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.7 }, { 1, 1 } }),
			Speed = NumberRange.new(0.3, 1),
			EmissionDirection = Enum.NormalId.Top,
			Lifetime = NumberRange.new(1, 1.4),
			Rate = if lod >= 1 then 10 else 4,
		})
	)
	Common.cleanup(edge, life)
	Common.sound("RainWarn", center)

	-- the walls (and the lid) form high above out of mist puffs, faint
	local fr = frames(base, half, h)
	local s: State = {
		frames = fr,
		lid = base * CFrame.new(0, h + t / 2, 0) * CFrame.Angles(math.pi / 2, 0, 0),
		pieces = {},
		drop = SKY,
		lean = 0,
		h = h,
		half = half,
		gone = false,
		crashed = false,
		emitters = { creep },
	}
	for i, f in ipairs(fr) do
		local p = iceBars(f, Vector3.new(half * 2 + t, h, t), el)
		s.pieces[i] = if p then { p } else {}
		Frost.puff(f.Position + Vector3.new(0, SKY, 0), if lod >= 1 then 5 else 2, 3, budget)
	end
	local lid = iceBars(s.lid, Vector3.new(half * 2 + t, half * 2 + t, t), el)
	s.pieces[5] = if lid then { lid } else {}
	if char and data.seq then
		states[char] = states[char] or {}
		states[char][data.seq] = s
	end
	local pieces = allPieces(s)
	for _, p in ipairs(pieces) do
		Common.cleanup(p.ice, life)
		if p.rim then
			Common.cleanup(p.rim, life)
		end
	end
	place(s)
	Kit.starFlash(center + up * SKY, el.Secondary, 6, 2, { pop = false })

	local landed = false
	local function land()
		landed = true
		s.drop = 0
		place(s)
		creep.Enabled = false
		for _, f in ipairs(fr) do
			local foot = (f * CFrame.new(0, -h / 2, 0)).Position
			Kit.starFlash(foot + up * 0.8, el.Primary, 5, 2, { pop = false })
			Frost.puff(foot + up * 0.5, if lod >= 1 then 6 else 3, 2.5, budget)
			Frost.shatter(foot + up * 0.5, (up - f.LookVector).Unit, if lod >= 1 then 4 else 2, 0.6, 18)
		end
		Kit.stage({ from = center, hold = 0.12, worldOnly = true, tint = el.Light, pulse = false })
		Kit.floorLight(center, el.Light, 14, 1.8, 0.5, { budget = budget })
		Frost.frostSheet(center, up, half * 2.6, duration + 1, el)
		Frost.hitNear(center, half + 0.5, char, el)
		Common.shake(0.5, 0.3, center, 50)
		Common.sound("ShardImpact", center)
		Common.sound("WallUp", center)
		-- mist sinking off the bars, pooling inside
		local pool =
			Common.part({ Size = Vector3.new(half * 1.8, 0.2, half * 1.8), CFrame = base + up * 0.3, Transparency = 1 })
		local mist = Common.emitter(
			pool,
			Frost.mist({
				Size = Common.nseq({ { 0, 1.5 }, { 1, 3 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.75 }, { 1, 1 } }),
				Speed = NumberRange.new(0.2, 0.8),
				Lifetime = NumberRange.new(1, 1.5),
				Rate = if lod >= 1 then 8 else 3,
			})
		)
		table.insert(s.emitters, mist)
		Common.cleanup(pool, duration + 3)
	end

	local nextChill = 1
	Kit.every(function(dt, tt)
		if s.gone then
			return false
		end
		if not landed then
			if tt < warning then
				-- forming: fade in faint, hanging
				local k = math.clamp(tt / math.max(warning, 0.05), 0, 1)
				for _, p in ipairs(pieces) do
					p.ice.Transparency = 1 - 0.5 * k
					if p.rim then
						p.rim.Transparency = 1 - 0.3 * k
					end
				end
				return true
			end
			-- the drop: faster and faster, landing on the warning's last frame
			local k = math.clamp((tt - warning) / math.max(fall, 0.05), 0, 1)
			s.drop = SKY * (1 - k * k)
			for _, p in ipairs(pieces) do
				p.ice.Transparency = 0.5 - 0.2 * k
				if p.rim then
					p.rim.Transparency = 0.7 + 0.05 * k
				end
			end
			place(s)
			if k >= 1 then
				land()
			end
			return true
		end
		if s.crashed then
			return false
		end
		-- standing: the rim breathes from cyan-white down toward the Dark navy
		local br = 0.5 + 0.5 * math.sin((tt - landAt) * 2.2)
		local col = el.Secondary:Lerp(el.Dark, 0.55 * br)
		for _, p in ipairs(pieces) do
			if p.rim then
				p.rim.Color = col
				p.rim.Transparency = 0.72 + 0.1 * br
			end
		end
		-- the chill: a breath of cold mist through the inside every second
		nextChill -= dt
		if nextChill <= 0 then
			nextChill = 1
			Frost.puff(center + up * 1, if lod >= 1 then 5 else 2, 2.2, budget, {
				Speed = NumberRange.new(2, 5),
				Transparency = Common.nseq({ { 0, 0.6 }, { 1, 1 } }),
			})
			for _, body in ipairs(Targets.all()) do
				local r = body ~= char and Targets.root(body)
				if r then
					local o = base:PointToObjectSpace(r.Position)
					if math.abs(o.X) <= half and math.abs(o.Z) <= half and o.Y > -3 and o.Y < h then
						Kit.hitOverlay(body, el.Primary, 0.35)
					end
				end
			end
		end
		return tt < life
	end)
end

-- ===== the crash =====

function FrostCage.crash(data)
	local el = Common.element(data.spell)
	local char: Model? = data.caster
	local list = char and states[char]
	local s = list and data.seq and list[data.seq]
	if list and data.seq then
		list[data.seq] = nil
	end
	local base: CFrame = data.base
	local half: number = data.half
	local center = base.Position
	local fall: number = data.fall or 0.3
	local budget = Kit.budget.new(center, Kit.isMine(char))
	local lod = budget.lod
	local g = Kit.findGround(center + Vector3.yAxis, Vector3.yAxis, 6)
	local up = if g then g.normal else Vector3.yAxis
	local function land()
		Kit.starFlash(center + up * 1.2, el.Secondary, 9, 3)
		Kit.floorLight(center, el.Light, 13, 2, 0.5, { budget = budget })
		Frost.hitNear(center, half + 1, char, el)
		if s then
			for i, f in ipairs(s.frames) do
				local mid = (f * CFrame.new(0, -s.h / 2, -s.h / 2)).Position
				Frost.shatter(mid + up * 0.8, up, if lod >= 1 then 6 else 3, 0.9, 22)
				for _, p in ipairs(s.pieces[i] or {}) do
					p.ice:Destroy()
					if p.rim then
						p.rim:Destroy()
					end
				end
			end
			for _, e in ipairs(s.emitters) do
				e.Enabled = false
			end
			s.gone = true
		end
		Frost.puff(center + up * 1.5, if lod >= 1 then 10 else 5, 4, budget)
		Kit.groundMark("frost", center, up, half * 3.2, { el = el, budget = budget })
		local _, att = Common.anchor(CFrame.lookAt(center + up * 0.6, center + up * 3), 2)
		Frost.chips(att, if lod >= 1 then 24 else 10, {
			SpreadAngle = Vector2.new(80, 80),
			Speed = NumberRange.new(14, 28),
		})
		Common.sound("ShardImpact", center)
		Common.sound("WallBreak", center)
		Common.shake(0.55, 0.3, center, 50)
	end
	if not s or s.gone then
		land()
		return
	end
	s.crashed = true
	-- the lid bursts first, the ice heats white and cracks
	for _, p in ipairs(s.pieces[5] or {}) do
		Frost.shatter(p.ice.Position, up, if lod >= 1 then 5 else 2, 0.7, 14)
		p.ice:Destroy()
		if p.rim then
			p.rim:Destroy()
		end
	end
	s.pieces[5] = nil
	for i = 1, 4 do
		for _, p in ipairs(s.pieces[i] or {}) do
			if p.rim then
				p.rim.Color = WHITE
				Common.tween(p.rim, fall, { Transparency = 0.45 })
			end
		end
	end
	Kit.every(function(_dt, tt)
		local k = math.clamp(tt / math.max(fall, 0.05), 0, 1)
		s.lean = -(math.pi / 2) * k * k -- tipping inward, faster and faster
		place(s)
		if k >= 1 then
			land()
			return false
		end
		return true
	end)
end

-- ===== bodies hit =====

function FrostCage.hit(point: Vector3, el, data)
	local victim = data and data.victim
	if victim then
		Kit.hitOverlay(victim, el.Primary)
	end
	Kit.starFlash(point, el.Secondary, 2.5, 2, { pop = false })
	local _, att = Common.anchor(CFrame.new(point), 1.5)
	Frost.chips(att, 8)
end

return FrostCage
