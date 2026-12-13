-- Starfall look (Light + Rain, Source "RightHand", pose "Starfall"; Phase E 2026-12-10, look rules in
-- Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1). No wand: the raised hand calls little stars out of the sky;
-- they twinkle into being high over the area and streak down one after another like shooting stars. Not crystal
-- lances (Arcane Rain), fire, hail or bolts of lightning: small spiky white-gold stars with long lens trails.
--
-- In plain words, phase by phase:
--   charge   a small sun forms on the raised palm with its corona of needle rays (Radiance.charge); on the release a
--            thin needle of light shoots from the palm straight up into the sky.
--   warning  a sun etching (Blender "SunSigil") glows on the ground over the whole area with a thin gold ring at its
--            edge (look rule 10), a soft warm pool inside it. High overhead, one small star per drop twinkles into
--            being above its landing spot (a 2-frame glint, then a turning StarCorona in a gold rim), twinkling.
--   drops    each star streaks down (speeding up) with a needle-thin white lens trail and a wider gold one behind it.
--            Landing: a sun-flare (star, rays, lens streak), streak sparks bouncing off, a thin halo racing out with
--            a dark twin, a small burnt sun mark, lit motes; anyone close flashes gold.
--   after    the etching cools and fades, a last glint overhead, the motes hang in the light for a second.
-- The landing spots come from the server (Forms/Rain.luau), so every screen agrees.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Radiance = require(script.Parent.Radiance)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local Starfall = {}

local WHITE = Radiance.WHITE
local HIGH = 34 -- studs above the spot where the stars form
local STAR = 2.2 -- star size (studs)

-- ===== charge =====

function Starfall.charge(data, windUp: number)
	local h = Radiance.charge(data, windUp, { size = 0.4 })
	if not h then
		return nil
	end
	local el = Common.element(data.spell)
	local inner = h.stop
	function h.stop(cancelled: boolean)
		local p = h.position()
		inner(cancelled)
		if cancelled or not p then
			return
		end
		-- the call: a needle of light shooting from the palm straight up into the sky
		Kit.starFlash(p, el.Secondary, 4, 2)
		local top = p + Vector3.new(0, HIGH + 4, 0)
		local shaft = Common.part({ Size = Vector3.new(0.2, 0.1, 0.2), Color = WHITE })
		local rim = Common.part({ Size = Vector3.new(0.7, 0.1, 0.7), Color = el.Primary, Transparency = 0.55 })
		Kit.every(function(_dt, t)
			local k = t / 0.3
			if k >= 1 then
				shaft:Destroy()
				rim:Destroy()
				return false
			end
			local len = (top - p).Magnitude * math.min(t / 0.06, 1)
			local thin = if k < 0.3 then 1 else math.max(1 - (k - 0.3) / 0.7, 0.03)
			local cf = CFrame.new(p + Vector3.new(0, len / 2, 0))
			shaft.Size = Vector3.new(0.2 * thin, math.max(len, 0.1), 0.2 * thin)
			shaft.CFrame = cf
			rim.Size = Vector3.new(0.7 * thin, math.max(len, 0.1), 0.7 * thin)
			rim.CFrame = cf
			return true
		end)
	end
	return h
end

-- ===== helpers =====

local function newStar(el)
	local pair = Radiance.pair("StarCorona", el, 0, 0.45, 1.2)
	local size = Vector3.one * STAR
	if pair.tpl then
		size = pair.tpl * (STAR / math.max(pair.tpl.Y, 0.01))
	else
		pair.destroy()
		local ball = Common.part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.9, Color = WHITE })
		pair = {
			core = ball,
			rim = nil,
			tpl = nil,
			place = function(cf: CFrame, _s: Vector3)
				ball.CFrame = cf
			end,
			alpha = function(a: number)
				ball.Transparency = a
			end,
			destroy = function()
				ball:Destroy()
			end,
		}
	end
	return pair, size
end

local function trail(part: BasePart, width: number, life: number, color: ColorSequence, alpha: number)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(width / 2, 0, 0)
	a0.Parent = part
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(-width / 2, 0, 0)
	a1.Parent = part
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.FaceCamera = true
	tr.LightEmission = 1
	tr.LightInfluence = 0
	tr.Lifetime = life
	tr.Color = color
	tr.Transparency = Common.nseq({ { 0, alpha }, { 1, 1 } })
	tr.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0 } })
	tr.Enabled = false
	tr.Parent = part
	return tr
end

-- ===== the cast =====

