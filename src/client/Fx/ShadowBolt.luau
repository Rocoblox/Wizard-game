-- Shadow Bolt look (Shadow + Bolt, Source "RightHand", Phase E 2026-12-10; look rules in
-- Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1, Shadow's palette in Fx/Void.luau). A dart of darkness flicked
-- backhand out of the palm: not a ball of fire or a glowing orb, a thin hard sliver of void that drags a long
-- ribbon of navy smoke behind it.
--
-- In plain words, phase by phase:
--   charge   darkness gathers in the open right palm (pose "ShadowBolt": the hand drawn back across the body): a
--            small void knot with a thin cold rim, navy smoke and cold streaks sucked into it, a cold glint at 75 %.
--   release  a cold 2-frame star, a thin cold crescent cut by the backhand flick, a puff of dark smoke at the hand.
--   flight   a dark, stretched sliver (near-black core, thin cold see-through rim) spinning on its long axis, a thin
--            cold-white streak right behind it inside a wider fading violet-navy ribbon, navy smoke peeling off and
--            drifting, a few cold specks.
--   impact   a cold 2-frame star, the darkness bursting out (see-through at the edges), cold streak sparks, a faint
--            violet glow, splinters of void (Blender "VoidShard") thrown out, a thin cold ring, a dark stain on the
--            ground that drains away; the struck body flashes the cold rim colour.
--
-- Interface: Fx/Bolt.luau's look (muzzle / make / step / stop / impact / late) and ShadowBolt.charge for Fx/Charge.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Void = require(script.Parent.Void)

local ShadowBolt = {}

local COLD = Void.COLD

-- ===== charge =====

function ShadowBolt.charge(data, windUp: number)
	local char: Model = data.caster
	local p0 = Void.palm(char, 0.1, data.spell)
	if not p0 then
		return nil
	end
	local lod = Kit.budget.lod(p0, Kit.isMine(char))
	local knot = Void.knot(p0, 0.2, { lod = lod, violet = 0.6 })
	Kit.starFlash(p0, COLD, 1.2, 2, { pop = false, streak = false })
	local done = false
	local glinted = false
	Kit.every(function(_dt, t)
		if done then
			return false
		end
		if not char.Parent or t > windUp + 2 then
			knot:stop(false)
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local r = 0.1 + 0.28 * (1 - (1 - k) ^ 2)
		local p = Void.palm(char, r, data.spell)
		if p then
			-- the knot is drawn long, like the dart it becomes
			knot:set(p, r * 2 * (1 + math.sin(t * 25) * 0.05))
		end
		if not glinted and k >= 0.75 then
			glinted = true
			Kit.starFlash(knot.part.Position, COLD, 2.2, 2, { pop = false })
		end
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			done = true
			knot:stop(cancelled)
		end,
	}
end

-- ===== release =====

function ShadowBolt.muzzle(origin: Vector3, dir: Vector3, _el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	Kit.starFlash(origin, COLD, 3.2, 2)
	-- the backhand flick cuts a thin cold crescent across the line of flight
	Kit.slash(CFrame.lookAt(origin, origin + dir) * CFrame.Angles(0, 0, math.rad(-35)), {
		color = Void.LILAC,
		core = COLD,
		dark = Void.DEEP,
		size = 3.4,
		time = 0.16,
		sweep = -0.9,
	})
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.5)
	Common.burst(
		att,
		Kit.budget.count(3, lod),
		Void.smoke({
			Color = Common.seq(Void.MID, Void.EDGE),
			Size = Common.nseq({ { 0, 0.6 }, { 1, 2.2 } }),
			Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
			Speed = NumberRange.new(1, 3),
			Lifetime = NumberRange.new(0.5, 0.7),
		})
	)
	Kit.sparks(
		origin,
		10,
		{ color = COLD, dir = dir, spread = 18, speed = { 40, 70 }, life = { 0.08, 0.18 }, lod = lod }
	)
	Common.sound("BoltCast", origin)
end

-- ===== flight =====

function ShadowBolt.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local cf = CFrame.lookAt(origin, origin + dir)
	local core = Common.part({ -- the dart: a near-black sliver, long along the flight
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(0.55, 0.55, 2.6),
		CFrame = cf,
		Color = Color3.fromRGB(8, 8, 14),
		Material = Enum.Material.SmoothPlastic,
	})
	Common.part({ -- its thin cold rim
		Name = "Rim",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(0.72, 0.72, 2.9),
		CFrame = cf,
		Color = COLD,
		Transparency = 0.72,
		Parent = core,
	})
	local att = Instance.new("Attachment")
	att.Parent = core
	local back = Instance.new("Attachment")
	back.Position = Vector3.new(0, 0, 1.2)
	back.Parent = core
	-- the faint violet glow round the dart (colour at the edge only)
	Common.emitter(att, {
		Texture = Common.Tex.Glow,
		LockedToPart = true,
		Color = Common.seq(el.Primary),
		Size = NumberSequence.new(2.6),
		Transparency = Common.nseq({ { 0, 0.6 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.1, 0.14),
		Rate = 24,
	})
	-- navy smoke peeling off behind it and drifting (see-through, it never becomes a black wall)
	Common.emitter(
		back,
		Void.smoke({
			Color = Common.seq(Void.DEEP, Void.MID, Void.EDGE),
			Rate = 60 * math.max(lod, 0.4),
			Size = Common.nseq({ { 0, 0.9 }, { 1, 2.8 } }),
			Transparency = Common.nseq({ { 0, 0.3 }, { 0.4, 0.55 }, { 1, 1 } }),
			Speed = NumberRange.new(0.5, 2),
			SpreadAngle = Vector2.new(180, 180),
			Drag = 2,
			RotSpeed = NumberRange.new(-50, 50),
			Lifetime = NumberRange.new(0.5, 0.8),
		})
	)
	if lod > 0.3 then
		Common.emitter(back, Void.specks({ Rate = 22, Speed = NumberRange.new(1, 3) }))
	end
	-- a thin cold-white streak behind it, inside a wider fading violet-navy ribbon
	local function trail(width: number, life: number, color: ColorSequence, transparency: NumberSequence, emit: number)
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, width / 2, 0.8)
		a0.Parent = core
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -width / 2, 0.8)
		a1.Parent = core
		local t = Instance.new("Trail")
		t.Attachment0 = a0
		t.Attachment1 = a1
		t.Lifetime = life
		t.FaceCamera = true
		t.LightEmission = emit
		t.LightInfluence = 0
		t.Color = color
		t.Transparency = transparency
		t.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.1 } })
		t.Parent = core
	end
	trail(1.6, 0.3, Common.seq(Void.MID, Void.DEEP), Common.nseq({ { 0, 0.35 }, { 1, 1 } }), 0)
	trail(1.0, 0.16, Common.seq(el.Secondary, el.Primary), Common.nseq({ { 0, 0.55 }, { 1, 1 } }), 1)
	trail(0.22, 0.09, Common.seq(COLD), Common.nseq({ { 0, 0 }, { 1, 1 } }), 1)
	return core
