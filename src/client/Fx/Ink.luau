-- Ink look (Rare Reaction Water + Shadow, Form Bolt with Explode, Source RightHand). "A black ink splash" (Blind,
-- Slow). Rebuilt from scratch 2026-12-10 (owner: "ink just doesn't look too good ... it needs major work"), brief
-- Docs/VfxReference/OWNER_FIXES_BRIEF.md.
--
-- What ink is here: thick, glossy, violet-black liquid. Think a squid's ink cloud underwater plus viscous ink
-- splashing. It reads through its SHAPE (thin needle splatter, crown horns with beads, a stretched viscous glob with
-- hanging strings, curling tendrils) and its GLOSS (violet-black SmoothPlastic: its specular highlight slides over it
-- as a sheen; no Reflectance, which would mirror the sky blue), never through glow. It must look nothing like Mud (Fx/Mud.luau: warm
-- brown, round, heavy, matte earth).
-- Look rule 1 for a dark liquid: the "white core" is the gloss glint, the coloured rim is a thin violet sheen (the
-- star, the trail edge, the faint halo so it reads on the dark showcase floor), the dark neighbour is the ink.
-- Meshes (Tools/VfxMeshes/vfxkit_r_inkmud.py, asset 124371607842863): InkGlob, InkTendril, InkSplatter, InkCrown,
-- InkRun. Every use falls back without them (a plain glossy ball / a flat disc).
-- Interface: Fx/Bolt.luau's Own look (muzzle / make / step / stop / impact / late) and Ink.charge for Fx/Charge.
-- The Blind on the victims is drawn by Void.blind (server Status "Blind"), the Slow by ElementFx.
--
-- In plain words, phase by phase:
--   charge   (pose "Ink": right hand drawn back low, palm up) a drop of glossy black ink wells up out of the palm and
--            is drawn up into a tall viscous teardrop that wobbles and turns; three thin ink tendrils curl round the
--            hand; black drops fall off it; a violet glint at 75 %.
--   release  (an overhand throw) a 2-frame violet star with a white glint, a fan of black droplets thrown forward
--            (they splat where they land).
--   flight   a heavy glossy glob, round head first, its body stretching back into a thin tail with strings and
--            beads hanging under it; it wobbles and rolls; the sky slides over its gloss. Behind it an ink wake
--            hangs in the air like ink in water, with a thin violet-edged trail and drops falling off.
--   impact   frame 1: a 3-frame violet star, a black crown of needle horns with beads on their tips shoots up, a
--            glossy black splatter of needle rays hits the ground out to the blast radius in 3 frames, black spray.
--            +35 ms drops spray out, a faint violet ring. +60 ms droplets fly in arcs and splat where they land.
--            +90 ms the squid-ink cloud: dark violet-black billows roll out low and hang, with glossy ink tendrils
--            curling up and out through them. The crown sags and falls back. Everyone caught flashes violet, and
--            ink splatters stick to their chest, back, head and arms, with runs creeping down and drops falling.
--   tail     the splatter stays wet and glossy (~3 s, slowly soaking wider), then dulls to a matte stain and thins
--            away; the body stains last the Blind (1.5 s) and then thin away.

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Water = require(script.Parent.Water)
local Targets = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Modules.Targets)

local Ink = {}

-- Kit.fade with a delay keeps the size and transparency from when it was CALLED, so a part that changed meanwhile
-- would snap back: start the fade only when it is due.
local function fadeLater(what: any, delay: number, time: number, thin: string?)
	task.delay(delay, function()
		Kit.fade(what, time, { thin = thin })
	end)
end

