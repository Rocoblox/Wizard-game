-- Radiant Slam look (Light + Slam, Source "Ground", pose "RadiantSlam"; Phase E 2026-12-10, look rules in
-- Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1). No wand: the caster lifts a small sun overhead in both hands
-- during the hop and drives it down into the ground; a sunburst is stamped into the floor. Not a fire ring (Flame
-- Ring), not ice (Frost Nova), not lightning (Thunder Slam), not a rock shockwave (Force Slam / Earthquake).
--
-- In plain words, phase by phase:
--   charge   the blast area is marked first: a thin gold ring at its edge, faintly pulsing, and a pale sun etching
--            glowing under the feet. Overhead, a small sun forms between the raised hands (white-hot core, gold
--            skin, a turning corona of needle rays, Blender "StarCorona"), pulling streaks of light in; thin shafts
--            of light slant down from it to the ground; a warm light grows (Radiance.charge).
--   release  f0: a hard sun-flare on the ground (star, ray disc, lens streak), a pillar of white light punching up
--            out of the impact and thinning away, a wide flat burst of rays (kit "LightRays") racing out over the
--            floor to the edge, a white halo and a gold ring with a dark twin racing out, the floor light.
--            +35 ms streak sparks thrown up and out, +60 ms glints and lit dust blown outward along the floor,
--            +120 ms a ring of short light shafts standing up round the edge and thinning.
--   tail     a big sun etching (Blender "SunSigil") burnt into the ground, cooling white -> gold -> dark; a warm
--            brown haze; lit motes hanging in the air for ~2 s.
--   hit      every body in the area flashes gold (found here: the impact message has no list).

local RunService = game:GetService("RunService")

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Radiance = require(script.Parent.Radiance)

local RadiantSlam = {}

local WHITE = Radiance.WHITE
local ROLL = 0.32 -- seconds for the burst to reach the edge

type ChargeState = { t0: number, stop: (cancelled: boolean) -> (), edge: BasePart?, mark: any? }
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

-- above the head, between the raised hands (or above the head without R15 hands)
local function overhead(char: Model): Vector3?
	local rh = char:FindFirstChild("RightHand") :: BasePart?
	local lh = char:FindFirstChild("LeftHand") :: BasePart?
	if rh and lh and rh:IsA("BasePart") and lh:IsA("BasePart") then
		return (rh.Position + lh.Position) / 2 + Vector3.new(0, 0.6, 0)
	end
	local head = char:FindFirstChild("Head") :: BasePart?
	return head and head.Position + Vector3.new(0, 2.5, 0)
end

-- The charge. Called twice for one cast (Fx/Slam.luau "SlamCharge" and Fx/Charge.luau "CastCharge"): the second
-- call returns the same charge.
function RadiantSlam.charge(data, windUp: number?)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el, spell = Common.element(data.spell)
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
	local r = spell.Radius or 17
	local t0 = os.clock()
	local done = false

	-- 1. the telegraph: a thin gold ring at the edge of the blast, and a pale sun etching under the feet
	local edge = Radiance.neon("RingThin", el.Primary, 0.35)
	local edgeTpl = if edge then edge.Size else Vector3.one
	if edge then
		local s = r / (edgeTpl.X / 2)
		edge.Size = Vector3.new(edgeTpl.X * s, edgeTpl.Y * 3, edgeTpl.Z * s)
		edge.CFrame = Mesh.up(feet + normal * 0.06, normal, 0)
	end
	local mark = Radiance.sunMark(feet, normal, 7, el, { life = wu + 0.5, alpha = 0.55, spin = 0.6 })
	-- 2. the sun overhead
	local sun = Radiance.charge(data, wu, {
		size = 0.5,
		point = overhead,
		floor = false,
	})
	-- 3. thin shafts of light slanting down from the sun to the ground round the caster
	local holder = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(feet) })
	Common.cleanup(holder, wu + 1)
	local src = Instance.new("Attachment")
	src.Parent = holder
	local shafts = {}
	local feetAtts = {}
	local nS = if lod >= 1 then 5 elseif lod >= 0.5 then 3 else 0
	for i = 1, nS do
		local a = Instance.new("Attachment")
		a.Parent = holder
		table.insert(feetAtts, { att = a, ang = i / nS * math.pi * 2 })
		for _, b in ipairs(Kit.beam(src, a, { el = el, color = el.Secondary, width = 0.06, halo = 5, alpha = 0.55 })) do
			table.insert(shafts, b)
		end
	end
	local light = if lod > 0.3 then Kit.floorLight(feet, el.Light, 12, 1.6, 0.3, { grow = wu, lod = lod }) else nil
	Common.sound("SlamCharge", root)

	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if done or not root.Parent then
			return
		end
		local p = overhead(char) or root.Position + Vector3.new(0, 4, 0)
		src.WorldPosition = p
		for _, fa in ipairs(feetAtts) do
			local ang = fa.ang + t * 1.2
			fa.att.WorldPosition = Vector3.new(root.Position.X, feet.Y + 0.1, root.Position.Z)
				+ Vector3.new(math.cos(ang), 0, math.sin(ang)) * 3.2
		end
		if edge then
			edge.Transparency = 0.35 + math.sin(t * 14) * 0.12
		end
	end)

	local state: ChargeState
	state = {
		t0 = t0,
		edge = edge,
		mark = mark,
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			conn:Disconnect()
			if cancelled and active[char] == state then
				active[char] = nil
			end
			for _, b in ipairs(shafts) do
				b.Enabled = false
			end
			if sun then
				sun.stop(cancelled)
			end
			if light then
				Kit.popLight(light, cancelled)
			end
			if cancelled then
				if edge then
					edge:Destroy()
				end
				if mark then
					mark.stop()
				end
			end
		end,
	}
	active[char] = state
	local cancelConn
	cancelConn = Common.Cancelled.Event:Connect(function(caster)
		if caster == char then
			cancelConn:Disconnect()
			state.stop(true)
		end
	end)
	task.delay(wu + 0.5, function()
		if cancelConn.Connected then
			cancelConn:Disconnect()
		end
	end)
	-- released: the sun and the shafts end with the charge; the edge ring waits for the impact (or its own life)
	task.delay(wu, function()
		if not done then
			done = true
			conn:Disconnect()
			for _, b in ipairs(shafts) do
				b.Enabled = false
			end
			if sun then
				sun.stop(false)
			end
			if light then
				Kit.popLight(light, false)
			end
		end
	end)
	task.delay(wu + 1.5, function()
		if edge and edge.Parent then
			edge:Destroy()
		end
		if active[char] == state then
			active[char] = nil
		end
	end)
	return state
