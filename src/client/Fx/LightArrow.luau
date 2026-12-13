-- Light Arrow look (Light + Bolt, Source "RightHand", pose "LightArrow"; Phase E 2026-12-10, look rules in
-- Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1). No wand: a bow of light is conjured on the outstretched
-- right hand, the left hand draws an arrow of light on a string of light, and lets it fly. Not a ball (Fireball,
-- Arcane Bolt) and not a crystal (Ice Spear): a slim, very fast arrow of sunlight.
--
-- In plain words, phase by phase:
--   charge   a 2-frame star on the right palm and a slim recurve bow (Blender "LightBow", white core in a gold rim)
--            stands upright on it at full size; a string of light runs from both bow tips to the left hand, which
--            draws an arrow of light (kit "Lance") back along the bow; light is pulled into the arrowhead, motes
--            drift off the bow, a small warm light grows under the hands, a glint on the arrowhead just before it
--            flies.
--   release  the string snaps forward and vanishes, the bow thins away into motes; a sun-flare at the palm (star,
--            ray disc, lens streak), a thin ring snapping out and streak sparks thrown forward.
--   flight   the arrow: a white-hot Lance with a gold rim, a needle-thin white streak and a wider gold one behind it,
--            a soft glow round the head, lit motes and tiny glints shed along its path, a modest light.
--   impact   a hard sun-flare on the spot (star, rays, lens streak), streak sparks bouncing off, a thin halo racing
--            out over the surface, the arrow left stuck in the ground or body for a moment, glowing, then breaking
--            into motes; a small sun mark burnt into the floor cooling to dark, a warm brown haze, a short floor
--            light, the struck body flashing gold, lit motes hanging in the air for ~1.5 s.
-- Interface: Fx/Bolt.luau's look (muzzle / make / step / stop / impact / late) and LightArrow.charge for
-- Fx/Charge.luau.

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Radiance = require(script.Parent.Radiance)

local LightArrow = {}

local WHITE = Radiance.WHITE
local BOW_H = 3.2 -- bow height (studs)
local ARROW_L = 3.0 -- arrow length (studs)

-- ===== helpers =====

-- the arrow: a white Lance inside a gold rim copy (a thin white bar without the kit), +Y = its point
local function newArrow(el, length: number)
	local pair = Radiance.pair("Lance", el, 0, 0.45, 1.35)
	local size = Vector3.new(0.3, length, 0.12)
	if pair.tpl then
		size = pair.tpl * (length / math.max(pair.tpl.Y, 0.01))
		size = Vector3.new(size.X * 0.85, size.Y, size.Z * 1.3)
	else
		pair.destroy()
		local bar = Common.part({ Size = Vector3.new(0.14, length, 0.14), Color = WHITE })
		pair = {
			core = bar,
			rim = nil,
			tpl = nil,
			place = function(cf: CFrame, s: Vector3)
				bar.CFrame = cf
				bar.Size = Vector3.new(0.14, s.Y, 0.14)
			end,
			alpha = function(a: number)
				bar.Transparency = a
			end,
			destroy = function()
				bar:Destroy()
			end,
		}
	end
	return pair, size
end

-- ===== charge: the bow of light =====

