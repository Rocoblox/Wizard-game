-- Shared pieces for the Legendary looks from batch 1 on (W-069: Heaven's Lance, Cleaver of Ruin, Throne Hammer,
-- Infernal Frenzy). Not a spell module itself. Seraph's Verdict and Reaper's Harvest keep their own copies.
--
--   LegendKit.startAnim(char, clip, at, opts?) / endAnim(char, blend?)   a LegendClips clip on every computer; the
--        caster's own body stops auto-turning while it plays. Things that must sit on the body (weapons, wings) are
--        placed right after the body is posed each frame (LegendKit.follow), so they never lag behind the hand.
--   LegendKit.follow(char, fn(frames?, ch)) -> stop()   fn runs every frame with the posed part frames (nil when no
--        clip plays: it then reads the live parts) and the clip's channels
--   LegendKit.weapon(char, parts, opts) -> handle   a held weapon built from Blender meshes, grows into the fist in
--        0.18 s; handle:remove("fade" | "shatter" | "crumble" | "cool")
--   LegendKit.body(char, pieces, opts) -> handle   wings / halo / horns on the torso or head; unfurl, beat, remove
--   LegendKit.cinematic(name, total, offsetAt(t) -> CFrame?) and LegendKit.shake(strength, time?)  caster's camera
--   LegendKit.moveBody(root, total, pathAt(t) -> Vector3, face?)   the caster's own computer moves its own body
--   LegendKit.aura(char, color, rim, time?)   the 3 s fading aura after a cast (W-066)

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local LegendAnim = require(script.Parent.Parent.LegendAnim)

local LegendKit = {}

local rad = math.rad
-- a weapon's +Y along the fist's -Z (out of the thumb side), like LegendClips.Seraph / Reaper
local BASE = CFrame.Angles(rad(-90), 0, 0) * CFrame.Angles(0, rad(90), 0)

