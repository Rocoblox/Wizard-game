-- Meteor Shower look (Fire + Rain, Source "RightHand", pose "MeteorShower"; Phase E 2026-12-10, look rules in
-- Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1). Real burning rocks fall slanted out of a smoking sky.
--
--   charge   a flame catches in the open right palm (Flame.charge) while the arm is drawn back by the hip.
--   release  the arm swings up and hurls the fireball into the sky: a 2-frame star at the palm, a white-hot ball
--            with a fire tail and a white streak climbing out of sight, a thin needle of light behind it.
--   warning  a thin orange ring marks the area (a dark twin outside it). High up on the side the meteors come
--            from, the sky starts burning: rolling soot smoke lit orange from under it. One by one the meteors
--            appear up there as small burning stars, and under each landing spot the ground starts to glow and
--            smoke as the heat comes closer.
--   fall     each meteor (Blender MeteorRock: dark cracked crust, its molten MeteorCore glowing white-orange in the
--            cracks) comes in slanted and speeding up, tumbling, wrapped in fire, a white-hot streak and an orange
--            trail behind it, a long soot smoke trail, sparks shed off it.
--   land     the fire explosion (Kit.impact: star, fire flipbook, sparks, shock ring, embers, smoke), a crater in
--            the ground's own rock, a magma burn with cracks cooling white -> orange -> dark, molten chunks and hot
--            rocks thrown out, the meteor left half-buried in the crater cooling from white to a dark ember, then
--            sinking; a small fire keeps burning; anyone in the blast flashes fire orange.
--   end      the burning sky fades to smoke, the last meteors cool and sink, embers drift up.
-- Landing spots and timing come from the server (server/Forms/Rain.luau), shared plumbing in Fx/SkyRain.luau.

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local Flame = require(script.Parent.Flame)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local SkyRain = require(script.Parent.SkyRain)

local MeteorShower = {}

local HIGH = 50 -- studs above the area where the meteors appear
local SLANT = 26 -- studs sideways they come in from
local SIZE = 2.6 -- studs long, a meteor
local CRUST = Color3.fromRGB(46, 38, 34)

-- ===== charge: the fireball in the palm, then hurled into the sky =====

