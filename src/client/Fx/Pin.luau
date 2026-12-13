-- Pin look (Rare Technique, Wall + Hook, cast in Arcane, Source "RightHand", pose "Pin"; Phase E wave 2).
-- "Pull the target and slam them into a wall" (Wizard Combo Spells §5 row 24). Server: the Hook bolt with Pull
-- (Forms/Bolt) and option Pin (Forms/Pin): when the claw catches someone, a solid wall bursts out of the ground
-- between them and the caster, the pull drags them into it, they are slammed against it and crumple; the wall
-- shatters a moment later.
--
-- Charge (Charge.luau OWN -> Pin.charge): the right arm draws back, the left hand pressed flat toward the floor;
--   a white-hot knot on the right palm (Arcane charge) and a thin rune line drawing itself across the floor a few
--   studs ahead: where the wall will rise.
-- Throw / catch / pull (Fx/Bolt.luau Own -> Pin): Arcane Hook's claw on its chain of light (the Hook's pull, reused
--   as the brief asks).
-- Wall (SpellStep "wall"): the left hand slams down; a crack splits the floor, a dark crystal slab (Blender
--   "CrystalPanel", lit and see-through, NOT a bright panel: it rises close to the caster) bursts up in 0.1 s with
--   only thin white-hot edges and a faint hex lattice, rocks and dust thrown off its foot.
-- Slam (SpellStep "slam"): the body hits the face: a star, crossed crescents, glowing cracks spidering across the
--   slab from the impact, a thin ring on the face, sparks and splinters bursting back, dust shaken down; the wall
--   shudders; the victim flashes blue (only if the server says it hit).
-- Shatter (SpellStep "shatter"): the slab breaks into crystal splinters and dust from the top down.

local Arcane = require(script.Parent.Arcane)
local ArcaneHook = require(script.Parent.ArcaneHook)
local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local TechniqueFx = require(script.Parent.TechniqueFx)

local Pin = {}

local WHITE = Arcane.WHITE

-- ===== the hook (Arcane Hook's claw and chain: the Hook's pull) =====
Pin.muzzle = ArcaneHook.muzzle
Pin.make = ArcaneHook.make
Pin.step = ArcaneHook.step
Pin.stop = ArcaneHook.stop
Pin.late = ArcaneHook.late
Pin.impact = ArcaneHook.impact

-- ===== charge: the palm, and the rune line where the wall will rise =====

