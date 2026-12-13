-- Sky Beam look (Rare Technique, Beam + Rain, cast in Arcane, Source "RightHand", pose "SkyBeam"; Phase E wave 2).
-- "A beam from the sky that you steer for a moment" (Wizard Combo Spells §5 row 16). Server: Forms/SkyBeam (a rune
-- marks the spot for Warning seconds, then a beam burns down onto it for BeamTime; its spot slides toward where
-- the caster aims, at SteerSpeed, hitting everyone within Radius every Tick).
--
-- Steering: while the beam burns, the caster's own computer sends where it aims now (Remotes.SteerAim, about ten
--   times a second) from here; SpellInput is not touched (the aim is worked out the same way: TestAim attribute,
--   the mouse, or the middle of the screen on touch screens).
-- Charge (Charge.luau OWN -> SkyBeam.charge): the right palm raised to the sky, the Arcane charge forming in it; on
--   the release a thin streak of light shoots from the palm straight up (the call).
-- Warn (SpellStep "warn"): a rune circle turns on the ground at the spot; high above it a second rune opens in the
--   sky (Blender RuneSigil, white inside cyan) with a faint guide line down to the ground.
-- Strike: the world dims for a beat (Kit.stage, 0.15 s hold); a 3-frame star on the ground; the beam: a thin white
--   Neon rod inside a white core beam, a cyan rim and a wide soft blue halo (reads on the dark showcase floor), its
--   width trembling; where it touches: shock rings pulsing out, streak sparks spraying up, navy smoke boiling off,
--   a floor light that moves with it, and a burnt furrow (TechniqueFx.crackLine) drawn behind it as it is steered,
--   cooling white -> blue -> dark.
-- Move (SpellStep "move", ~10 a second): everything slides smoothly to the new spot.
-- Stop (SpellStep "stop"): the beam thins to nothing in a tenth of a second, a last star, a navy puff, the runes
--   fade. Bodies hit flash blue at most once a second (server "BodyHit" -> SkyBeam.hit).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local TechniqueFx = require(script.Parent.TechniqueFx)

local SkyBeam = {}

local WHITE = Arcane.WHITE
local HEIGHT = 60 -- studs over the spot where the sky rune opens

type State = {
	alive: boolean,
	struck: boolean,
	target: Vector3,
	pos: Vector3,
	stopAll: () -> (),
}
local states: { [string]: State } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

