-- Shadow Cloud look (Shadow alone, a Late-stage spell, so it gets the most detail). A dense knot of black smoke
-- with violet embers glowing inside flies from the wand along a low arc, shedding wisps. At the spot it erupts
-- like a real smoke grenade or an ash cloud: a ring of thick black smoke rolls out along the ground first,
-- pushing grit ahead of it, then the cloud billows up to its full height. While it holds, it is layered smoke
-- (a ground layer, a dense middle mass and a rolling top) that churns slowly, darkest in the core with a faintly
-- lighter violet-grey edge; dim violet lights wander deep inside like something moving in it, faint glints
-- flicker, smoke tendrils curl out of its edge, and thorned shadow tentacles (Blender "ShadowTentacle") rise out of
-- it and writhe. When the server picks a target in or near the cloud ("CloudLash", owner 2026-12-09), a tentacle
-- bursts up, rears back and whips onto that player; a three-talon claw ("ShadowClaw") snaps shut on impact. At the end it thins from the top down and
-- drifts apart, leaving a few wisps along the ground. You can't see through it from outside; inside, your own
-- screen goes dark too (client/ShadowVision.luau). Near-black and cold violet only, never pink (W-027).
--
-- Phase C (2026-12-10): "deep darkness with a cold rim, not purple goo". The smoke is near-black with only a faint
-- cold cast (the rolling SmokeRoll flipbook when uploaded); the tentacles and the cloud's skin carry a thin cold rim
-- of pale blue-white light (COLD: Frost's pale ice mixed with Shadow's pale core) instead of violet force-field
-- skins; ONE dim cold light for the whole cloud (it thumps bright as the cloud erupts, then glows low). Also:
--   charge  darkness gathers in the open right palm: a black knot with a thin cold rim, dark smoke and cold specks
--           sucked into it, a small cold star glint just before the throw (Fx/Charge.luau OWN -> Shadow.charge).
--   throw   a cold star at the hand; a rune circle marks the spot on the ground while the knot flies.
--   erupt   a cold star in the heart of it, a dark band ring and a thin cold ring racing out over the ground.
--   lash    the struck body flashes the cold rim colour (Kit.hitOverlay), a cold star and streak sparks.

local RunService = game:GetService("RunService")

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)

local Shadow = {}

-- the cold rim: pale ice (Elements.Frost) mixed with Shadow's own pale core; never violet goo
local ELEMENTS = Common.Config.Spells.Elements
local COLD = ELEMENTS.Frost.Secondary:Lerp(ELEMENTS.Shadow.Core, 0.45)
-- the cloud's smoke (test 2026-12-10: pure black read as a flat opaque blob): deep cold navy-greys, see-through at
-- the edges so it has depth, darkest in the core
local DEEP = Color3.fromRGB(16, 17, 26)
local MID = Color3.fromRGB(34, 38, 54)
local EDGE = Color3.fromRGB(62, 72, 96)

local function smoke(props)
	local base
	if props.Texture then -- an older 4x4 sheet given by the caller (SmokeFlip)
		base = {
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
			FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		}
	else -- the rolling SmokeRoll flipbook (Kit falls back to SmokeSim, or a flat puff with flipbooks off)
		base = Kit.flip("SmokeRoll", {})
	end
	base.LightEmission = 0
	base.LightInfluence = 0.45
	base.Rotation = NumberRange.new(0, 360)
	base.RotSpeed = NumberRange.new(-15, 15)
	for k, v in pairs(props) do
		base[k] = v
	end
	return base
end

-- ===== charge: darkness gathering in the open palm =====

local function palm(char: Model, out: number): Vector3?
	local hand = char:FindFirstChild("RightHand") :: BasePart?
	if hand and hand:IsA("BasePart") then
		local cf = hand.CFrame
		local dir = (-cf.RightVector + Vector3.yAxis * 0.5).Unit
		return cf.Position - cf.UpVector * 0.15 + dir * (hand.Size.X * 0.5 + out)
	end
	return Common.castPoint(char, "ShadowCloud")
end