function Pin.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local base = Arcane.palmCharge(data, windUp, { size = 0.28, rings = 2, cage = 1.2 })
	if not base or not root then
		return base
	end
	local el, spell = Common.element(data.spell)
	local p = spell.Pin
	local lv = root.CFrame.LookVector
	local fwd = Vector3.new(lv.X, 0, lv.Z)
	fwd = if fwd.Magnitude > 1e-3 then fwd.Unit else Vector3.zAxis
	local at = root.Position + fwd * (p and p.WallAt or 6)
	local look = Ground.find(at, Vector3.yAxis, 8)
	local floor = if look then look.position else at - Vector3.new(0, 3, 0)
	local cf = CFrame.lookAt(floor + Vector3.new(0, 0.06, 0), floor + Vector3.new(0, 0.06, 0) + fwd)
	local w = p and p.Width or 6
	local line = Common.part({ Size = Vector3.new(0.05, 0.05, 0.1), CFrame = cf, Color = WHITE })
	local glow =
		Common.part({ Size = Vector3.new(0.05, 0.03, 0.5), CFrame = cf, Color = el.Secondary, Transparency = 0.6 })
	local done = false
	Kit.every(function(_dt, t)
		if done or not line.Parent then
			return false
		end
		local k = math.clamp(t / math.max(windUp * 0.8, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		line.Size = Vector3.new(math.max(w * e, 0.05), 0.05, 0.1)
		glow.Size = Vector3.new(math.max(w * e, 0.05), 0.03, 0.5 + 0.2 * math.sin(t * 25))
		return t < windUp + 2
	end)
	local cleared = false
	local function clear()
		done = true
		if not cleared then
			cleared = true
			Kit.fade({ line, glow }, 0.15, { thin = "Z" })
		end
	end
	task.delay(windUp + 1.2, clear)
	return {
		position = base.position,
		stop = function(cancelled: boolean)
			base.stop(cancelled)
			if cancelled then
				clear()
			end
		end,
	}
end

-- ===== the wall =====

type State = {
	parts: { BasePart },
	slab: BasePart?,
	hex: BasePart?,
	cf: CFrame,
	size: Vector3,
	gone: boolean,
	shakeUntil: number,
}
local states: { [Instance]: { [number]: State } } = setmetatable({}, { __mode = "k" }) :: any

local function key(data): (any, number?)
	return data.caster, data.seq
end

function Pin.wall(data)
	local el = Common.element(data.spell)
	local char: Model? = data.caster
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local w, h, t = size.X, size.Y, size.Z
	local life: number = (data.life or 1.6) + 1
	local budget = Kit.budget.new(cf.Position, Kit.isMine(char))
	local lod = budget.lod
	local bottom = cf * CFrame.new(0, -h / 2, 0)
	local look = Ground.find(bottom.Position + Vector3.yAxis, Vector3.yAxis, 5)
	local up = if look then look.normal else Vector3.yAxis

	-- the floor splits along the wall's foot
	local half = bottom.RightVector * (w / 2 + 0.6)
	TechniqueFx.crackLine(bottom.Position - half, bottom.Position + half, up, el, { width = 0.3, life = 1.6 })
	Kit.starFlash(bottom.Position + up * 1, el.Secondary, 7, 2)

	-- the slab: dark, lit, see-through; thin white-hot edges; a faint hex lattice
	local parts: { BasePart } = {}
	local slab = Mesh.clone("CrystalPanel", {
		Material = Enum.Material.SmoothPlastic,
		Color = el.Primary:Lerp(el.Dark, 0.35),
		Transparency = 0.5,
		Reflectance = 0.2,
	})
	if not slab then
		slab = Common.part({
			Color = el.Primary:Lerp(el.Dark, 0.4),
			Material = Enum.Material.SmoothPlastic,
			Transparency = 0.55,
		})
	end
	local slabSize = Vector3.new(w, h * 1.08, t * 1.3)
	table.insert(parts, slab)
	local hex = Arcane.neon("HexPanel", el.Secondary, 0.86)
	if hex then
		table.insert(parts, hex)
	end
	local edges = {
		{ CFrame.new(-w / 2, 0, 0), Vector3.new(0.1, h, t * 0.5) },
		{ CFrame.new(w / 2, 0, 0), Vector3.new(0.1, h, t * 0.5) },
		{ CFrame.new(0, h / 2, 0), Vector3.new(w + 0.1, 0.1, t * 0.5) },
	}
	local edgeParts = {}
	for _, e in ipairs(edges) do
		local p = Common.part({ Size = e[2], Color = WHITE })
		table.insert(parts, p)
		table.insert(edgeParts, { part = p, off = e[1] })
	end
	for _, p in ipairs(parts) do
		Common.cleanup(p, life)
	end
	local s: State = { parts = parts, slab = slab, hex = hex, cf = cf, size = size, gone = false, shakeUntil = 0 }
	local c, q = key(data)
	if c and q then
		local list = states[c] or {}
		states[c] = list
		list[q] = s
		task.delay(life, function()
			if list[q] == s then
				list[q] = nil
			end
		end)
	end
	local function place(k: number, shake: Vector3)
		local mid = cf * CFrame.new(0, -h * (1 - k), 0) + shake
		if slab then
			slab.Size = slabSize
			slab.CFrame = mid * CFrame.new(0, h * 0.04, 0)
		end
		if hex then
			hex.Size = Vector3.new(w * 0.95, h * 0.95, math.max(t * 0.25, 0.1))
			hex.CFrame = mid
		end
		for _, e in ipairs(edgeParts) do
			e.part.CFrame = mid * e.off
		end
	end
	place(0, Vector3.zero)
	Kit.every(function(_dt, tt)
		if s.gone then
			return false
		end
		local k = math.clamp(tt / 0.1, 0, 1)
		local e = 1 - (1 - k) ^ 3
		local jitter = if os.clock() < s.shakeUntil
			then Vector3.new((math.random() - 0.5) * 0.25, 0, (math.random() - 0.5) * 0.25)
			else Vector3.zero
		place(e, jitter)
		-- the lattice breathes down toward navy
		if hex then
			hex.Color = el.Secondary:Lerp(el.Dark, math.clamp(tt / life, 0, 1) * 0.6)
		end
		return tt < life
	end)
	-- rocks and dust thrown off its foot
	if look then
		local darkLook = table.clone(look)
		darkLook.color = look.color:Lerp(Arcane.ROCK, 0.6)
		Mesh.throwRocks(bottom.Position, up, w * 0.3, darkLook, if lod >= 1 then 5 else 2, 0.6)
		local holderPart = Common.anchor(bottom * CFrame.new(0, 0.5, 0), 3)
		holderPart.Size = Vector3.new(w, 0.2, t + 1)
		Kit.flipBurst(holderPart, "DustBurst", 8, {
			Color = ColorSequence.new(look.color:Lerp(Arcane.DUST, 0.6)),
			Shape = Enum.ParticleEmitterShape.Box,
			SpreadAngle = Vector2.new(60, 60),
			EmissionDirection = Enum.NormalId.Top,
			Speed = NumberRange.new(5, 10),
			Drag = 3,
			Size = Common.nseq({ { 0, 1.5 }, { 1, 4.5 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.12, 0.45 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.8, 1.2),
		}, { budget = budget })
	end
	Kit.sparks(bottom.Position + up * 0.5, 14, {
		el = el,
		color = el.Secondary,
		dir = up,
		spread = 50,
		speed = { 25, 45 },
		gravity = 50,
		budget = budget,
	})
	Common.sound("WallUp", cf.Position)
end

function Pin.slam(data)
	local el = Common.element(data.spell)
	local char: Model? = data.caster
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local n = cf.LookVector -- the face the victim hits looks at them
	local face = cf.Position + n * (size.Z / 2)
	local point: Vector3 = data.point or face
	local at = point - n * (point - face):Dot(n) + n * 0.15 -- on the face
	local budget = Kit.budget.new(at, Kit.isMine(char, data.victim))
	local lod = budget.lod
	local c, q = key(data)
	local s = c and q and states[c] and states[c][q]
	if s then
		s.shakeUntil = os.clock() + 0.12
	end

	Kit.starFlash(at + n * 0.5, WHITE, 9, 3)
	Arcane.crossSlash(at + n * 0.3, n, el, 4)
	Arcane.ring(Mesh.up(at, n), 0.4, 3.2, 0.25, el.Secondary, { thick = 2, alpha = 0.1 })
	-- cracks spidering across the slab from the impact
	local right, upv = cf.RightVector, cf.UpVector
	for i = 1, (if lod >= 1 then 7 else 4) do
		local a = (i / 7) * math.pi * 2 + (math.random() - 0.5) * 0.6
		local out = right * math.cos(a) + upv * math.sin(a)
		local len = 1.2 + math.random() * 2
		TechniqueFx.crackLine(at, at + out * len, n, el, { width = 0.1, life = 1.2 })
	end
	task.delay(0.035, function()
		Kit.sparks(at, 22, {
			el = el,
			color = el.Secondary,
			dir = n,
			spread = 60,
			speed = { 25, 55 },
			gravity = 40,
			budget = budget,
		})
		Arcane.shatter(
			at + n * 0.4,
			if lod >= 1 then 5 else 2,
			el,
			{ dir = n, spread = 0.8, speed = { 10, 22 }, scale = 0.7 }
		)
	end)
	if data.outcome == "hit" and data.victim then
		TechniqueFx.flashVictims({ data.victim }, el, { dir = n, budget = budget, size = 5 })
	end
	-- dust shaken down off the top
	local _, topAtt = Common.anchor(cf * CFrame.new(0, size.Y / 2, 0) * CFrame.Angles(math.pi / 2, 0, 0), 3)
	Kit.flipBurst(topAtt, "DustBurst", 5, {
		Color = ColorSequence.new(Arcane.DUST),
		SpreadAngle = Vector2.new(40, 40),
		Speed = NumberRange.new(2, 5),
		Acceleration = Vector3.new(0, -8, 0),
		Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.15, 0.5 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.8, 1.1),
	}, { budget = budget })
	Kit.floorLight(at, el.Light, 10, 1.6, 0.35, { budget = budget })
	Common.sound("SlamImpact", at)
	Common.shake(0.45, 0.25, at, 45)
end

function Pin.shatter(data)
	local el = Common.element(data.spell)
	local char: Model? = data.caster
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local budget = Kit.budget.new(cf.Position, Kit.isMine(char))
	local lod = budget.lod
	local c, q = key(data)
	local list = c and states[c]
	local s = list and q and list[q]
	if s then
		s.gone = true
		list[q :: number] = nil
		for _, p in ipairs(s.parts) do
			p:Destroy()
		end
	end
	-- crystal splinters from the top down, dust
	local n = if lod >= 1 then 4 elseif lod >= 0.5 then 3 else 2
	for i = 1, n do
		local y = size.Y / 2 - (i - 0.5) * size.Y / n
		task.delay((i - 1) * 0.03, function()
			local pos = (cf * CFrame.new((math.random() - 0.5) * size.X * 0.6, y, 0)).Position
			Kit.starFlash(pos, el.Secondary, 3, 2, { pop = false, streak = false })
			Arcane.shatter(pos, 3, el, { dir = Vector3.yAxis, spread = 1.2, speed = { 6, 16 }, scale = 0.9 })
		end)
	end
	local look = Ground.find(cf.Position, Vector3.yAxis, size.Y)
	if look then
		local _, att =
			Common.anchor(CFrame.lookAt(look.position + Vector3.yAxis * 0.5, look.position + Vector3.yAxis * 2), 3)
		Kit.flipBurst(att, "DustBurst", 8, {
			Color = ColorSequence.new(look.color:Lerp(Arcane.DUST, 0.6)),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(80, 80),
			Speed = NumberRange.new(5, 10),
			Drag = 3,
			Size = Common.nseq({ { 0, 2 }, { 1, 5 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.12, 0.45 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.9, 1.3),
		}, { budget = budget })
	end
	Common.sound("WallBreak", cf.Position)
end

return Pin