-- ===== steering (the caster's own computer only) =====

local function aimPoint(): Vector3?
	local player = Players.LocalPlayer
	local testAim = player:GetAttribute("TestAim")
	if typeof(testAim) == "Vector3" then
		return testAim
	end
	local cam = workspace.CurrentCamera
	if not cam then
		return nil
	end
	local touch = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
	local screen = if touch then cam.ViewportSize / 2 else UserInputService:GetMouseLocation()
	local ray = cam:ViewportPointToRay(screen.X, screen.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = { Common.Folder }
	if player.Character then
		table.insert(ignore, player.Character)
	end
	params.FilterDescendantsInstances = ignore
	local far = Common.Config.Controls.MaxAimDistance or 500
	local hit = workspace:Raycast(ray.Origin, ray.Direction * far, params)
	return if hit then hit.Position else ray.Origin + ray.Direction * far
end

local function steer(state: State, total: number)
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local remote = remotes and remotes:FindFirstChild("SteerAim")
	if not remote or not remote:IsA("RemoteEvent") then
		return
	end
	task.spawn(function()
		local t0 = os.clock()
		while state.alive and os.clock() - t0 < total do
			local aim = aimPoint()
			if aim then
				remote:FireServer(aim)
			end
			task.wait(0.1)
		end
	end)
end

-- ===== charge =====

function SkyBeam.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local base = Arcane.palmCharge(data, windUp, { size = 0.45, rings = 2, cage = 1.7 })
	if not base then
		return nil
	end
	return {
		stop = function(cancelled: boolean)
			base.stop(cancelled)
			if cancelled then
				return
			end
			local p = Arcane.palm(char, data.spell, 0.4)
			if p then
				local _, a0 = Common.anchor(CFrame.new(p), 0.6)
				local _, a1 = Common.anchor(CFrame.new(p + Vector3.new(0, 80, 0)), 0.6)
				local beams = Kit.beam(a0, a1, { el = el, width = 0.12, halo = 4, brightness = 2 })
				Kit.starFlash(p, el.Secondary, 5, 2)
				task.delay(0.06, function()
					Kit.fade(beams, 0.25)
				end)
				Common.sound("BeamFire", p)
			end
		end,
	}
end

-- ===== a rune in the sky, facing down =====

local function skyRune(at: Vector3, size: number, el)
	local white = Arcane.neon("RuneSigil", WHITE, 1)
	local glow = Arcane.neon("RuneSigil", el.Secondary, 1)
	if not white then
		return nil
	end
	local tpl = white.Size
	local h = { pos = at, alive = true, fadeAt = math.huge }
	Kit.starFlash(at, el.Secondary, size * 0.3, 2, { pop = false })
	Kit.every(function(_dt, t)
		if not h.alive or not white.Parent then
			white:Destroy()
			if glow then
				glow:Destroy()
			end
			return false
		end
		local grow = 1 - (1 - math.clamp(t / 0.2, 0, 1)) ^ 3
		local fade = math.clamp((os.clock() - h.fadeAt) / 0.3, 0, 1)
		if fade >= 1 then
			h.alive = false
			return true
		end
		local d = size * (0.6 + 0.4 * grow)
		local sc = d / tpl.X
		local thin = math.max(1 - fade, 0.05)
		local cf = CFrame.new(h.pos) * CFrame.Angles(math.pi, t * 0.9, 0)
		white.Size = Vector3.new(tpl.X * sc, tpl.Y * thin, tpl.Z * sc)
		white.CFrame = cf
		white.Transparency = math.max(1 - grow * 0.7 + fade * 0.7, 0.3)
		if glow then
			glow.Size = Vector3.new(tpl.X * sc * 1.03, tpl.Y * 2 * thin, tpl.Z * sc * 1.03)
			glow.CFrame = cf * CFrame.new(0, -0.03, 0)
			glow.Transparency = 1 - grow * 0.5 + fade * 0.5
		end
		return true
	end)
	return h
end

-- ===== warn, then the strike =====

function SkyBeam.warn(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local warning: number = data.warning or 0.6
	local time: number = data.time or 2.5
	local radius: number = data.radius or 4
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	local lod = budget.lod
	local old = states[key(data)]
	if old then
		old.stopAll()
	end

	local ground = Arcane.sigil(point, Vector3.yAxis, radius * 2.6, {
		el = el,
		color = el.Secondary,
		life = warning + time + 0.3,
		spin = 1.2,
		reach = 12,
	})
	local rune = skyRune(point + Vector3.new(0, HEIGHT, 0), radius * 3.2, el)
	local _, topAtt = Common.anchor(CFrame.new(point + Vector3.new(0, HEIGHT, 0)), warning + time + 2)
	local _, footAtt = Common.anchor(CFrame.new(point + Vector3.new(0, 0.2, 0)), warning + time + 2)
	local top = topAtt.Parent :: BasePart
	local foot = footAtt.Parent :: BasePart
	local guide = Kit.beam(topAtt, footAtt, { el = el, width = 0.05, halo = 5, alpha = 0.6 })
	Common.sound("RainWarn", point)

	local state: State = {
		alive = true,
		struck = false,
		target = point,
		pos = point,
		stopAll = function() end,
	}
	states[key(data)] = state
	if data.caster == Players.LocalPlayer.Character then
		steer(state, warning + time + 0.3)
	end

	local beams: { Beam } = {}
	local rod: BasePart? = nil
	local light: PointLight? = nil
	local emitters: { ParticleEmitter } = {}
	local cracks = {}
	local lastMark = point
	local nextRing = 0
	local nextMark = 0

	local function strike()
		if not state.alive then
			return
		end
		state.struck = true
		Kit.fade(guide, 0.1)
		Kit.stage({ from = state.pos, hold = 0.15 })
		Kit.starFlash(state.pos + Vector3.new(0, 1.5, 0), el.Secondary, 12, 3)
		Arcane.shockRings(state.pos, Vector3.yAxis, radius * 1.6, el, 0.3)
		Common.sound("BeamFire", state.pos)
		Common.sound("ZapStrike", state.pos)
		Common.shake(0.4, 0.3, state.pos, 45)
		beams = Kit.beam(topAtt, footAtt, { el = el, width = 1.1, halo = 4, brightness = 3, alpha = 0 })
		rod = Common.part({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(HEIGHT, 0.35, 0.35),
			CFrame = CFrame.new(state.pos + Vector3.new(0, HEIGHT / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2),
			Color = WHITE,
			Transparency = 0.15,
		})
		light = Kit.floorLight(state.pos, el.Light, math.min(radius * 3, 16), 2.2, time + 0.2, { budget = budget })
		local _, sprayAtt = Common.anchor(CFrame.lookAt(state.pos, state.pos + Vector3.yAxis), time + 2)
		local spray = sprayAtt.Parent :: BasePart
		spray.Size = Vector3.new(radius, 0.2, radius)
		table.insert(
			emitters,
			Common.emitter(sprayAtt, {
				Texture = Common.Tex.Square,
				Orientation = Enum.ParticleOrientation.VelocityParallel,
				Squash = Common.nseq({ { 0, 3 }, { 1, 2 } }),
				Color = Common.seq(WHITE, el.Secondary),
				LightEmission = 1,
				Brightness = 2,
				Size = Common.nseq({ { 0, 0.2 }, { 1, 0 } }),
				Speed = NumberRange.new(20, 45),
				SpreadAngle = Vector2.new(70, 70),
				EmissionDirection = Enum.NormalId.Front,
				Acceleration = Vector3.new(0, -60, 0),
				Drag = 2,
				Lifetime = NumberRange.new(0.25, 0.5),
				Rate = math.floor(budget:take("particles", 50) * 1.2),
			})
		)
		table.insert(
			emitters,
			Common.emitter(
				sprayAtt,
				Arcane.smoke(el.Dark, {
					Rate = if lod >= 0.5 then 10 else 4,
					Speed = NumberRange.new(3, 6),
					SpreadAngle = Vector2.new(50, 50),
					EmissionDirection = Enum.NormalId.Front,
					Size = Common.nseq({ { 0, 2 }, { 1, 5 } }),
					Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.45 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.6, 0.9),
				})
			)
		)
		local t0 = os.clock()
		Kit.every(function(dt, _t)
			if not state.alive then
				return false
			end
			local now = os.clock() - t0
			-- the furrow drawn behind it while steered
			nextMark -= dt
			if nextMark <= 0 then
				nextMark = 0.1
				local g = Kit.findGround(state.pos, Vector3.yAxis, 8)
				if g and (g.position - lastMark).Magnitude > 1.2 then
					local c = TechniqueFx.crackLine(lastMark, g.position, g.normal, el, { width = 0.45, life = 1.8 })
					if c then
						table.insert(cracks, c)
					end
					lastMark = g.position
				elseif g and #cracks == 0 then
					lastMark = g.position
				end
			end
			-- shock rings pulsing out where it touches
			nextRing -= dt
			if nextRing <= 0 then
				nextRing = if lod >= 1 then 0.16 else 0.3
				Arcane.ring(
					Mesh.up(state.pos + Vector3.new(0, 0.15, 0), Vector3.yAxis),
					radius * 0.3,
					radius * 1.3,
					0.3,
					el.Secondary,
					{
						alpha = 0.3,
					}
				)
				if lod >= 0.5 then
					Kit.starFlash(state.pos + Vector3.new(0, 1, 0), el.Secondary, 4, 1, { pop = false, streak = false })
				end
			end
			-- the beam trembles
			local w = 1.1 * (0.85 + 0.15 * math.sin(now * 40) + 0.1 * math.random())
			for i, b in ipairs(beams) do
				local mult = if i == 1 then 1 elseif i == 2 then 2 else 4
				b.Width0 = w * mult
				b.Width1 = w * mult
			end
			spray.CFrame = CFrame.lookAt(state.pos, state.pos + Vector3.yAxis)
			return true
		end)
	end

	function state.stopAll()
		if not state.alive then
			return
		end
		state.alive = false
		if states[key(data)] == state then
			states[key(data)] = nil
		end
		Kit.fade(guide, 0.1)
		Kit.fade(beams, 0.12)
		if rod then
			Kit.fade(rod, 0.12, { thin = "Y" })
		end
		for _, e in ipairs(emitters) do
			e.Enabled = false
		end
		if light then
			Kit.fade(light, 0.3)
		end
		if ground then
			ground:stop()
		end
		if rune then
			rune.fadeAt = os.clock()
		end
		Common.cleanup(top, 1)
		Common.cleanup(foot, 1)
	end

	task.delay(warning, strike)
	Kit.every(function(dt, t)
		if not state.alive then
			return false
		end
		if t > warning + time + 1.5 then -- safety: no "stop" came
			state.stopAll()
			return false
		end
		state.pos = state.pos:Lerp(state.target, math.min(dt * 12, 1))
		top.CFrame = CFrame.new(state.pos + Vector3.new(0, HEIGHT, 0))
		foot.CFrame = CFrame.new(state.pos + Vector3.new(0, 0.2, 0))
		if rune then
			rune.pos = top.Position
		end
		if rod then
			rod.CFrame = CFrame.new(state.pos + Vector3.new(0, HEIGHT / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		end
		local lp = light and light.Parent
		if lp and lp:IsA("BasePart") then
			lp.CFrame = CFrame.new(state.pos + Vector3.new(0, 1.5, 0))
		end
		return true
	end)
end

function SkyBeam.move(data)
	local state = states[key(data)]
	if state and typeof(data.point) == "Vector3" then
		state.target = data.point
	end
end

function SkyBeam.stop(data)
	local el = Common.element(data.spell)
	local state = states[key(data)]
	local at: Vector3 = if state then state.pos else data.point
	local struck = state and state.struck
	if state then
		state.stopAll()
	end
	if struck then
		Kit.starFlash(at + Vector3.new(0, 1, 0), el.Secondary, 6, 2)
		Kit.flipBurst(
			at + Vector3.new(0, 0.5, 0),
			"SmokeRoll",
			4,
			Arcane.smoke(el.Dark, {
				Speed = NumberRange.new(2, 5),
				Size = Common.nseq({ { 0, 2 }, { 1, 5 } }),
				Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.7, 1),
			})
		)
		Kit.flipBurst(
			at + Vector3.new(0, 0.5, 0),
			"EmberSpecks",
			12,
			Arcane.embers(el, { Speed = NumberRange.new(3, 8) })
		)
	end
end

function SkyBeam.hit(point: Vector3, el, data)
	TechniqueFx.bodyHit(point, el, data, 1)
end

-- (Element versions, e.g. Fx/LightSkyBeam.luau, steer the same way: steer({ alive = true }, seconds))
SkyBeam.steer = steer :: any

return SkyBeam