function MeteorShower.charge(data, windUp: number)
	local h = Flame.charge(data, windUp)
	if not h then
		return nil
	end
	local el = Common.element(data.spell)
	local inner = h.stop
	function h.stop(cancelled: boolean)
		inner(cancelled)
		if cancelled then
			return
		end
		local char: Model? = data.caster
		local p = char and Common.castPoint(char, data.spell)
		if not p then
			return
		end
		SkyRain.skyCall(char, data.spell, el, el.Primary, { height = 40, width = 0.2, time = 0.35 })
		-- the fireball itself climbing away
		local ball = Common.part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.9, CFrame = CFrame.new(p) })
		ball.Color = el.Core
		ball.Material = Enum.Material.Neon
		local att = Instance.new("Attachment")
		att.Parent = ball
		Common.emitter(
			att,
			Flame.fire({
				Rate = 60,
				Size = Common.nseq({ { 0, 1.8 }, { 1, 0.6 } }),
				Lifetime = NumberRange.new(0.15, 0.22),
				Speed = NumberRange.new(0.5, 1),
				LightEmission = 0.4,
			})
		)
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0.3, 0, 0)
		a0.Parent = ball
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(-0.3, 0, 0)
		a1.Parent = ball
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.FaceCamera = true
		tr.LightEmission = 1
		tr.Lifetime = 0.18
		tr.Color = Common.seq(el.Core, el.Primary)
		tr.Transparency = Common.nseq({ { 0, 0 }, { 1, 1 } })
		tr.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0 } })
		tr.Parent = ball
		Common.tween(
			ball,
			0.45,
			{ CFrame = CFrame.new(p + Vector3.new(0, 45, 0)) },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
		Common.cleanup(ball, 0.6)
	end
	return h
end

-- ===== helpers =====

-- molten chunks thrown out of the blast, cooling from yellow-hot to a dark red-brown as they fly (as Fireball)
local function chunks(point: Vector3, normal: Vector3, el, n: number)
	if not Mesh.has("EmberChunk") then
		return
	end
	for _ = 1, n do
		local out = (normal + Vector3.new(math.random() - 0.5, math.random() * 0.4, math.random() - 0.5) * 1.8).Unit
		Mesh.play("EmberChunk", {
			cf = CFrame.new(point + normal * 0.5) * Mesh.randomTurn(),
			scale = 0.35 + math.random() * 0.45,
			vel = out * (20 + math.random() * 20),
			gravity = 90,
			drag = 0.6,
			spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 16,
			time = 0.8 + math.random() * 0.5,
			hold = 0.75,
			color = el.Secondary,
			colorTo = el.Primary:Lerp(el.Dark, 0.65),
			alpha = { 0, 1 },
		})
	end
end

-- the meteor: the dark crust with its molten core inside (same box), or a plain lumpy ball without the kit
local function newMeteor(el, s: number): (BasePart, BasePart?)
	local rock = Mesh.clone("MeteorRock", { Material = Enum.Material.Basalt, Color = CRUST })
	if rock then
		rock.Size *= s / math.max(rock.Size.Y, 0.01)
	else
		rock = Common.part({ Shape = Enum.PartType.Ball, Size = Vector3.one * s * 0.8, Color = CRUST }) :: any
		rock.Material = Enum.Material.Basalt
	end
	local core = Mesh.clone("MeteorCore", { Material = Enum.Material.Neon, Color = el.Core })
	if core then
		core.Size = rock.Size * 0.94
	end
	return rock :: BasePart, core
end

-- ===== the cast =====

function MeteorShower.cast(data)
	local R = SkyRain.begin(data)
	local el = R.el
	Common.sound("RainWarn", R.point)
	local edge = SkyRain.edge(R, el.Primary)

	-- where the meteors come from: high up, over the caster's side of the area (slanted entry)
	local from = R.point - (if R.caster then R.caster:GetPivot().Position else R.point - Vector3.zAxis)
	from = Vector3.new(from.X, 0, from.Z)
	local back = if from.Magnitude > 1e-3 then -from.Unit else Vector3.zAxis
	local skyAt = R.base + back * SLANT + Vector3.new(0, HIGH, 0)

	-- the burning sky: soot smoke lit orange from under it, a hot glow under the smoke
	local smoke, deckBox = SkyRain.deck(
		R,
		HIGH,
		Flame.smoke(el.Dark, {
			Color = Common.seq(el.Dark, Flame.SMOKE_GREY),
			Rate = if R.lod >= 0.5 then 9 else 4,
			Size = Common.nseq({ { 0, R.r * 0.9 }, { 1, R.r * 1.5 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.35 }, { 0.75, 0.45 }, { 1, 1 } }),
			Speed = NumberRange.new(0.5, 1.5),
			RotSpeed = NumberRange.new(-15, 15),
			Lifetime = NumberRange.new(1.6, 2.1),
			ZOffset = -2,
		}),
		1.4
	)
	deckBox.CFrame = CFrame.new(skyAt)
	local glow = Common.emitter(deckBox, {
		Shape = Enum.ParticleEmitterShape.Box,
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		Color = Common.seq(el.Secondary, el.Primary),
		LightEmission = 1,
		Size = NumberSequence.new(R.r * 1.6),
		Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.7 }, { 1, 1 } }),
		Speed = NumberRange.new(0.01),
		Lifetime = NumberRange.new(0.5, 0.7),
		Rate = 6,
	})

	-- per meteor: a burning star in the sky, a glowing patch under its landing spot
	local meteors = {}
	local lit = false
	SkyRain.run(R, {
		formShare = 0.6,
		form = function(i: number, at: Vector3)
			local start = skyAt
				+ Vector3.new((math.random() - 0.5) * R.r, (math.random() - 0.5) * 4, (math.random() - 0.5) * R.r)
			local m = { start = start }
			meteors[i] = m
			Kit.starFlash(start, el.Primary, 3, 2, { pop = false, streak = false })
			-- the star: a hot point that keeps glowing until the meteor falls from it
			local _, satt = Common.anchor(CFrame.new(start), R.warning + 1)
			m.star = Common.emitter(satt, {
				Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
				Color = Common.seq(el.Core, el.Secondary),
				LightEmission = 1,
				Size = NumberSequence.new(3),
				Transparency = Common.nseq({ { 0, 0.2 }, { 1, 1 } }),
				Speed = NumberRange.new(0.01),
				Lifetime = NumberRange.new(0.12, 0.16),
				Rate = 25,
				LockedToPart = true,
			})
			-- the ground answers: a glow and a heat haze where it will hit
			local g = SkyRain.ground(at, 6)
			local disc = Common.part({
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.05, R.spell.DropRadius * 1.6, R.spell.DropRadius * 1.6),
				CFrame = CFrame.lookAt(g.position + g.normal * 0.06, g.position + g.normal * 2)
					* CFrame.Angles(0, math.rad(90), 0),
				Color = el.Primary,
				Transparency = 0.95,
			})
			disc.Material = Enum.Material.Neon
			m.disc = disc
			local untilHit = R.warning + (i - 1) * R.gap + R.fall - (i - 1) / #R.drops * R.warning * 0.6
			Common.tween(
				disc,
				math.max(untilHit, 0.1),
				{ Transparency = 0.55 },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
			Common.cleanup(disc, untilHit + 0.2)
			if R.lod >= 0.5 then
				local _, hatt = Common.anchor(CFrame.lookAt(g.position, g.position + g.normal), untilHit + 0.2)
				local haze = Common.emitter(
					hatt,
					Flame.smoke(Flame.SMOKE_GREY, {
						EmissionDirection = Enum.NormalId.Front,
						Rate = 5,
						Size = Common.nseq({ { 0, 0.8 }, { 1, 2.4 } }),
						Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.7 }, { 1, 1 } }),
						Speed = NumberRange.new(1, 2),
						Lifetime = NumberRange.new(0.8, 1.1),
					})
				)
				task.delay(math.max(untilHit - 0.1, 0), function()
					haze.Enabled = false
				end)
			end
		end,
		fall = function(i: number, at: Vector3)
			local m = meteors[i] or { start = skyAt }
			meteors[i] = m
			if m.star then
				m.star.Enabled = false
			end
			local rock, core = newMeteor(el, SIZE * (0.85 + math.random() * 0.3))
			m.rock, m.core = rock, core
			local att = Instance.new("Attachment")
			att.Parent = rock
			-- fire wrapped round it, streaming back (rock's +Y points back up the path)
			Common.emitter(
				att,
				Flame.fire({
					Color = Common.seq(el.Secondary, el.Primary),
					EmissionDirection = Enum.NormalId.Top,
					Rate = 90 * math.max(R.lod, 0.5),
					Speed = NumberRange.new(4, 8),
					Size = Common.nseq({ { 0, 2.6 }, { 0.5, 1.8 }, { 1, 0.4 } }),
					Transparency = Common.nseq({ { 0, 0 }, { 0.6, 0.25 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.18, 0.26),
					LightEmission = 0.4,
				})
			)
			if R.lod >= 0.5 then
				Common.emitter(
					att,
					Flame.smoke(el.Dark, {
						Color = Common.seq(el.Dark, Flame.SMOKE_GREY),
						EmissionDirection = Enum.NormalId.Top,
						Rate = 30,
						Speed = NumberRange.new(1, 3),
						Size = Common.nseq({ { 0, 1.5 }, { 1, 4.5 } }),
						Transparency = Common.nseq({ { 0, 0.85 }, { 0.15, 0.35 }, { 1, 1 } }),
						Lifetime = NumberRange.new(0.9, 1.3),
						ZOffset = -1.5,
					})
				)
			end
			Common.emitter(att, Flame.streaks(el, { Rate = 35 * R.lod, SpreadAngle = Vector2.new(60, 60) }))
			local function trail(width: number, life: number, color: ColorSequence, alpha: NumberSequence)
				local t0 = Instance.new("Attachment")
				t0.Position = Vector3.new(width / 2, 0, 0)
				t0.Parent = rock
				local t1 = Instance.new("Attachment")
				t1.Position = Vector3.new(-width / 2, 0, 0)
				t1.Parent = rock
				local tr = Instance.new("Trail")
				tr.Attachment0, tr.Attachment1 = t0, t1
				tr.FaceCamera = true
				tr.LightEmission = 1
				tr.Brightness = 2
				tr.Lifetime = life
				tr.Color = color
				tr.Transparency = alpha
				tr.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0 } })
				tr.Parent = rock
			end
			trail(0.7, 0.12, Common.seq(el.Core, el.Secondary), Common.nseq({ { 0, 0 }, { 1, 1 } }))
			trail(2.2, 0.22, Common.seq(el.Secondary, el.Primary), Common.nseq({ { 0, 0.45 }, { 1, 1 } }))
			Kit.starFlash(m.start, el.Primary, 4, 2, { pop = false })
			-- the nose stops a little inside the ground: it ends half-buried in its crater
			local g = SkyRain.ground(at, 6)
			local stop = g.position + g.normal * (rock.Size.Y * 0.2)
			SkyRain.slide(rock, m.start, stop, R.fall, (math.random() - 0.5) * 6, function()
				if core and core.Parent then
					core.CFrame = rock.CFrame
				end
			end)
		end,
		land = function(i: number, at: Vector3, g)
			local m = meteors[i] or {}
			local db = SkyRain.dropBudget(R, at)
			local gp, gn = g.position, g.normal
			if m.disc then
				m.disc:Destroy()
			end
			if not lit then
				lit = true
				Kit.floorLight(R.base, el.Light, 18, 2.2, R.rainTime + 0.4, { budget = R.budget })
			end
			Kit.impact(gp, {
				el = el,
				normal = gn,
				size = 1.05,
				light = false,
				sparks = 26,
				embers = 12,
				mark = "magma",
				markOpts = { coolTime = 2.6 },
				budget = db,
				sound = "OrbImpact",
				shake = if R.mine then 0.3 else 0.18,
			})
			Mesh.rock("Crater", {
				cf = Mesh.up(gp + gn * 0.05, gn),
				scale = Vector3.new(1.7, 1, 1.7),
				time = 3.2,
				hold = 0.85,
			}, g)
			task.delay(0.06, function()
				chunks(gp, gn, el, if db.lod >= 1 then 6 elseif db.lod >= 0.5 then 4 else 2)
				Earth.debris(gp, gn, 3, { look = g, size = { 0.4, 0.9 }, up = { 18, 30 }, budget = db })
			end)
			-- the meteor stays half-buried, its crust cooling dark, then sinks
			local rock: BasePart? = m.rock
			if rock and rock.Parent then
				for _, c in ipairs(rock:GetDescendants()) do
					if c:IsA("ParticleEmitter") or c:IsA("Trail") then
						c.Enabled = false
					end
				end
				if m.core and m.core.Parent then
					Earth.cool({ m.core }, el, { follow = rock, inset = 0.94, time = 2.2, hold = 0.15 })
				end
				Earth.sink(rock, 2.6, 0.7)
			end
			-- the struck flash fire orange (look only; the server decides the hit)
			for _, v in ipairs(SkyRain.struck(R, at)) do
				Flame.overlay(v, el)
			end
			-- +200 ms: the smoke column; +150 ms: a small fire keeps burning in the crater
			task.delay(0.2, function()
				Kit.flipBurst(
					gp + gn * 2,
					"SmokeRoll",
					5,
					Flame.smoke(el.Dark, {
						Color = Common.seq(el.Dark, Flame.SMOKE_GREY),
						EmissionDirection = Enum.NormalId.Top,
						SpreadAngle = Vector2.new(25, 25),
						Speed = NumberRange.new(4, 9),
						Drag = 1.2,
						Acceleration = Vector3.new(0, 4, 0),
						Size = Common.nseq({ { 0, 2.5 }, { 1, 7 } }),
						Transparency = Common.nseq({ { 0, 0.7 }, { 0.25, 0.3 }, { 0.6, 0.45 }, { 1, 1 } }),
						Lifetime = NumberRange.new(1.2, 1.7),
						ZOffset = -1.5,
					}),
					{ budget = db }
				)
			end)
			task.delay(0.15, function()
				local pad = Common.part({
					Size = Vector3.new(2.5, 2.5, 0.2),
					CFrame = CFrame.lookAt(gp + gn * 0.3, gp + gn * 2),
					Transparency = 1,
				})
				Common.cleanup(pad, 2.4)
				local n = db:take("particles", 5)
				if n > 0 and db:take("emitters", 1) > 0 then
					Common.burst(
						pad,
						n,
						Flame.fire({
							EmissionDirection = Enum.NormalId.Front,
							SpreadAngle = Vector2.new(10, 10),
							Speed = NumberRange.new(1, 3),
							Acceleration = Vector3.new(0, 3, 0),
							Size = Common.nseq({ { 0, 1.1 }, { 0.5, 1.6 }, { 1, 0.3 } }),
							Transparency = Common.nseq({ { 0, 0.1 }, { 0.7, 0.35 }, { 1, 1 } }),
							Lifetime = NumberRange.new(0.9, 1.4),
						})
					)
				end
			end)
		end,
		finish = function()
			edge.stop()
			smoke.Enabled = false
			glow.Enabled = false
			Kit.flipBurst(
				R.base + R.up * 0.5,
				"EmberSpecks",
				16,
				Flame.embers(el, {
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(60, 60),
					Speed = NumberRange.new(2, 6),
					Acceleration = Vector3.new(0, 3, 0),
					Lifetime = NumberRange.new(1, 1.6),
				}),
				{ budget = R.budget }
			)
		end,
	})
	-- safety: nothing outlives the cast by long
	task.delay(R.total + 5, function()
		for _, m in pairs(meteors) do
			if m.rock and m.rock.Parent then
				m.rock:Destroy()
			end
			if m.core and m.core.Parent then
				m.core:Destroy()
			end
		end
	end)
end

return MeteorShower
