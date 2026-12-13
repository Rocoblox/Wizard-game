-- Tractor Beam look (Rare Technique, Beam + Hook, cast in Arcane, Source "BothHands", pose "TractorBeam"; Phase E
-- wave 2). "A beam that slowly drags the target to you" (Wizard Combo Spells §5 row 17). Server: Forms/TractorBeam
-- (a beam from both palms catches the first body it touches, then drags it slowly to the caster, Hook-style shoves,
-- hurting it every DamageEvery, until the time is up or the hold breaks).
--
-- Charge (Charge.luau OWN -> TractorBeam.charge): both palms pushed forward, the Arcane charge forming between them
--   with a gold ring in its cage.
-- Miss (SpellStep "miss"): a star at the hands; the beam shoots out to where it stopped (white core, cyan rim, soft
--   blue halo), two thin rings ride out along it, sparks where it ends; it thins away.
-- Latch (SpellStep "latch"): a star on the caught body and the hook sound; then, for as long as it holds, the beam
--   runs from between the caster's hands to the body, bending a little as they move; thin rings slide along it
--   from the body to the hands one after another (the pull), shrinking as they come; a cage of two thin rings turns
--   round the held body, dust drags at its feet, a small light rides with it.
-- Release (SpellStep "release"): the cage flings open, the beam thins and snaps off, a small star, a navy puff.
-- Bodies hit flash blue at most once a second (server "BodyHit" -> TractorBeam.hit).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local TechniqueFx = require(script.Parent.TechniqueFx)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local TractorBeam = {}

local WHITE = Arcane.WHITE
local GOLD = Arcane.GOLD

type State = { alive: boolean, release: () -> () }
local states: { [string]: State } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

local function betweenHands(char: Model, spellId: string): Vector3?
	local rh = char:FindFirstChild("RightHand") :: BasePart?
	local lh = char:FindFirstChild("LeftHand") :: BasePart?
	if rh and lh and rh:IsA("BasePart") and lh:IsA("BasePart") then
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local fwd = if root and root:IsA("BasePart") then root.CFrame.LookVector * 0.5 else Vector3.zero
		return (rh.Position + lh.Position) / 2 + fwd
	end
	return Common.castPoint(char, spellId)
end

-- ===== charge =====

function TractorBeam.charge(data, windUp: number)
	return Arcane.palmCharge(data, windUp, {
		size = 0.5,
		rings = 3,
		cage = 1.8,
		gold = true,
		point = function(c: Model, _r: number)
			return betweenHands(c, data.spell)
		end,
	})
end

-- a thin ring lying across the beam (its Y along the beam) sliding from `a` to `b`, shrinking and thinning
local function slideRing(a: () -> Vector3?, b: () -> Vector3?, r0: number, r1: number, time: number, color: Color3)
	local p = Arcane.neon("RingThin", color, 0.2)
	if not p then
		return
	end
	local tpl = p.Size
	Kit.every(function(_dt, t)
		local k = t / time
		local pa, pb = a(), b()
		if k >= 1 or not pa or not pb then
			p:Destroy()
			return false
		end
		local e = k * k * (3 - 2 * k)
		local d = pb - pa
		local at = pa + d * e
		local r = r0 + (r1 - r0) * e
		local s = r / (tpl.X / 2)
		p.Size = Vector3.new(tpl.X * s, math.max(tpl.Y * (1.4 - k), 0.02), tpl.Z * s)
		p.CFrame = if d.Magnitude > 1e-3 then Mesh.along(at, d.Unit) else CFrame.new(at)
		p.Transparency = 0.2 + 0.8 * math.max(0, (k - 0.6) / 0.4)
		return true
	end)
end

-- ===== miss =====

function TractorBeam.miss(data)
	local el = Common.element(data.spell)
	local origin: Vector3 = data.origin
	local point: Vector3 = data.point
	local time: number = data.time or 0.35
	local budget = Kit.budget.new(origin, Kit.isMine(data.caster))
	Kit.starFlash(origin, el.Secondary, 6, 3)
	Common.sound("BeamFire", origin)
	local _, a0 = Common.anchor(CFrame.new(origin), time + 0.5)
	local _, a1 = Common.anchor(CFrame.new(point), time + 0.5)
	local beams = Kit.beam(a0, a1, { el = el, width = 0.28, halo = 4, brightness = 2.5 })
	for i = 0, 1 do
		task.delay(i * 0.08, function()
			slideRing(function()
				return origin
			end, function()
				return point
			end, 1.2, 0.6, 0.25, if i == 0 then WHITE else el.Secondary)
		end)
	end
	Kit.starFlash(point, el.Secondary, 3, 2, { pop = false })
	local d = point - origin
	Kit.sparks(point, 10, {
		el = el,
		dir = if d.Magnitude > 1e-3 then -d.Unit else nil,
		spread = 60,
		speed = { 12, 30 },
		budget = budget,
	})
	task.delay(time, function()
		Kit.fade(beams, 0.12)
	end)
end