function LightArrow.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local el = Common.element(data.spell)
	local p0 = Arcane.palm(char, data.spell, 0.2)
	if not root or not p0 then
		return nil
	end
	local lod = Kit.budget.lod(p0, Kit.isMine(char))
	local bow = Radiance.pair("LightBow", el, 0, 0.4, 1.2)
	local bowSize = if bow.tpl then bow.tpl * (BOW_H / math.max(bow.tpl.Y, 0.01)) else nil
	local arrow, arrowSize = newArrow(el, ARROW_L)
	-- the string: two thin beams from the bow tips to the nock
	local holder = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(p0) })
	local top = Instance.new("Attachment")
	top.Parent = holder
	local bot = Instance.new("Attachment")
	bot.Parent = holder
	local nock = Instance.new("Attachment")
	nock.Parent = holder
	local strings = {}
	for _, a in ipairs({ top, bot }) do
		for _, b in ipairs(Kit.beam(a, nock, { el = el, color = el.Secondary, width = 0.05, halo = 3, alpha = 0.1 })) do
			table.insert(strings, b)
		end
	end
	-- light pulled into the arrowhead, motes drifting off the bow
	local headAtt = Instance.new("Attachment")
	headAtt.Parent = holder
	local pull = Common.emitter(headAtt, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 3 }, { 1, 1.8 } }),
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.05 }, { 1, 0.1 } }),
		Speed = NumberRange.new(-12, -8),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.14),
		Rate = 45 * lod,
	})
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	local motes = Common.emitter(holder, {
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.1 }, { 1, 0 } }),
		Speed = NumberRange.new(0.5, 1.5),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, 1.5, 0),
		Lifetime = NumberRange.new(0.6, 1),
		Rate = 22 * lod,
	})
	local light = if lod > 0.3 then Kit.floorLight(p0, el.Light, 8, 1.2, 0.3, { grow = windUp, lod = lod }) else nil
	Kit.starFlash(p0, el.Secondary, 2.4, 2, { pop = false, streak = false })
	Common.sound("BeamCharge", p0)

	local done = false
	local glinted = false
	local lastBow = CFrame.new(p0)
	local lastHead = p0
	local function place(t: number)
		local palm = Arcane.palm(char, data.spell, 0.2) or p0
		local lv = root.CFrame.LookVector
		local fwd = Vector3.new(lv.X, 0, lv.Z)
		fwd = if fwd.Magnitude > 1e-3 then fwd.Unit else Vector3.zAxis
		local bowCf = CFrame.lookAt(palm, palm + fwd)
		lastBow = bowCf
		if bow.tpl and bowSize then
			bow.place(bowCf, bowSize)
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		-- the nock follows the drawing left hand (or slides back along the bow without one)
		local lh = char:FindFirstChild("LeftHand") :: BasePart?
		local drawn = palm - fwd * (ARROW_L * 0.85)
		local nockPos = if lh and lh:IsA("BasePart")
			then palm:Lerp(lh.Position, math.min(e * 1.2, 1))
			else palm:Lerp(drawn, e)
		local along = palm + fwd * 0.6 - nockPos
		local adir = if along.Magnitude > 0.2 then along.Unit else fwd
		local head = nockPos + adir * ARROW_L
		lastHead = head
		arrow.place(Mesh.along((nockPos + head) / 2, adir), arrowSize)
		local half = BOW_H / 2 * 0.98
		top.WorldPosition = (bowCf * CFrame.new(0, half, 0.33 * BOW_H / 2)).Position
		bot.WorldPosition = (bowCf * CFrame.new(0, -half, 0.33 * BOW_H / 2)).Position
		nock.WorldPosition = nockPos
		headAtt.WorldPosition = head
		holder.CFrame = bowCf
		if not glinted and k >= 0.8 then
			glinted = true
			Kit.starFlash(head, el.Core, 2.2, 2, { pop = false })
		end
	end
	place(0)

	local h = {}
	function h.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		pull.Enabled = false
		motes.Enabled = false
		for _, b in ipairs(strings) do
			b.Enabled = false
		end
		Common.cleanup(holder, 1.2)
		if light then
			Kit.popLight(light, cancelled)
		end
		arrow.destroy() -- the projectile takes over on the same frame (LightArrow.make)
		-- the bow thins away into motes
		if bow.core then
			Kit.fade({ bow.core, bow.rim :: any }, 0.18, { thin = "X" })
		end
		Radiance.motes(lastBow.Position, 14, el, { speed = { 1, 3 }, life = { 0.5, 1 }, lod = lod })
		if cancelled then
			Kit.sparks(lastHead, 10, { el = el, speed = { 6, 14 }, gravity = 25, life = { 0.2, 0.35 }, lod = lod })
			Common.sound("CastFizzle", lastHead)
		end
	end
	Kit.every(function(_dt, t)
		if done then
			return false
		end
		if not char.Parent or t > windUp + 2 then
			h.stop(false)
			return false
		end
		place(t)
		return true
	end)
	return h
end

-- ===== release =====

