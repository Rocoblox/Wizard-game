-- Dark Orb look (Shadow + Orb, Source "RightHand", Phase E 2026-12-10; look rules in
-- Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1, Shadow's palette in Fx/Void.luau). A big, slow sphere of churning
-- night held up on the palm and heaved: navy smoke rolling inside a thin cold shell, splinters of void circling it.
-- Not the Shadow Bolt (a thin fast dart) and not a "black hole" (that is the Legendary Black Hole: nothing here
-- pulls anything in).
--
-- In plain words, phase by phase:
--   charge   (pose "DarkOrb": the right hand raised overhead, palm up, the left hand steadying under it) the night
--            gathers on the palm: a void knot swelling to full size, navy smoke and cold streaks sucked in, a thin cold
--            ring circling it and tightening, splinters of void appearing round it one by one, a cold glint at 75 %.
--   release  a cold 3-frame star, a thin cold ring snapping out, a puff of dark smoke.
--   flight   full size on frame one: a dark see-through sphere (navy, darkest in the middle) with a thin cold rim,
--            smoke rolling inside and trailing off it, three splinters of void (Blender "VoidShard") circling it on
--            tilted paths, a thin cold ring turning round it, a faint violet glow at its edge, cold specks.
--   impact   it implodes for two frames (the sphere snaps small and bright-rimmed), then bursts: a cold 3-frame star,
--            a dome of darkness racing out to the blast radius and thinning as it grows, the darkness billowing out
--            over the ground, cold streak sparks, the splinters flung out with more void shards, a thin cold ring to
--            the blast radius, a torn ring of void (Blender "VoidRift") and a dark stain left on the ground, a
--            short violet floor light; every body in the blast flashes the cold rim colour.
--
-- Interface: Fx/Bolt.luau's look (muzzle / make / step / stop / impact / late) and DarkOrb.charge for Fx/Charge.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Void = require(script.Parent.Void)

local DarkOrb = {}

local COLD = Void.COLD
local SIZE = 3.2 -- studs across in flight
local ORBITERS = 3

type Extras = { shards: { BasePart }, ring: BasePart?, shell: BasePart }
local extras: { [BasePart]: Extras } = setmetatable({}, { __mode = "k" }) :: any

-- above the open palm (raised overhead in the pose), else the Source
local function above(char: Model, r: number, spellId: string): Vector3?
	local hand = char:FindFirstChild("RightHand") :: BasePart?
	if hand and hand:IsA("BasePart") then
		return hand.Position + Vector3.yAxis * (0.35 + r)
	end
	return Common.castPoint(char, spellId)
end

local function shard(scale: number): BasePart?
	local p = Mesh.clone("VoidShard", {
		Color = Color3.fromRGB(14, 13, 24),
		Material = Enum.Material.Glass,
		Transparency = 0.1,
	})
	if p then
		p.Size *= scale
		local glow = Mesh.clone("VoidShard", { Color = COLD, Material = Enum.Material.Neon, Transparency = 0.7 })
		if glow then
			glow.Name = "Glow"
			glow.Size = p.Size * 1.08
			glow.Parent = p
		end
	end
	return p
end

local function placeShard(p: BasePart, cf: CFrame)
	p.CFrame = cf
	local g = p:FindFirstChild("Glow") :: BasePart?
	if g then
		g.CFrame = cf
	end
end

-- where orbiter i sits round centre at time t (tilted circular paths, the shard's point leading)
local function orbit(i: number, n: number, centre: Vector3, radius: number, t: number): CFrame
	local a = t * 2.4 + i / n * math.pi * 2
	local tilt = CFrame.Angles(0.5 + i * 0.7, i * 1.3, 0.3 * i)
	local p = centre + tilt:VectorToWorldSpace(Vector3.new(math.cos(a), 0, math.sin(a)) * radius)
	local ahead = tilt:VectorToWorldSpace(Vector3.new(-math.sin(a), 0, math.cos(a)))
	return CFrame.lookAt(p, p + ahead) * CFrame.Angles(-math.pi / 2, 0, 0) -- the shard's +Y (point) leads
end

-- ===== charge =====

function DarkOrb.charge(data, windUp: number)
	local char: Model = data.caster
	local p0 = above(char, 0.1, data.spell)
	if not p0 then
		return nil
	end
	local lod = Kit.budget.lod(p0, Kit.isMine(char))
	local knot = Void.knot(p0, 0.2, { lod = lod })
	local ring = Mesh.clone("RingThin", { Color = COLD, Material = Enum.Material.Neon, Transparency = 0.2 })
	local ringSize = ring and ring.Size
	local shards: { BasePart } = {}
	Kit.starFlash(p0, COLD, 1.6, 2, { pop = false, streak = false })
	Common.sound("OrbCast", p0)
	local done = false
	local glinted = false
	Kit.every(function(_dt, t)
		if done then
			return false
		end
		if not char.Parent or t > windUp + 2 then
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		local r = 0.15 + (SIZE * 0.4 - 0.15) * e
		local p = above(char, r, data.spell)
		if not p then
			return true
		end
		knot:set(p, r * 2)
		if ring and ringSize then -- a thin ring circling it, tightening from wide onto its skin
			local rr = r * (2.4 - 0.9 * k)
			local sc = rr / (ringSize.X / 2)
			ring.Size = Vector3.new(ringSize.X * sc, ringSize.Y * 2, ringSize.Z * sc)
			ring.CFrame = CFrame.new(p) * CFrame.Angles(0.6, t * 3, 0.25)
		end
		-- the splinters appear one by one round it
		local want = math.min(ORBITERS, math.floor(k * (ORBITERS + 1)))
		while #shards < want do
			local s = shard(0.32)
			if not s then
				break
			end
			table.insert(shards, s)
			Kit.starFlash(p, COLD, 1.2, 2, { pop = false, streak = false })
		end
		for i, s in ipairs(shards) do
			placeShard(s, orbit(i, ORBITERS, p, r * 1.9, t))
		end
		if not glinted and k >= 0.75 then
			glinted = true
			Kit.starFlash(p, COLD, 3, 2, { pop = false })
		end
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			done = true
			knot:stop(cancelled)
			if ring then
				ring:Destroy()
			end
			for _, s in ipairs(shards) do
				if cancelled then -- the splinters drop and fade
					Kit.fade(s, 0.3, { thin = "XZ" })
				else
					s:Destroy()
				end
			end
		end,
	}
end

-- ===== release =====

function DarkOrb.muzzle(origin: Vector3, dir: Vector3, _el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	Kit.starFlash(origin, COLD, 5, 3)
	Mesh.play("RingThin", {
		cf = Mesh.up(origin, dir),
		scale = Vector3.new(1, 3, 1),
		grow = Vector3.new(2.6, 0.2, 2.6),
		time = 0.2,
		hold = 0,
		color = COLD,
		alpha = { 0, 1 },
	})
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.5)
	Common.burst(
		att,
		Kit.budget.count(4, lod),
		Void.smoke({
			Color = Common.seq(Void.DEEP, Void.MID),
			Size = Common.nseq({ { 0, 1.2 }, { 1, 3.4 } }),
			Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
			Speed = NumberRange.new(2, 4),
			SpreadAngle = Vector2.new(180, 180),
			Lifetime = NumberRange.new(0.6, 0.8),
		})
	)
	Common.sound("OrbCast", origin)
end

-- ===== flight =====

function DarkOrb.make(origin: Vector3, _dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local cf = CFrame.new(origin)
	local core = Common.part({ -- the dark heart, smaller than the shell: the shell around it stays see-through
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * SIZE * 0.55,
		CFrame = cf,
		Color = Color3.fromRGB(8, 8, 14),
		Material = Enum.Material.SmoothPlastic,
		Transparency = 0.1,
	})
	local shell = Common.part({ -- the navy body of the sphere, see-through
		Name = "Shell",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * SIZE,
		CFrame = cf,
		Color = Void.MID,
		Material = Enum.Material.SmoothPlastic,
		Transparency = 0.45,
		Parent = core,
	})
	Common.part({ -- the thin cold rim just outside it
		Name = "Rim",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * SIZE * 1.05,
		CFrame = cf,
		Color = COLD,
		Transparency = 0.86,
		Parent = core,
	})
	local att = Instance.new("Attachment")
	att.Parent = core
	local back = Instance.new("Attachment")
	back.Name = "Back"
	back.Parent = core
	-- smoke rolling inside the sphere (locked to it)
	Common.emitter(
		att,
		Void.smoke({
			Color = Common.seq(Void.DEEP, Void.EDGE),
			LockedToPart = true,
			Shape = Enum.ParticleEmitterShape.Sphere,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
			Rate = 26,
			Size = Common.nseq({ { 0, SIZE * 0.35 }, { 1, SIZE * 0.6 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.45 }, { 1, 1 } }),
			Speed = NumberRange.new(0.2, 0.8),
			RotSpeed = NumberRange.new(-90, 90),
			Lifetime = NumberRange.new(0.5, 0.7),
		})
	)
	-- the faint violet glow at its edge
	Common.emitter(att, {
		Texture = Common.Tex.Glow,
		LockedToPart = true,
		Color = Common.seq(el.Primary),
		Size = NumberSequence.new(SIZE * 2.1),
		Transparency = Common.nseq({ { 0, 0.62 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.12, 0.16),
		Rate = 20,
	})
	-- smoke trailing off behind it, and cold specks
	Common.emitter(
		back,
		Void.smoke({
			Color = Common.seq(Void.MID, Void.EDGE),
			Rate = 22 * math.max(lod, 0.4),
			Size = Common.nseq({ { 0, SIZE * 0.5 }, { 1, SIZE * 1.1 } }),
			Transparency = Common.nseq({ { 0, 0.5 }, { 0.4, 0.6 }, { 1, 1 } }),
			Speed = NumberRange.new(0.5, 1.5),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, 1, 0),
			Lifetime = NumberRange.new(0.8, 1.2),
		})
	)
	if lod > 0.3 then
		Common.emitter(
			att,
			Void.specks({ Rate = 16, Speed = NumberRange.new(1, 3), Shape = Enum.ParticleEmitterShape.Sphere })
		)
		Common.light(core, el.Light, 8, 0.5)
	end
	local list = {}
	for _ = 1, ORBITERS do
		local s = shard(0.45)
		if s then
			table.insert(list, s)
		end
	end
	local ring = Mesh.clone("RingThin", { Color = COLD, Material = Enum.Material.Neon, Transparency = 0.25 })
	if ring then
		local sc = SIZE * 0.72 / (ring.Size.X / 2)
		ring.Size = Vector3.new(ring.Size.X * sc, ring.Size.Y * 2.5, ring.Size.Z * sc)
	end
	extras[core] = { shards = list, ring = ring, shell = shell }
	Kit.starFlash(origin, COLD, 4, 2, { pop = false }) -- covers the full-size spawn
	return core
end

function DarkOrb.step(entry, pos: Vector3, dir: Vector3, dt: number)
	entry.t = (entry.t or 0) + dt
	local t = entry.t
	local core = entry.core
	local cf = CFrame.new(pos) * CFrame.Angles(t * 0.5, t * 0.8, 0)
	core.CFrame = cf
	local x = extras[core]
	if x then
		local pulse = 1 + math.sin(t * 5) * 0.03
		x.shell.CFrame = cf
		x.shell.Size = Vector3.one * SIZE * pulse
		local rim = core:FindFirstChild("Rim") :: BasePart?
		if rim then
			rim.CFrame = cf
		end
		for i, s in ipairs(x.shards) do
			placeShard(s, orbit(i, #x.shards, pos, SIZE * 0.85, t))
		end
		if x.ring then
			x.ring.CFrame = CFrame.new(pos) * CFrame.Angles(0.5, t * 2, 0.35)
		end
	end
	local back = core:FindFirstChild("Back") :: Attachment?
	if back then
		back.WorldCFrame = CFrame.new(pos - dir * SIZE * 0.4)
	end
end

function DarkOrb.stop(entry, data)
	local core = entry.core
	local x = extras[core]
	extras[core] = nil
	if x then
		entry.flung = x.shards -- the impact throws these
		if x.ring then
			x.ring:Destroy()
		end
	end
	for _, c in ipairs(core:GetDescendants()) do
		if c:IsA("PointLight") then
			c.Enabled = false
		elseif c:IsA("ParticleEmitter") and c.LockedToPart then
			c:Clear()
		elseif c:IsA("BasePart") then
			c.Transparency = 1
		end
	end
	core.Transparency = 1
	core.CFrame = CFrame.new(data.point)
	Common.cleanup(core, 1.4)
end

-- ===== impact =====

local function overlay(entry, data)
	if entry and entry.overlaid then
		return
	end
	if entry then
		entry.overlaid = true
	end
	local spell = Common.Config.Spells.List[data.spell]
	Void.overlay(data.victim)
	Void.overlayAround(data.point, spell.Explode.Radius + 1, data.caster or (entry and entry.caster))
end

function DarkOrb.late(_entry, data)
	if data.victim then
		Void.overlay(data.victim)
	end
end

function DarkOrb.impact(data, el, entry)
	local spell = Common.Config.Spells.List[data.spell]
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r = spell.Explode.Radius
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	local center = point + normal * 1.6
	-- the splinters it carried are flung out (or just fade if it fizzled)
	local flung = entry and entry.flung
	if flung then
		for _, s in ipairs(flung) do
			Kit.fade(s, 0.25, { thin = "XZ" })
		end
	end
	if data.fizzle then
		Kit.starFlash(center, COLD, 3, 2, { pop = false })
		Void.burst(center, { size = 0.8, budget = budget })
		return
	end
	-- frames 1-2: it implodes (a small hard-rimmed knot), then everything below goes off
	local imp = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * SIZE * 0.5,
		CFrame = CFrame.new(center),
		Color = COLD,
		Transparency = 0.2,
	})
	Kit.afterFrames(2, function()
		imp:Destroy()
		Kit.starFlash(center, COLD, 12, 3)
		-- the dome of darkness racing out to the blast radius, thinning (more see-through) as it grows
		local dome = Common.part({
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * 2,
			CFrame = CFrame.new(center),
			Color = Void.MID,
			Material = Enum.Material.SmoothPlastic,
			Transparency = 0.35,
		})
		local edge = Common.part({
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * 2.1,
			CFrame = CFrame.new(center),
			Color = Void.VIOLET, -- was COLD: read as a pale glass bubble
			Transparency = 0.85,
		})
		Kit.every(function(_dt, t)
			local k = t / 0.32
			if k >= 1 then
				dome:Destroy()
				edge:Destroy()
				return false
			end
			local g = 1 - (1 - k) ^ 3
			local d = 2 + (r * 2 - 2) * g
			dome.Size = Vector3.one * d
			edge.Size = Vector3.one * d * 1.02
			dome.Transparency = 0.35 + 0.65 * k ^ 1.4
			edge.Transparency = 0.85 + 0.15 * k
			return true
		end)
		Void.burst(center, { size = 2.2, normal = normal, budget = budget, sound = "OrbImpact" })
		overlay(entry, data)
		Kit.floorLight(point, el.Light, 16, 1.6, 0.5, { budget = budget })
		Common.shake(0.3, 0.22, point, 40)
	end)
	-- +60 ms: the darkness billows out low over the ground; a thin cold ring to the blast radius; splinters fly
	task.delay(0.06, function()
		Mesh.play("RingThin", {
			cf = Mesh.up(point + normal * 0.15, normal),
			scale = Vector3.new(1.5, 4, 1.5),
			grow = Vector3.new(r / 1.5, 0.15, r / 1.5),
			time = 0.32,
			hold = 0.1,
			color = COLD,
			alpha = { 0.05, 1 },
		})
		local n = budget:take("particles", 12)
		if n > 0 and budget:take("emitters", 1) > 0 then
			local _, att = Common.anchor(CFrame.lookAt(point + Vector3.yAxis * 0.6, point + Vector3.yAxis * 2), 3)
			Common.burst(
				att,
				n,
				Void.smoke({
					Color = Common.seq(Void.DEEP, Void.MID),
					Size = Common.nseq({ { 0, 2.5 }, { 1, r * 0.55 } }),
					Transparency = Common.nseq({ { 0, 0.25 }, { 0.6, 0.45 }, { 1, 1 } }),
					Speed = NumberRange.new(r * 1.6, r * 2.2),
					Drag = 3,
					SpreadAngle = Vector2.new(180, 8),
					EmissionDirection = Enum.NormalId.Right,
					Lifetime = NumberRange.new(0.9, 1.2),
				})
			)
		end
		Void.shards(point, normal, if budget.lod >= 1 then 7 elseif budget.lod >= 0.5 then 4 else 2, {
			scale = 0.4,
			speed = { 22, 40 },
			up = 10,
		})
	end)
	-- the ground: a torn ring of void that closes and a dark stain that drains away
	if normal.Y > 0.5 or not data.victim then
		Void.rift(point, Vector3.yAxis, r * 0.9, { life = 0.9, spin = -0.5, grow = { 0.4, 1 } })
		Void.stain(point, Vector3.yAxis, r * 1.1, 3)
	end
end

return DarkOrb