local SIZE = 2.3 -- studs across the glob's head in flight
-- the ink palette (no pink, no blue-grey: deep violet-black)
local INK = Color3.fromRGB(24, 10, 36) -- the ink itself (deep violet-black)
local INK_THIN = Color3.fromRGB(38, 22, 58) -- where it thins (cloud edges, spray tips)
local SHEEN = Color3.fromRGB(100, 66, 166) -- the violet sheen (stars, rims, the hit overlay)
local GLINT = Color3.fromRGB(228, 220, 252) -- the gloss highlight
local STAIN = Color3.fromRGB(30, 20, 40) -- a dried, matte stain
-- Reflectance of wet ink: none. Any Reflectance (and Glass) mirrors the sky and turns the black ink navy blue (compared
-- in Studio 2026-12-10); SmoothPlastic's own specular highlight carries the gloss and keeps it violet-black
local GLOSS = 0

-- a palette for the Water helpers (spray, drops): black ink with a violet glint, no white foam
local INKY = { Core = INK_THIN, Secondary = INK_THIN, Primary = INK, Light = SHEEN, Dark = INK }

local BLIND_TIME = (Common.Config.Spells.Effects.Blind and Common.Config.Spells.Effects.Blind.Time) or 1.5

-- ===== building blocks =====

-- a glossy piece of ink: the named mesh, or a plain ball when the mesh is missing
local function gloss(name: string, size: Vector3?): BasePart
	local p = Mesh.clone(name, {
		Material = Enum.Material.SmoothPlastic,
		Color = INK,
		Reflectance = GLOSS,
	}) or Common.part({
		Shape = Enum.PartType.Ball,
		Material = Enum.Material.SmoothPlastic,
		Color = INK,
		Reflectance = GLOSS,
	})
	if size then
		p.Size = size
	end
	return p
end

local function tplSize(name: string, fallback: Vector3): Vector3
	local p = Mesh.clone(name, { Transparency = 1 })
	if not p then
		return fallback
	end
	local s = p.Size
	p:Destroy()
	return s
end

local GLOB = tplSize("InkGlob", Vector3.new(1.46, 1.97, 3.1)) -- head width X, length Z
local SPLAT = tplSize("InkSplatter", Vector3.new(2.4, 0.09, 2.45))
local CROWN = tplSize("InkCrown", Vector3.new(2.84, 2.04, 2.89))
local TENDRIL = tplSize("InkTendril", Vector3.new(1.87, 3.33, 1.09))
local RUN = tplSize("InkRun", Vector3.new(0.31, 1.97, 0.11))

-- the head's centre is HEAD_AT x the length ahead of the mesh centre: shift the mesh back so the head is on `pos`
local HEAD_AT = 0.28

-- the glob's size for a head `width` studs across (Z = its length with the tail)
local function globSize(width: number, stretch: number?): Vector3
	local k = width / GLOB.X
	return Vector3.new(GLOB.X * k, GLOB.Y * k, GLOB.Z * k * (stretch or 1))
end

-- a glossy needle splatter lying on the ground: hits in 3 frames, soaks a little wider while wet, then dulls to a
-- matte stain and thins away. Returns the part.
local function splatter(pos: Vector3, normal: Vector3, width: number, life: number?): BasePart?
	local p = Mesh.clone("InkSplatter", {
		Material = Enum.Material.SmoothPlastic,
		Color = INK,
		Reflectance = GLOSS * 0.85,
	})
	local l = life or 3
	if not p then -- without the mesh: a flat glossy disc
		p = Common.part({
			Shape = Enum.PartType.Cylinder,
			Material = Enum.Material.SmoothPlastic,
			Color = INK,
			Reflectance = GLOSS * 0.85,
		})
		p.Size = Vector3.new(0.06, width * 0.6, width * 0.6)
		p.CFrame = Mesh.up(pos + normal * 0.04, normal) * CFrame.Angles(0, 0, math.pi / 2)
		fadeLater(p, l, 0.6)
		return p
	end
	local k = width / SPLAT.X
	local thick = math.min(SPLAT.Y * k, 0.14)
	local full = Vector3.new(SPLAT.X * k, thick, SPLAT.Z * k)
	p.Size = full * Vector3.new(0.35, 1, 0.35)
	p.CFrame = Mesh.up(pos + normal * (thick * 0.5 + 0.02), normal, math.random() * 6.28)
	local cf = p.CFrame
	Kit.every(function(_dt, t)
		if not p.Parent then
			return false
		end
		-- 3 frames out to full size, then soaking ~8 % wider while it is wet
		local k1 = math.min(t / 0.05, 1)
		local soak = 1 + 0.08 * math.clamp((t - 0.05) / (l * 0.7), 0, 1)
		local s = 0.35 + 0.65 * (1 - (1 - k1) ^ 2)
		p.Size = full * Vector3.new(s * soak, 1, s * soak)
		p.CFrame = cf
		return t < l
	end)
	task.delay(l * 0.65, function() -- drying: the gloss goes, it turns a matte stain
		if p.Parent then
			p.Material = Enum.Material.Plastic -- matte: the wet gloss is gone
			Common.tween(p, l * 0.35, { Color = STAIN })
		end
	end)
	fadeLater(p, l, 0.7, "Y")
	return p