function Shadow.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local p0 = palm(char, 0.1)
	if not p0 then
		return nil
	end
	local lod = Kit.budget.lod(p0, Kit.isMine(char))
	-- the black knot and its thin cold rim (no light: it eats the light)
	local knot = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.15,
		CFrame = CFrame.new(p0),
		Color = Color3.new(0, 0, 0),
		Material = Enum.Material.SmoothPlastic,
	})
	local rim = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.2,
		CFrame = CFrame.new(p0),
		Color = COLD,
		Transparency = 0.8,
	})
	local att = Instance.new("Attachment")
	att.Parent = knot
	local suck = Common.emitter(
		att,
		smoke({ -- dark smoke drawn into the palm from all round
			Color = Common.seq(el.Dark),
			Rate = 24 * lod,
			Size = Common.nseq({ { 0, 1.4 }, { 1, 0.3 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.25 }, { 1, 0.6 } }),
			Speed = NumberRange.new(-6, -4),
			Shape = Enum.ParticleEmitterShape.Sphere,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			Lifetime = NumberRange.new(0.3, 0.35),
			LockedToPart = true,
		})
	)
	suck.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	local specks = Common.emitter(att, { -- cold specks pulled in
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.6 }, { 1, 1.6 } }),
		Color = Common.seq(COLD),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.07 }, { 1, 0.03 } }),
		Speed = NumberRange.new(-11, -8),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.16),
		Rate = 30 * lod,
		LockedToPart = true,
	})
	specks.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	Kit.starFlash(p0, COLD, 1.2, 2, { pop = false, streak = false })
	local done = false
	local glinted = false
	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		suck.Enabled = false
		specks.Enabled = false
		suck:Clear()
		knot.Transparency = 1
		rim.Transparency = 1
		Common.cleanup(knot, 0.5)
		Common.cleanup(rim, 0.1)
		if cancelled then
			Common.burst(
				att,
				3,
				smoke({
					Color = Common.seq(el.Dark),
					Size = Common.nseq({ { 0, 0.5 }, { 1, 2 } }),
					Transparency = Common.nseq({ { 0, 0.3 }, { 1, 1 } }),
					Speed = NumberRange.new(1, 3),
					Lifetime = NumberRange.new(0.5, 0.7),
				})
			)
			Common.sound("CastFizzle", knot.Position)
		end
	end
	Kit.every(function(_dt, t)
		if done then
			return false
		end
		if not char.Parent or t > windUp + 2 then
			handle.stop(false)
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		local r = 0.12 + 0.4 * e
		local p = palm(char, r)
		if p then
			local wob = 1 + math.sin(t * 23) * 0.06
			knot.CFrame = CFrame.new(p)
			knot.Size = Vector3.one * r * 2 * wob
			rim.CFrame = knot.CFrame
			rim.Size = Vector3.one * r * 2.3 * wob
		end
		if not glinted and k >= 0.75 then
			glinted = true
			Kit.starFlash(knot.Position, COLD, 2.6, 3, { pop = false })
		end
		return true
	end)
	return handle
end

-- A box-shaped holder for a smoke layer: emitters parented to a part spread their puffs through its volume.
local function layer(cf: CFrame, size: Vector3, life: number): BasePart
	local p = Common.part({ Size = size, CFrame = cf, Transparency = 1 })
	Common.cleanup(p, life)
	return p
end

function Shadow.cast(data)
	local el, spell = Common.element(data.spell)
	local from = Common.castPoint(data.caster, data.spell) or data.point
	local to: Vector3 = data.point + Vector3.new(0, 2, 0)
	local travel = spell.Travel
	-- 1. the knot of smoke flying out on a low arc
	local ball, batt = Common.anchor(CFrame.new(from), travel + 1.2)
	Common.emitter(
		batt,
		smoke({ -- the dense knot
			Color = Common.seq(el.Dark),
			Size = Common.nseq({ { 0, 1.4 }, { 1, 2.6 } }),
			Transparency = Common.nseq({ { 0, 0.05 }, { 0.6, 0.3 }, { 1, 1 } }),
			Speed = NumberRange.new(0.2, 0.8),
			SpreadAngle = Vector2.new(180, 180),
			RotSpeed = NumberRange.new(-80, 80),
			Lifetime = NumberRange.new(0.35, 0.45),
			Rate = 70,
		})
	)
	Common.emitter(
		batt,
		smoke({ -- wisps shed behind it, a little lighter at the edge
			Texture = Common.Tex.SmokeFlip,
			Color = Common.seq(el.Dark:Lerp(el.Primary, 0.2)),
			Size = Common.nseq({ { 0, 0.8 }, { 1, 2.2 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.55 }, { 1, 1 } }),
			Speed = NumberRange.new(0.5, 1.5),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, 1.5, 0),
			Lifetime = NumberRange.new(0.6, 0.9),
			Rate = 30,
		})
	)
	Common.emitter(batt, { -- cold specks glinting inside the knot
		Texture = Common.Tex.Specs,
		Color = Common.seq(COLD, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.22 }, { 1, 0 } }),
		Speed = NumberRange.new(0.5, 2),
		SpreadAngle = Vector2.new(180, 180),
		Lifetime = NumberRange.new(0.2, 0.35),
		Rate = 35,
	})
	Kit.starFlash(from, COLD, 3, 2)
	local rune = Arcane.sigil(data.point, Vector3.yAxis, spell.Radius * 2, { -- the RuneSigil mesh, cold
		color = COLD:Lerp(el.Dark, 0.35),
		core = COLD,
		alpha = 0.5, -- a dim cold sigil (no stars: RuneSigil v2), not a bright white one
		life = travel + 0.15,
		spin = -0.8,
	})
	Common.sound("CloudCast", from)
	local mid = from:Lerp(to, 0.5) + Vector3.new(0, math.min((to - from).Magnitude * 0.12, 5), 0)
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local k = math.clamp((os.clock() - t0) / travel, 0, 1)
		local e = k * k * 0.4 + k * 0.6 -- speeds up a little as it drops onto the spot
		local a = from:Lerp(mid, e)
		local b = mid:Lerp(to, e)
		if ball.Parent then
			ball.CFrame = CFrame.new(a:Lerp(b, e))
		end
		if k >= 1 then
			conn:Disconnect()
		end
	end)
	task.delay(travel, function()
		for _, c in ipairs(batt:GetChildren()) do
			if c:IsA("ParticleEmitter") then
				c.Enabled = false
			end
		end
		if rune then
			rune:stop()
		end
		Shadow.burst(to - Vector3.new(0, 2, 0), el, spell)
	end)
