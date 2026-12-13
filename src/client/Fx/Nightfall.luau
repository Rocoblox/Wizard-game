-- Nightfall look (Shadow + Rain, Source "RightHand", Phase E 2026-12-10; look rules in
-- Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1, Shadow's palette in Fx/Void.luau). Night falls on one spot:
-- a patch of the sky overhead turns to rolling navy darkness and splinters of void rain down out of it, each one
-- tearing a small hole of darkness where it lands. Not glowing lances, ice, rock, meteors or lightning (the other
-- rains), and no symbols on the ground: the warning is a plain cold ring and the ground darkening.
--
-- In plain words, phase by phase:
--   charge   (pose "Nightfall": the right arm raised high, fingers spread, the left hand at the chest) darkness
--            gathers round the raised hand: a void knot growing in the palm, navy smoke and cold streaks drawn in.
--   release  a cold 2-frame star at the palm, a thin cold ring, a dark streak climbing out of the hand into the sky.
--   warning  on the ground: a thin cold ring at the edge of the area (a faint dark twin just outside it) and the
--            ground inside slowly darkening (a dark see-through disc fading in). Overhead: a patch of sky turns to
--            rolling navy smoke with a cold edge, cold specks drifting down out of it. Under each landing spot a
--            small dark stain gathers just before its splinter arrives.
--   fall     each splinter of void (Blender "VoidShard": dark glass with a cold edge) drops straight out of the
--            darkness, speeding up, a navy smoke trail and a thin cold streak behind it.
--   land     a small void burst (Fx/Void.luau: a cold 2-frame star, a puff of navy smoke, cold streaks), the
--            splinter stands in the ground for a beat then crumbles, a small torn ring of void and a dark stain;
--            anyone in its reach flashes the cold rim colour.
--   end      the dark sky thins and drifts apart, the ring and the dark ground fade.
-- Landing spots and timing come from the server (server/Forms/Rain.luau RainCast), so every screen agrees.
--
-- Interface: Fx/Rain.luau's Own (cast) and Nightfall.charge for Fx/Charge.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Void = require(script.Parent.Void)

local Nightfall = {}

local COLD = Void.COLD
local HIGH = 32 -- studs above the spot where the darkness hangs
local SHARD = 1.4 -- scale of a falling splinter (the mesh is ~3.2 long)

-- ===== charge =====

function Nightfall.charge(data, windUp: number)
	local char: Model = data.caster
	local p0 = Void.palm(char, 0.1, data.spell)
	if not p0 then
		return nil
	end
	local lod = Kit.budget.lod(p0, Kit.isMine(char))
	local knot = Void.knot(p0, 0.15, { lod = lod })
	Kit.starFlash(p0, COLD, 1.2, 2, { pop = false, streak = false })
	local done = false
	Kit.every(function(_dt, t)
		if done then
			return false
		end
		if not char.Parent or t > windUp + 2 then
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local r = 0.1 + 0.25 * k
		local p = Void.palm(char, r, data.spell)
		if p then
			knot:set(p, r * 2)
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

-- ===== helpers =====

local function ground(at: Vector3): (Vector3, Vector3)
	local g = Kit.findGround(at + Vector3.yAxis * 6, Vector3.yAxis, 14)
	if g then
		return g.position, g.normal
	end
	return at, Vector3.yAxis
end

local function ring(cf: CFrame, radius: number, color: Color3, alpha: number): BasePart?
	local p = Mesh.clone("RingThin", { Color = color, Material = Enum.Material.Neon, Transparency = alpha })
	if not p then
		return nil
	end
	local s = p.Size
	local k = radius / (s.X / 2)
	p.Size = Vector3.new(s.X * k, s.Y * 3, s.Z * k)
	p.CFrame = cf
	return p
end

-- one splinter falling from `from` onto `at` in `fall` seconds, then landing
local function drop(from: Vector3, at: Vector3, fall: number, data, budget)
	local land, normal = ground(at)
	local start = Vector3.new(land.X, from.Y, land.Z) + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 2
	-- a small dark stain gathers under it just before it arrives
	Void.stain(land, normal, 2.5, fall + 1.2)
	local p = Mesh.clone("VoidShard", {
		Color = Color3.fromRGB(14, 13, 24),
		Material = Enum.Material.Glass,
		Transparency = 0.05,
	})
	local holder: BasePart
	if p then
		p.Size *= SHARD
		holder = p
		local rim = Mesh.clone("VoidShard", { Color = COLD, Material = Enum.Material.Neon, Transparency = 0.65 })
		if rim then
			rim.Name = "Rim"
			rim.Size = p.Size * 1.08
			rim.Parent = p
		end
	else
		holder = Common.part({ Size = Vector3.new(0.4, 3, 0.4), Color = Void.DEEP, Transparency = 0.1 })
	end
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, holder.Size.Y * 0.4, 0)
	a0.Parent = holder
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -holder.Size.Y * 0.2, 0)
	a1.Parent = holder
	for _, spec in ipairs({ { Void.MID, 0.9, 0.35, 0, 0.35 }, { COLD, 0.1, 0.1, 1, 0.12 } }) do
		local tr = Instance.new("Trail")
		tr.Attachment0 = a0
		tr.Attachment1 = a1
		tr.Color = Common.seq(spec[1])
		tr.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.3 } })
		tr.Transparency = Common.nseq({ { 0, spec[3] }, { 1, 1 } })
		tr.LightEmission = spec[4]
		tr.LightInfluence = 0
		tr.Lifetime = spec[5]
		tr.FaceCamera = true
		tr.Parent = holder
	end
	if budget.lod > 0.3 then
		Common.emitter(
			a0,
			Void.smoke({
				Color = Common.seq(Void.MID, Void.EDGE),
				Size = Common.nseq({ { 0, 0.8 }, { 1, 1.8 } }),
				Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
				Speed = NumberRange.new(0.2, 0.6),
				Lifetime = NumberRange.new(0.4, 0.6),
				Rate = 18,
			})
		)
	end
	local tilt = CFrame.Angles((math.random() - 0.5) * 0.25, math.random() * math.pi * 2, (math.random() - 0.5) * 0.25)
	-- point down: the shard's +Y is its point
	local turn = CFrame.Angles(math.pi, 0, 0) * tilt
	local function place(pos: Vector3)
		holder.CFrame = CFrame.new(pos) * turn
		local rim = holder:FindFirstChild("Rim") :: BasePart?
		if rim then
			rim.CFrame = holder.CFrame
		end
	end
	place(start)
	local dur = math.max(fall, 0.05)
	local sink = holder.Size.Y * 0.3
	Kit.every(function(_dt, t)
		local k = math.min(t / dur, 1)
		place(start:Lerp(land + Vector3.yAxis * (holder.Size.Y * 0.5 - sink), k * k)) -- speeding up
		if k < 1 then
			return true
		end
		-- landed: it stands in the ground for a beat, then crumbles
		for _, c in ipairs(holder:GetDescendants()) do
			if c:IsA("ParticleEmitter") then
				c.Enabled = false
			end
		end
		Void.burst(land + normal * 0.4, { size = 0.7, normal = normal, budget = budget, sound = "RainDrop" })
		Void.rift(land, normal, 2.2, { life = 0.6, spin = 1.5, grow = { 0.4, 1 } })
		Void.overlayAround(land, Common.Config.Spells.List[data.spell].DropRadius or 3.5, data.caster)
		task.delay(0.35, function()
			local list: { Instance } = { holder }
			local rim = holder:FindFirstChild("Rim")
			if rim then
				table.insert(list, rim)
			end
			Kit.fade(list, 0.25, { thin = "XZ" })
			Void.shards(land, normal, if budget.lod >= 1 then 2 else 1, { scale = 0.25, speed = { 8, 14 }, up = 6 })
		end)
		return false
	end)