end

-- a small glossy drop flying in an arc (a tadpole: round head first, tail behind) that splats where it lands
local function fling(from: Vector3, vel: Vector3, width: number)
	local p = gloss("InkGlob", globSize(width))
	local pos, v = from, vel
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { Common.Folder }
	Kit.every(function(dt, t)
		if not p.Parent then
			return false
		end
		v -= Vector3.new(0, 90 * dt, 0)
		local hit = workspace:Raycast(pos, v * dt, params)
		if hit or t > 1.4 then
			p:Destroy()
			if hit then
				splatter(hit.Position, hit.Normal, width * 4.5, 2.2 + math.random())
			end
			return false
		end
		pos += v * dt
		-- it stretches with its speed
		local stretch = 1 + math.min(v.Magnitude / 60, 0.8)
		p.Size = globSize(width, stretch)
		p.CFrame = CFrame.lookAt(pos, pos + v) * CFrame.new(0, 0, p.Size.Z * HEAD_AT)
		return true
	end)
end

-- falling black drops (round drops and thin streaks); lit by the world so they keep their gloss glint
local function drops(at: any, n: number, props, budget)
	local base = {
		Color = Common.seq(INK_THIN, INK),
		LightEmission = 0,
		LightInfluence = 1,
	}
	for k, v in pairs(props or {}) do
		base[k] = v
	end
	Water.drops(at, n, INKY, base, budget)
end

-- ===== charge: ink welling up out of the palm =====

