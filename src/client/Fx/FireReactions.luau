-- Small shared helpers for the Rare Fire Reaction looks (Fx/Steam, Plasma, Firestorm, Lava, Geyser, DarkFlame,
-- SolarFlare; Phase E wave 2). Each spell still draws its own shapes (W-038); this only holds the bits they all
-- need: emitter presets, the once-a-second hit overlay, a palm finder and a lasting "status on a body" handle.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)

local FR = {}

local function merge(base, props)
	for k, v in pairs(props or {}) do
		base[k] = v
	end
	return base
end

-- looping flame flipbook (FireLoop, falls back to FireSim)
function FR.flame(props)
	return merge(Kit.flip("FireLoop", {}), props)
end

-- one-shot fire burst flipbook (FireBurstHD)
function FR.burst(props)
	return merge(Kit.flip("FireBurstHD", {}), props)
end

-- rolling smoke (SmokeRoll): pass the colour; dark smoke by default, self-lit a little so it reads in the dark
function FR.smoke(color: Color3, props)
	return merge(
		Kit.flip("SmokeRoll", { Color = ColorSequence.new(color), LightEmission = 0, LightInfluence = 0.35 }),
		props
	)
end

-- glowing embers drifting in the heat
function FR.embers(el, props)
	local base = Kit.flip("EmberSpecks", {
		Color = Common.seq(el.Core, el.Secondary, el.Primary),
		LightEmission = 1,
		Brightness = 2,
		Size = Common.nseq({ { 0, 0.16 }, { 0.6, 0.1 }, { 1, 0 } }),
		Transparency = Common.nseq({ { 0, 0 }, { 0.8, 0.1 }, { 1, 1 } }),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(0),
	})
	if not Kit.hasFlip("EmberSpecks") then -- the fallback (Specs) is a single dot: no flipbook grid
		base.FlipbookLayout = Enum.ParticleFlipbookLayout.None
		base.FlipbookMode = nil
	end
	return merge(base, props)
end

-- streak sparks along their flight (a stretched square)
function FR.streaks(color: ColorSequence, props)
	return merge({
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.6 }, { 1, 1.8 } }),
		Color = color,
		LightEmission = 1,
		Brightness = 2,
		Size = Common.nseq({ { 0, 0.14 }, { 1, 0 } }),
	}, props)
end

-- The struck body flashes the element's saturated colour (never near-white), at most once a second per body
-- (lingering effects re-hit often: the review of 2026-12-10 asked for once a second max).
local lastOverlay: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any
function FR.overlay(victim: Model?, color: Color3, time: number?)
	if not victim then
		return
	end
	local now = os.clock()
	if now - (lastOverlay[victim] or -10) < 1 then
		return
	end
	lastOverlay[victim] = now
	Kit.hitOverlay(victim, color, time)
end

-- the open right palm (R15), or the spell's Source point
function FR.palm(char: Model, spellId: string, out: number?): Vector3?
	local hand = char:FindFirstChild("RightHand") :: BasePart?
	if hand and hand:IsA("BasePart") then
		local cf = hand.CFrame
		local dir = (-cf.RightVector + Vector3.yAxis * 0.6).Unit
		return cf.Position - cf.UpVector * 0.15 + dir * (hand.Size.X * 0.5 + (out or 0.4))
	end
	return Common.castPoint(char, spellId)
end

-- the left palm (R15), mirrored
function FR.leftPalm(char: Model, out: number?): Vector3?
	local hand = char:FindFirstChild("LeftHand") :: BasePart?
	if hand and hand:IsA("BasePart") then
		local cf = hand.CFrame
		local dir = (cf.RightVector + Vector3.yAxis * 0.6).Unit
		return cf.Position - cf.UpVector * 0.15 + dir * (hand.Size.X * 0.5 + (out or 0.4))
	end
	return nil
end

-- the ground under a point (skips bodies and effects); returns position, normal
function FR.ground(pos: Vector3, reach: number?): (Vector3, Vector3)
	local g = Kit.findGround(pos + Vector3.new(0, 2, 0), Vector3.yAxis, (reach or 10) + 2)
	if g then
		return g.position, g.normal
	end
	return pos - Vector3.new(0, 3, 0), Vector3.yAxis
end

-- A lasting look on a body that can be refreshed without stacking (Lava's pool re-lights its burn every half
-- second; Dark Flame's burn lasts 7 s). make(torso) -> { emitters } is called once; a refresh only moves the end.
local lasting: { [string]: { [Instance]: { untilT: number, list: { Instance } } } } = {}
function FR.lasting(key: string, victim: Model, time: number, make: (BasePart) -> { Instance })
	if time <= 0 then
		return
	end
	local torso = (victim:FindFirstChild("UpperTorso") or victim:FindFirstChild("HumanoidRootPart")) :: BasePart?
	if not torso then
		return
	end
	local per = lasting[key]
	if not per then
		per = setmetatable({}, { __mode = "k" }) :: any
		lasting[key] = per
	end
	local cur = per[victim]
	local untilT = os.clock() + time
	if cur and cur.list[1] and cur.list[1].Parent then
		cur.untilT = math.max(cur.untilT, untilT)
		return
	end
	local entry = { untilT = untilT, list = make(torso) }
	per[victim] = entry
	Kit.every(function()
		if os.clock() < entry.untilT and torso.Parent then
			return true
		end
		if per[victim] == entry then
			per[victim] = nil
		end
		Kit.fade(entry.list, 0.3)
		return false
	end)
end

return FR
