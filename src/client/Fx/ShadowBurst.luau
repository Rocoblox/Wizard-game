-- Shadow Burst look (Shadow + Slam, Source "Ground", Phase E 2026-12-10; look rules in
-- Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1, Shadow's palette in Fx/Void.luau). The caster's own shadow
-- pools under them during the hop and is slammed outward: the ground tears open in a ring of void and the darkness
-- bursts out as a crown of thin shadow blades and a rolling ring of smoke. No rock, ice, fire ring or lightning
-- (the other slams).
--
-- In plain words, phase by phase:
--   charge   the area is marked first: a dim thin cold ring on the ground at the blast radius (no symbols). Under the
--            feet the shadow pools: a torn ring of void (Blender "VoidRift") opens and turns, darkness rises round
--            the body in a slow spiral, cold specks are drawn down into the pool, the ring at the edge tightens.
--   release  f0: a cold 3-frame star at the feet, a big torn ring of void rips open, a crown of thin shadow blades
--            (dark crescents with a cold rim) bursts up and outward all round, a cold floor light. Then a rolling
--            ring of navy smoke races out over the ground to the edge of the blast with a thin cold ring leading it
--            and cold streak sparks spraying off it; splinters of void (Blender "VoidShard") flung out of the centre.
--   tail     a dark stain the size of the blast slowly drains away, a few wisps rise off it; the rift closes.
--   hit      every body in the blast flashes the cold rim colour (found here: the impact message has no list).
--
-- Interface: ShadowBurst.charge(data, windUp?) (Fx/Slam.luau SlamCharge and Fx/Charge.luau, the second call returns
-- the same charge), ShadowBurst.impact(data) (Fx/Slam.luau SlamImpact).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Void = require(script.Parent.Void)

local ShadowBurst = {}

local COLD = Void.COLD
local ROLL = 0.4 -- seconds for the smoke ring to reach the edge
local BLADES = 14

type ChargeState = { t0: number, stop: (cancelled: boolean) -> () }
local active: { [Instance]: ChargeState } = {}

local function groundUnder(pos: Vector3, ignore: Instance?): (Vector3, Vector3)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { Common.Folder, ignore :: any }
	local hit = workspace:Raycast(pos, Vector3.new(0, -14, 0), params)
	if hit then
		return hit.Position, hit.Normal
	end
	return pos - Vector3.new(0, 3, 0), Vector3.yAxis
end

-- ===== charge =====

function ShadowBurst.charge(data, windUp: number?)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local _, spell = Common.element(data.spell)
	local wu: number = windUp or data.windUp or spell.WindUp or 0.5
	local old = active[char]
	if old and os.clock() - old.t0 < 0.25 then
		return old
	end
	if old then
		old.stop(false)
	end
	local lod = Kit.budget.lod(root.Position, Kit.isMine(char))
	local feet, normal = groundUnder(root.Position, char)
	local radius = spell.Radius or 17
	-- 1. the telegraph: a dim thin cold ring at the blast radius, tightening a little as the charge builds
	local edge = Mesh.clone("RingThin", { Color = COLD, Material = Enum.Material.Neon, Transparency = 0.45 })
	local edgeSize = edge and edge.Size
	-- 2. the pool of shadow under the feet
	local pool = Void.rift(feet, normal, 3, { life = wu + 0.3, spin = 1.2, grow = { 0.3, 1 } })
	-- 3. darkness rising round the body in a slow spiral, cold specks drawn down into the pool
	local holder = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(feet) })
	Common.cleanup(holder, wu + 1.2)
	local spiral = {}
	for i = 0, 2 do
		local a = Instance.new("Attachment")
		a.Parent = holder
		table.insert(spiral, {
			att = a,
			ang = i * math.pi * 2 / 3,
			e = Common.emitter(
				a,
				Void.smoke({
					Color = Common.seq(Void.DEEP, Void.MID),
					Size = Common.nseq({ { 0, 0.8 }, { 1, 2 } }),
					Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.4 }, { 1, 1 } }),
					Speed = NumberRange.new(2, 4),
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(15, 15),
					Lifetime = NumberRange.new(0.5, 0.7),
					Rate = 14 * lod,
				})
			),
		})
	end
	local downAtt = Instance.new("Attachment")
	downAtt.Position = Vector3.new(0, 2.5, 0)
	downAtt.Parent = holder
	local specks = Common.emitter(downAtt, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.6 }, { 1, 1.6 } }),
		Color = Common.seq(COLD),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.08 }, { 1, 0.03 } }),
		Speed = NumberRange.new(10, 14),
		EmissionDirection = Enum.NormalId.Bottom,
		SpreadAngle = Vector2.new(35, 35),
		Lifetime = NumberRange.new(0.18),
		Rate = 26 * lod,
	})
	Kit.starFlash(feet + normal * 0.5, COLD, 2, 2, { pop = false, streak = false })
	Common.sound("SlamCharge", feet)
	local t0 = os.clock()
	local done = false
	local state: ChargeState
	state = {
		t0 = t0,
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			for _, s in ipairs(spiral) do
				s.e.Enabled = false
			end
			specks.Enabled = false
			if pool then
				pool:stop()
			end
			if edge then
				Kit.fade(edge, if cancelled then 0.15 else 0.08, { thin = "Y" })
			end
			if cancelled then
				Void.burst(feet + normal, { size = 0.5 })
				Common.sound("CastFizzle", feet)
			end
			task.delay(0.6, function()
				if active[char] == state then
					active[char] = nil
				end
			end)
		end,
	}
	active[char] = state
	Kit.every(function(_dt, t)
		if done then
			return false
		end
		if not char.Parent or t > wu + 2 then
			state.stop(false)
			return false
		end
		local k = math.clamp(t / math.max(wu, 0.05), 0, 1)
		local p = root.Position
		local f = groundUnder(p, char)
		holder.CFrame = CFrame.new(f)
		for _, s in ipairs(spiral) do
			local a = s.ang + t * 5
			s.att.Position = Vector3.new(math.cos(a) * 1.6, 0.3, math.sin(a) * 1.6)
		end
		if edge and edgeSize then
			local rr = radius * (1.06 - 0.06 * k)
			local sc = rr / (edgeSize.X / 2)
			edge.Size = Vector3.new(edgeSize.X * sc, edgeSize.Y * 3, edgeSize.Z * sc)
			edge.CFrame = Mesh.up(feet + normal * 0.08, normal, t * 0.3)
			edge.Transparency = 0.6 - 0.25 * k
		end
		return true
	end)
	return state