end

-- The eruption: a ring of smoke rolling out along the ground with grit ahead of it, then the cloud billowing up.
local function erupt(point: Vector3, el, r: number, h: number)
	local ground, _ = Common.anchor(CFrame.new(point + Vector3.new(0, 0.6, 0)), 3)
	local n = 12
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + math.random() * 0.3
		local out = Vector3.new(math.cos(a), 0.06, math.sin(a))
		local att = Instance.new("Attachment")
		att.CFrame = CFrame.lookAt(Vector3.zero, out)
		att.Parent = ground
		Common.burst(
			att,
			2,
			smoke({ -- thick smoke rushing out low, slowing as it reaches the edge
				Color = Common.seq(MID, DEEP),
				Size = Common.nseq({ { 0, 2 }, { 1, r * 0.45 } }),
				Transparency = Common.nseq({ { 0, 0.2 }, { 0.6, 0.4 }, { 1, 1 } }),
				Speed = NumberRange.new(r * 1.8, r * 2.3),
				Drag = 3,
				SpreadAngle = Vector2.new(12, 6),
				EmissionDirection = Enum.NormalId.Front,
				RotSpeed = NumberRange.new(-40, 40),
				Lifetime = NumberRange.new(0.9, 1.2),
			})
		)
		if i % 2 == 0 then
			Common.burst(att, 6, { -- grit and dust shoved ahead of the smoke
				Texture = Common.Tex.Specs,
				Color = Common.seq(Color3.fromRGB(46, 46, 52)),
				LightEmission = 0,
				LightInfluence = 1,
				Size = Common.nseq({ { 0, 0.22 }, { 1, 0.12 } }),
				Speed = NumberRange.new(r * 2, r * 3.2),
				Drag = 2,
				SpreadAngle = Vector2.new(15, 20),
				EmissionDirection = Enum.NormalId.Front,
				Acceleration = Vector3.new(0, -30, 0),
				Lifetime = NumberRange.new(0.5, 0.8),
			})
		end
	end
	-- the heart of it: a cold star, then a dark band and a thin cold ring racing out over the ground (the light
	-- thump is the cloud's one light, see Shadow.burst)
	Kit.starFlash(point + Vector3.new(0, 1.5, 0), COLD, 8, 2)
	local gcf = Mesh.up(point + Vector3.new(0, 0.08, 0), Vector3.yAxis)
	for i, spec in ipairs({
		{ "RingBand", el.Dark, Enum.Material.SmoothPlastic, 0.15, 1.2, 0.5 },
		{ "RingThin", COLD, Enum.Material.Neon, 0.1, 2.5, 0.32 },
	}) do
		local ring = Mesh.clone(spec[1], { Material = spec[3], Color = spec[2], Transparency = spec[4], CFrame = gcf })
		if ring then
			local tpl = ring.Size
			Kit.every(function(_dt, t)
				local k = t / spec[6]
				if k >= 1 or not ring.Parent then
					ring:Destroy()
					return false
				end
				local g = 1 - (1 - k) ^ 3
				local sc = (0.8 + (r * (if i == 1 then 1.05 else 1.15) - 0.8) * g) / (tpl.X / 2)
				ring.Size = Vector3.new(tpl.X * sc, tpl.Y * spec[5] * math.max(1 - k, 0.05), tpl.Z * sc)
				ring.Transparency = spec[4] + (1 - spec[4]) * math.max(0, (k - 0.3) / 0.7)
				return true
			end)
		end
	end
	-- then the cloud billows up, layer by layer, over ~0.4 s
	for step = 1, 4 do
		task.delay(0.08 * step, function()
			local y = h * (0.15 + step * 0.17)
			local _, att = Common.anchor(CFrame.new(point + Vector3.new(0, y, 0)), 3)
			Common.burst(
				att,
				4,
				smoke({
					Color = Common.seq(DEEP, MID),
					Size = Common.nseq({ { 0, r * 0.3 }, { 1, r * 0.6 } }),
					Transparency = Common.nseq({ { 0, 0.25 }, { 0.7, 0.4 }, { 1, 1 } }),
					Speed = NumberRange.new(r * 0.4, r * 0.8),
					Drag = 3,
					SpreadAngle = Vector2.new(180, 50),
					Acceleration = Vector3.new(0, 2, 0),
					RotSpeed = NumberRange.new(-30, 30),
					Lifetime = NumberRange.new(1, 1.3),
				})
			)
		end)
	end
end

-- A tendril of shadow curling out of the cloud's edge (Blender "ShadowTendril"; dark smoke streaks without it).
local function tendril(point: Vector3, el, r: number, h: number)
	local a = math.random() * math.pi * 2
	local out = Vector3.new(math.cos(a), 0, math.sin(a))
	local base = point + out * r * (0.8 + math.random() * 0.15) + Vector3.new(0, h * (0.1 + math.random() * 0.55), 0)
	if Mesh.has("ShadowTendril") then
		-- the curl goes up the mesh's +Y; lean it outward and turn it so it curls away from the cloud
		local up = (Vector3.yAxis + out * 0.7).Unit
		local sc = 0.7 + math.random() * 0.5
		Mesh.play("ShadowTendril", {
			cf = Mesh.up(base + up * 2 * sc, up, -a), -- the mesh is centred on its middle: lift its base onto the spot
			scale = sc,
			grow = 1.5,
			time = 1,
			hold = 0.2,
			alpha = { 0.3, 1 },
			color = el.Dark,
			material = Enum.Material.SmoothPlastic,
			vel = out * 2 + Vector3.new(0, 2.5, 0),
			spin = Vector3.new(0, (math.random() - 0.5) * 2, 0),
		})
	else
		local _, att = Common.anchor(CFrame.lookAt(base, base + out + Vector3.new(0, 0.8, 0)), 2)
		Common.burst(
			att,
			3,
			smoke({
				Texture = Common.Tex.SmokeFlip,
				Color = Common.seq(el.Dark),
				Size = Common.nseq({ { 0, 1.2 }, { 1, 0.3 } }),
				Transparency = Common.nseq({ { 0, 0.2 }, { 1, 1 } }),
				Speed = NumberRange.new(5, 8),
				Drag = 2,
				SpreadAngle = Vector2.new(10, 10),
				EmissionDirection = Enum.NormalId.Front,
				Acceleration = Vector3.new(0, 4, 0),
				Lifetime = NumberRange.new(0.8, 1.1),
			})
		)
	end
end

-- ===== thorned tentacles (Blender "ShadowTentacle" / "ShadowClaw", added 2026-12-09) =====
-- The tentacle mesh rises along its +Y, base at the bottom of its box, the hooked tip curls toward its +X.
local TENTACLE = "ShadowTentacle"
local CLAW = "ShadowClaw"
local FLESH = Color3.fromRGB(16, 12, 22) -- near-black with a cold violet cast

-- A frame at `pos` whose Y points along `dir` and whose X leans toward `side` (where the hook curls).
local function frame(pos: Vector3, dir: Vector3, side: Vector3): CFrame
	local y = dir.Unit
	local x = side - y * side:Dot(y)
	if x.Magnitude < 1e-3 then
		x = y:Cross(Vector3.zAxis)
		if x.Magnitude < 1e-3 then
			x = Vector3.xAxis
		end
	end
	return CFrame.fromMatrix(pos, x.Unit, y)
end

type Rig = {
	body: MeshPart,
	rim: MeshPart,
	full: Vector3,
	set: (cf: CFrame, sx: number, sy: number) -> (),
	stop: () -> (),
}

-- One tentacle: a dark body, a thin cold Neon rim a little bigger round it (Phase C: was a violet ForceField),
-- wisps of shadow dripping off it and faint cold glints along its barbs (no light of its own). set() places it by its base and sizes it (sx = thickness,
-- sy = length, 1 = the kit size); stop() lets its particles die off, then removes it.
local function newTentacle(el, keep: number): Rig?
	if not Mesh.has(TENTACLE) then
		return nil
	end
	local body = Mesh.clone(TENTACLE, { Color = FLESH, Material = Enum.Material.SmoothPlastic }) :: MeshPart
	local rim = Mesh.clone(TENTACLE, { -- the thin cold rim: mostly clear Neon, a glow round the dark body
		Color = COLD,
		Material = Enum.Material.Neon,
		Transparency = 0.86,
	}) :: MeshPart
	Common.cleanup(body, keep)
	Common.cleanup(rim, keep)
	local full = body.Size
	local drip = Common.emitter(
		body,
		smoke({ -- wisps of shadow dripping off it
			Texture = Common.Tex.SmokeFlip,
			Color = Common.seq(el.Dark),
			Size = Common.nseq({ { 0, 0.5 }, { 1, 1.3 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.15, 0.4 }, { 1, 1 } }),
			Speed = NumberRange.new(0, 0.3),
			Acceleration = Vector3.new(0, -5, 0),
			Lifetime = NumberRange.new(0.6, 0.9),
			Rate = 14,
		})
	)
	local glint = Common.emitter(body, { -- faint cold glints catching on the barbs
		Texture = Common.Tex.Specs,
		Color = Common.seq(COLD, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0 }, { 0.4, 0.18 }, { 1, 0 } }),
		Transparency = Common.nseq({ { 0, 0.2 }, { 1, 0.7 } }),
		Speed = NumberRange.new(0, 0.2),
		Lifetime = NumberRange.new(0.25, 0.45),
		Rate = 10,
	})
	local rig = {} :: Rig
	rig.body, rig.rim, rig.full = body, rim, full
	function rig.set(cf: CFrame, sx: number, sy: number)
		local size = Vector3.new(full.X * math.max(sx, 0.02), full.Y * math.max(sy, 0.02), full.Z * math.max(sx, 0.02))
		local at = cf * CFrame.new(0, size.Y / 2, 0)
		body.Size = size
		body.CFrame = at
		rim.Size = size * 1.06 + Vector3.new(0.05, 0.05, 0.05)
		rim.CFrame = at
	end
	function rig.stop()
		drip.Enabled = false
		glint.Enabled = false
		body.Transparency = 1
		rim.Transparency = 1
		Common.cleanup(body, 1)
		Common.cleanup(rim, 1)
	end
	return rig
