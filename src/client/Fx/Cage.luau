-- Cage look (Rare Technique, Wall + Rain, cast in Arcane, Source "RightHand", pose "Cage"; Phase E wave 2).
-- "Walls drop from the sky around the target" (Wizard Combo Spells §5 row 23). Server: Forms/Cage (a square marks
-- the spot for Warning seconds, four walls fall and stab into the ground round it: real solid parts that box in
-- whoever is inside, then W-040: they topple inward onto whoever is still there).
--
-- Charge (Charge.luau OWN -> Cage.charge): the right arm rises overhead, palm up; a white-hot knot on the palm
--   (Arcane charge, a gold ring).
-- Warning (SpellStep "cast"): the hand closes into a fist; a rune circle and a square of thin glowing lines draw
--   themselves on the ground where the walls will land, small stars running along the lines; high above, the four
--   walls appear under stars, faint, and hang there.
-- Fall: they drop (faster and faster) and stab into the ground on the warning's last frame: a star at each foot,
--   streak sparks, thin shock rings, cracks and dust, a short world dim; the bodies inside flash blue.
-- Standing: each wall is a see-through crystal slab (Blender "CrystalPanel", lit, not Neon) inside a frame of thin
--   bars (Blender "CageBars", see-through cyan Neon) with a white-hot top edge; the glow breathes down toward navy,
--   motes drift up the faces.
-- Crash (SpellStep "crash", W-040): the walls tip inward together and slam flat onto the middle: a star, the slabs
--   and bars burst into crystal splinters, thin shock rings, dust and a navy puff; whoever is inside flashes blue.

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local TechniqueFx = require(script.Parent.TechniqueFx)

local Cage = {}

local WHITE = Arcane.WHITE
local SKY = 22 -- studs over their landing spot the walls appear

type Wall = { cf: CFrame, parts: { { part: BasePart, off: CFrame } } }
type State = {
	walls: { Wall },
	drop: number, -- studs the walls are still above the ground
	lean: number, -- radians tipped inward (crash)
	h: number,
	t: number,
	crashed: boolean,
	gone: boolean,
	emitters: { ParticleEmitter },
	glows: { BasePart },
}
local states: { [Instance]: { [number]: State } } = setmetatable({}, { __mode = "k" }) :: any

-- the same four frames as the server (Forms/Cage.walls): each looks inward (LookVector toward the middle)
local function frames(base: CFrame, half: number, height: number): { CFrame }
	local list = {}
	for k = 0, 3 do
		local turn = base * CFrame.Angles(0, k * math.pi / 2, 0)
		local at = turn * CFrame.new(0, height / 2, -half)
		table.insert(list, CFrame.lookAt(at.Position, at.Position - turn.LookVector))
	end
	return list
end

function Cage.charge(data, windUp: number)
	return Arcane.palmCharge(data, windUp, { size = 0.34, rings = 2, cage = 1.4 })
end

-- the drawn frame of one wall: lifted by `drop`, tipped inward by `lean` about its inner bottom edge
local function drawn(s: State, cf: CFrame): CFrame
	local pivot = cf * CFrame.new(0, -s.h / 2, -s.t / 2)
	return pivot * CFrame.new(0, s.drop, 0) * CFrame.Angles(s.lean, 0, 0) * CFrame.new(0, s.h / 2, s.t / 2)
end

local function placeAll(s: State)
	for _, w in ipairs(s.walls) do
		local d = drawn(s, w.cf)
		for _, p in ipairs(w.parts) do
			if p.part.Parent then
				p.part.CFrame = d * p.off
			end
		end
	end
end

-- a thin glowing rune line on the ground from a to b (white core, cyan glow); returns its parts
local function runeLine(a: Vector3, b: Vector3, up: Vector3, el): { BasePart }
	local d = b - a
	local mid = (a + b) / 2 + up * 0.06
	local cf = CFrame.lookAt(mid, mid + d, up)
	local core = Common.part({ Size = Vector3.new(0.08, 0.05, d.Magnitude), CFrame = cf, Color = WHITE })
	local glow = Common.part({
		Size = Vector3.new(0.5, 0.03, d.Magnitude + 0.3),
		CFrame = cf,
		Color = el.Secondary,
		Transparency = 0.55,
	})
	return { core, glow }