end

-- ===== impact =====

-- one thin shadow blade of the crown: a vertical crescent standing on the ground, leaning out, flung outward
local function blade(center: Vector3, normal: Vector3, ang: number, r: number)
	local out = Vector3.new(math.cos(ang), 0, math.sin(ang))
	local base = center + out * 1.5 + normal * 1.6
	-- the crescent's flat plane holds `up` and `out`, bulging outward: lookAt along `out`, then stood up
	local cf = CFrame.lookAt(base, base + out) * CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(math.rad(-25), 0, 0)
	Kit.slash(cf, {
		color = Void.LILAC,
		core = COLD,
		dark = Void.DEEP,
		size = 3.2 + math.random() * 1.4,
		time = 0.32,
		hold = 0.2,
		sweep = 0.4 * (if math.random() < 0.5 then -1 else 1),
		drift = out * r * 1.1 + normal * 3,
	})
end

function ShadowBurst.impact(data)
	local center: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius
	local caster = data.caster
	local budget = Kit.budget.new(center, Kit.isMine(caster))
	local lift = center + normal * 0.15
	local st = caster and active[caster]
	if st then
		st.stop(false)
	end

	-- f0: the peak. A cold star at the feet, the big rift rips open, the crown of shadow blades bursts out
	Kit.starFlash(center + normal * 1.2, COLD, 12, 3)
	Void.rift(center, normal, 9, { life = 1.1, spin = -0.4, grow = { 0.5, 1 }, alpha = 0.05 })
	for i = 1, (if budget.lod >= 0.5 then BLADES else BLADES // 2) do
		blade(center, normal, (i / BLADES) * math.pi * 2 + math.random() * 0.2, r)
	end
	Kit.floorLight(center, Void.VIOLET, 18, 1.8, 0.6, { budget = budget })
	Common.sound("SlamImpact", center)
	Common.shake(0.4, 0.3, center, 40)
	Void.overlayAround(center, r + 2, caster)
	if budget:take("emitters", 1) > 0 then -- the violet glow under the darkness, for one beat
		local _, att = Common.anchor(CFrame.lookAt(lift, lift + normal), 1)
		Common.burst(att, 2, {
			Texture = Common.Tex.Glow,
			Color = Common.seq(Void.LILAC, Void.VIOLET),
			Size = Common.nseq({ { 0, 8 }, { 1, 14 } }),
			Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.25),
		})
	end

	-- the front: a thin cold ring leading, a dark band ring just behind it, the smoke ring rolling with them
	Mesh.play("RingThin", {
		cf = Mesh.up(lift, normal),
		scale = Vector3.new(1.5, 4, 1.5),
		grow = Vector3.new(r / 1.5, 0.25, r / 1.5),
		time = ROLL + 0.08,
		hold = 0.6,
		color = COLD,
		alpha = { 0, 1 },
	})
	Mesh.play("RingBand", {
		cf = Mesh.up(lift + normal * 0.3, normal),
		scale = Vector3.new(1.4, 2.2, 1.4),
		grow = Vector3.new(r * 0.95 / 1.4, 0.2, r * 0.95 / 1.4),
		time = ROLL + 0.15,
		hold = 0.3,
		color = Void.DEEP,
		material = Enum.Material.SmoothPlastic,
		alpha = { 0.3, 1 },
	})
	local n = 14
	local ground, _ = Common.anchor(CFrame.new(center + normal * 0.6), 3)
	local jobs = {}
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + math.random() * 0.25
		local out = Vector3.new(math.cos(a), 0.04, math.sin(a))
		local att = Instance.new("Attachment")
		att.CFrame = CFrame.lookAt(Vector3.zero, out)
		att.Parent = ground
		table.insert(jobs, att)
	end
	for i, att in ipairs(jobs) do
		local count = budget:take("particles", 2)
		if count > 0 and (i <= 6 or budget.lod >= 1) then
			Common.burst(
				att,
				count,
				Void.smoke({ -- thick navy smoke rushing out low, slowing at the edge, see-through behind it
					Color = Common.seq(Void.MID, Void.DEEP),
					Size = Common.nseq({ { 0, 2 }, { 1, r * 0.4 } }),
					Transparency = Common.nseq({ { 0, 0.2 }, { 0.6, 0.45 }, { 1, 1 } }),
					Speed = NumberRange.new(r * 2.2, r * 2.6),
					Drag = 3.2,
					SpreadAngle = Vector2.new(10, 5),
					EmissionDirection = Enum.NormalId.Front,
					RotSpeed = NumberRange.new(-40, 40),
					Lifetime = NumberRange.new(0.8, 1.1),
				})
			)
		end
	end
	-- +35 ms: cold streak sparks spray off the front; +80 ms: splinters of void out of the centre
	task.delay(0.035, function()
		Kit.sparks(lift + normal, 30, {
			color = COLD,
			core = Color3.new(1, 1, 1),
			dir = normal,
			spread = 85,
			speed = { 40, 80 },
			life = { 0.18, 0.35 },
			gravity = 30,
			budget = budget,
		})
	end)
	task.delay(0.08, function()
		Void.shards(center, normal, if budget.lod >= 1 then 6 elseif budget.lod >= 0.5 then 3 else 1, {
			scale = 0.35,
			speed = { 20, 34 },
			up = 14,
		})
	end)
	-- the tail: the dark stain of the blast draining away, wisps rising off it
	Void.stain(center, normal, r * 1.7, 3.2)
	task.delay(0.35, function()
		local w = budget:take("particles", 8)
		if w > 0 and budget:take("emitters", 1) > 0 then
			local pad = Common.part({
				Size = Vector3.new(r * 1.2, r * 1.2, 0.2),
				CFrame = CFrame.lookAt(center + normal * 0.3, center + normal * 2),
				Transparency = 1,
			})
			Common.cleanup(pad, 3)
			Common.burst(
				pad,
				w,
				Void.smoke({
					Color = Common.seq(Void.MID, Void.EDGE),
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(15, 15),
					Speed = NumberRange.new(1.5, 3),
					Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
					Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.55 }, { 1, 1 } }),
					Lifetime = NumberRange.new(1.2, 1.8),
				})
			)
		end
	end)
end

return ShadowBurst