function Starfall.cast(data)
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local r: number = spell.Radius
	local warning: number = data.warning
	local drops: { Vector3 } = data.drops
	local fall: number = data.fall
	local rainTime = #drops * data.gap + fall
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	local lod = budget.lod
	Common.sound("RainWarn", point)

	-- 1. the sun etching and its edge ring on the ground, a soft warm pool inside it
	local ground = Ground.find(point + Vector3.yAxis, Vector3.yAxis, 6)
	local base = if ground then ground.position else point
	local up = if ground then ground.normal else Vector3.yAxis
	local mark = Radiance.sunMark(base, up, r * 2, el, { life = warning + rainTime + 1.2, alpha = 0.45, spin = 0.4 })
	local edge = Radiance.neon("RingThin", el.Primary, 1)
	if edge then
		local s = r / (edge.Size.X / 2)
		edge.Size = Vector3.new(edge.Size.X * s, edge.Size.Y * 2.5, edge.Size.Z * s)
		edge.CFrame = Mesh.up(base + up * 0.08, up)
		Common.tween(edge, 0.1, { Transparency = 0.25 })
		Common.cleanup(edge, warning + rainTime + 0.6)
	end
	local light = if lod > 0.3
		then Kit.floorLight(base, el.Light, r * 1.6, 1.2, warning + rainTime, { budget = budget, grow = warning })
		else nil

	-- 2. one star per drop, twinkling into being high above its landing spot
	local sky = base + up * HIGH
	local stars = {}
	for i, at in ipairs(drops) do
		local e = { at = at, top = at + Vector3.new((math.random() - 0.5) * 6, HIGH, (math.random() - 0.5) * 6) }
		e.roll = Mesh.randomTurn()
		table.insert(stars, e)
		task.delay((i - 1) / #drops * warning * 0.5, function()
			local pair, size = newStar(el)
			e.star, e.size = pair, size
			Kit.starFlash(e.top, WHITE, 3, 2, { pop = false, streak = false })
		end)
	end
	Kit.every(function(_dt, t)
		local alive = false
		for _, e in ipairs(stars) do
			if e.star and not e.falling and not e.landed then
				alive = true
				local tw = 0.85 + math.sin(t * 13 + e.top.X) * 0.15
				e.star.place(CFrame.new(e.top) * e.roll * CFrame.Angles(0, t * 2, t * 1.3), e.size * tw)
			end
		end
		return alive or t < warning
	end)

	-- 3. the drops
	local function land(e)
		e.landed = true
		if e.star then
			e.star.destroy()
			e.star = nil
		end
		local at: Vector3 = e.at
		local g = Ground.find(at + Vector3.yAxis, Vector3.yAxis, 4)
		local n = if g then g.normal else Vector3.yAxis
		local c = at + n * 0.5
		Radiance.flare(c, el, 7, { frames = 2, rays = lod >= 0.5 })
		Common.sound("RainDrop", at)
		task.delay(0.035, function()
			Kit.sparks(c, 14, {
				el = el,
				dir = n,
				spread = 65,
				speed = { 25, 55 },
				life = { 0.12, 0.28 },
				gravity = 35,
				budget = budget,
			})
		end)
		task.delay(0.06, function()
			Radiance.halo(Mesh.up(at + n * 0.08, n, 0), 0.4, spell.DropRadius or 3.5, 0.26, el, { thick = 2 })
			Arcane.ring(Mesh.up(at + n * 0.05, n, 0), 0.4, (spell.DropRadius or 3.5) * 0.9, 0.32, el.Dark, {
				thick = 1,
				alpha = 0.45,
				material = Enum.Material.SmoothPlastic,
			})
		end)
		if g then
			Radiance.sunMark(at, n, 3, el, { life = 1.4 })
		end
		Radiance.motes(c, 12, el, { speed = { 2, 6 }, life = { 0.8, 1.4 }, budget = budget })
		-- anyone close flashes gold
		local dr = (spell.DropRadius or 3.5) + 1
		for _, part in ipairs(workspace:GetPartBoundsInRadius(at, dr)) do
			local victim = Targets.fromPart(part)
			if victim and victim ~= data.caster and not e[victim] then
				e[victim] = true
				Kit.hitOverlay(victim, el.Primary, 0.3)
			end
		end
	end

	task.delay(warning, function()
		Common.shake(0.12, rainTime, base, 40)
		for i, e in ipairs(stars) do
			task.delay((i - 1) * data.gap, function()
				local s = e.star
				if not s or not s.core then
					land(e)
					return
				end
				e.falling = true
				local trails = {
					trail(s.core, 0.25, 0.12, Common.seq(WHITE, el.Secondary), 0),
					trail(s.core, 1, 0.2, Common.seq(el.Secondary, el.Primary), 0.55),
				}
				for _, tr in ipairs(trails) do
					tr.Enabled = true
				end
				local from = e.top
				Kit.every(function(_dt, t)
					local k = math.clamp(t / fall, 0, 1)
					if e.star then
						e.star.place(CFrame.new(from:Lerp(e.at, k * k)) * e.roll * CFrame.Angles(0, t * 9, 0), e.size)
					end
					if k >= 1 then
						land(e)
						return false
					end
					return true
				end)
			end)
		end
	end)

	-- 4. the end: the etching cools, a last glint overhead
	task.delay(warning + rainTime + 0.15, function()
		Kit.starFlash(sky, el.Secondary, 5, 2, { pop = false })
		if edge and edge.Parent then
			Kit.fade(edge, 0.3)
		end
		if light then
			Kit.popLight(light, false)
		end
		if mark then
			mark.stop()
		end
	end)
	-- safety: nothing outlives the cast by long
	task.delay(warning + rainTime + 3, function()
		for _, e in ipairs(stars) do
			if e.star then
				e.star.destroy()
				e.star = nil
			end
		end
	end)
end

return Starfall
