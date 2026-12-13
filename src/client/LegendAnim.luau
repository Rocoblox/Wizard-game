-- Full-body animation for Legendaries (owner 2026-12-13: "top of the line animations"; the sword "properly held and
-- swings properly"). Unlike CastPose (small offsets on top of walk/idle), a Legendary clip takes over every joint:
-- each frame, after Roblox's own Animator has run (PreSimulation), it writes Motor6D.Transform for the whole body.
-- Drawn on every computer for every caster (players and dummies), like CastPose; nothing is uploaded.
--
-- What makes it look animated rather than posed:
--   - smooth curves through the keys (Catmull-Rom), so the body never stops dead at a key
--   - overlap / follow-through: the far ends of the body (forearms, hands, head, shins, feet) run a few hundredths
--     of a second behind the trunk, so a swing whips through the arm
--   - an optional additive layer (breathing, hovering drift) computed by the clip
--   - two-handed grip: the left arm is solved (2-bone IK) so the left hand stays on the sword's grip under the
--     right hand, whatever the right arm does
--   - blend in / out from whatever the Animator was doing
--
-- A clip: { keys = { { t, pose }, ... }, length, blendIn, blendOut, lag?, add?, free? (a set of joints left to the
--          Animator, e.g. the legs of a caster who walks during the clip) }
--   pose: [joint] = { x, y, z, px?, py?, pz? } in degrees / studs, the same axes as CastPose
--          (S(x, y, z) = turn y first, then x, then z): shoulder x+ raises the arm forward (180 = straight up),
--          z+ lifts the right arm out sideways (left arm z-); elbow x+ bends; wrist x+ tips the hand down;
--          waist x- bends forward, y+ turns the chest left; neck x+ looks up; hip x+ lifts the thigh forward;
--          knee x- bends; Root = the whole body about the hips (x- pitches forward; py- lowers it)
--   pose.<name> = number: a channel (e.g. grip, twoHand, glow) interpolated like the joints and handed to onFrame
--   aimX / aimY / aimZ / aimW: point the held weapon along a body-space direction (x right, y up, z back); the
--          engine turns it in the fist (grip) to the closest it can get, blended by aimW
-- Joints: Root W N R L RE LE RW LW RH LH RK LK RA LA

local RunService = game:GetService("RunService")

local LegendAnim = {}

local rad = math.rad

local JOINTS = {
	-- name, part that holds the Motor6D, motor name; listed parent-first (forward kinematics order)
	{ "Root", "LowerTorso", "Root" },
	{ "W", "UpperTorso", "Waist" },
	{ "N", "Head", "Neck" },
	{ "R", "RightUpperArm", "RightShoulder" },
	{ "RE", "RightLowerArm", "RightElbow" },
	{ "RW", "RightHand", "RightWrist" },
	{ "L", "LeftUpperArm", "LeftShoulder" },
	{ "LE", "LeftLowerArm", "LeftElbow" },
	{ "LW", "LeftHand", "LeftWrist" },
	{ "RH", "RightUpperLeg", "RightHip" },
	{ "RK", "RightLowerLeg", "RightKnee" },
	{ "RA", "RightFoot", "RightAnkle" },
	{ "LH", "LeftUpperLeg", "LeftHip" },
	{ "LK", "LeftLowerLeg", "LeftKnee" },
	{ "LA", "LeftFoot", "LeftAnkle" },
}

-- how far (s) each joint runs behind the trunk (follow-through); a clip may give its own table
local LAG = {
	Root = 0,
	W = 0.015,
	N = 0.05,
	R = 0.025,
	L = 0.025,
	RE = 0.045,
	LE = 0.045,
	RW = 0.06,
	LW = 0.06,
	RH = 0.02,
	LH = 0.02,
	RK = 0.045,
	LK = 0.045,
	RA = 0.07,
	LA = 0.07,
}

local function S(x: number, y: number, z: number): CFrame
	return CFrame.Angles(0, rad(y), 0) * CFrame.Angles(rad(x), 0, rad(z))
end

-- ===== sampling =====

local function channel(v, i: number): number
	if v == nil then
		return 0
	end
	return v[i] or 0
end

-- Catmull-Rom through p0 p1 p2 p3 at u in 0..1 (between p1 and p2), with uneven key spacing handled by scaling the
-- tangents to the segment length (keeps fast snaps fast and long holds calm)
local function cr(
	p0: number,
	p1: number,
	p2: number,
	p3: number,
	t0: number,
	t1: number,
	t2: number,
	t3: number,
	u: number
): number
	local dt = t2 - t1
	local m1 = if t2 - t0 > 1e-4 then (p2 - p0) / (t2 - t0) * dt else 0
	local m2 = if t3 - t1 > 1e-4 then (p3 - p1) / (t3 - t1) * dt else 0
	local u2, u3 = u * u, u * u * u
	return (2 * u3 - 3 * u2 + 1) * p1 + (u3 - 2 * u2 + u) * m1 + (-2 * u3 + 3 * u2) * p2 + (u3 - u2) * m2
end

-- the four keys around time t and the position between the middle two
local function around(keys, t: number)
	local n = #keys
	if t <= keys[1][1] then
		return 1, 1, 1, math.min(2, n), 0
	end
	if t >= keys[n][1] then
		return n, n, n, n, 0
	end
	for i = 1, n - 1 do
		if t <= keys[i + 1][1] then
			local a, b = keys[i][1], keys[i + 1][1]
			return math.max(i - 1, 1), i, i + 1, math.min(i + 2, n), (t - a) / math.max(b - a, 1e-4)
		end
	end
	return n, n, n, n, 0
end

local function sampleValue(keys, t: number, get: (any) -> number): number
	local i0, i1, i2, i3, u = around(keys, t)
	if i1 == i2 then
		return get(keys[i1][2])
	end
	return cr(
		get(keys[i0][2]),
		get(keys[i1][2]),
		get(keys[i2][2]),
		get(keys[i3][2]),
		keys[i0][1],
		keys[i1][1],
		keys[i2][1],
		keys[i3][1],
		u
	)
end

-- A joint's six numbers at time t
local function sampleJoint(keys, name: string, t: number): (number, number, number, number, number, number)
	local out = table.create(6, 0)
	for c = 1, 6 do
		out[c] = sampleValue(keys, t, function(p)
			return channel(p[name], c)
		end)
	end
	return out[1], out[2], out[3], out[4], out[5], out[6]
end

function LegendAnim.channel(clip, name: string, t: number): number
	return sampleValue(clip.keys, t, function(p)
		local v = p[name]
		return if type(v) == "number" then v else (clip.defaults and clip.defaults[name] or 0)
	end)
end

-- every joint's Transform at time t (lag and the additive layer included)
function LegendAnim.sample(clip, t: number): { [string]: CFrame }
	local lag = clip.lag or LAG
	local add = clip.add and clip.add(t) or nil
	local out = {}
	for _, spec in ipairs(JOINTS) do
		local name = spec[1]
		local x, y, z, px, py, pz = sampleJoint(clip.keys, name, t - (lag[name] or 0))
		local a = add and add[name]
		if a then
			x += a[1] or 0
			y += a[2] or 0
			z += a[3] or 0
			px += a[4] or 0
			py += a[5] or 0
			pz += a[6] or 0
		end
		out[name] = CFrame.new(px, py, pz) * S(x, y, z)
	end
	return out
end

-- ===== the body =====

type Rig = { motors: { [string]: Motor6D }, root: BasePart }

local function rigOf(char: Model): Rig?
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local motors = {}
	for _, spec in ipairs(JOINTS) do
		local part = char:FindFirstChild(spec[2])
		local m = part and part:FindFirstChild(spec[3])
		if m and m:IsA("Motor6D") then
			motors[spec[1]] = m
		end
	end
	if not motors.Root or not motors.W then
		return nil
	end
	return { motors = motors, root = root }
end

local function rot(cf: CFrame): CFrame
	return cf - cf.Position
end

-- where every body part is with these Transforms (Part1 = Part0 * C0 * T * C1^-1), without waiting for the engine
local function forward(rig: Rig, T: { [string]: CFrame }): { [string]: CFrame }
	local frames = { HumanoidRootPart = rig.root.CFrame }
	for _, spec in ipairs(JOINTS) do
		local m = rig.motors[spec[1]]
		if m and m.Part0 and m.Part1 then
			local p0 = frames[m.Part0.Name] or m.Part0.CFrame
			frames[m.Part1.Name] = p0 * m.C0 * (T[spec[1]] or CFrame.identity) * m.C1:Inverse()
		end
	end
	return frames
end

-- Two-bone IK for the left arm: Transforms for LeftShoulder / LeftElbow / LeftWrist so the left hand reaches
-- `target` (world position) with the hand turned like `handRot`; the elbow bends toward `pole` (world direction).
local function solveLeftArm(
	rig: Rig,
	frames,
	target: Vector3,
	handRot: CFrame,
	pole: Vector3
): (CFrame?, CFrame?, CFrame?)
	local sh, el, wr = rig.motors.L, rig.motors.LE, rig.motors.LW
	local ut = frames.UpperTorso
	if not (sh and el and wr and ut) then
		return nil, nil, nil
	end
	handRot = rot(handRot)
	local sJoint = ut * sh.C0
	local s = sJoint.Position
	-- the bones as they really are in the parts (R15 arm bones are not exactly along -Y)
	local boneUp = el.C0.Position - sh.C1.Position -- upper arm: shoulder joint -> elbow joint
	local boneLo = wr.C0.Position - el.C1.Position -- forearm: elbow joint -> wrist joint
	local l1, l2 = boneUp.Magnitude, boneLo.Magnitude
	-- aim the wrist joint so that the hand's centre lands on the target
	local wristTarget = target - handRot * -wr.C1.Position
	local d = wristTarget - s
	local dist = math.clamp(d.Magnitude, math.abs(l1 - l2) + 0.05, (l1 + l2) * 0.999)
	local dn = d.Unit
	local cosA = math.clamp((l1 * l1 + dist * dist - l2 * l2) / (2 * l1 * dist), -1, 1)
	local sinA = math.sqrt(1 - cosA * cosA)
	local pp = pole - dn * pole:Dot(dn)
	if pp.Magnitude < 1e-3 then
		local down = -ut.UpVector
		pp = down - dn * down:Dot(dn)
	end
	pp = pp.Unit
	local u = dn * cosA + pp * sinA -- upper arm direction
	local elbowPos = s + u * l1
	local v = (s + dn * dist - elbowPos).Unit -- forearm direction
	local hinge = u:Cross(v)
	if hinge.Magnitude < 1e-3 then
		hinge = ut.RightVector
	end
	hinge = hinge.Unit
	-- the rotation that lays a part's own bone along `dir`, its X along the hinge
	local function lay(bone: Vector3, dir: Vector3): CFrame
		local yl = -bone.Unit
		local xl = Vector3.xAxis - yl * yl.X
		xl = if xl.Magnitude > 1e-3 then xl.Unit else Vector3.zAxis
		local localFrame = CFrame.fromMatrix(Vector3.zero, xl, yl)
		local yw = -dir
		local xw = hinge - yw * hinge:Dot(yw)
		xw = if xw.Magnitude > 1e-3 then xw.Unit else ut.RightVector
		local worldFrame = CFrame.fromMatrix(Vector3.zero, xw, yw)
		return worldFrame * localFrame:Inverse()
	end
	local ua = lay(boneUp, u)
	local la = lay(boneLo, v)
	local tSh = rot(sJoint):Inverse() * ua * rot(sh.C1)
	local uaFrame = rot(sJoint) * tSh * rot(sh.C1):Inverse()
	local eJoint = uaFrame * rot(el.C0)
	local tEl = eJoint:Inverse() * la * rot(el.C1)
	local laFrame = eJoint * tEl * rot(el.C1):Inverse()
	local wJoint = laFrame * rot(wr.C0)
	local tWr = wJoint:Inverse() * handRot * rot(wr.C1)
	return tSh, tEl, tWr
end

-- ===== playing =====

export type Handle = {
	char: Model,
	clip: any,
	t0: number,
	stopAt: number?,
	onFrame: ((frames: any, t: number, ch: (string) -> number) -> ())?,
	twoHand: ((frames: any, t: number) -> (Vector3?, CFrame?))?,
	done: boolean,
	seek: (self: Handle, t: number) -> (),
	stop: (self: Handle, blend: number?) -> (),
	time: (self: Handle) -> number,
}

local playing: { [Model]: Handle } = {}

local function weightAt(h: Handle, t: number, now: number): number
	local clip = h.clip
	local w = math.clamp(t / math.max(clip.blendIn or 0.12, 1e-3), 0, 1)
	local out = clip.blendOut or 0.25
	w = math.min(w, math.clamp((clip.length - t) / out, 0, 1))
	if h.stopAt then
		w = math.min(w, math.clamp(1 - (now - h.stopAt) / (h.stopBlend or 0.15), 0, 1))
	end
	return w * w * (3 - 2 * w)
end

-- Pose the body at clip time t right now (also used to preview a clip in Studio's Edit mode). Returns the frames.
function LegendAnim.pose(char: Model, clip, t: number, w: number?, h: Handle?)
	local rig = rigOf(char)
	if not rig then
		return nil
	end
	local T = LegendAnim.sample(clip, t)
	-- clip.free: joints left to Roblox's Animator (Warlord's Flail walks while it whirls: the legs keep walking)
	if clip.free then
		for name in pairs(clip.free) do
			local m = rig.motors[name]
			if m then
				T[name] = m.Transform
			end
		end
	end
	local frames = forward(rig, T)
	-- "aim"": point the held weapon along a direction given in the body's own space (aimX/Y/Z, x right, y up, z back),
	-- by turning it in the fist (the grip channel) as far as the fist allows; aimW blends grip -> aim
	local gripOverride: number? = nil
	local aimW = LegendAnim.channel(clip, "aimW", t)
	if aimW > 0.001 and frames.RightHand then
		local aim = Vector3.new(
			LegendAnim.channel(clip, "aimX", t),
			LegendAnim.channel(clip, "aimY", t),
			LegendAnim.channel(clip, "aimZ", t)
		)
		if aim.Magnitude > 1e-3 then
			local world = rig.root.CFrame:VectorToWorldSpace(aim.Unit)
			local a = frames.RightHand:VectorToObjectSpace(world)
			local want = math.deg(math.atan2(a.Y, -a.Z)) -- blade in the fist = (0, sin g, -cos g)
			local grip = LegendAnim.channel(clip, "grip", t)
			while want - grip > 180 do
				want -= 360
			end
			while want - grip < -180 do
				want += 360
			end
			gripOverride = grip + (want - grip) * math.clamp(aimW, 0, 1)
		end
	end
	local function ch(name: string): number
		if name == "grip" and gripOverride then
			return gripOverride
		end
		return LegendAnim.channel(clip, name, t)
	end
	-- the left hand on the grip
	local two = ch("twoHand")
	local solver = (h and h.twoHand) or clip.twoHand
	if two > 0.01 and solver then
		local target, handRot = solver(frames, t, ch)
		if target then
			local pole = frames.UpperTorso.UpVector * -1
				+ frames.UpperTorso.RightVector * -0.7
				+ frames.UpperTorso.LookVector * -0.2
			local a, b, c = solveLeftArm(rig, frames, target, handRot or frames.RightHand, pole)
			if a then
				T.L = T.L:Lerp(a, two)
				T.LE = T.LE:Lerp(b, two)
				T.LW = T.LW:Lerp(c, two)
				frames = forward(rig, T)
			end
		end
	end
	local weight = w or 1
	for name, m in pairs(rig.motors) do
		local mine = T[name] or CFrame.identity
		if clip.free and clip.free[name] then
			continue -- (the Animator's own pose stays)
		elseif weight >= 0.999 then
			m.Transform = mine
		else
			m.Transform = m.Transform:Lerp(mine, weight)
		end
	end
	if weight < 0.999 then
		frames = forward(
			rig,
			(function()
				local cur = {}
				for name, m in pairs(rig.motors) do
					cur[name] = m.Transform
				end
				return cur
			end)()
		)
	end
	return frames, ch
end

-- Start a clip on a body now. opts: onFrame(frames, t, ch) runs every frame right after the body is posed (put the
-- sword / wings there, so they never lag a frame behind the hand); twoHand(frames, t, ch) -> (grip point, hand turn)
function LegendAnim.play(char: Model, clip, opts: any?): Handle
	local old = playing[char]
	if old then
		old.done = true
	end
	local o = opts or {}
	local h = {
		char = char,
		clip = clip,
		t0 = os.clock() - (o.startAt or 0),
		stopAt = nil :: number?,
		stopBlend = 0.15,
		onFrame = o.onFrame,
		twoHand = o.twoHand,
		done = false,
	}
	function h.seek(self, t: number)
		self.t0 = os.clock() - t
	end
	function h.stop(self, blend: number?)
		if not self.stopAt then
			self.stopAt = os.clock()
			self.stopBlend = blend or 0.15
		end
	end
	function h.time(self): number
		return os.clock() - self.t0
	end
	playing[char] = h :: any
	return h :: any
end

function LegendAnim.get(char: Model): Handle?
	return playing[char]
end

function LegendAnim.isPlaying(char: Model): boolean
	return playing[char] ~= nil
end

local function finish(char: Model, h: Handle)
	if playing[char] == h then
		playing[char] = nil
	end
	h.done = true
	local rig = rigOf(char)
	if rig then
		for _, m in pairs(rig.motors) do
			m.Transform = CFrame.identity -- the Animator writes over it next frame when it plays something
		end
	end
end

local started = false
function LegendAnim.start()
	if started then
		return
	end
	started = true
	RunService.PreSimulation:Connect(function()
		local now = os.clock()
		for char, h in pairs(playing) do
			if h.done then
				playing[char] = nil
				continue
			end
			if not char.Parent or char:GetAttribute("Ragdolled") then
				finish(char, h)
				continue
			end
			local t = now - h.t0
			local w = weightAt(h, t, now)
			if t >= h.clip.length or (h.stopAt and w <= 0) then
				finish(char, h)
				continue
			end
			local ok, frames, ch = pcall(LegendAnim.pose, char, h.clip, t, w, h)
			if ok and frames and h.onFrame then
				local ok2, err = pcall(h.onFrame, frames, t, ch)
				if not ok2 then
					warn("[LegendAnim] onFrame: " .. tostring(err))
				end
			elseif not ok then
				warn("[LegendAnim] " .. tostring(frames))
				finish(char, h)
			end
		end
	end)
end

LegendAnim.S = S
return LegendAnim