end

function Cage.cast(data)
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
	local g = Ground.find(center + Vector3.yAxis, Vector3.yAxis, 6)
	local up = if g then g.normal else Vector3.yAxis
	local landAt = warning + fall
	local life = landAt + duration + 3

	-- the telegraph: a rune in the middle, a square of thin lines where the walls will stand
	local sig = Arcane.sigil(center, up, half * 1.5, { el = el, life = landAt + 0.1, spin = 1 })
	local lines = {}
	local corners = {}
	for k = 0, 3 do
		corners[k + 1] = (base * CFrame.Angles(0, k * math.pi / 2, 0) * CFrame.new(-half, 0, -half)).Position
	end
	for i = 1, 4 do
		for _, p in ipairs(runeLine(corners[i], corners[i % 4 + 1], up, el)) do
			table.insert(lines, p)
		end
	end
	local nextStar = 0
	Kit.every(function(dt, tt)
		if tt >= landAt then
			for _, p in ipairs(lines) do
				p:Destroy()
			end
			return false
		end
		for i, p in ipairs(lines) do
			if i % 2 == 0 then
				p.Transparency = 0.55 - 0.25 * (tt / landAt) + math.sin(tt * 20) * 0.08
			end
		end
		nextStar -= dt
		if nextStar <= 0 then
			nextStar = 0.07
			local i = math.random(1, 4)
			local q = corners[i]:Lerp(corners[i % 4 + 1], math.random())
			Kit.starFlash(q + up * 0.25, el.Secondary, 1.6, 2, { pop = false, streak = false })
		end
		return true
	end)
	Common.sound("RainWarn", center)

	-- the walls, high above
	local s: State = {
		walls = {},
		drop = SKY,
		lean = 0,
		h = h,
		t = t,
		crashed = false,
		gone = false,
		emitters = {},
		glows = {},
	}
	local w = half * 2 + t
	for _, cf in ipairs(frames(base, half, h)) do
		local wall: Wall = { cf = cf, parts = {} }
		local function add(p: BasePart?, off: CFrame)
			if p then
				Common.cleanup(p, life)
				table.insert(wall.parts, { part = p, off = off })
			end
		end
		local slab = Mesh.clone("CrystalPanel", {
			Material = Enum.Material.SmoothPlastic,
			Color = el.Primary:Lerp(el.Secondary, 0.45),
			Transparency = 0.64,
			Reflectance = 0.25,
		})
		if slab then
			slab.Size = Vector3.new(w, h * 1.05, t * 1.4)
			add(slab, CFrame.new(0, h * 0.025, 0))
		else
			add(
				Common.part({
					Size = Vector3.new(w, h, t),
					Color = el.Primary,
					Material = Enum.Material.SmoothPlastic,
					Transparency = 0.8,
				}),
				CFrame.identity
			)
		end
		local bars = Arcane.neon("CageBars", el.Secondary, 0.62)
		if bars then
			bars.Size = Vector3.new(w * 0.96, h, t * 0.5)
			add(bars, CFrame.new(0, 0, -t * 0.1))
			table.insert(s.glows, bars)
		end
		add(Common.part({ Size = Vector3.new(w, 0.12, t * 0.5), Color = WHITE }), CFrame.new(0, h / 2, 0)) -- top edge
		table.insert(s.walls, wall)
		Kit.starFlash((cf + Vector3.new(0, SKY, 0)).Position, el.Secondary, 6, 2, { pop = false })
	end
	placeAll(s)
	-- the lid (owner 2026-12-10: no jumping out; the server puts a solid lid and floor on the cage): a thin
	-- see-through crystal sheet that snaps shut over the top as the walls land
	task.delay(landAt, function()
		local lidCf = base * CFrame.new(0, h + t / 2, 0)
		local lid = Mesh.clone("CrystalPanel", {
			Material = Enum.Material.SmoothPlastic,
			Color = el.Primary:Lerp(el.Secondary, 0.45),
			Transparency = 0.72,
			Reflectance = 0.25,
		}) or Common.part({ Color = el.Primary, Material = Enum.Material.SmoothPlastic, Transparency = 0.8 })
		lid.Size = Vector3.new(w, w, t)
		lid.CFrame = lidCf * CFrame.Angles(math.pi / 2, 0, 0)
		Common.cleanup(lid, duration + 0.1)
		local edge = Common.part({ Size = Vector3.new(w, 0.1, w), Color = el.Secondary, Transparency = 0.85 })
		edge.Material = Enum.Material.Neon
		edge.CFrame = lidCf
		Common.cleanup(edge, duration + 0.1)
		Kit.starFlash(lidCf.Position, el.Secondary, 5, 2, { pop = false })
	end)
	if char and data.seq then
		local list = states[char] or {}
		states[char] = list
		list[data.seq] = s
		task.delay(life, function()
			if list[data.seq] == s then
				list[data.seq] = nil
			end
		end)
	end

	local landed = false
	Kit.every(function(_dt, tt)
		if s.gone then
			return false
		end
		if tt < warning then -- hanging, sinking a little
			s.drop = SKY - 2 * (tt / warning)
			placeAll(s)
			return true
		end
		if not landed then
			local k = math.clamp((tt - warning) / fall, 0, 1)
			s.drop = (SKY - 2) * (1 - k * k)
			placeAll(s)
			if k < 1 then
				return true
			end
			landed = true
			s.drop = 0
			placeAll(s)
			if sig then
				sig:stop()
			end
			-- the landing: a star at each foot, sparks, rings, cracks, dust
			Kit.stage({ from = center, hold = 0.1, worldOnly = true, tint = el.Light })
			for _, wl in ipairs(s.walls) do
				local foot = (wl.cf * CFrame.new(0, -h / 2, 0)).Position
				Kit.starFlash(foot + up * 0.8, el.Secondary, 7, 3, { pop = false })
				Kit.sparks(foot + up * 0.3, 12, {
					el = el,
					color = el.Secondary,
					dir = up,
					spread = 70,
					speed = { 25, 50 },
					gravity = 50,
					budget = budget,
				})
				if g then
					Ground.crack(
						foot,
						up,
						w * 0.45,
						{ glow = el.Primary, glowCore = WHITE, glowTime = 0.8, life = duration }
					)
				end
			end
			Arcane.shockRings(center, up, half * 2, el, 0.32)
			Kit.floorLight(center, el.Light, 14, 2, 0.6, { budget = budget })
			if g then
				local dust = g.color:Lerp(Arcane.DUST, 0.6)
				local ring, ringAtt = Common.anchor(CFrame.new(center + up * 0.6), 3)
				ring.Size = Vector3.new(half * 2, 0.2, half * 2)
				ringAtt:Destroy()
				Kit.flipBurst(ring, "DustBurst", 14, {
					Color = ColorSequence.new(dust),
					Shape = Enum.ParticleEmitterShape.Box,
					ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
					SpreadAngle = Vector2.new(70, 70),
					Speed = NumberRange.new(6, 12),
					Drag = 3,
					Size = Common.nseq({ { 0, 2 }, { 1, 5.5 } }),
					Transparency = Common.nseq({ { 0, 1 }, { 0.12, 0.45 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.9, 1.3),
				}, { budget = budget })
			end
			Arcane.overlayNear(center, half + 1.5, char, TechniqueFx.overlay(el), 0)
			Common.sound("SlamImpact", center)
			Common.shake(0.45, 0.3, center, 50)
			-- motes drifting up the faces while it stands
			if lod >= 0.5 then
				for _, wl in ipairs(s.walls) do
					local first = wl.parts[1] and wl.parts[1].part
					if first then
						table.insert(
							s.emitters,
							Common.emitter(first, {
								Texture = Common.Tex.Specs,
								Rate = 10 * lod,
								Color = Common.seq(WHITE, el.Secondary),
								Size = Common.nseq({ { 0, 0.2 }, { 1, 0 } }),
								Speed = NumberRange.new(0.5, 1.5),
								Acceleration = Vector3.new(0, 4, 0),
								Lifetime = NumberRange.new(0.6, 1),
								SpreadAngle = Vector2.new(180, 180),
							})
						)
					end
				end
			end
			return true
		end
		-- standing: the bars' glow breathes down toward navy
		if not s.crashed then
			local k = math.clamp((tt - landAt) / math.max(duration, 0.5), 0, 1)
			local breath = 0.5 + 0.5 * math.sin((tt - landAt) * 5)
			for _, b in ipairs(s.glows) do
				b.Color = el.Secondary:Lerp(el.Dark, 0.25 + 0.45 * k * (0.6 + 0.4 * breath))
				b.Transparency = 0.62 + 0.12 * k
			end
		end
		return tt < life
	end)
end

function Cage.crash(data)
	local el = Common.element(data.spell)
	local char: Model? = data.caster
	local list = char and states[char]
	local s = list and data.seq and list[data.seq]
	local base: CFrame = data.base
	local half: number = data.half
	local center = base.Position
	local fall: number = data.fall or 0.35
	local budget = Kit.budget.new(center, Kit.isMine(char))
	local lod = budget.lod
	local g = Ground.find(center + Vector3.yAxis, Vector3.yAxis, 6)
	local up = if g then g.normal else Vector3.yAxis
	local function land()
		Kit.starFlash(center + up * 1.2, el.Secondary, 10, 3)
		Arcane.shockRings(center, up, half * 1.6, el, 0.32)
		Arcane.overlayNear(center, half + 1, char, TechniqueFx.overlay(el), 0)
		if s then
			for _, wl in ipairs(s.walls) do
				local mid = (wl.cf * CFrame.new(0, -s.h / 2, -s.h / 2)).Position
				Arcane.shatter(
					mid + up * 0.6,
					if lod >= 1 then 5 else 2,
					el,
					{ dir = up, spread = 0.9, speed = { 12, 26 } }
				)
				for _, p in ipairs(wl.parts) do
					p.part:Destroy()
				end
			end
			for _, e in ipairs(s.emitters) do
				e.Enabled = false
			end
			s.gone = true
		end
		if g then
			local _, att = Common.anchor(CFrame.lookAt(center + up * 0.5, center + up * 2), 3)
			Kit.flipBurst(att, "DustBurst", 12, {
				Color = ColorSequence.new(g.color:Lerp(Arcane.DUST, 0.6)),
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(85, 85),
				Speed = NumberRange.new(10, 18),
				Drag = 3,
				Size = Common.nseq({ { 0, 2.5 }, { 1, 6.5 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.12, 0.45 }, { 1, 1 } }),
				Lifetime = NumberRange.new(1, 1.4),
			}, { budget = budget })
			Kit.flipBurst(
				att,
				"SmokeRoll",
				3,
				Arcane.smoke(el.Dark, {
					Size = Common.nseq({ { 0, 2.5 }, { 1, 5 } }),
					Speed = NumberRange.new(2, 5),
					Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.8, 1.1),
				}),
				{ budget = budget }
			)
		end
		Kit.floorLight(center, el.Light, 12, 2, 0.5, { budget = budget })
		Common.sound("WallBreak", center)
		Common.shake(0.5, 0.3, center, 50)
	end
	if not s or s.gone then
		land()
		return
	end
	s.crashed = true
	for _, b in ipairs(s.glows) do -- it charges up as it tips: bars brighter
		Common.tween(b, 0.12, { Transparency = 0.4, Color = el.Secondary })
	end
	Kit.every(function(_dt, tt)
		local k = math.clamp(tt / fall, 0, 1)
		s.lean = -(math.pi / 2) * k * k -- tipping inward, faster and faster
		placeAll(s)
		if k >= 1 then
			land()
			return false
		end
		return true
	end)
end

-- Epic spells built on this Form with their own look (Epic pilot, Element techniques 2): every step goes to
-- Fx/<spell id>.luau (required on use: those modules never require this one)
local EPIC_OWN = { FrostCage = true }
local epicMod: any = Cage
for _, step in ipairs({ "cast", "crash" }) do
	local base = epicMod[step]
	epicMod[step] = function(data, ...)
		if data and EPIC_OWN[data.spell] then
			local m = require(script.Parent:FindFirstChild(data.spell) :: ModuleScript) :: any
			return if m[step] then m[step](data, ...) else nil
		end
		return if base then base(data, ...) else nil
	end
end

return Cage
