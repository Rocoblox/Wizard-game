-- Rockfall look (Earth + Rain, Source "RightFist", pose "Rockfall"; Phase E 2026-12-10, look rules in
-- Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1, Earth's colour language in Fx/Earth.luau: heavy real rock in
-- the ground's own colour, molten gold in its cracks as the bright core, pale self-lit dust).
--
--   charge   molten gold gathers in the raised fist (Earth.handCharge), stone chips torn off the floor fly onto it.
--   release  the fist is hammered down; a gold needle shoots into the sky and the sky answers.
--   warning  a thin gold ring marks the area (dark twin outside it). Over it, a broken shelf of rock tears into the
--            sky (Blender Overhang: carved blocks with molten seams glowing gold, rock teeth hanging under it) under
--            a 2-frame star and a burst of dust; it trembles, dust and pebbles trickling off its underside. On the
--            ground the shadow of every rock about to fall grows darker under its landing spot.
--   fall     a real boulder (Blender Boulder / BoulderChunk) breaks off the overhang in a puff of dust and tumbles
--            down, speeding up, dust streaming off it.
--   land     the crash (Kit.impact: star, dust flipbook, sparks, shock ring, embers): a gouge with cracks cooling
--            white -> gold -> dark, molten cracks racing out, chunks of the floor thrown up that bounce and settle,
--            dust rolling out low; the boulder itself bounces once, rolls to a stop, lies there and sinks. Anyone
--            close flashes earth gold.
--   end      the overhang crumbles: it goes to pieces in a cloud of dust, a few last stones raining off it.
-- Landing spots and timing come from the server (server/Forms/Rain.luau), shared plumbing in Fx/SkyRain.luau.

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local SkyRain = require(script.Parent.SkyRain)

local Rockfall = {}

local HIGH = 24 -- studs above the area where the overhang hangs
local ROCKS = { "Boulder", "BoulderChunk1", "BoulderChunk2", "BoulderChunk3" }

-- ===== charge =====

function Rockfall.charge(data, windUp: number)
	local h = Earth.handCharge(data, windUp)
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
		SkyRain.skyCall(data.caster, data.spell, el, el.Secondary, { height = HIGH + 4, width = 0.22 })
	end
	return h
end

-- ===== helpers =====

local function randomUnit(): Vector3
	local v = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
	return if v.Magnitude > 1e-3 then v.Unit else Vector3.yAxis
end

-- ===== the cast =====

function Rockfall.cast(data)
	local R = SkyRain.begin(data)
	local el = R.el
	Common.sound("PillarWarn", R.point)
	local edge = SkyRain.edge(R, el.Primary)
	local mat, col = Earth.rockLook(R.look)
	local skyY = R.base.Y + HIGH

	-- the overhang torn into the sky, its seams molten
	local shelfAt = CFrame.new(R.base.X, skyY, R.base.Z) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
	local shelf = Mesh.clone("Overhang", { Material = mat, Color = col, CFrame = shelfAt })
	local core = Mesh.clone("OverhangCore", { Material = Enum.Material.Neon, Color = el.Core, CFrame = shelfAt })
	local underY = skyY
	if shelf then
		shelf.Size *= (R.r * 2.3) / shelf.Size.X
		shelf.CastShadow = true
		underY = skyY - shelf.Size.Y * 0.35
		if core then
			core.Size = shelf.Size * 0.94
			Earth.cool({ core }, el, { follow = shelf, inset = 0.94, time = R.total + 1.5, hold = 0.25 })
		end
	elseif core then
		core:Destroy()
	end
	Kit.starFlash(Vector3.new(R.base.X, skyY, R.base.Z), el.Secondary, 10, 2)
	Kit.flipBurst(
		Vector3.new(R.base.X, skyY, R.base.Z),
		"DustBurst",
		6,
		Earth.dustProps({
			SpreadAngle = Vector2.new(180, 180),
			Speed = NumberRange.new(6, 12),
			Drag = 3,
			Size = Common.nseq({ { 0, 4 }, { 1, 9 } }),
			Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.8, 1.2),
		}),
		{ budget = R.budget }
	)
	Common.sound("PillarRise", Vector3.new(R.base.X, skyY, R.base.Z))
	-- dust and pebbles trickling off its underside
	local trickle, trickleBox = SkyRain.deck(
		R,
		HIGH - 1.5,
		Earth.dustProps({
			EmissionDirection = Enum.NormalId.Bottom,
			Rate = if R.lod >= 0.5 then 10 else 4,
			Speed = NumberRange.new(2, 4),
			Acceleration = Vector3.new(0, -14, 0),
			Size = Common.nseq({ { 0, 0.8 }, { 1, 2.5 } }),
			Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
			Lifetime = NumberRange.new(1, 1.4),
		}),
		1.6
	)
	local pebbles = Common.emitter(trickleBox, {
		Shape = Enum.ParticleEmitterShape.Box,
		Texture = Common.Tex.Rocks or Common.Tex.Specs,
		Color = ColorSequence.new(col),
		LightInfluence = 1,
		EmissionDirection = Enum.NormalId.Bottom,
		Size = Common.nseq({ { 0, 0.35 }, { 1, 0.25 } }),
		Speed = NumberRange.new(1, 3),
		Acceleration = Vector3.new(0, -60, 0),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-200, 200),
		Lifetime = NumberRange.new(0.9, 1.1),
		Rate = 14 * R.lod,
	})
	-- it trembles while it waits
	local holding = true
	Kit.every(function()
		if not holding or not (shelf and shelf.Parent) then
			return false
		end
		shelf.CFrame = shelfAt + randomUnit() * 0.08
		return true
	end)

	local rocks = {}
	local lit = false
	SkyRain.run(R, {
		formShare = 0.5,
		form = function(i: number, at: Vector3)
			-- the rock's shadow, darker and wider as it comes
			local g = SkyRain.ground(at, 6)
			local d = R.spell.DropRadius * 1.5
			local shadow = Common.part({
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.05, d * 0.5, d * 0.5),
				CFrame = CFrame.lookAt(g.position + g.normal * 0.05, g.position + g.normal * 2)
					* CFrame.Angles(0, math.rad(90), 0),
				Color = Color3.new(0, 0, 0),
				Transparency = 0.92,
			})
			shadow.Material = Enum.Material.SmoothPlastic
			local untilHit = R.warning + (i - 1) * R.gap + R.fall - (i - 1) / #R.drops * R.warning * 0.5
			Common.tween(
				shadow,
				math.max(untilHit, 0.1),
				{ Transparency = 0.45, Size = Vector3.new(0.05, d, d) },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
			Common.cleanup(shadow, untilHit + 0.05)
		end,
		fall = function(i: number, at: Vector3)
			local name = ROCKS[math.random(1, #ROCKS)]
			local size = 2.3 + math.random() * 0.9
			local rock =
				Mesh.clone(name, { Material = mat, Color = col:Lerp(Color3.new(0, 0, 0), math.random() * 0.2) })
			if not rock then
				rock = Common.part({ Size = Vector3.one * size, Material = mat, Color = col }) :: any
			else
				rock.Size *= size / math.max(rock.Size.X, rock.Size.Y, rock.Size.Z)
			end
			local part = rock :: BasePart
			part.CastShadow = true
			rocks[i] = part
			local g = SkyRain.ground(at, 6)
			local from = Vector3.new(at.X, underY, at.Z)
			local to = g.position + g.normal * size * 0.4
			local rot = Mesh.randomTurn()
			local spin = randomUnit() * (3 + math.random() * 4)
			part.CFrame = CFrame.new(from) * rot
			-- it breaks off the overhang in a puff of dust
			Kit.flipBurst(
				from,
				"DustBurst",
				2,
				Earth.dustProps({
					SpreadAngle = Vector2.new(180, 180),
					Speed = NumberRange.new(3, 6),
					Size = Common.nseq({ { 0, 2 }, { 1, 4.5 } }),
					Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.6, 0.9),
				})
			)
			local att = Instance.new("Attachment")
			att.Parent = part
			local trail = Common.emitter(
				att,
				Earth.dustProps({
					Rate = 30 * R.lod,
					Speed = NumberRange.new(0.5, 1.5),
					SpreadAngle = Vector2.new(180, 180),
					Size = Common.nseq({ { 0, 1.2 }, { 1, 2.8 } }),
					Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.4, 0.6),
				})
			)
			Kit.every(function(dt, t)
				if not part.Parent then
					return false
				end
				local k = math.clamp(t / math.max(R.fall, 1e-3), 0, 1)
				rot = rot * CFrame.Angles(spin.X * dt, spin.Y * dt, spin.Z * dt)
				part.CFrame = CFrame.new(from:Lerp(to, k * k)) * rot
				if k >= 1 then
					trail.Enabled = false
					return false
				end
				return true
			end)
		end,
		land = function(i: number, at: Vector3, g)
			local db = SkyRain.dropBudget(R, at)
			local gp, gn = g.position, g.normal
			if not lit then
				lit = true
				Kit.floorLight(R.base, el.Light, 16, 1.8, R.rainTime + 0.4, { budget = R.budget })
			end
			local a = math.random() * math.pi * 2
			local dir = Vector3.new(math.cos(a), 0, math.sin(a))
			Kit.impact(gp, {
				el = el,
				normal = gn,
				size = 1.0,
				light = false,
				sparks = 18,
				embers = 10,
				mark = "gouge",
				dir = dir,
				markOpts = { coolTime = 2.2 },
				budget = db,
				sound = "SlamImpact",
				shake = if R.mine then 0.4 else 0.22,
			})
			Earth.cracksOut(gp, 4.5, if db.lod >= 0.5 then 4 else 2, el, 0.18, { budget = db })
			task.delay(0.04, function()
				Earth.debris(gp, gn, 5, { look = g, size = { 0.5, 1.1 }, dust = true, budget = db })
				Earth.dustRoll(gp, gn, 6, { jets = if db.lod >= 0.5 then 9 else 4, budget = db })
			end)
			for _, v in ipairs(SkyRain.struck(R, at)) do
				Kit.hitOverlay(v, el.Primary)
			end
			-- the boulder bounces once, rolls to a stop, lies there and sinks
			local rock = rocks[i]
			if rock and rock.Parent then
				Earth.drop(rock, dir * (6 + math.random() * 6) + gn * (12 + math.random() * 6), {
					bounce = 0.3,
					rest = 1.1 + math.random() * 0.5,
					sink = 0.7,
					spin = randomUnit() * 4,
				})
			end
		end,
		finish = function()
			edge.stop()
			holding = false
			trickle.Enabled = false
			pebbles.Enabled = false
			if shelf and shelf.Parent then
				local c = shelf.Position
				Kit.flipBurst(
					c,
					"DustBurst",
					8,
					Earth.dustProps({
						SpreadAngle = Vector2.new(180, 180),
						Speed = NumberRange.new(5, 10),
						Drag = 2.5,
						Acceleration = Vector3.new(0, -4, 0),
						Size = Common.nseq({ { 0, 5 }, { 1, 11 } }),
						Transparency = Common.nseq({ { 0, 0.3 }, { 1, 1 } }),
						Lifetime = NumberRange.new(1, 1.4),
					}),
					{ budget = R.budget }
				)
				Earth.debris(c, Vector3.yAxis, 5, {
					look = R.look,
					chunks = true,
					size = { 0.8, 1.6 },
					up = { 0, 6 },
					speed = { 4, 10 },
					rest = 0.8,
					budget = R.budget,
				})
				Kit.removeInOrder({ shelf }, 0, "stone", { el = el, budget = R.budget, delay = 0.05 })
			end
		end,
	})
	-- safety
	task.delay(R.total + 5, function()
		holding = false
		if shelf and shelf.Parent then
			shelf:Destroy()
		end
		for _, r in pairs(rocks) do
			if r.Parent then
				r:Destroy()
			end
		end
	end)
end

return Rockfall