end

-- ===== the cast =====

function Nightfall.cast(data)
	local _, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local r: number = spell.Radius
	local warning: number = data.warning
	local rainTime = #data.drops * data.gap + data.fall
	local total = warning + rainTime + 0.8
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	local lod = budget.lod
	local center, normal = ground(point)
	Common.sound("RainWarn", center)

	-- release: a dark streak climbing out of the raised hand into the sky
	local hand = data.caster and Void.palm(data.caster, 0.2, data.spell)
	if hand then
		Kit.starFlash(hand, COLD, 3, 2)
		Mesh.play("RingThin", {
			cf = Mesh.up(hand, Vector3.yAxis),
			scale = Vector3.new(0.4, 3, 0.4),
			grow = Vector3.new(2.2, 0.2, 2.2),
			time = 0.14,
			hold = 0,
			color = COLD,
			alpha = { 0, 1 },
		})
		local streak = Common.part({
			Size = Vector3.new(0.25, 6, 0.25),
			CFrame = CFrame.new(hand + Vector3.yAxis * 3),
			Color = Void.DEEP,
			Transparency = 0.2,
		})
		Common.tween(streak, 0.35, { CFrame = CFrame.new(hand + Vector3.yAxis * 40), Transparency = 1 })
		Common.cleanup(streak, 0.4)
	end

	-- warning on the ground: the cold ring at the edge, a faint dark twin outside, the ground darkening
	local flat = CFrame.lookAt(center + normal * 0.08, center + normal * 0.08 + normal)
		* CFrame.Angles(-math.pi / 2, 0, 0)
	local edge = ring(flat, r, COLD, 1)
	local twin = ring(flat + normal * 0.02, r + 0.6, Void.DEEP, 1)
	if edge then
		edge.Material = Enum.Material.Neon
		Common.tween(edge, warning * 0.6, { Transparency = 0.3 })
	end
	if twin then
		twin.Material = Enum.Material.SmoothPlastic
		Common.tween(twin, warning * 0.6, { Transparency = 0.5 })
	end
	local disc = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.06, r * 2, r * 2),
		CFrame = CFrame.lookAt(center + normal * 0.06, center + normal * 0.06 + normal)
			* CFrame.Angles(0, math.pi / 2, 0),
		Color = Void.DEEP,
		Material = Enum.Material.SmoothPlastic,
		Transparency = 1,
	})
	Common.tween(disc, warning, { Transparency = 0.55 })

	-- overhead: the patch of night sky, rolling navy smoke with a cold edge, cold specks drifting down
	local skyAt = center + Vector3.yAxis * HIGH
	local sky = Common.part({ Size = Vector3.new(r * 2, 2, r * 2), CFrame = CFrame.new(skyAt), Transparency = 1 })
	local cloud = Common.emitter(
		sky,
		Void.smoke({
			Shape = Enum.ParticleEmitterShape.Box,
			Color = Common.seq(Void.DEEP, Void.MID),
			Size = Common.nseq({ { 0, r * 0.5 }, { 1, r * 0.8 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.25 }, { 0.8, 0.35 }, { 1, 1 } }),
			Speed = NumberRange.new(0.5, 1.5),
			SpreadAngle = Vector2.new(180, 20),
			RotSpeed = NumberRange.new(-20, 20),
			Lifetime = NumberRange.new(1.4, 2),
			Rate = 10 * math.max(lod, 0.5),
		})
	)
	local rimCloud = Common.emitter(
		sky,
		Void.smoke({ -- the cold edge: lighter wisps on the outside of the patch
			Shape = Enum.ParticleEmitterShape.Box,
			Color = Common.seq(Void.EDGE, COLD),
			Size = Common.nseq({ { 0, r * 0.3 }, { 1, r * 0.5 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.65 }, { 1, 1 } }),
			Speed = NumberRange.new(1, 2),
			SpreadAngle = Vector2.new(180, 10),
			Lifetime = NumberRange.new(1, 1.4),
			Rate = 5 * math.max(lod, 0.5),
			ZOffset = -1,
		})
	)
	local specks = if lod > 0.3
		then Common.emitter(
			sky,
			Void.specks({
				Shape = Enum.ParticleEmitterShape.Box,
				EmissionDirection = Enum.NormalId.Bottom,
				Speed = NumberRange.new(4, 7),
				Lifetime = NumberRange.new(1.5, 2.2),
				Rate = 12,
			})
		)
		else nil
	Common.cleanup(sky, total + 3)

	-- the drops
	task.delay(warning, function()
		for i, at in ipairs(data.drops) do
			task.delay((i - 1) * data.gap, drop, skyAt - Vector3.yAxis, at, data.fall, data, budget)
		end
	end)

	-- the end: the sky thins and drifts apart, the ring and the dark ground fade
	task.delay(warning + rainTime + 0.3, function()
		cloud.Enabled = false
		rimCloud.Enabled = false
		if specks then
			specks.Enabled = false
		end
		local list: { Instance } = { disc }
		if edge then
			table.insert(list, edge)
		end
		if twin then
			table.insert(list, twin)
		end
		Kit.fade(list, 0.6)
	end)
end

return Nightfall