-- The weapon's origin (where the hand grips) for a hand at `hand`, turned `grip` degrees in the fist and `turn`
-- degrees about its own long axis (turn 180: the blade / head faces the way the weapon points from the thumb side,
-- the same as the Reaper's scythe).
function LegendKit.weaponFrame(hand: CFrame, grip: number, turn: number?): CFrame
	return hand
		* CFrame.new(0, -0.05, 0)
		* CFrame.Angles(rad(grip), 0, 0)
		* BASE
		* CFrame.Angles(0, rad(90 + (turn or 0)), 0)
end

function LegendKit.isMine(char: Instance?): boolean
	local p = Players.LocalPlayer
	return p ~= nil and char ~= nil and char == p.Character
end

function LegendKit.key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

function LegendKit.meshPart(name: string, props): BasePart
	local p = Mesh.clone(name, props)
	if p then
		return p
	end
	return Common.part({ Size = Vector3.one, Color = props.Color, Material = props.Material })
end

-- play `name` at `at` after `delay` s (skipped if `at` is a part that has gone)
function LegendKit.sfx(name: string, at: Vector3 | Instance, delay: number?): Sound?
	if not delay or delay <= 0 then
		return Common.sound(name, at)
	end
	task.delay(delay, function()
		if typeof(at) == "Instance" and not at.Parent then
			return
		end
		Common.sound(name, at)
	end)
	return nil
end

-- ===== following the posed body =====

type Follower = (frames: any?, ch: (string) -> number) -> ()
local followers: { [Instance]: { Follower } } = {}
local anims: { [Instance]: any } = {}

local function zero(_: string): number
	return 0
end

local function runFollowers(char: Instance, frames: any?, ch)
	local list = followers[char]
	if not list then
		return
	end
	for _, fn in ipairs(table.clone(list)) do
		local ok, err = pcall(fn, frames, ch)
		if not ok then
			warn("[LegendKit] " .. tostring(err))
		end
	end
end

function LegendKit.follow(char: Instance, fn: Follower): () -> ()
	local list = followers[char]
	if not list then
		list = {}
		followers[char] = list
	end
	table.insert(list, fn)
	return function()
		local l = followers[char]
		if l then
			local i = table.find(l, fn)
			if i then
				table.remove(l, i)
			end
			if #l == 0 then
				followers[char] = nil
			end
		end
	end
end

-- (no clip playing on a body: its followers still run each frame from the live parts)
RunService.PreSimulation:Connect(function()
	for char in pairs(followers) do
		if not char.Parent then
			followers[char] = nil
		elseif not LegendAnim.get(char :: Model) then
			runFollowers(char, nil, zero)
		end
	end
end)

function LegendKit.endAnim(char: Instance, blend: number?)
	local h = anims[char]
	anims[char] = nil
	if h and LegendAnim.get(char :: Model) == h then
		h:stop(blend or 0.2)
	end
	if LegendKit.isMine(char) then
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.AutoRotate = true
		end
	end
end

-- start (or jump to `at` in) a clip; opts.restart forces a new clip
function LegendKit.startAnim(char: Model, clip, at: number, opts: any?)
	local o = opts or {}
	local h = anims[char]
	if h and not o.restart and LegendAnim.get(char) == h then
		h:seek(at)
		return h
	end
	h = LegendAnim.play(char, clip, {
		startAt = at,
		onFrame = function(frames, _t, ch)
			runFollowers(char, frames, ch)
		end,
		twoHand = o.twoHand,
	})
	anims[char] = h
	if LegendKit.isMine(char) then
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.AutoRotate = false
		end
	end
	task.delay(clip.length - at + 0.1, function()
		if anims[char] == h then
			LegendKit.endAnim(char)
		end
	end)
	return h
end

local function partFrame(frames: any?, char: Instance, name: string): CFrame?
	if frames and frames[name] then
		return frames[name]
	end
	local p = char:FindFirstChild(name) :: BasePart?
	return if p then p.CFrame else nil
end
LegendKit.partFrame = partFrame

-- ===== removing pieces =====

-- light shards flying out of a set of parts and fading (angel weapons and wings)
local function shatter(parts: { BasePart }, color: Color3, core: Color3)
	local n = 0
	for _, p in ipairs(parts) do
		if p.Parent then
			local cf, sz = p.CFrame, p.Size
			for _ = 1, math.clamp(math.floor(sz.Magnitude * 1.5), 3, 10) do
				n += 1
				if n > 40 then
					break
				end
				local at = (cf * CFrame.new(
					(math.random() - 0.5) * sz.X,
					(math.random() - 0.5) * sz.Y,
					(math.random() - 0.5) * sz.Z
				)).Position
				local shard = Common.part({
					Size = Vector3.new(0.08, 0.08, 0.5 + math.random() * 0.6),
					Material = Enum.Material.Neon,
					Color = if math.random() < 0.4 then core else color,
					CFrame = CFrame.lookAt(
						at,
						at + Vector3.new(math.random() - 0.5, math.random() - 0.2, math.random() - 0.5)
					),
				})
				local vel = Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5) * 14
				local pos = at
				local life = 0.4 + math.random() * 0.4
				Kit.every(function(dt, t)
					if not shard.Parent then
						return false
					end
					if t >= life then
						shard:Destroy()
						return false
					end
					vel = vel * (1 - 3 * dt) + Vector3.new(0, 4 * dt, 0)
					pos += vel * dt
					if vel.Magnitude > 0.05 then
						shard.CFrame = CFrame.lookAt(pos, pos + vel)
					end
					shard.Transparency = t / life
					return true
				end)
				Common.cleanup(shard, life + 0.3)
			end
		end
	end
end
LegendKit.shatter = shatter

-- ash flakes and embers falling off a set of parts (demon weapons)
local function crumble(parts: { BasePart }, ash: Color3, ember: Color3)
	local n = 0
	for _, p in ipairs(parts) do
		if p.Parent then
			local cf, sz = p.CFrame, p.Size
			for _ = 1, 6 do
				n += 1
				if n > 36 then
					break
				end
				local at = (cf * CFrame.new(
					(math.random() - 0.5) * sz.X,
					(math.random() - 0.5) * sz.Y,
					(math.random() - 0.5) * sz.Z
				)).Position
				local glow = math.random() < 0.3
				local flake = Common.part({
					Size = Vector3.new(0.25, 0.03, 0.18) * (0.6 + math.random()),
					Color = if glow then ember else ash,
					Material = if glow then Enum.Material.Neon else Enum.Material.SmoothPlastic,
					CFrame = CFrame.new(at) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6),
				})
				local vel = Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5) * 6
				local spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 8
				local life = 1 + math.random() * 0.8
				local pos, rot = at, flake.CFrame - flake.Position
				Kit.every(function(dt, t)
					if not flake.Parent then
						return false
					end
					if t >= life then
						flake:Destroy()
						return false
					end
					vel = vel * (1 - 2 * dt) + Vector3.new(0, -4 * dt, 0)
					pos += vel * dt
					rot = rot * CFrame.Angles(spin.X * dt, spin.Y * dt, spin.Z * dt)
					flake.CFrame = CFrame.new(pos) * rot
					flake.Transparency = math.clamp((t / life - 0.5) * 2, 0, 1)
					return true
				end)
				Common.cleanup(flake, life + 0.3)
			end
		end
	end
