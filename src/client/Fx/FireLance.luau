-- Fire Lance look (Epic, Element + Technique: Beam + Dash + Fire, Source "RightHand", pose "FireLance"; Epic pilot
-- 2026-12-10). "Dash forward with a beam pointed ahead, in Fire. Adds Burn." Server: Forms/Dash with the Lance
-- option (the caster zips forward with a beam held Reach studs ahead; everyone it or the body passes is hit once
-- and set burning) plus option Trail (Blaze Dash's fire line: the path is left burning; walking through it burns).
-- Fire's look language (Fx/Flame.luau): real flame pictures, white-hot -> yellow -> orange -> dark red, embers,
-- soot smoke as the dark neighbour; never a smooth glowing tube.
--
-- Charge (Charge.luau OWN -> charge): the right arm drawn back at the hip; a flame catches in the palm
--   (Flame.charge) and a lance head of twisted flame (Blender "EpicFlameLance", white-hot core in an orange rim)
--   grows out of it pointing ahead, heat shimmering off it, embers dripping; a glint before it goes.
-- Dash (DashCast -> cast): a scorched, cracked spot and soot thrown back at the feet; a beam of fire snaps from the
--   hand to the lance head held Reach ahead (white core, orange rim, a soft red halo); real flame tongues stream
--   back off the head and the beam, flame blades peel off the tip, streak sparks spray forward, a fire wake
--   follows the body, soot rolls off behind.
-- End: the head bursts into a ball of real fire with embers and a soot puff, the beam thins away.
-- Trail (DashTrail -> trail): Blaze Dash's burning strip along the whole path (scorch, ember cracks, flames that
--   die down to smoke); a heat flare at each end.
-- Bodies hit flash fire orange, catch fire with embers (server "BodyHit" -> hit).

local Common = require(script.Parent.Common)
local Flame = require(script.Parent.Flame)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)

local FireLance = {}

local WHITE = Color3.new(1, 1, 1)
local HEAD = 3.8 -- studs long, the lance head at the tip

-- the head's +Y points along dir
local function along(pos: Vector3, dir: Vector3): CFrame
	return CFrame.lookAt(pos, pos + dir) * CFrame.Angles(-math.pi / 2, 0, 0)
end

type Head = { core: MeshPart?, rim: MeshPart?, tpl: Vector3? }
local function head(el, coreAlpha: number, rimAlpha: number): Head
	local rim =
		Mesh.clone("EpicFlameLance", { Material = Enum.Material.Neon, Color = el.Primary, Transparency = rimAlpha })
	local core =
		Mesh.clone("EpicFlameLance", { Material = Enum.Material.Neon, Color = el.Core, Transparency = coreAlpha })
	return { core = core, rim = rim, tpl = rim and rim.Size }
end
local function placeHead(h: Head, cf: CFrame, len: number)
	if not h.tpl then
		return
	end
	local s = len / h.tpl.Y
	if h.rim then
		h.rim.Size = h.tpl * s * 1.25
		h.rim.CFrame = cf
	end
	if h.core then
		h.core.Size = h.tpl * s * Vector3.new(0.7, 0.92, 0.7)
		h.core.CFrame = cf * CFrame.new(0, -len * 0.04, 0)
	end
end
local function dropHead(h: Head)
	for _, p in ipairs({ h.core, h.rim } :: { any }) do
		if p then
			p:Destroy()
		end
	end
end

local function hand(char: Model, root: BasePart, dir: Vector3): Vector3
	local rh = char:FindFirstChild("RightHand") :: BasePart?
	if rh and rh:IsA("BasePart") then
		return rh.Position + dir * 0.4
	end
	return root.Position + dir * 1.5 + Vector3.new(0, 0.3, 0)
end

-- ===== charge =====