end

function RadiantSlam.impact(data)
	local el = Common.element(data.spell)
	local center: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius
	local caster = data.caster
	local budget = Kit.budget.new(center, Kit.isMine(caster))
	local lod = budget.lod
	local lift = center + normal * 0.12

	local st = caster and active[caster]
	if st then
		if st.edge then
			Kit.fade(st.edge, 0.15)
		end
		if st.mark then
			st.mark.stop()
		end
		active[caster] = nil
	end

	-- f0: the peak. A hard sun-flare, a pillar of light punching up out of the impact
	Radiance.flare(center + normal * 1.5, el, 15, { frames = 3 })
	do
		local pillar = Common.part({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(14, 1.6, 1.6),
			CFrame = CFrame.new(center + normal * 7) * CFrame.Angles(0, 0, math.pi / 2),
			Color = WHITE,
		})
		local rim = Common.part({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(14, 3.2, 3.2),
			CFrame = pillar.CFrame,
			Color = el.Primary,
			Transparency = 0.6,
		})
		Kit.every(function(_dt, t)
			local k = t / 0.3
			if k >= 1 then
				pillar:Destroy()
				rim:Destroy()
				return false
			end
			local thin = if t < 0.05 then 1 else (1 - (t - 0.05) / 0.25) ^ 1.5
			local h = 14 + 10 * k
			local cf = CFrame.new(center + normal * (h / 2)) * CFrame.Angles(0, 0, math.pi / 2)
			pillar.Size = Vector3.new(h, math.max(1.6 * thin, 0.03), math.max(1.6 * thin, 0.03))
			pillar.CFrame = cf
			rim.Size = Vector3.new(h, math.max(3.2 * thin, 0.05), math.max(3.2 * thin, 0.05))
			rim.CFrame = cf
			rim.Transparency = 0.6 + 0.4 * k
			return true
		end)
	end
	Kit.floorLight(center, el.Light, 18, 2.2, 0.7, { budget = budget })
	Common.sound("FlashBurst", center)
	Common.sound("SlamImpact", center)
	Common.shake(0.4, 0.3, center, 40)
	Arcane.overlayNear(center, r + 2, caster, el.Primary, ROLL)

	-- the wide flat burst of rays racing out over the floor to the edge (thin blades, white core + gold)
	if Mesh.has("LightRays") then
		local ang = math.random() * 6.28
		Mesh.play("LightRays", {
			cf = Mesh.up(lift + normal * 0.05, normal, ang),
			scale = Vector3.new(2, 4, 2),
			grow = Vector3.new(r / 2, 0.6, r / 2),
			time = ROLL + 0.12,
			hold = 0.2,
			color = WHITE,
			colorTo = el.Secondary,
			alpha = { 0, 1 },
		})
		Mesh.play("LightRays", {
			cf = Mesh.up(lift, normal, ang + 0.13),
			scale = Vector3.new(2.4, 6, 2.4),
			grow = Vector3.new(r / 2.2, 0.5, r / 2.2),
			time = ROLL + 0.25,
			hold = 0.1,
			color = el.Primary,
			alpha = { 0.2, 1 },
			dark = el.Dark,
		})
	end
	-- a white halo and a gold ring racing out, a dark twin under them so they read on bright floors
	Radiance.halo(Mesh.up(lift + normal * 0.04, normal, 0), 1, r, ROLL + 0.05, el, { color = WHITE, thick = 3 })
	Arcane.ring(Mesh.up(lift, normal, 0), 0.8, r * 0.95, ROLL + 0.18, el.Primary, { name = "RingBand", thick = 1 })
	Arcane.ring(Mesh.up(lift - normal * 0.02, normal, 0), 0.8, r * 0.9, ROLL + 0.25, el.Dark, {
		name = "RingBand",
		thick = 0.8,
		alpha = 0.4,
		material = Enum.Material.SmoothPlastic,
	})

	-- +35 ms: streak sparks thrown up and out
	task.delay(0.035, function()
		Kit.sparks(center + normal * 0.8, 36, {
			el = el,
			dir = normal,
			spread = 70,
			speed = { 40, 85 },
			life = { 0.18, 0.4 },
			gravity = 35,
			budget = budget,
		})
	end)
	-- +60 ms: glints and lit dust blown outward along the floor
	task.delay(0.06, function()
		Radiance.glints(center + normal * 1.2, 10, el, { speed = { r * 0.8, r * 1.5 }, budget = budget })
		local look = Ground.find(center + normal, normal, 4)
		local dust = (if look then look.color else Color3.fromRGB(150, 145, 140)):Lerp(
			Color3.fromRGB(215, 200, 170),
			0.45
		)
		local _, gatt = Common.anchor(CFrame.lookAt(center + normal * 0.4, center + normal * 1.4), 2)
		local n = budget:take("particles", 18)
		if n > 0 and budget:take("emitters", 1) > 0 then
			Common.burst(
				gatt,
				n,
				Kit.flip("DustBurst", {
					Color = Common.seq(dust:Lerp(el.Secondary, 0.3), dust),
					LightInfluence = 0,
					Size = Common.nseq({ { 0, 1.5 }, { 1, 4.5 } }),
					Transparency = Common.nseq({ { 0, 1 }, { 0.12, 0.5 }, { 1, 1 } }),
					Speed = NumberRange.new(r * 1.2, r * 1.8),
					SpreadAngle = Vector2.new(180, 6),
					EmissionDirection = Enum.NormalId.Right,
					Drag = 4,
					Lifetime = NumberRange.new(0.7, 1),
				})
			)
		end
	end)
	-- +120 ms: short shafts of light standing up round the edge, thinning away
	task.delay(0.12, function()
		local nS = if lod >= 1 then 10 elseif lod >= 0.5 then 6 else 3
		for i = 1, nS do
			local a = i / nS * math.pi * 2 + math.random() * 0.3
			local p = center + Vector3.new(math.cos(a), 0, math.sin(a)) * r * (0.75 + math.random() * 0.2)
			local g = Ground.find(p + normal * 2, normal, 5)
			if g then
				local hgt = 4 + math.random() * 4
				local shaft = Common.part({
					Size = Vector3.new(0.18, hgt, 0.18),
					CFrame = CFrame.new(g.position + g.normal * hgt / 2),
					Color = WHITE,
				})
				local glow = Common.part({
					Size = Vector3.new(0.7, hgt, 0.7),
					CFrame = shaft.CFrame,
					Color = el.Primary,
					Transparency = 0.6,
				})
				Kit.fade({ shaft, glow }, 0.35 + math.random() * 0.2, { thin = "XZ" })
			end
		end
	end)

	-- the tail: the sun etching burnt into the ground, a warm haze, motes hanging in the light
	Radiance.sunMark(center, normal, r * 1.1, el, { life = 2.4 })
	Radiance.sunMark(center, normal, 6, el, { life = 1.6 })
	task.delay(0.2, function()
		Radiance.haze(center + normal * 1.5, 5, el, { budget = budget, size = Common.nseq({ { 0, 2.5 }, { 1, 7 } }) })
		Radiance.motes(center + normal * 2, 40, el, { speed = { 4, 12 }, life = { 1.4, 2.4 }, budget = budget })
	end)
end

return RadiantSlam