function Ink.charge(data, windUp: number)
	local char: Model = data.caster
	local p0 = Water.palm(char, 0.2) or Common.castPoint(char, data.spell)
	if not p0 then
		return nil
	end
	local lod = Kit.budget.lod(p0, Kit.isMine(char))
	local drop = gloss("InkGlob", globSize(0.2))
	local _, att = Common.anchor(CFrame.new(p0), windUp + 1.5)
	local drips = Common.emitter(
		att,
		Kit.flip("WaterDrops", {
			Color = Common.seq(INK_THIN, INK),
			LightEmission = 0,
			LightInfluence = 1,
			Size = Common.nseq({ { 0, 0.2 }, { 1, 0.14 } }),
			Speed = NumberRange.new(0, 0.6),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -60, 0),
			Lifetime = NumberRange.new(0.35, 0.55),
			Rate = 12 * lod,
		})
	)
	-- a faint violet halo, so the black ink reads against a dark floor
	local halo = Common.emitter(att, {
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		LockedToPart = true,
		Color = Common.seq(SHEEN),
		LightEmission = 0.6,
		Size = NumberSequence.new(2.6),
		Transparency = Common.nseq({ { 0, 0.82 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.12, 0.16),
		Rate = 18,
		ZOffset = -0.6,
	})
	-- three thin tendrils curling round the hand
	local curls: { { part: BasePart, a: number, tilt: number } } = {}
	for i = 1, if lod >= 0.5 then 3 else 1 do
		local c = gloss("InkTendril")
		c.Size = TENDRIL * 0.05
		table.insert(curls, { part = c, a = (i - 1) / 3 * math.pi * 2, tilt = 0.5 + math.random() * 0.3 })
	end
	Kit.starFlash(p0, SHEEN, 1.6, 2, { pop = false, streak = false, core = GLINT })
	Common.sound("OrbCast", p0)
	local done, glinted = false, false
	Kit.every(function(_dt, t)
		if done or not char.Parent then
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local grow = 1 - (1 - k) ^ 2
		local p = Water.palm(char, 0.15) or Common.castPoint(char, data.spell)
		if not p then
			return true
		end
		-- the drop wells up and is drawn up into a tall teardrop (head on the palm, tail up), wobbling
		local w = 0.25 + (SIZE * 0.55 - 0.25) * grow
		local wob = 1 + math.sin(t * 13) * 0.07
		local s = globSize(w, 0.75 + 0.35 * grow)
		drop.Size = Vector3.new(s.X * wob, s.Y / wob, s.Z)
		local len = drop.Size.Z
		drop.CFrame = CFrame.lookAt(p + Vector3.yAxis * (len * HEAD_AT), p) * CFrame.Angles(0, 0, t * 1.7)
		att.WorldPosition = p
		-- tendrils: base on a little ring round the hand, leaning out, slowly turning round it
		for _, c in ipairs(curls) do
			local a = c.a + t * 2.2
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			local dir = (Vector3.yAxis + out * c.tilt).Unit
			local sz = TENDRIL * (0.08 + 0.2 * grow)
			c.part.Size = sz
			local base = p + out * (0.35 + 0.25 * grow) - Vector3.yAxis * 0.2
			c.part.CFrame = Mesh.along(base + dir * sz.Y * 0.5, dir, a + math.pi / 2)
		end
		if not glinted and k >= 0.75 then
			glinted = true
			Kit.starFlash(p + Vector3.yAxis * len * 0.3, SHEEN, 2.4, 2, { pop = false, core = GLINT })
		end
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			done = true
			drips.Enabled = false
			halo.Enabled = false
			for _, c in ipairs(curls) do
				Kit.fade(c.part, 0.15, { thin = "XZ" })
			end
			if cancelled then -- the ink drops off the hand and splats
				local g = Ground.find(drop.Position, Vector3.yAxis, 8)
				if g then
					splatter(g.position, g.normal, 2.6, 1.6)
				end
			end
			drop:Destroy()
		end,
	}
end

-- ===== release =====

function Ink.muzzle(origin: Vector3, dir: Vector3, _el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster, nil))
	Kit.starFlash(origin, SHEEN, 4.5, 2, { core = GLINT })
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.5)
	drops(att, 16, {
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(22, 22),
		Speed = NumberRange.new(22, 40),
	}, budget)
	-- a few real droplets thrown forward with the glob (they splat where they land)
	for _ = 1, if budget.lod >= 1 then 3 elseif budget.lod >= 0.5 then 2 else 0 do
		local side = Vector3.new(math.random() - 0.5, math.random() * 0.4, math.random() - 0.5) * 0.35
		fling(origin, (dir + side).Unit * (35 + math.random() * 15) + Vector3.yAxis * 6, 0.18 + math.random() * 0.12)
	end
	Common.sound("OrbCast", origin)
end

-- ===== flight =====

type Extras = { wake: ParticleEmitter? }
local extras: { [BasePart]: Extras } = setmetatable({}, { __mode = "k" }) :: any