-- ===== latch: the hold =====

function TractorBeam.latch(data)
	local el = Common.element(data.spell)
	local char: Model = data.caster
	local victim = data.victim
	local time: number = data.time or 2
	local vRoot = typeof(victim) == "Instance" and Targets.root(victim)
	if not vRoot then
		return
	end
	local budget = Kit.budget.new(vRoot.Position, Kit.isMine(char, victim))
	local lod = budget.lod
	local old = states[key(data)]
	if old then
		old.release()
	end
	local function hands(): Vector3?
		if not char.Parent then
			return nil
		end
		return betweenHands(char, data.spell)
	end
	local function body(): Vector3?
		return if vRoot.Parent then vRoot.Position else nil
	end

	local start = hands() or data.origin
	Kit.starFlash(start, el.Secondary, 6, 3)
	Kit.starFlash(vRoot.Position, WHITE, 6, 2)
	Common.sound("HookGrab", vRoot.Position)
	Common.sound("BeamFire", start)

	local handPart, handAtt = Common.anchor(CFrame.new(start), time + 3)
	local bodyPart, bodyAtt = Common.anchor(CFrame.new(vRoot.Position), time + 3)
	local beams = Kit.beam(handAtt, bodyAtt, { el = el, width = 0.24, halo = 5, brightness = 2.5, segments = 12 })
	local cage = Arcane.gyro({
		count = 2,
		colors = { WHITE, el.Secondary },
		radius = 2.2,
		alpha = 0.35,
		spin = 5,
		centre = function()
			return body()
		end,
	})
	local light = Kit.floorLight(vRoot.Position, el.Light, 10, 1.3, time + 0.3, { budget = budget })
	-- dust dragged at the held body's feet
	local _, dustAtt = Common.anchor(CFrame.new(vRoot.Position - Vector3.new(0, 2.8, 0)), time + 3)
	local dustPart = dustAtt.Parent :: BasePart
	local g = Kit.findGround(vRoot.Position, Vector3.yAxis, 8)
	local dust = Common.emitter(
		dustAtt,
		Kit.flip("DustBurst", {
			Color = ColorSequence.new((if g then g.color else Arcane.DUST):Lerp(Arcane.DUST, 0.6)),
			Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(60, 20),
			Size = Common.nseq({ { 0, 0.8 }, { 1, 2.2 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.6 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.6, 0.9),
			Rate = if lod >= 0.5 then 10 else 4,
			LightInfluence = 0,
		})
	)

	local state: State = { alive = true, release = function() end }
	states[key(data)] = state
	local nextRing = 0
	function state.release()
		if not state.alive then
			return
		end
		state.alive = false
		if states[key(data)] == state then
			states[key(data)] = nil
		end
		local at = body() or bodyPart.Position
		cage.burst(4, 0.25)
		Kit.fade(beams, 0.12)
		dust.Enabled = false
		if light then
			Kit.fade(light, 0.2)
		end
		Kit.starFlash(at, el.Secondary, 4, 2, { pop = false })
		Kit.flipBurst(
			at,
			"SmokeRoll",
			2,
			Arcane.smoke(el.Dark, {
				Speed = NumberRange.new(1, 3),
				Size = Common.nseq({ { 0, 1.5 }, { 1, 3.5 } }),
				Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.5, 0.8),
			})
		)
		Common.cleanup(handPart, 0.4)
		Common.cleanup(bodyPart, 0.4)
		Common.cleanup(dustPart, 1.2)
	end

	Kit.every(function(dt, t)
		if not state.alive then
			return false
		end
		local h, b = hands(), body()
		if not h or not b or t > time + 1 then -- gone, or the release never came
			state.release()
			return false
		end
		handPart.CFrame = CFrame.new(h)
		bodyPart.CFrame = CFrame.new(b)
		dustPart.CFrame = CFrame.new(b - Vector3.new(0, 2.8, 0))
		local lp = light and light.Parent
		if lp and lp:IsA("BasePart") then
			lp.CFrame = CFrame.new(b)
		end
		-- the beam bends a little and trembles
		local wob = math.sin(t * 7) * 0.8
		for i, beam in ipairs(beams) do
			beam.CurveSize0 = wob
			beam.CurveSize1 = -wob
			local w = 0.24 * (if i == 1 then 1 elseif i == 2 then 2 else 5) * (0.9 + 0.15 * math.sin(t * 30))
			beam.Width0 = w
			beam.Width1 = w
		end
		-- rings sliding from the body to the hands (the pull)
		nextRing -= dt
		if nextRing <= 0 then
			nextRing = if lod >= 1 then 0.14 else 0.25
			slideRing(body, hands, 1.6, 0.35, 0.45, if math.random() < 0.25 then GOLD else el.Secondary)
		end
		return true
	end)
end

function TractorBeam.release(data)
	local state = states[key(data)]
	if state then
		state.release()
	end
end

function TractorBeam.hit(point: Vector3, el, data)
	TechniqueFx.bodyHit(point, el, data, 1)
end

return TractorBeam