end
LegendKit.crumble = crumble

-- ===== a held weapon =====

-- parts: { { name, off: Vector3 (group offset, scale 1), props, kind? } }
-- opts: scale, hand ("RightHand" | "LeftHand"), gripCh / turnCh (channel names, default "grip" / "turn"),
--       grip / turn (used when no clip plays), life, colors = { shard, core, ash, ember } for removing,
--       onFrame(handle, t) (colour changes while held)
function LegendKit.weapon(char: Model, parts, opts)
	local scale = opts.scale or 1
	local hand = opts.hand or "RightHand"
	local h = { pieces = {}, byName = {}, alive = true }
	for _, d in ipairs(parts) do
		local p = LegendKit.meshPart(d.name, d.props)
		local size = p.Size * scale
		p.Size = size * 0.2
		local pc = { part = p, off = d.off * scale, size = size, kind = d.kind, name = d.name }
		table.insert(h.pieces, pc)
		h.byName[d.name] = pc
		Common.cleanup(p, opts.life or 9)
	end
	local t0 = os.clock()
	local stop
	function h.remove(_self, style: string?)
		if not h.alive then
			return
		end
		h.alive = false
		stop()
		local list = {}
		for _, pc in ipairs(h.pieces) do
			table.insert(list, pc.part)
		end
		local c = opts.colors or {}
		if style == "shatter" then
			shatter(list, c.shard or Color3.new(1, 1, 1), c.core or Color3.new(1, 1, 1))
			Kit.fade(list, 0.15)
		elseif style == "crumble" then
			crumble(list, c.ash or Color3.fromRGB(86, 80, 78), c.ember or Color3.fromRGB(255, 96, 30))
			for i, p in ipairs(list) do
				task.delay((#list - i) * 0.05, function()
					if p.Parent then
						p.Material = Enum.Material.Slate
						Common.tween(p, 0.25, { Color = c.ash or Color3.fromRGB(86, 80, 78) })
						Kit.fade(p, 0.45, { delay = 0.1 })
					end
				end)
			end
		else
			Kit.fade(list, 0.2)
		end
	end
	stop = LegendKit.follow(char, function(frames, ch)
		if not h.alive then
			return
		end
		local hf = partFrame(frames, char, hand)
		if not hf then
			return
		end
		local playing = frames ~= nil
		local grip = if playing then ch(opts.gripCh or "grip") else (opts.grip or -90)
		local turn = if playing then ch(opts.turnCh or "turn") else (opts.turn or 180)
		local f = LegendKit.weaponFrame(hf, grip, turn)
		local t = os.clock() - t0
		local g = math.clamp(t / 0.18, 0, 1)
		g = 0.2 + 0.8 * (1 - (1 - g) ^ 3)
		for _, pc in ipairs(h.pieces) do
			pc.part.Size = pc.size * g
			pc.part.CFrame = f * CFrame.new(pc.off * g)
		end
		if opts.onFrame then
			opts.onFrame(h, t)
		end
	end)
	-- (a body that leaves: the parts go with it)
	task.spawn(function()
		while h.alive do
			if not char.Parent then
				h:remove("fade")
				return
			end
			task.wait(0.25)
		end
	end)
	return h
end

-- ===== wings, halo, horns =====

-- The torso's back: the root of wings.
local function backFrame(frames: any?, char: Instance): CFrame?
	local t = partFrame(frames, char, "UpperTorso") or partFrame(frames, char, "Torso")
	return if t then t * CFrame.new(0, 0.35, 0.55) else nil
end

-- pieces: { { name, off, props, at = "back" | "head", side? (wings: -1 left, 1 right), scale?, spread? (radians the
--   wing opens outward, default 0.3), beat? (amplitude, default 0.14), rest? (CFrame after the offset, for halos /
--   visors), spin? (radians/s about the piece's own Y), grow? (s, default 0.3) } }
-- opts: life
function LegendKit.body(char: Model, pieces, opts: any?)
	local o = opts or {}
	local h = { pieces = {}, alive = true, extra = {} :: { Instance } }
	for _, d in ipairs(pieces) do
		local p = LegendKit.meshPart(d.name, d.props)
		local s = d.scale or 1
		local size = p.Size * s
		p.Size = size * 0.15
		table.insert(h.pieces, { part = p, d = d, size = size, off = d.off * s })
		Common.cleanup(p, o.life or 9)
	end
	local t0 = os.clock()
	local stop
	function h.remove(_self, style: string?, colors: any?)
		if not h.alive then
			return
		end
		h.alive = false
		stop()
		local list = {}
		for _, pc in ipairs(h.pieces) do
			table.insert(list, pc.part)
		end
		local c = colors or {}
		if style == "shatter" then
			shatter(list, c.shard or Color3.new(1, 1, 1), c.core or Color3.new(1, 1, 1))
			Kit.fade(list, 0.2)
		elseif style == "crumble" then
			crumble(list, c.ash or Color3.fromRGB(86, 80, 78), c.ember or Color3.fromRGB(255, 96, 30))
			Kit.fade(list, 0.45)
		else
			Kit.fade(list, 0.4)
		end
		for _, x in ipairs(h.extra) do
			if x:IsA("ParticleEmitter") then
				x.Enabled = false
				Common.cleanup(x, 2)
			elseif x:IsA("BasePart") then
				Kit.fade(x, 0.3)
			else
				x:Destroy()
			end
		end
	end
	stop = LegendKit.follow(char, function(frames, _ch)
		if not h.alive then
			return
		end
		local t = os.clock() - t0
		local back = backFrame(frames, char)
		local head = partFrame(frames, char, "Head")
		for _, pc in ipairs(h.pieces) do
			local d = pc.d
			local k = math.clamp(t / (d.grow or 0.3), 0, 1)
			local open = if k < 1 then 1 - (1 - k) ^ 3 * (1 + 1.8 * k) else 1
			local sc = math.max(open, 0.15)
			if d.at == "head" then
				if head then
					local spin = CFrame.Angles(0, t * (d.spin or 0), 0)
					pc.part.Size = pc.size * sc
					pc.part.CFrame = head * CFrame.new(pc.off * sc) * (d.rest or CFrame.identity) * spin
				end
			elseif back then
				local side = d.side or 0
				local beat = math.sin(t * (d.beatSpeed or 4.2)) * (d.beat or 0.14)
				local spread = d.spread or 0.3
				local turn = CFrame.Angles(d.tilt or 0, side * (spread + beat * 0.6), side * beat)
				pc.part.Size = pc.size * sc
				pc.part.CFrame = back * (d.rest or CFrame.identity) * turn * CFrame.new(pc.off * sc)
			end
		end
	end)
	return h
end

-- ===== camera (the caster's own screen) =====

local shakeUntil, shakeStrength, shakeLen = 0, 0, 0.5
function LegendKit.shake(strength: number, time: number?)
	shakeStrength = strength
	shakeLen = time or 0.5
	shakeUntil = os.clock() + shakeLen
	local name = "LegendKitShake"
	pcall(RunService.UnbindFromRenderStep, RunService, name)
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 2, function()
		local now = os.clock()
		if now >= shakeUntil then
			RunService:UnbindFromRenderStep(name)
			return
		end
		local cam = workspace.CurrentCamera
		local a = shakeStrength * (shakeUntil - now) / shakeLen * 0.5
		cam.CFrame *= CFrame.new((math.random() - 0.5) * a, (math.random() - 0.5) * a, 0)
	end)
end

-- offsetAt(t) -> CFrame (in the camera's own space: translation only, the default camera reads its own rotation)
function LegendKit.cinematic(name: string, total: number, offsetAt: (number) -> CFrame)
	local cam = workspace.CurrentCamera
	local t0 = os.clock()
	pcall(RunService.UnbindFromRenderStep, RunService, name)
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 1, function()
		local t = os.clock() - t0
		if t > total then
			RunService:UnbindFromRenderStep(name)
			return
		end
		cam.CFrame = cam.CFrame * offsetAt(t)
	end)
end

-- ===== moving the caster's own body =====

function LegendKit.moveBody(root: BasePart, total: number, pathAt: (number) -> Vector3, face: Vector3?, name: string?)
	local att = root:FindFirstChild("RootAttachment") :: Attachment?
	if not att then
		return
	end
	local lv = Instance.new("LinearVelocity")
	lv.Name = name or "LegendVelocity"
	lv.Attachment0 = att
	lv.MaxForce = 1e6
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.Parent = root
	if face then
		local f = Vector3.new(face.X, 0, face.Z)
		if f.Magnitude > 0.1 then
			root.CFrame = CFrame.lookAt(root.Position, root.Position + f)
		end
	end
	Kit.every(function(dt, t)
		if t >= total or not root.Parent then
			lv:Destroy()
			if root.Parent then
				root.AssemblyLinearVelocity = Vector3.new(0, -10, 0)
			end
			return false
		end
		local a = pathAt(t)
		local b = pathAt(math.min(t + dt, total))
		lv.VectorVelocity = (b - a) / math.max(dt, 1 / 120) + (a - root.Position) * 8
		return true
	end)
end

-- ===== the 3 s aura after a cast (W-066) =====

function LegendKit.aura(char: Model, color: Color3, rim: Color3, time: number?)
	local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
	if not torso then
		return
	end
	local life = time or 3
	local em = Common.emitter(torso, {
		Texture = Common.Tex.Sparkle,
		Color = ColorSequence.new(color, rim),
		Size = Common.nseq({ { 0, 0.3 }, { 1, 0 } }),
		Lifetime = NumberRange.new(0.6, 1.1),
		Speed = NumberRange.new(1, 3),
		Acceleration = Vector3.new(0, 4, 0),
		SpreadAngle = Vector2.new(180, 180),
		Rate = 16,
	})
	local hl = Instance.new("Highlight")
	hl.FillTransparency = 1
	hl.OutlineColor = color
	hl.OutlineTransparency = 0.3
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Adornee = char
	hl.Parent = Common.Folder
	Common.tween(hl, life, { OutlineTransparency = 1 })
	Common.cleanup(hl, life + 0.1)
	task.delay(life, function()
		em.Enabled = false
		Common.cleanup(em, 1.5)
	end)
end

-- ===== a lightning bolt =====

-- A bolt from `top` to `bottom`: a few jagged glowing arcs round a straight white core that flashes and thins out.
-- opts: width (default 0.6), life (default 0.25), branches (default 3), core (Color3, default white)
function LegendKit.bolt(top: Vector3, bottom: Vector3, color: Color3, opts: any?)
	local o = opts or {}
	local width = o.width or 0.6
	local life = o.life or 0.25
	local len = (top - bottom).Magnitude
	local segs = math.clamp(math.floor(len / 6), 4, 14)
	Common.arc(top, bottom, o.core or Color3.new(1, 1, 1), width, life, len * 0.06, segs)
	Common.arc(top, bottom, color, width * 1.8, life * 1.2, len * 0.09, segs)
	for _ = 1, o.branches or 3 do
		local k = 0.2 + math.random() * 0.6
		local from = top:Lerp(bottom, k)
		local out = Vector3.new(math.random() - 0.5, -0.6, math.random() - 0.5).Unit
			* len
			* (0.12 + math.random() * 0.15)
		Common.arc(from, from + out, color, width * 0.6, life * 0.8, nil, 4)
	end
	local mid = (top + bottom) / 2
	local core = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(len, width * 2.2, width * 2.2),
		CFrame = CFrame.lookAt(mid, bottom) * CFrame.Angles(0, math.rad(90), 0),
		Color = o.core or Color3.new(1, 1, 1),
		Transparency = 0.1,
	})
	Kit.fade(core, life * 1.4, { thin = "YZ" })
end

-- ===== a thin ring of any size =====

-- A ring of `r` studs at `point` (lying flat), `width` studs wide whatever its size: `n` short glowing bars.
-- Returns the bars (fade them with Kit.fade).
function LegendKit.ring(
	point: Vector3,
	r: number,
	width: number,
	color: Color3,
	transparency: number?,
	n: number?
): { BasePart }
	local count = n or math.clamp(math.floor(r * 1.2), 16, 64)
	local bars = {}
	local len = 2 * math.pi * r / count * 1.08
	for i = 1, count do
		local a = (i - 0.5) / count * math.pi * 2
		local p = point + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		local bar = Common.part({
			Size = Vector3.new(width, 0.08, len),
			CFrame = CFrame.lookAt(p, p + Vector3.new(-math.sin(a), 0, math.cos(a))),
			Color = color,
			Transparency = transparency or 0.2,
		})
		Common.cleanup(bar, 10)
		table.insert(bars, bar)
	end
	return bars
end

-- ===== a warning circle on the ground =====

-- A circle of `r` studs at `point` with a sigil mesh turning in it, its edge pulsing, rings closing in to the middle
-- every `every` s. Returns a handle: :finish(time?) fades it; it ends by itself after `life`.
-- opts: sigil (mesh name), color, core, dark (floor colour), life, every (default 0.45), spin (rad/s, default 0.6),
--       budget lod
function LegendKit.circle(point: Vector3, normal: Vector3, r: number, opts)
	local life = opts.life or 3
	local base = CFrame.lookAt(point, point + normal) * CFrame.Angles(-math.pi / 2, 0, 0) -- Y along the normal
	local h = { parts = {} :: { BasePart }, alive = true }
	local floor = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.05, r * 2, r * 2),
		CFrame = CFrame.lookAt(point, point + normal) * CFrame.Angles(0, math.rad(90), 0) + normal * 0.04,
		Color = opts.dark or Color3.new(0, 0, 0),
		Material = Enum.Material.SmoothPlastic,
		Transparency = 0.8,
	})
	table.insert(h.parts, floor)
	local sigil =
		LegendKit.meshPart(opts.sigil, { Material = Enum.Material.Neon, Color = opts.color, Transparency = 0.25 })
	sigil.Size = Vector3.new(r * 2, 0.06, r * 2)
	sigil.CFrame = base + normal * 0.08
	table.insert(h.parts, sigil)
	local edge = LegendKit.meshPart("RingThin", { Material = Enum.Material.Neon, Color = opts.core or opts.color })
	edge.Size = Vector3.new(r * 2.04, 0.2, r * 2.04)
	edge.CFrame = base + normal * 0.1
	table.insert(h.parts, edge)
	for _, p in ipairs(h.parts) do
		Common.cleanup(p, life + 1)
	end
	local light = Kit.floorLight(point, opts.color, r * 1.6, 2, life + 0.3)
	local spin = opts.spin or 0.6
	local every = opts.every or 0.45
	local nextRing = 0
	Kit.every(function(_dt, t)
		if not h.alive or not sigil.Parent then
			return false
		end
		local k = math.clamp(t / 0.25, 0, 1)
		sigil.Size = Vector3.new(r * 2 * k, 0.06, r * 2 * k)
		sigil.CFrame = base * CFrame.Angles(0, t * spin, 0) + normal * 0.08
		edge.Transparency = 0.15 + 0.25 * (0.5 + 0.5 * math.sin(t * 12))
		if t >= nextRing then
			nextRing = t + every
			local ring =
				LegendKit.meshPart("RingThin", { Material = Enum.Material.Neon, Color = opts.core or opts.color })
			ring.CFrame = base + normal * 0.12
			ring.Transparency = 0.3
			Kit.every(function(_d, t2)
				local q = math.clamp(t2 / every * 1.6, 0, 1)
				if not ring.Parent or q >= 1 or not h.alive then
					ring:Destroy()
					return false
				end
				local s = r * 2 * (1 - q) + 0.2
				ring.Size = Vector3.new(s, 0.12, s)
				ring.Transparency = 0.3 + 0.7 * q
				return true
			end)
			Common.cleanup(ring, every * 2)
		end
		if t >= life then
			h:finish(0.3)
			return false
		end
		return true
	end)
	function h.finish(_self, time: number?)
		if not h.alive then
			return
		end
		h.alive = false
		Kit.fade(h.parts, time or 0.3)
		if light then
			Kit.fade(light, time or 0.3)
		end
	end
	h.sigil = sigil
	h.edge = edge
	return h
end

-- a body tint while casting (an outline and a fill), returned so it can be removed
function LegendKit.tint(char: Model, fill: Color3, fillT: number, outline: Color3, life: number?): Highlight
	local hl = Instance.new("Highlight")
	hl.FillColor = fill
	hl.FillTransparency = fillT
	hl.OutlineColor = outline
	hl.OutlineTransparency = 0.15
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Adornee = char
	hl.Parent = Common.Folder
	Common.cleanup(hl, life or 9)
	return hl
end

return LegendKit