function FireLance.charge(data, windUp: number)
	local base = Flame.charge(data, windUp)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return base
	end
	local el = Common.element(data.spell)
	local h = head(el, 0.2, 0.55)
	local holder, att = Common.anchor(CFrame.new(root.Position), windUp + 1)
	att:Destroy()
	holder.Size = Vector3.new(0.4, HEAD, 0.4)
	local drip = Common.emitter(
		holder,
		Flame.embers(el, {
			Speed = NumberRange.new(1, 3),
			Acceleration = Vector3.new(0, 4, 0),
			Lifetime = NumberRange.new(0.4, 0.8),
			Rate = 18,
		})
	)
	local done = false
	local glinted = false
	Kit.every(function(_dt, t)
		if done then
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local lv = root.CFrame.LookVector
		local dir = Vector3.new(lv.X, 0, lv.Z)
		dir = if dir.Magnitude > 1e-3 then dir.Unit else Vector3.zAxis
		local len = HEAD * 0.6 * (0.2 + 0.8 * (1 - (1 - k) ^ 2))
		local p = hand(char, root, dir)
		local cf = along(p + dir * len * 0.5, dir) * CFrame.Angles(0, t * 6, 0)
		placeHead(h, cf, len)
		holder.CFrame = cf
		holder.Size = Vector3.new(0.4, len, 0.4)
		if not glinted and k >= 0.85 then
			glinted = true
			Kit.starFlash(p + dir * len, el.Secondary, 2.5, 2, { pop = false })
		end
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			done = true
			drip.Enabled = false
			Common.cleanup(holder, 0.8)
			if cancelled and h.rim then
				Kit.flipBurst(
					h.rim.Position,
					"SmokeRoll",
					2,
					Flame.smoke(el.Dark, {
						Size = Common.nseq({ { 0, 0.8 }, { 1, 2.5 } }),
						Speed = NumberRange.new(1, 3),
						Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
						Lifetime = NumberRange.new(0.5, 0.8),
					})
				)
			end
			dropHead(h)
			if base then
				base.stop(cancelled)
			end
		end,
	}
end

-- ===== the dash =====