end

function ShadowBolt.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	local cf = CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, 0, os.clock() * 16) -- spins on its long axis
	entry.core.CFrame = cf
	local rim = entry.core:FindFirstChild("Rim") :: BasePart?
	if rim then
		rim.CFrame = cf
	end
end

function ShadowBolt.stop(entry, _data)
	local core = entry.core
	core.Transparency = 1
	for _, c in ipairs(core:GetDescendants()) do
		if c:IsA("BasePart") then
			c.Transparency = 1
		elseif c:IsA("ParticleEmitter") and c.LockedToPart then
			c:Clear()
		elseif c:IsA("Trail") then
			c.Enabled = false
		end
	end
	Common.cleanup(core, 1)
end

-- ===== impact =====

function ShadowBolt.late(entry, data)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		Void.overlay(data.victim)
	end
end

function ShadowBolt.impact(data, _el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local mine = Kit.isMine(data.caster, data.victim)
	local budget = Kit.budget.new(point, mine)
	if data.fizzle then -- spent: the dart frays apart into smoke
		Kit.starFlash(point, COLD, 2, 2, { pop = false })
		Common.burst(
			select(2, Common.anchor(CFrame.new(point), 2)),
			Kit.budget.count(4, budget.lod),
			Void.smoke({
				Color = Common.seq(Void.MID, Void.EDGE),
				Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
				Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
				Speed = NumberRange.new(1, 4),
				SpreadAngle = Vector2.new(180, 180),
				Lifetime = NumberRange.new(0.6, 0.9),
			})
		)
		return
	end
	if entry then
		entry.overlaid = data.victim ~= nil
	end
	Void.burst(point + normal * 0.8, {
		size = 1,
		normal = normal,
		dir = normal,
		victim = data.victim,
		budget = budget,
		sound = "BoltImpact",
	})
	Kit.floorLight(point, Void.VIOLET, 10, 1.2, 0.35, { budget = budget })
	Common.shake(0.15, 0.15, point, 25)
	-- +60 ms: a thin cold ring snaps over the surface, splinters of void fly
	task.delay(0.06, function()
		Mesh.play("RingThin", {
			cf = Mesh.up(point + normal * 0.15, normal),
			scale = Vector3.new(1, 3, 1),
			grow = Vector3.new(4.2, 0.15, 4.2),
			time = 0.26,
			hold = 0.1,
			color = COLD,
			alpha = { 0.1, 1 },
		})
		Void.shards(point, normal, if budget.lod >= 1 then 4 elseif budget.lod >= 0.5 then 3 else 1, {
			scale = 0.28,
			speed = { 16, 30 },
		})
	end)
	-- the ground keeps a dark stain where it struck (or under the body it hit)
	if normal.Y > 0.6 and not data.victim then
		Void.stain(point, normal, 4.5, 2.4)
	else
		Void.stain(point - Vector3.yAxis * 2, Vector3.yAxis, 3.5, 2)
	end
	-- +200 ms: a wisp of darkness rises off the spot (drawn behind)
	task.delay(0.2, function()
		local n = budget:take("particles", 4)
		if n > 0 and budget:take("emitters", 1) > 0 then
			local _, att = Common.anchor(CFrame.lookAt(point, point + Vector3.yAxis), 2.5)
			Common.burst(
				att,
				n,
				Void.smoke({
					Color = Common.seq(Void.MID, Void.EDGE),
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(25, 25),
					Speed = NumberRange.new(2, 4),
					Acceleration = Vector3.new(0, 2, 0),
					Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
					Transparency = Common.nseq({ { 0, 0.6 }, { 0.3, 0.45 }, { 1, 1 } }),
					Lifetime = NumberRange.new(1, 1.4),
					ZOffset = -1,
				})
			)
		end
	end)
end

return ShadowBolt