end

-- A small eruption where a tentacle breaks out of the ground / smoke.
local function breakOut(at: Vector3, el, big: number)
	local _, att = Common.anchor(CFrame.new(at), 2)
	Common.burst(
		att,
		math.floor(3 * big + 0.5),
		smoke({
			Color = Common.seq(el.Dark),
			Size = Common.nseq({ { 0, 1 * big }, { 1, 2.6 * big } }),
			Transparency = Common.nseq({ { 0, 0.15 }, { 1, 1 } }),
			Speed = NumberRange.new(2, 5),
			SpreadAngle = Vector2.new(180, 30),
			Acceleration = Vector3.new(0, 2, 0),
			Lifetime = NumberRange.new(0.6, 0.9),
		})
	)
	Common.burst(att, math.floor(6 * big + 0.5), {
		Texture = Common.Tex.Specs,
		Color = Common.seq(COLD),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.16 }, { 1, 0 } }),
		Speed = NumberRange.new(3, 8),
		SpreadAngle = Vector2.new(60, 60),
		EmissionDirection = Enum.NormalId.Top,
		Lifetime = NumberRange.new(0.2, 0.4),
	})
end

-- A thorned tentacle rising out of the cloud's edge, writhing for a moment, then sinking back into the smoke.
local function tentacle(point: Vector3, el, r: number, h: number)
	local a = math.random() * math.pi * 2
	local out = Vector3.new(math.cos(a), 0, math.sin(a))
	local base = point + out * r * (0.5 + math.random() * 0.35) + Vector3.new(0, h * (0.02 + math.random() * 0.25), 0)
	local life = 1.4 + math.random() * 0.5
	local rig = newTentacle(el, life + 0.5)
	if not rig then
		return
	end
	local dir = (Vector3.yAxis + out * (0.35 + math.random() * 0.45)).Unit
	local sc = 0.8 + math.random() * 0.4
	local seed = math.random() * 10
	breakOut(base, el, 0.6)
	local t0 = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local t = os.clock() - t0
		if t >= life or not rig.body.Parent then
			conn:Disconnect()
			rig.stop()
			return
		end
		local grow
		if t < 0.3 then -- shoots up out of the smoke, overshoots a little
			local k = t / 0.3
			grow = 1 + 1.4 * (k - 1) ^ 3 + 0.4 * (k - 1) ^ 2
		elseif t > life - 0.35 then -- sinks back in
			grow = math.max((life - t) / 0.35, 0) ^ 1.5
		else
			grow = 1
		end
		local wob = CFrame.Angles(
			0.2 * math.sin(t * 3.1 + seed),
			0.5 * math.sin(t * 1.6 + seed * 2),
			0.25 * math.sin(t * 2.4 + seed * 3)
		)
		local squirm = 1 + 0.06 * math.sin(t * 7 + seed)
		rig.set(frame(base, dir, out) * wob, sc * (0.35 + 0.65 * grow), sc * grow * squirm)
	end)