function FireLance.cast(data)
	local el, spell = Common.element(data.spell)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local dir: Vector3 = data.dir
	local l = spell.Lance or { Reach = 12 }
	local reach: number = l.Reach
	local time: number = spell.DashTime or 0.35
	local budget = Kit.budget.new(root.Position, Kit.isMine(char))
	local lod = budget.lod

	-- the kick-off: a scorched, cracked spot, soot thrown back, a small star
	local g0 = Kit.findGround(root.Position, Vector3.yAxis, 6)
	local feet = if g0 then g0.position else root.Position - Vector3.new(0, 3, 0)
	Kit.starFlash(feet + Vector3.new(0, 0.5, 0), el.Secondary, 5, 2, { pop = false })
	if g0 then
		Ground.scorch(feet, g0.normal, 5, 2.5, 0.1)
		Ground.crack(feet, g0.normal, 4, { glow = el.Primary, glowCore = el.Core, glowTime = 0.8 })
		local _, kickAtt =
			Common.anchor(CFrame.lookAt(feet + Vector3.new(0, 0.6, 0), feet + Vector3.new(0, 0.6, 0) - dir), 1.5)
		Kit.flipBurst(
			kickAtt,
			"SmokeRoll",
			4,
			Flame.smoke(el.Dark, {
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(35, 15),
				Speed = NumberRange.new(8, 14),
				Size = Common.nseq({ { 0, 1.5 }, { 1, 4.5 } }),
				Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.6, 0.9),
			}),
			{ budget = budget }
		)
	end
	Common.sound("DashCast", root)
	Common.sound("FlameCast", root)
	Common.sound("BeamFire", root)

	local function tip(): Vector3
		return root.Position + Vector3.new(0, 0.3, 0) + dir * reach
	end
	local handPart, handAtt = Common.anchor(CFrame.new(hand(char, root, dir)), time + 2)
	local tipPart, tipAtt = Common.anchor(CFrame.new(tip()), time + 2)
	tipPart.Size = Vector3.new(0.6, 0.6, 0.6)
	local beams = Kit.beam(handAtt, tipAtt, {
		el = el,
		color = el.Primary,
		width = 0.32,
		halo = 4,
		brightness = 2.5,
		taper = 0.7,
		segments = 6,
	})
	local h = head(el, 0.05, 0.35)
	local light = Kit.floorLight(root.Position, el.Light, 13, 2, time + 0.3, { budget = budget })
	Kit.starFlash(tip(), WHITE, 6, 2, { pop = false })

	-- real flame streaming back off the head, embers
	local flames = Common.emitter(
		tipPart,
		Flame.loop({
			Size = Common.nseq({ { 0, 1.6 }, { 1, 0.6 } }),
			Transparency = Common.nseq({ { 0, 0.15 }, { 0.7, 0.35 }, { 1, 1 } }),
			Speed = NumberRange.new(2, 5),
			EmissionDirection = Enum.NormalId.Back,
			SpreadAngle = Vector2.new(20, 20),
			Lifetime = NumberRange.new(0.18, 0.28),
			Rate = 60 * lod,
			LockedToPart = false,
		})
	)
	local embers = Common.emitter(
		tipPart,
		Flame.embers(el, {
			Speed = NumberRange.new(6, 14),
			EmissionDirection = Enum.NormalId.Back,
			SpreadAngle = Vector2.new(40, 40),
			Acceleration = Vector3.new(0, 6, 0),
			Lifetime = NumberRange.new(0.3, 0.6),
			Rate = 50 * lod,
		})
	)

	-- a fire wake behind the body, soot rolling off it
	local w0 = Instance.new("Attachment")
	w0.Position = Vector3.new(0, 0.9, 0)
	w0.Parent = handPart
	local w1 = Instance.new("Attachment")
	w1.Position = Vector3.new(0, -0.9, 0)
	w1.Parent = handPart
	local wake = Instance.new("Trail")
	wake.Attachment0 = w0
	wake.Attachment1 = w1
	wake.Lifetime = 0.25
	wake.LightEmission = 1
	wake.FaceCamera = true
	wake.Color = Common.seq(el.Core, el.Secondary, el.Primary)
	wake.Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } })
	wake.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.1 } })
	wake.Parent = handPart
	local soot = Common.emitter(
		handPart,
		Flame.smoke(el.Dark, {
			Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
			Speed = NumberRange.new(0.5, 2),
			Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.5, 0.8),
			Rate = 18 * lod,
		})
	)

	local ended = false
	local nextBlade = 0
	local function finish()
		if ended then
			return
		end
		ended = true
		local at = tipPart.Position
		flames.Enabled = false
		embers.Enabled = false
		soot.Enabled = false
		wake.Enabled = false
		Kit.fade(beams, 0.12)
		dropHead(h)
		-- the head bursts into a ball of real fire
		Kit.starFlash(at, el.Secondary, 6, 2)
		local _, att = Common.anchor(CFrame.new(at), 2)
		Common.burst(
			att,
			Kit.budget.count(5, lod),
			Flame.fire({
				Size = Common.nseq({ { 0, 2 }, { 1, 4.5 } }),
				Transparency = Common.nseq({ { 0, 0.05 }, { 0.7, 0.3 }, { 1, 1 } }),
				Speed = NumberRange.new(4, 9),
				SpreadAngle = Vector2.new(180, 180),
				Drag = 4,
				Acceleration = Vector3.new(0, 8, 0),
				Lifetime = NumberRange.new(0.4, 0.6),
			})
		)
		Common.burst(
			att,
			Kit.budget.count(18, lod),
			Flame.embers(el, {
				Speed = NumberRange.new(10, 24),
				SpreadAngle = Vector2.new(180, 180),
				Acceleration = Vector3.new(0, -12, 0),
				Lifetime = NumberRange.new(0.5, 1),
			})
		)
		Kit.flipBurst(
			at,
			"SmokeRoll",
			3,
			Flame.smoke(el.Dark, {
				Speed = NumberRange.new(1, 4),
				Size = Common.nseq({ { 0, 2 }, { 1, 5 } }),
				Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
				Acceleration = Vector3.new(0, 3, 0),
				Lifetime = NumberRange.new(0.8, 1.2),
			}),
			{ budget = budget }
		)
		Common.cleanup(handPart, 0.6)
		Common.cleanup(tipPart, 0.6)
		Common.sound("OrbImpact", at)
	end
	Kit.every(function(dt, t)
		if ended then
			return false
		end
		if not root.Parent or t > time + 0.12 then
			finish()
			return false
		end
		local hp, tp = hand(char, root, dir), tip()
		handPart.CFrame = CFrame.lookAt(hp, hp + dir)
		tipPart.CFrame = CFrame.lookAt(tp, tp + dir)
		placeHead(h, along(tp + dir * (HEAD * 0.3), dir) * CFrame.Angles(0, t * 10, 0), HEAD)
		local lp = light and light.Parent
		if lp and lp:IsA("BasePart") then
			lp.CFrame = CFrame.new(root.Position)
		end
		-- flame blades peeling off the tip and streak sparks spraying forward
		nextBlade -= dt
		if nextBlade <= 0 then
			nextBlade = if lod >= 1 then 0.05 else 0.1
			Flame.blade(tp, -dir + Vector3.new(0, 0.3, 0), el, {
				len = 2.2,
				time = 0.18,
				vel = -dir * 6,
				alpha = 0.3,
			})
			Kit.sparks(tp, if lod >= 1 then 4 else 2, {
				el = el,
				dir = dir,
				spread = 25,
				speed = { 40, 70 },
				life = { 0.12, 0.25 },
				budget = budget,
			})
		end
		return true
	end)
end

-- ===== the burning path =====

function FireLance.trail(data)
	local blaze = script.Parent:FindFirstChild("BlazeDash")
	if blaze then
		(require(blaze) :: any).trail(data)
	end
	local el = Common.element(data.spell)
	for _, p in ipairs({ data.from, data.to } :: { any }) do
		if typeof(p) == "Vector3" then
			Kit.starFlash(p + Vector3.new(0, 0.6, 0), el.Secondary, 3, 2, { pop = false })
		end
	end
end

-- ===== bodies hit =====

function FireLance.hit(point: Vector3, el, data)
	Flame.hit(point, el)
	local victim = data and data.victim
	if victim then
		Flame.overlay(victim, el, 0)
	end
end

return FireLance