function Ink.make(origin: Vector3, dir: Vector3, _el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local body = gloss("InkGlob", globSize(SIZE))
	body.CFrame = CFrame.lookAt(origin, origin + dir) * CFrame.new(0, 0, body.Size.Z * HEAD_AT)
	local att = Instance.new("Attachment")
	att.Parent = body
	-- the trailing ribbon from the tail: thin, black with a violet edge
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, SIZE * 0.18, body.Size.Z * 0.3)
	a0.Parent = body
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -SIZE * 0.18, body.Size.Z * 0.3)
	a1.Parent = body
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Color = Common.seq(SHEEN, INK_THIN, INK)
	trail.Transparency = Common.nseq({ { 0, 0.2 }, { 0.5, 0.55 }, { 1, 1 } })
	trail.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.15 } })
	trail.Lifetime = 0.22
	trail.LightEmission = 0.15
	trail.LightInfluence = 0.6
	trail.FaceCamera = true
	trail.Parent = body
	-- drops falling off under it (lit: they keep their gloss)
	Common.emitter(
		att,
		Kit.flip("WaterDrops", {
			Color = Common.seq(INK_THIN, INK),
			LightEmission = 0,
			LightInfluence = 1,
			Size = Common.nseq({ { 0, 0.3 }, { 1, 0.2 } }),
			Speed = NumberRange.new(0, 2),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -70, 0),
			Lifetime = NumberRange.new(0.4, 0.6),
			Rate = 26 * math.max(lod, 0.4),
		})
	)
	-- the ink wake: dark billows left hanging in the air behind it, like ink let go under water
	local wakeAtt = Instance.new("Attachment")
	wakeAtt.Position = Vector3.new(0, 0, body.Size.Z * 0.35)
	wakeAtt.Parent = body
	local wake = Common.emitter(
		wakeAtt,
		Kit.flip("SmokeRoll", {
			Color = Common.seq(INK, INK_THIN),
			LightEmission = 0,
			LightInfluence = 0.55,
			Size = Common.nseq({ { 0, 0.8 }, { 1, 2.6 } }),
			Transparency = Common.nseq({ { 0, 0.45 }, { 0.4, 0.55 }, { 1, 1 } }),
			Speed = NumberRange.new(0, 1),
			Drag = 3,
			SpreadAngle = Vector2.new(180, 180),
			Lifetime = NumberRange.new(0.6, 0.9),
			RotSpeed = NumberRange.new(-30, 30),
			Rate = 22 * math.max(lod, 0.3),
		})
	)
	-- a faint violet halo round it (so the black glob reads against a dark floor)
	Common.emitter(att, {
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		LockedToPart = true,
		Color = Common.seq(SHEEN),
		LightEmission = 0.6,
		Size = NumberSequence.new(SIZE * 2.4),
		Transparency = Common.nseq({ { 0, 0.78 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.12, 0.16),
		Rate = 20,
		ZOffset = -0.8,
	})
	extras[body] = { wake = wake }
	Kit.starFlash(origin, SHEEN, 3, 2, { pop = false, core = GLINT }) -- covers the full-size spawn
	return body
end

function Ink.step(entry, pos: Vector3, dir: Vector3, dt: number)
	entry.t = (entry.t or 0) + dt
	local t = entry.t
	local body = entry.core
	-- a heavy viscous glob: the head wobbles, the tail stretches and recoils, it rolls slowly
	local s = globSize(SIZE, 1 + math.sin(t * 9) * 0.1)
	body.Size = Vector3.new(s.X * (1 + math.sin(t * 14) * 0.07), s.Y * (1 + math.sin(t * 11 + 1) * 0.07), s.Z)
	body.CFrame = CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, 0, t * 2.4) * CFrame.new(0, 0, s.Z * HEAD_AT)
end

function Ink.stop(entry, data)
	local body = entry.core
	extras[body] = nil
	for _, c in ipairs(body:GetDescendants()) do
		if c:IsA("ParticleEmitter") or c:IsA("Trail") then
			c.Enabled = false
		end
	end
	body.Transparency = 1
	body.CFrame = CFrame.new(data.point)
	Common.cleanup(body, 1.2)
end

-- ===== impact: the splash =====

-- ink splattered onto a body: splatters on chest, back, head and arms, runs creeping down the chest, drops falling;
-- they last the Blind, then thin away
local stained: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any

local function stainBody(body: Model, life: number)
	local now = os.clock()
	if (stained[body] or 0) > now then
		return -- already inked: one set at a time
	end
	stained[body] = now + life
	local torso = body:FindFirstChild("UpperTorso") or body:FindFirstChild("Torso")
	if not (torso and torso:IsA("BasePart")) then
		return
	end
	local pieces: { { part: BasePart, limb: BasePart, off: CFrame, slide: number?, len: number? } } = {}
	local function stick(limb: Instance?, off: CFrame, width: number)
		if not (limb and limb:IsA("BasePart")) then
			return
		end
		local p = gloss("InkSplatter")
		local k = width / SPLAT.X
		p.Size = Vector3.new(SPLAT.X * k, math.min(SPLAT.Y * k, 0.05), SPLAT.Z * k)
		table.insert(pieces, { part = p, limb = limb, off = off * CFrame.Angles(0, math.random() * 6.28, 0) })
	end
	local tz = torso.Size.Z * 0.5 + 0.03
	-- Y axis of each splatter points out of the face it sits on (front = -Z, back = +Z, sides = +-X)
	stick(torso, CFrame.new((math.random() - 0.5) * 0.6, 0.2, -tz) * CFrame.Angles(-math.pi / 2, 0, 0), 1.6)
	stick(torso, CFrame.new((math.random() - 0.5) * 0.6, 0.1, tz) * CFrame.Angles(math.pi / 2, 0, 0), 1.4)
	local head = body:FindFirstChild("Head") :: BasePart?
	if head and head:IsA("BasePart") then
		stick(head, CFrame.new(0.15, 0.1, -head.Size.Z * 0.5 - 0.03) * CFrame.Angles(-math.pi / 2, 0, 0), 1.0)
	end
	for _, side in ipairs({ { "LeftUpperArm", "Left Arm", 1 }, { "RightUpperArm", "Right Arm", -1 } }) do
		local arm = body:FindFirstChild(side[1]) or body:FindFirstChild(side[2])
		if arm and arm:IsA("BasePart") then
			local sx = side[3] :: number
			stick(arm, CFrame.new(-sx * (arm.Size.X * 0.5 + 0.03), 0, 0) * CFrame.Angles(0, 0, sx * math.pi / 2), 0.9)
		end
	end
	-- runs creeping down the chest (flat in XY, on the front face)
	for i = 1, 2 do
		local r = gloss("InkRun")
		r.Size = RUN * Vector3.new(0.6, 0.3, 0.6)
		table.insert(pieces, {
			part = r,
			limb = torso,
			off = CFrame.new((i - 1.5) * 0.6 + (math.random() - 0.5) * 0.2, 0.3, -tz - 0.01),
			slide = 0.5 + math.random() * 0.4,
			len = 0.5 + math.random() * 0.3,
		})
	end
	-- drops falling off the body
	local att = Instance.new("Attachment")
	att.Position = Vector3.new(0, -torso.Size.Y * 0.3, -torso.Size.Z * 0.5)
	att.Parent = torso
	local drip = Common.emitter(
		att,
		Kit.flip("WaterDrops", {
			Color = Common.seq(INK_THIN, INK),
			LightEmission = 0,
			LightInfluence = 1,
			Size = Common.nseq({ { 0, 0.22 }, { 1, 0.15 } }),
			Speed = NumberRange.new(0, 0.5),
			SpreadAngle = Vector2.new(60, 60),
			Acceleration = Vector3.new(0, -60, 0),
			Lifetime = NumberRange.new(0.45, 0.6),
			Rate = 9,
		})
	)
	Kit.every(function(_dt, t)
		local alive = body.Parent ~= nil and os.clock() < (stained[body] or 0)
		if alive then
			for _, pc in ipairs(pieces) do
				if pc.part.Parent and pc.limb.Parent then
					local off = pc.off
					if pc.slide then -- a run: creeps down and gets longer
						local k = math.min(t / life, 1)
						local len = RUN.Y * 0.3 + (pc.len :: number) * k
						pc.part.Size = Vector3.new(RUN.X * 0.6, len, RUN.Z * 0.6)
						off = off * CFrame.new(0, -len * 0.5 - (pc.slide :: number) * k * 0.4, 0)
					end
					pc.part.CFrame = pc.limb.CFrame * off
				end
			end
			return true
		end
		stained[body] = nil
		drip.Enabled = false
		Common.cleanup(att, 1)
		local parts = {}
		for _, pc in ipairs(pieces) do
			if pc.part.Parent then
				pc.part.Material = Enum.Material.Plastic
				Common.tween(pc.part, 0.3, { Color = STAIN })
				table.insert(parts, pc.part)
			end
		end
		fadeLater(parts, 0.2, 0.45, "Y")
		return false
	end)
end

local function inkBodies(point: Vector3, radius: number, caster: Instance?, victim: Model?)
	local hit = {}
	if victim then
		hit[victim] = true
	end
	for _, body in ipairs(Targets.all()) do
		if body ~= caster and not hit[body] then
			local r = Targets.root(body)
			if r and (r.Position - point).Magnitude <= radius then
				hit[body] = true
			end
		end
	end
	for body in pairs(hit) do
		Kit.hitOverlay(body, SHEEN, 0.45)
		stainBody(body, BLIND_TIME + 0.6)
	end
end

function Ink.late(_entry, data)
	if data.victim then
		Kit.hitOverlay(data.victim, SHEEN, 0.45)
		stainBody(data.victim, BLIND_TIME + 0.6)
	end
end

-- the crown of needle horns: shoots up full size in 2 frames, holds, then sags and falls back into the splash
local function crown(floor: Vector3, up: Vector3, width: number)
	local p = Mesh.clone("InkCrown", { Material = Enum.Material.SmoothPlastic, Color = INK, Reflectance = GLOSS })
	if not p then
		return
	end
	local k = width / CROWN.X
	local full = CROWN * k
	local frame = Mesh.up(floor, up, math.random() * 6.28)
	Kit.every(function(_dt, t)
		if not p.Parent then
			return false
		end
		local w, h
		if t < 0.035 then
			local a = t / 0.035
			w, h = 0.7 + 0.3 * a, 0.5 + 0.5 * a
		elseif t < 0.18 then
			w, h = 1 + (t - 0.035) * 0.5, 1
		else -- sags and falls back, spreading
			local a = math.min((t - 0.18) / 0.4, 1)
			w, h = 1.07 + 0.25 * a, 1 - 0.85 * a * a
		end
		p.Size = Vector3.new(full.X * w, full.Y * h, full.Z * w)
		p.CFrame = frame * CFrame.new(0, p.Size.Y * 0.5, 0)
		return t < 0.55
	end)
	fadeLater(p, 0.55, 0.2, "Y")
end

-- tendrils of ink curling up and out through the cloud (the underwater look)
local function tendrils(floor: Vector3, up: Vector3, r: number, n: number)
	local side = up:Cross(Vector3.xAxis)
	local flat = if side.Magnitude > 0.1 then side.Unit else up:Cross(Vector3.zAxis).Unit
	for i = 1, n do
		local a = (i - 1) / n * math.pi * 2 + math.random() * 0.5
		local out = CFrame.fromAxisAngle(up, a):VectorToWorldSpace(flat)
		local tilt = 0.6 + math.random() * 0.6
		local dir = (up + out * tilt).Unit
		local len = r * (0.35 + math.random() * 0.25)
		local p = gloss("InkTendril")
		p.Transparency = 0.05
		local base = floor + up * 0.6 + out * r * (0.1 + math.random() * 0.2)
		local roll = a + math.pi / 2 + (math.random() - 0.5)
		local spin = (math.random() - 0.5) * 1.6
		local t0 = math.random() * 0.08
		local fadeAt = 1.3 + math.random() * 0.3
		Kit.every(function(_dt, t)
			if not p.Parent then
				return false
			end
			local k = math.clamp((t - t0) / 0.45, 0, 1)
			local g = 0.15 + 0.85 * (1 - (1 - k) ^ 3)
			local sz = TENDRIL * (len / TENDRIL.Y) * Vector3.new(1, g, 1)
			p.Size = sz
			local d = (dir + out * 0.25 * k).Unit -- curls further out as it grows
			p.CFrame = Mesh.along(base + d * sz.Y * 0.5, d, roll + spin * t)
			return t < fadeAt
		end)
		fadeLater(p, fadeAt, 0.5, "XZ")
	end
end

function Ink.impact(data, _el, entry)
	local spell = Common.Config.Spells.List[data.spell]
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = spell.Explode.Radius
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	if data.fizzle then
		Kit.starFlash(point, SHEEN, 3, 2, { pop = false, core = GLINT })
		splatter(point, normal, 3.5, 2)
		return
	end
	local center = point + normal * 0.8
	local g = Ground.find(point + Vector3.yAxis * 1, Vector3.yAxis, 8)
	local floor = if g then g.position else point
	local up = if g then g.normal else normal

	-- frame one: the star, the crown shooting up, the splatter hitting the ground, black spray
	Kit.starFlash(center, SHEEN, 11, 3, { core = GLINT })
	crown(floor, up, math.min(r * 0.75, 7))
	splatter(floor, up, r * 2, 3.2)
	Water.splash(floor + up * 1.4, 2, INKY, {
		Color = ColorSequence.new(INK_THIN, INK),
		LightEmission = 0,
		LightInfluence = 0.9,
		Size = Common.nseq({ { 0, r * 0.6 }, { 1, r * 0.8 } }),
		SpreadAngle = Vector2.new(20, 20),
	}, budget)
	Kit.floorLight(point, SHEEN, 12, 1.2, 0.4, { budget = budget })
	inkBodies(point, r + 1, data.caster or (entry and entry.caster), data.victim)
	Common.sound("SplashCast", point)
	Common.sound("OrbImpact", point)
	Common.shake(0.3, 0.2, point, 40)

	-- +35 ms: drops spraying out, a faint thin violet ring to the blast radius
	task.delay(0.035, function()
		drops(center, 36, {
			SpreadAngle = Vector2.new(180, 180),
			Speed = NumberRange.new(14, 30),
		}, budget)
		Mesh.play("ThinRing", {
			cf = Mesh.up(floor + up * 0.2, up),
			scale = Vector3.new(1.5, 1, 1.5),
			grow = Vector3.new(r / 1.5, 1, r / 1.5),
			time = 0.3,
			hold = 0,
			color = SHEEN,
			alpha = { 0.55, 1 },
		})
	end)
	-- +60 ms: droplets fly in arcs and splat where they land
	task.delay(0.06, function()
		for _ = 1, if budget.lod >= 1 then 8 elseif budget.lod >= 0.5 then 4 else 2 do
			local a = math.random() * math.pi * 2
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			fling(
				center,
				out * (r * 1.4 + math.random() * r) + up * (18 + math.random() * 14),
				0.22 + math.random() * 0.2
			)
		end
	end)
	-- +90 ms: the squid-ink cloud rolling out low and hanging, tendrils curling up through it
	task.delay(0.09, function()
		local _, att = Common.anchor(CFrame.lookAt(floor + up * r * 0.4, floor + up * (r * 0.4 + 2)), 3.5)
		Kit.flipBurst(att, "SmokeRoll", if budget.lod >= 1 then 14 else 7, {
			Color = Common.seq(INK, INK, INK_THIN),
			LightEmission = 0,
			LightInfluence = 0.6,
			Size = Common.nseq({ { 0, r * 0.3 }, { 0.4, r * 0.6 }, { 1, r * 0.8 } }),
			Transparency = Common.nseq({ { 0, 0.15 }, { 0.5, 0.35 }, { 1, 1 } }),
			Speed = NumberRange.new(r * 0.6, r * 1.1),
			Drag = 2.6,
			SpreadAngle = Vector2.new(80, 80),
			EmissionDirection = Enum.NormalId.Front,
			Lifetime = NumberRange.new(1.5, 2.1),
			RotSpeed = NumberRange.new(-20, 20),
			Acceleration = up * 0.6,
		}, { budget = budget })
		tendrils(floor, up, r, if budget.lod >= 1 then 7 elseif budget.lod >= 0.5 then 4 else 2)
	end)
end

return Ink