function LightArrow.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	Radiance.flare(origin, el, 5, { frames = 2 })
	Arcane.ring(Mesh.up(origin, dir, 0), 0.3, 2.2, 0.14, WHITE, { thick = 2 })
	Kit.sparks(origin, 14, { el = el, dir = dir, spread = 12, speed = { 60, 110 }, life = { 0.08, 0.16 }, lod = lod })
	Common.sound("BoltCast", origin)
end

-- ===== flight =====

local function trail(core: BasePart, width: number, life: number, color: ColorSequence, alpha: number)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(width / 2, 0, 0)
	a0.Parent = core
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(-width / 2, 0, 0)
	a1.Parent = core
	local t = Instance.new("Trail")
	t.Attachment0, t.Attachment1 = a0, a1
	t.Lifetime = life
	t.FaceCamera = true
	t.LightEmission = 1
	t.LightInfluence = 0
	t.Brightness = 2
	t.Color = color
	t.Transparency = Common.nseq({ { 0, alpha }, { 1, 1 } })
	t.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0 } })
	t.Parent = core
end

function LightArrow.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	-- an invisible carrier (Bolt keeps it as entry.core); the arrow meshes hang off it
	local core =
		Common.part({ Size = Vector3.one * 0.3, CFrame = CFrame.lookAt(origin, origin + dir), Transparency = 1 })
	local arrow, size = newArrow(el, ARROW_L * 1.1)
	if arrow.core then
		arrow.core.Name = "ArrowCore"
		arrow.core.Parent = core
	end
	if arrow.rim then
		arrow.rim.Name = "ArrowRim"
		arrow.rim.Parent = core
	end
	arrow.place(Mesh.along(origin - dir * (ARROW_L * 0.45), dir, 0), size)
	core:SetAttribute("ArrowSize", size)
	local att = Instance.new("Attachment")
	att.Parent = core
	Common.emitter(att, { -- the soft glow round the head
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		LockedToPart = true,
		Rate = 24,
		Color = Common.seq(WHITE, el.Secondary),
		LightEmission = 1,
		Size = NumberSequence.new(2.6),
		Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.08, 0.12),
	})
	local back = Instance.new("Attachment")
	back.Position = Vector3.new(0, 0, 1.6)
	back.Parent = core
	Common.emitter(back, { -- lit motes shed along its path, hanging in the air
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.12 }, { 0.7, 0.08 }, { 1, 0 } }),
		Speed = NumberRange.new(0.5, 2),
		SpreadAngle = Vector2.new(180, 180),
		Drag = 3,
		Acceleration = Vector3.new(0, 0.8, 0),
		Lifetime = NumberRange.new(0.6, 1.1),
		Rate = 70 * lod,
	})
	Common.emitter(back, { -- tiny glints
		Texture = Common.Tex.StarFlash4 or Common.Tex.Spark4,
		Color = Common.seq(WHITE, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0 }, { 0.2, 0.55 }, { 1, 0 } }),
		Speed = NumberRange.new(0, 1),
		Lifetime = NumberRange.new(0.15, 0.3),
		Rate = 14 * lod,
	})
	trail(core, 0.22, 0.14, Common.seq(WHITE, el.Secondary), 0)
	trail(core, 0.9, 0.22, Common.seq(el.Secondary, el.Primary), 0.55)
	if lod > 0.3 then
		Common.light(core, el.Light, 7, 0.8)
	end
	return core
end

function LightArrow.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	local core = entry.core
	core.CFrame = CFrame.lookAt(pos, pos + dir)
	local size = core:GetAttribute("ArrowSize")
	local cf = Mesh.along(pos - dir * (ARROW_L * 0.45), dir, os.clock() * 6)
	local c = core:FindFirstChild("ArrowCore") :: BasePart?
	local r = core:FindFirstChild("ArrowRim") :: BasePart?
	if c and size then
		c.CFrame = cf
	end
	if r and size then
		r.CFrame = cf
	end
end

