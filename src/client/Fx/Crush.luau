-- Crush look (Rare Technique, Slam + Hook, cast in Arcane, Source "BothHands", pose "Crush"; Phase E wave 2).
-- "Pull everyone nearby in, then slam" (Wizard Combo Spells §5 row 12). Server: Forms/Crush (the Hook's pull,
-- then a slam at the caster's feet).
--
-- Charge (Charge.luau OWN -> Crush.charge): both arms reach out wide, palms open; energy gathers between the
--   hands (the Arcane charge: white heart, cyan skin, spinning rings, sparks pulled in), and a thin ring on the
--   floor marks how far the pull reaches, slowly closing.
-- Pull (SpellStep "pull"): the hands yank back to the chest; a thin tether of light shoots from the hands to
--   every body pulled, a tight ring of light clamps round each one's waist, the tethers reel in; rings race in
--   over the floor from the edge toward the caster (an inward shock), dust is sucked inward, scrape marks glow
--   on the floor behind each body as it is dragged.
-- Slam (SpellStep "slam"): both fists come down; a huge rune drops out of the air onto the ground like a stamp
--   and flashes white; a thin wall of force rings the slam area and shoots up; then the arcane slam (star, white
--   flash, thin shock rings, gold ring, crescents rising, broken ground, rocks, splinters, dust); the bodies the
--   server hit flash blue.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local TechniqueFx = require(script.Parent.TechniqueFx)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local Crush = {}

local WHITE = Arcane.WHITE
local GOLD = Arcane.GOLD

-- between both palms, a little in front of the chest
local function between(char: Model, r: number): Vector3?
	local rh = char:FindFirstChild("RightHand") :: BasePart?
	local lh = char:FindFirstChild("LeftHand") :: BasePart?
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if rh and lh and root then
		return (rh.Position + lh.Position) / 2 + root.CFrame.LookVector * (0.4 + r)
	end
	return Common.castPoint(char, "Crush")
end

function Crush.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local base = Arcane.palmCharge(data, windUp, { size = 0.55, rings = 3, cage = 2.2, point = between })
	if not base or not root then
		return base
	end
	local el, spell = Common.element(data.spell)
	local reach: number = spell.Pull and spell.Pull.Radius or 20
	-- the reach of the pull, marked on the floor and closing a little
	local edge = Arcane.neon("RingThin", el.Secondary, 1)
	local tpl = edge and edge.Size
	local done = false
	Kit.every(function(_dt, t)
		if done or not edge or not tpl or not root.Parent then
			if edge then
				edge:Destroy()
			end
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local look = Kit.findGround(root.Position, Vector3.yAxis, 8)
		local floor = if look then look.position else root.Position - Vector3.new(0, 3, 0)
		local rad = reach * (1.05 - 0.05 * k)
		local s = rad / (tpl.X / 2)
		edge.Size = Vector3.new(tpl.X * s, tpl.Y * 2.5, tpl.Z * s)
		edge.CFrame = Mesh.up(floor + Vector3.new(0, 0.08, 0), Vector3.yAxis, t * 0.5)
		edge.Transparency = 0.75 - 0.4 * k + math.sin(t * 25) * 0.05
		return true
	end)
	return {
		position = base.position,
		stop = function(cancelled: boolean)
			done = true
			base.stop(cancelled)
		end,
	}
end

-- ===== the pull =====

function Crush.pull(data)
	local el = Common.element(data.spell)
	local char: Model = data.caster
	local center: Vector3 = data.center
	local reach: number = data.radius
	local time: number = data.time
	local budget = Kit.budget.new(center, Kit.isMine(char))
	local lod = budget.lod
	local look = Kit.findGround(center, Vector3.yAxis, 8)
	local floor = if look then look.position else center - Vector3.new(0, 3, 0)

	local hands = between(char, 0) or center
	Kit.starFlash(hands, el.Secondary, 7, 3)
	Common.sound("HookCast", center)
	-- rings racing inward over the floor (an inward shock), white then cyan
	Arcane.ring(Mesh.up(floor + Vector3.new(0, 0.1, 0), Vector3.yAxis), reach, 2, time * 0.8, WHITE, {
		name = "RingBand",
		thick = 0.4,
		alpha = 0.2,
	})
	task.delay(0.06, function()
		Arcane.ring(
			Mesh.up(floor + Vector3.new(0, 0.1, 0), Vector3.yAxis),
			reach * 0.8,
			1.5,
			time * 0.8,
			el.Secondary,
			{
				name = "RingBand",
				thick = 0.6,
				alpha = 0.3,
			}
		)
	end)
	-- dust sucked inward from all round
	if lod >= 0.5 then
		local ringPart = Common.anchor(CFrame.new(floor + Vector3.new(0, 0.5, 0)), time + 1.2)
		ringPart.Size = Vector3.new(reach * 1.6, 0.2, reach * 1.6)
		local suck = Common.emitter(ringPart, {
			Texture = Common.Tex.SmokeFlip or Common.Tex.Smoke,
			Color = ColorSequence.new(if look then look.color:Lerp(Arcane.DUST, 0.6) else Arcane.DUST),
			LightEmission = 0,
			LightInfluence = 0,
			Shape = Enum.ParticleEmitterShape.Cylinder,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			Speed = NumberRange.new(-reach * 1.6, -reach * 1.2),
			Drag = 1,
			Size = Common.nseq({ { 0, 2.5 }, { 1, 1 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.55 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.5, 0.6),
			Rate = 45,
		})
		task.delay(time, function()
			suck.Enabled = false
		end)
		local streaks = Common.emitter(ringPart, {
			Texture = Common.Tex.Square,
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			Squash = Common.nseq({ { 0, 3 }, { 1, 2 } }),
			Color = Common.seq(WHITE, el.Secondary),
			LightEmission = 1,
			Brightness = 2,
			Size = Common.nseq({ { 0, 0.12 }, { 1, 0.04 } }),
			Shape = Enum.ParticleEmitterShape.Cylinder,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			Speed = NumberRange.new(-reach * 2.4, -reach * 2),
			Lifetime = NumberRange.new(0.3, 0.4),
			Rate = 90 * lod,
		})
		task.delay(time, function()
			streaks.Enabled = false
		end)
	end

	-- a tether from the hands to every body pulled, a clamp of light round its waist, scrape marks behind it
	local handAtt = Instance.new("Attachment")
	local handPart = Common.anchor(CFrame.new(hands), time + 0.6)
	handAtt.Parent = handPart
	for _, victim in ipairs(data.victims or {}) do
		local vr = typeof(victim) == "Instance" and Targets.root(victim)
		if vr then
			local va = Instance.new("Attachment")
			va.Parent = vr
			local beams = Kit.beam(handAtt, va, {
				el = el,
				width = 0.14,
				halo = 4,
				alpha = 0.05,
				segments = 12,
				curve0 = 2,
				curve1 = -1.5,
				parent = handPart,
			})
			Kit.starFlash(vr.Position, el.Secondary, 5, 2, { pop = false })
			Kit.hitOverlay(victim, TechniqueFx.overlay(el), 0.3) -- the grab (the slam flashes again only if it hits)
			local clamp = Arcane.gyro({
				count = 2,
				colors = { WHITE, el.Secondary },
				radius = 1.8,
				alpha = 0.2,
				spin = 10,
				centre = function()
					return if vr.Parent and handPart.Parent then vr.Position else nil
				end,
			})
			local lastMark = vr.Position
			Kit.every(function(_dt, t)
				if t >= time or not vr.Parent then
					clamp.burst(0.4, 0.12)
					Kit.fade(beams, 0.1)
					task.delay(0.2, function()
						va:Destroy()
					end)
					return false
				end
				clamp.radius = 1.8 - 0.6 * math.min(t / 0.1, 1)
				-- scrape marks glowing on the floor behind the dragged body
				local now = vr.Position
				if (now - lastMark).Magnitude > 2.5 then
					local g1 = Kit.findGround(lastMark, Vector3.yAxis, 5)
					local g2 = Kit.findGround(now, Vector3.yAxis, 5)
					if g1 and g2 then
						TechniqueFx.crackLine(g1.position, g2.position, g2.normal, el, { width = 0.12, life = 1 })
					end
					lastMark = now
				end
				return true
			end)
		end
	end
	-- keep the hand anchor on the hands while it reels in
	Kit.every(function(_dt, t)
		if t >= time or not handPart.Parent then
			return false
		end
		local p = between(char, 0)
		if p then
			handPart.CFrame = CFrame.new(p)
		end
		return true
	end)
	Kit.floorLight(center, el.Light, 12, 1.4, time + 0.2, { budget = budget })
end

-- ===== the slam =====

function Crush.slam(data)
	local el = Common.element(data.spell)
	local center: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius
	local budget = Kit.budget.new(center, Kit.isMine(data.caster))

	-- the stamp: a huge rune drops out of the air onto the ground
	local stamp = Arcane.neon("RuneSigil", el.Secondary, 0.2)
	local stampCore = Arcane.neon("RuneSigil", WHITE, 0.4)
	if stamp and stampCore then
		local tpl = stamp.Size
		local s = (r * 2) / tpl.X
		stamp.Size = Vector3.new(tpl.X * s, tpl.Y * 3, tpl.Z * s)
		stampCore.Size = Vector3.new(tpl.X * s * 0.98, tpl.Y * 2, tpl.Z * s * 0.98)
		local spin = math.random() * 6.28
		Kit.every(function(_dt, t)
			if not stamp.Parent then
				return false
			end
			local fallK = math.clamp(t / 0.07, 0, 1)
			local h = 7 * (1 - fallK) + 0.1
			local cf = Mesh.up(center + normal * h, normal, spin)
			stamp.CFrame = cf
			stampCore.CFrame = cf * CFrame.new(0, 0.02, 0)
			if fallK >= 1 then
				local k = (t - 0.07) / 0.35
				if k >= 1 then
					stamp:Destroy()
					stampCore:Destroy()
					return false
				end
				stampCore.Transparency = k ^ 0.6
				stamp.Transparency = 0.2 + 0.8 * k
				stamp.Size =
					Vector3.new(tpl.X * s * (1 + 0.08 * k), tpl.Y * 3 * (1 - k) + 0.01, tpl.Z * s * (1 + 0.08 * k))
			end
			return true
		end)
	end
	task.delay(0.07, function()
		-- the wall of force round the slam area, shooting up and thinning
		Mesh.play("ShockWall", {
			cf = Mesh.up(center + normal * 1.5, normal),
			scale = Vector3.new(r / 1.35, 3.5, r / 1.35),
			grow = Vector3.new(1.05, 1.8, 1.05),
			time = 0.35,
			hold = 0.1,
			color = el.Secondary,
			alpha = { 0.35, 1 },
			dark = el.Dark,
		})
		Arcane.ring(Mesh.up(center + normal * 0.15, normal), r, r * 1.25, 0.35, GOLD, { thick = 1.4, alpha = 0.1 })
		TechniqueFx.slam(center, normal, r, el, {
			budget = budget,
			scale = 1.15,
			victims = data.victims,
			shake = 0.7,
		})
	end)
end

return Crush