end

function Shadow.burst(point: Vector3, el, spell)
	local r, h, life = spell.Radius, spell.Height, spell.Duration
	local keep = life + 3
	erupt(point, el, r, h)

	-- the cloud held in layers: each layer is a box the smoke fills. Sized so the smoke stays about inside the
	-- spell's real Radius/Height (box half-size + particle radius ~ r), see-through at the edges, darkest in the core.
	local groundL = layer(CFrame.new(point + Vector3.new(0, 1, 0)), Vector3.new(r * 1.3, 1.2, r * 1.3), keep)
	local middle = layer(CFrame.new(point + Vector3.new(0, h * 0.4, 0)), Vector3.new(r * 0.8, h * 0.4, r * 0.8), keep)
	local top = layer(CFrame.new(point + Vector3.new(0, h * 0.75, 0)), Vector3.new(r * 0.9, 1.5, r * 0.9), keep)
	local edge = layer(CFrame.new(point + Vector3.new(0, h * 0.42, 0)), Vector3.new(r * 1.5, h * 0.7, r * 1.5), keep)
	local LIFE = NumberRange.new(1.1, 1.4) -- short particle lives: the cloud clears soon after the spell ends

	local groundSmoke = Common.emitter(
		groundL,
		smoke({ -- a low layer creeping along the floor
			Color = Common.seq(MID),
			Size = Common.nseq({ { 0, r * 0.3 }, { 1, r * 0.45 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.35 }, { 0.8, 0.5 }, { 1, 1 } }),
			Speed = NumberRange.new(0.3, 1.2),
			SpreadAngle = Vector2.new(180, 10),
			Lifetime = LIFE,
			Rate = 9,
		})
	)
	local mass = Common.emitter(
		middle,
		smoke({ -- the dark core: the densest part, still a little see-through
			Color = Common.seq(DEEP, MID),
			Size = Common.nseq({ { 0, r * 0.4 }, { 1, r * 0.55 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.15 }, { 0.8, 0.3 }, { 1, 1 } }),
			Speed = NumberRange.new(0.5, 1.5),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, 0.6, 0),
			RotSpeed = NumberRange.new(-25, 25),
			Lifetime = LIFE,
			Rate = 14,
		})
	)
	local outer = Common.emitter(
		edge,
		smoke({ -- the outer body: thinner, lighter cold grey, so the cloud has depth round the dark core
			Color = Common.seq(MID, EDGE),
			Size = Common.nseq({ { 0, r * 0.35 }, { 1, r * 0.5 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.5 }, { 0.8, 0.62 }, { 1, 1 } }),
			Speed = NumberRange.new(0.3, 1),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, 0.8, 0),
			RotSpeed = NumberRange.new(-30, 30),
			Lifetime = LIFE,
			Rate = 12,
		})
	)
	local rolling = Common.emitter(
		top,
		smoke({ -- the top keeps rolling over itself, drifting up a little
			Color = Common.seq(EDGE, MID),
			Size = Common.nseq({ { 0, r * 0.35 }, { 1, r * 0.5 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.4 }, { 0.8, 0.55 }, { 1, 1 } }),
			Speed = NumberRange.new(0.5, 1.5),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, 1.2, 0),
			RotSpeed = NumberRange.new(-45, 45),
			Lifetime = LIFE,
			Rate = 7,
		})
	)
	local rim = Common.emitter(
		edge,
		smoke({ -- a thin, lighter cold-grey skin, so the shape reads against the sky and the dark core
			Texture = Common.Tex.SmokeFlip,
			Color = Common.seq(EDGE),
			LightInfluence = 0.6,
			Size = Common.nseq({ { 0, r * 0.25 }, { 1, r * 0.4 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.6 }, { 0.8, 0.7 }, { 1, 1 } }),
			Speed = NumberRange.new(0.3, 1),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, 0.8, 0),
			RotSpeed = NumberRange.new(-25, 25),
			Lifetime = LIFE,
			Rate = 8,
		})
	)
	rim.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	local coldRim = Common.emitter(edge, { -- the cold rim: thin pale streaks crawling over the cloud's skin
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 3 }, { 1, 2 } }),
		Color = Common.seq(COLD),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0 }, { 0.3, 0.09 }, { 1, 0 } }),
		Transparency = Common.nseq({ { 0, 0.1 }, { 1, 0.7 } }),
		Speed = NumberRange.new(1, 2.5),
		Acceleration = Vector3.new(0, 1.5, 0),
		Lifetime = NumberRange.new(0.5, 0.9),
		Rate = 22,
	})
	coldRim.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	local swirl = Common.emitter(middle, { -- the inner swirl: faint cold crescents turning slowly inside
		Texture = Common.Tex.Swoosh or Common.Tex.Glow,
		Color = Common.seq(COLD, EDGE),
		LightEmission = 0.4,
		LightInfluence = 0,
		Size = Common.nseq({ { 0, r * 0.3 }, { 1, r * 0.55 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.75 }, { 0.7, 0.8 }, { 1, 1 } }),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(80, 140),
		Speed = NumberRange.new(0.2, 0.6),
		Lifetime = NumberRange.new(0.9, 1.2),
		Rate = 5,
	})
	local glints = Common.emitter(middle, { -- faint cold glints flickering deep inside
		Texture = Common.Tex.Spark4,
		Color = Common.seq(COLD),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0 }, { 0.5, 0.5 }, { 1, 0 } }),
		Transparency = Common.nseq({ { 0, 0.3 }, { 1, 0.6 } }),
		Lifetime = NumberRange.new(0.3, 0.6),
		Rate = 5,
	})

	-- one dim cold light wandering inside, as if something moves in there (look budget: 1 light per cast); it
	-- thumps bright as the cloud erupts, then sinks to a low glow
	local wanderers = {}
	for i = 1, 1 do
		local att = Instance.new("Attachment")
		att.Parent = middle
		local l = Common.light(att, COLD, r * 1.2, 2.2)
		Common.tween(l, 0.5, { Brightness = 0.5 })
		table.insert(wanderers, { att = att, light = l, seed = i * 2.17 + math.random() * 3 })
	end
	local t0 = os.clock()
	local nextTendril = 0.3
	local nextTentacle = 0.35
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		if not middle.Parent then
			conn:Disconnect()
			return
		end
		local t = os.clock() - t0
		for _, w in ipairs(wanderers) do
			local s = w.seed
			w.att.Position = Vector3.new(
				math.sin(t * 0.7 + s) * r * 0.45,
				math.sin(t * 0.5 + s * 2) * h * 0.2,
				math.cos(t * 0.6 + s * 1.3) * r * 0.45
			)
			if t > 0.5 and t < life - 0.5 then
				local flicker = 0.35 + 0.25 * math.sin(t * 5 + s) * math.sin(t * 2.3 + s * 3)
				w.light.Brightness = math.max(flicker, 0.08)
			end
		end
		nextTendril -= dt
		if nextTendril <= 0 and t < life - 0.6 then
			nextTendril = 0.45 + math.random() * 0.25
			tendril(point, el, r, h)
		end
		nextTentacle -= dt
		if nextTentacle <= 0 and t < life - 1.5 then
			nextTentacle = 0.5 + math.random() * 0.35
			tentacle(point, el, r, h)
		end
	end)

	-- the end: everything stops 1 s before the spell ends; with the short particle lives the cloud thins from the
	-- top down and is gone about when the spell is (test 2026-12-10: it lingered over 6 s, covering the next spell)
	task.delay(math.max(life - 1.1, 0.5), function()
		rolling.Enabled = false
		glints.Enabled = false
		coldRim.Enabled = false
		swirl.Enabled = false
		for _, w in ipairs(wanderers) do
			Common.tween(w.light, 0.9, { Brightness = 0 })
		end
	end)
	task.delay(math.max(life - 0.9, 0.6), function()
		mass.Enabled = false
		outer.Enabled = false
		rim.Enabled = false
		groundSmoke.Enabled = false
	end)