function LightArrow.stop(entry, _data)
	local core = entry.core
	for _, c in ipairs(core:GetDescendants()) do
		if c:IsA("PointLight") then
			c.Enabled = false
		elseif c:IsA("BasePart") then
			c.Transparency = 1
		elseif c:IsA("ParticleEmitter") and c.LockedToPart then
			c:Clear()
		end
	end
	Common.cleanup(core, 1.2)
end

-- ===== impact =====

local function overlay(entry, data, el)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		Kit.hitOverlay(data.victim, el.Primary)
	end
end

function LightArrow.late(entry, data)
	overlay(entry, data, Common.element(data.spell))
end

-- the arrow left stuck where it hit, glowing, then breaking into motes
local function stuck(point: Vector3, dir: Vector3, el, victim: Model?, lod: number)
	local arrow, size = newArrow(el, ARROW_L)
	local root = victim and victim:FindFirstChild("HumanoidRootPart") :: BasePart?
	local off = if root then root.CFrame:ToObjectSpace(CFrame.new(point)) else nil
	local hold = 0.55
	Kit.every(function(_dt, t)
		local at = if root and off and root.Parent then (root.CFrame * off).Position else point
		local cf = Mesh.along(at - dir * (ARROW_L * 0.3), dir, 0)
		arrow.place(cf, size)
		arrow.alpha(math.clamp((t - hold * 0.6) / (hold * 0.4), 0, 0.6))
		if t >= hold then
			local tail = at - dir * (ARROW_L * 0.6)
			arrow.destroy()
			Kit.starFlash(tail, el.Secondary, 1.6, 2, { pop = false, streak = false })
			Radiance.motes(tail, 16, el, { speed = { 1, 4 }, life = { 0.7, 1.3 }, lod = lod })
			return false
		end
		return true
	end)
end

function LightArrow.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local mine = Kit.isMine(data.caster, data.victim)
	local budget = Kit.budget.new(point, mine)
	local dir: Vector3 = (entry and entry.dir) or -normal

	if data.fizzle then -- spent at the end of its range: it breaks into motes under a small glint
		Kit.starFlash(point, el.Secondary, 2.5, 2, { pop = false })
		Radiance.motes(point, 20, el, { speed = { 2, 6 }, life = { 0.6, 1.2 }, budget = budget })
		return
	end

	local center = point + normal * 0.4
	-- frame 1: the sun-flare
	Radiance.flare(center, el, 9, { frames = 3 })
	Kit.floorLight(point, el.Light, 12, 1.8, 0.4, { budget = budget })
	overlay(entry, data, el)
	Common.sound("BoltImpact", point)
	Common.shake(0.15, 0.15, point, 25)
	stuck(point, dir, el, data.victim, budget.lod)

	-- +35 ms: streak sparks bouncing off the surface
	task.delay(0.035, function()
		local bounce = (dir - 2 * dir:Dot(normal) * normal)
		Kit.sparks(center, 26, {
			el = el,
			dir = if bounce.Magnitude > 0.1 then bounce.Unit else normal,
			spread = 55,
			speed = { 40, 85 },
			life = { 0.12, 0.3 },
			gravity = 30,
			size = 0.18,
			budget = budget,
		})
		Radiance.glints(center, 6, el, { budget = budget })
	end)
	-- +60 ms: a thin halo racing out over the surface
	task.delay(0.06, function()
		Radiance.halo(Mesh.up(point + normal * 0.1, normal, 0), 0.4, 4.5, 0.3, el, { thick = 2 })
		Arcane.ring(Mesh.up(point + normal * 0.08, normal, 0), 0.4, 3.6, 0.36, el.Dark, {
			thick = 1.2,
			alpha = 0.45,
			material = Enum.Material.SmoothPlastic,
		})
	end)
	-- the leftovers: a small sun mark burnt into the floor, a warm haze, motes hanging in the light
	if normal.Y > 0.6 and not data.victim then
		Radiance.sunMark(point, normal, 5, el, { life = 1.8 })
	end
	task.delay(0.15, function()
		Radiance.haze(center, 3, el, { budget = budget })
		Radiance.motes(center, 26, el, { speed = { 3, 8 }, life = { 1, 1.8 }, budget = budget })
	end)
end

return LightArrow