end

function Shadow.hit(point: Vector3, el)
	local _, att = Common.anchor(CFrame.new(point), 1.5)
	Common.burst(
		att,
		3,
		smoke({
			Color = Common.seq(el.Dark),
			Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
			Transparency = Common.nseq({ { 0, 0.2 }, { 1, 1 } }),
			Speed = NumberRange.new(2, 5),
			SpreadAngle = Vector2.new(180, 180),
			Lifetime = NumberRange.new(0.6, 0.8),
		})
	)
	Common.burst(att, 6, {
		Texture = Common.Tex.Specs,
		Color = Common.seq(COLD),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.18 }, { 1, 0 } }),
		Speed = NumberRange.new(4, 9),
		SpreadAngle = Vector2.new(180, 180),
		Lifetime = NumberRange.new(0.2, 0.35),
	})
end

local function rootOf(v): BasePart?
	if typeof(v) ~= "Instance" then
		return nil
	end
	local m = if v:IsA("Player") then v.Character else v
	if m and m:IsA("Model") then
		return (m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart) :: BasePart?
	elseif m and m:IsA("BasePart") then
		return m
	end
	return nil
end

-- SpellFx "CloudLash" {caster, spell, point, from, victim, windup}: the server picked `victim` in or near the
-- cloud and hits them `windup` seconds from now. A tentacle bursts out at `from`, rears back for the first half
-- of the windup, then whips onto the victim (aiming at where they are each frame), the claw at its tip snapping
-- shut as it lands on the hit; then it pulls back into the cloud over ~0.4 s.
function Shadow.lash(data)
	local el = Common.element(data.spell)
	local windup: number = data.windup or 0.35
	local from: Vector3 = data.from or data.point
	local root = rootOf(data.victim)
	local last: Vector3 = if root then root.Position else data.point
	local function target(): Vector3
		if root and root.Parent then
			last = root.Position
		end
		return last
	end
	local hold, back = 0.1, 0.4
	local total = windup + hold + back
	local rig = newTentacle(el, total + 1)
	breakOut(from, el, 1)
	local function impact(at: Vector3)
		Shadow.hit(at, el)
		local _, att = Common.anchor(CFrame.new(at), 1.5)
		Common.burst(
			att,
			4,
			smoke({ -- dark burst where it lands
				Color = Common.seq(el.Dark),
				Size = Common.nseq({ { 0, 1 }, { 1, 3.5 } }),
				Transparency = Common.nseq({ { 0, 0.05 }, { 1, 1 } }),
				Speed = NumberRange.new(6, 10),
				Drag = 6,
				SpreadAngle = Vector2.new(180, 180),
				Lifetime = NumberRange.new(0.4, 0.6),
			})
		)
		Kit.starFlash(at, COLD, 4.5, 2, { pop = false })
		Kit.sparks(att, 14, { core = Color3.new(1, 1, 1), color = COLD, speed = { 18, 34 }, life = { 0.12, 0.25 } })
		local victimModel = if root then root.Parent else nil
		if victimModel and victimModel:IsA("Model") then
			Kit.hitOverlay(victimModel, COLD) -- the struck body flashes the cold rim colour
		end
		Common.sound("CloudLash", at)
	end
	if not rig then -- no mesh: just the hit when it lands
		task.delay(windup, function()
			impact(target())
		end)
		return
	end
	local claw = Mesh.clone(CLAW, { Color = FLESH, Material = Enum.Material.SmoothPlastic })
	local clawRim = Mesh.clone(CLAW, { Color = COLD, Material = Enum.Material.Neon, Transparency = 0.86 })
	local clawFull = if claw then claw.Size else Vector3.one
	if claw then
		Common.cleanup(claw, total + 0.5)
	end
	if clawRim then
		Common.cleanup(clawRim, total + 0.5)
	end
	local seed = math.random() * 10
	local struck = false
	local snap = 0 -- 0 = talons open, 1 = shut
	local t0 = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		local t = os.clock() - t0
		if t >= total or not rig.body.Parent then
			conn:Disconnect()
			rig.stop()
			if claw then
				claw:Destroy()
			end
			if clawRim then
				clawRim:Destroy()
			end
			return
		end
		local tgt = target()
		local to = tgt - from
		local aim = if to.Magnitude > 0.5 then to.Unit else Vector3.yAxis
		local flat = Vector3.new(aim.X, 0, aim.Z)
		flat = if flat.Magnitude > 0.05 then flat.Unit else Vector3.xAxis
		local reared = (Vector3.yAxis - flat * 0.6).Unit
		local reach = math.clamp(to.Magnitude / rig.full.Y, 0.6, 5)
		local half = windup / 2
		local dir, sx, sy, open
		if t < half then -- bursts up and rears back, trembling
			local e = 1 - (1 - t / half) ^ 3
			dir = Vector3.new(0, 1, 0):Lerp(reared, e).Unit
			sy = 0.15 + 0.95 * e
			sx = 0.5 + 0.7 * e
			open = e
			local tremble = 0.04 * math.sin(t * 45 + seed)
			dir = (dir + flat * tremble).Unit
		elseif t < windup then -- the whip: slow at first, then snapping onto the victim
			local e = ((t - half) / half) ^ 2.2
			dir = reared:Lerp(aim, e).Unit
			sy = 1.1 + (reach - 1.1) * e
			sx = 1.2 - 0.3 * e
			open = 1
		elseif t < windup + hold then -- landed: holds on
			dir, sy, sx, open = aim, reach, 0.9, 1
		else -- pulls back into the cloud
			local e = ((t - windup - hold) / back) ^ 2
			dir = aim:Lerp(Vector3.yAxis, e * 0.6).Unit
			sy = reach * (1 - e)
			sx = 0.9 - 0.6 * e
			open = 1
		end
		if t >= windup and not struck then
			struck = true
			impact(tgt)
		end
		if struck then
			snap = math.min(snap + dt / 0.06, 1)
		end
		-- the hook curls toward the victim and down onto them
		local cf = frame(from, dir, flat - Vector3.yAxis * 0.6)
		rig.set(cf, sx, sy)
		if claw and clawRim then
			local c = 0.85 * math.max(sx, 0.3)
			local spread = (0.55 + 0.75 * open) * (1 - 0.5 * snap)
			local size = Vector3.new(clawFull.X * c * spread, clawFull.Y * c, clawFull.Z * c * spread)
			local tip = from + dir * rig.full.Y * math.max(sy, 0.02)
			local at = frame(tip, dir, flat) * CFrame.new(0, size.Y * 0.35, 0)
			claw.Size = size
			claw.CFrame = at
			clawRim.Size = size * 1.06 + Vector3.new(0.04, 0.04, 0.04)
			clawRim.CFrame = at
		end
	end)
end

return Shadow
