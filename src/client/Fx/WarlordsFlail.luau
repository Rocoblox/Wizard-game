-- Warlord's Flail look (Legendary D8, Demon, a giant spiked flail, a walking fire whirl; vault Wizard Legendary
-- Abilities.md "Batch 4", W-072). Server: Forms/WarlordFlail.luau decides every hit; this only draws. OwnSteps: this
-- module draws the charge and every SpellStep of the spell (Fx/init.luau).
--
-- Meshes: Tools/VfxMeshes/vfxkit_legend_batch4.py (asset VfxKitFlail) and the base kit's ChainLink. Colours: black
-- iron, lava, crimson, ember.
--
-- charge : huge bull horns and a mane of fire grow on the brute; a black iron flail forms in the hand, the spiked
--          ball hanging on its chain, glowing through lava cracks
-- whirl  : the ball swings round the caster on its chain, BallRadius out, trailing fire, inside a turning fire
--          tornado; a scorched path is left where the caster walks; a swoosh on every turn
-- strike : a body struck: a heavy thud and an iron clank, sparks, the body flashes
-- slam   : the ball is brought over the head and down into the ground in front: a shock ring, a burst of fire, then
--          flail, horns and mane crumble to ash

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Ground = require(script.Parent.Ground)
local LegendKit = require(script.Parent.LegendKit)
local LegendClips = require(script.Parent.Parent.LegendClips)
local Clip = LegendClips.Flail

local WarlordsFlail = { OwnSteps = true }

local IRON = Color3.fromRGB(28, 24, 26)
local CRIMSON = Color3.fromRGB(178, 20, 26)
local LAVA = Color3.fromRGB(255, 96, 30)
local EMBER = Color3.fromRGB(255, 170, 60)
local ASH = Color3.fromRGB(86, 80, 78)
local HORN = Color3.fromRGB(40, 30, 26)
local COLORS = { ash = ASH, ember = LAVA }

-- group offsets (Assets/Export/VfxMeshes/VfxKitFlail.json, Roblox axes)
local HANDLE_OFF = Vector3.new(0, 0.9745, 0)
local RING_AT = 2.6 -- the handle's ring (the chain's top), studs up the handle from the grip
local BALL_OFF = Vector3.new(0.0106, 0, 0.0135)
local CRACKS_OFF = Vector3.new(-0.04, 0.0494, -0.0265)
local BALL_TOP = 1.15 -- the ball's ring, studs over its middle
local HORNS_OFF = Vector3.new(0, 0.9054, -0.2319)
local LINK = 1.3 -- chain link scale
local LINK_STEP = 0.75 -- studs between links

local function cfg()
	return Config.Spells.List.WarlordsFlail
end

local clipCache: any = nil
local function clip()
	if not clipCache then
		clipCache = Clip.build(cfg())
	end
	return clipCache
end

local function floorUnder(p: Vector3): Vector3
	local g = Ground.find(p, Vector3.yAxis, 10)
	return if g then g.position else p - Vector3.new(0, 3, 0)
end

local function near(at: Vector3, r: number): boolean
	local me = Players.LocalPlayer.Character
	local mr = me and me:FindFirstChild("HumanoidRootPart") :: BasePart?
	return mr ~= nil and (mr.Position - at).Magnitude < r
end

-- ===== the flail: handle in the hand, a chain, the ball =====

local flails: { [Instance]: any } = {}

local function makeFlail(char: Model)
	if flails[char] then
		return flails[char]
	end
	local f = { alive = true, mode = "hang", links = {} :: { BasePart }, linkSize = Vector3.one }
	f.handle = LegendKit.weapon(char, {
		{ name = "FlailHandle", off = HANDLE_OFF, props = { Material = Enum.Material.Metal, Color = IRON } },
	}, { scale = 1, colors = COLORS, life = 14 })
	f.ball = LegendKit.meshPart("FlailBall", { Material = Enum.Material.Metal, Color = IRON })
	f.cracks = LegendKit.meshPart("FlailBallCracks", { Material = Enum.Material.Neon, Color = LAVA })
	f.ballSize, f.cracksSize = f.ball.Size, f.cracks.Size
	f.ball.Size, f.cracks.Size = f.ballSize * 0.2, f.cracksSize * 0.2
	Common.cleanup(f.ball, 14)
	Common.cleanup(f.cracks, 14)
	f.fire = Common.emitter(
		f.cracks,
		Kit.flip("FireLoop", {
			Color = ColorSequence.new(EMBER, CRIMSON),
			Size = Common.nseq({ { 0, 2.2 }, { 1, 0.6 } }),
			Lifetime = NumberRange.new(0.25, 0.4),
			Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(180, 180),
			Rate = 30,
			LightEmission = 1,
		})
	)
	-- the fire trail behind the ball
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 1, 0)
	a0.Parent = f.cracks
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -1, 0)
	a1.Parent = f.cracks
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Color = ColorSequence.new(EMBER, CRIMSON)
	trail.Transparency = NumberSequence.new(0.1, 1)
	trail.LightEmission = 1
	trail.Lifetime = 0.3
	trail.MinLength = 0.05
	trail.Enabled = false
	trail.Parent = f.cracks
	f.trail = trail
	local proto = LegendKit.meshPart("ChainLink", { Material = Enum.Material.Metal, Color = IRON })
	f.linkSize = proto.Size * LINK
	proto:Destroy()
	f.whirl = nil :: any
	f.slam = nil :: any
	local t0 = os.clock()

	local function link(i: number): BasePart
		local l = f.links[i]
		if not l then
			l = LegendKit.meshPart("ChainLink", { Material = Enum.Material.Metal, Color = IRON })
			l.Size = f.linkSize
			Common.cleanup(l, 14)
			f.links[i] = l
		end
		return l
	end

	f.stop = LegendKit.follow(char, function(frames, _ch)
		if not f.alive then
			return
		end
		local rh = LegendKit.partFrame(frames, char, "RightHand")
		local root = LegendKit.partFrame(frames, char, "HumanoidRootPart")
			or LegendKit.partFrame(frames, char, "LowerTorso")
		if not rh or not root then
			return
		end
		local t = os.clock() - t0
		local g = 0.2 + 0.8 * (1 - (1 - math.clamp(t / 0.3, 0, 1)) ^ 3)
		-- the ring on top of the handle: the handle's frame is the weapon frame of the hand
		local handleCf = LegendKit.weaponFrame(rh, -90, 180)
		local ring = (handleCf * CFrame.new(0, RING_AT * g, 0)).Position
		-- where the ball's middle is
		local ballAt: Vector3
		if f.mode == "whirl" and f.whirl then
			local w = f.whirl
			local now = workspace:GetServerTimeNow()
			local a = (now - w.startAt) / w.spinTime * math.pi * 2
			local k = math.clamp((now - w.startAt) / 0.3, 0, 1)
			local r = w.radius * (0.4 + 0.6 * k)
			ballAt = root.Position + Vector3.new(math.cos(a) * r, 2.2 + 1.2 * k, math.sin(a) * r)
		elseif f.mode == "slam" and f.slam then
			local s = f.slam
			local k = math.clamp((os.clock() - s.t0) / s.time, 0, 1)
			-- up and over the head, then down onto the spot
			local over = root.Position + Vector3.new(0, 9, 0)
			local p0, p2 = s.from, s.at + Vector3.new(0, 1.4, 0)
			local u = 1 - k
			ballAt = p0 * u * u + over * 2 * u * k + p2 * k * k
		else
			-- hanging from the ring, swinging a little
			ballAt = ring + Vector3.new(math.sin(t * 3) * 0.4, -3.2, math.cos(t * 2.3) * 0.4)
		end
		f.ballAt = ballAt
		-- the ball, its ring toward the chain
		local up = ring - ballAt
		local upU = if up.Magnitude > 1e-3 then up.Unit else Vector3.yAxis
		local ref = if math.abs(upU.Y) < 0.95 then Vector3.yAxis else Vector3.xAxis
		local right = ref:Cross(upU).Unit
		local spin = CFrame.Angles(0, t * 4, 0)
		local bcf = CFrame.fromMatrix(ballAt, right, upU) * spin
		f.ball.Size = f.ballSize * g
		f.cracks.Size = f.cracksSize * g
		f.ball.CFrame = bcf * CFrame.new(BALL_OFF * g)
		f.cracks.CFrame = bcf * CFrame.new(CRACKS_OFF * g)
		f.cracks.Color = LAVA:Lerp(EMBER, 0.5 + 0.5 * math.sin(os.clock() * 7))
		-- the chain from the ring to the ball's ring, links turned 90 degrees one to the next
		local top = ballAt + upU * BALL_TOP * g
		local span = ring - top
		local n = math.max(2, math.floor(span.Magnitude / LINK_STEP))
		local dir = if span.Magnitude > 1e-3 then span.Unit else Vector3.yAxis
		for i = 1, n do
			local p = top + span * ((i - 0.5) / n)
			local l = link(i)
			l.Transparency = 0
			l.CFrame = CFrame.lookAt(p, p + dir) * CFrame.Angles(0, 0, if i % 2 == 0 then math.pi / 2 else 0)
		end
		for i = n + 1, #f.links do
			f.links[i].Transparency = 1
		end
	end)

	function f.remove(style: string?)
		if not f.alive then
			return
		end
		f.alive = false
		f.stop()
		f.fire.Enabled = false
		f.trail.Enabled = false
		f.handle:remove(style)
		local list = { f.ball, f.cracks }
		for _, l in ipairs(f.links) do
			table.insert(list, l)
		end
		if style == "crumble" then
			local _, a = Common.anchor(CFrame.new(f.ball.Position), 2)
			Common.smoke(a, 8, ASH, {})
			Kit.sparks(a, 16, { color = LAVA, core = EMBER })
			for _, p in ipairs(list) do
				p.Material = Enum.Material.Slate
				Common.tween(p, 0.3, { Color = ASH })
			end
			Kit.fade(list, 0.5, { delay = 0.15 })
		else
			Kit.fade(list, 0.3)
		end
	end
	flails[char] = f
	return f
end

-- horns and a mane of fire
local looks: { [Instance]: any } = {}

local function makeLook(char: Model)
	if looks[char] then
		return looks[char]
	end
	local body = LegendKit.body(char, {
		{
			name = "WarlordHorns",
			off = HORNS_OFF,
			at = "head",
			grow = 0.35,
			props = { Material = Enum.Material.Slate, Color = HORN },
		},
	}, { life = 14 })
	for _, name in ipairs({ "Head", "UpperTorso" }) do
		local p = char:FindFirstChild(name) :: BasePart?
		if p then
			local a = Instance.new("Attachment")
			a.Position = if name == "Head" then Vector3.new(0, 0.3, 0.4) else Vector3.new(0, 0.6, 0.5)
			a.Parent = p
			table.insert(body.extra, a)
			local e = Common.emitter(
				a,
				Kit.flip("FireLoop", {
					Color = ColorSequence.new(EMBER, CRIMSON),
					Size = Common.nseq({ { 0, if name == "Head" then 1.4 else 2 }, { 1, 0.4 } }),
					Lifetime = NumberRange.new(0.35, 0.55),
					Speed = NumberRange.new(2, 4),
					Acceleration = Vector3.new(0, 12, 0),
					SpreadAngle = Vector2.new(35, 35),
					Rate = if name == "Head" then 26 else 34,
					LightEmission = 1,
				})
			)
			table.insert(body.extra, e)
		end
	end
	table.insert(body.extra, LegendKit.tint(char, Color3.fromRGB(40, 12, 10), 0.6, CRIMSON, 14))
	looks[char] = body
	return body
end

local function endAll(char: Instance, style: string)
	local f = flails[char]
	flails[char] = nil
	if f then
		f.remove(style)
	end
	local b = looks[char]
	looks[char] = nil
	if b then
		b:remove(style, COLORS)
	end
end

-- ===== charge =====

function WarlordsFlail.charge(data, windUp: number)
	local char: Model = data.caster
	if not char then
		return nil
	end
	LegendKit.startAnim(char, clip(), 0, { restart = true })
	makeLook(char)
	makeFlail(char)
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	LegendKit.sfx("FlailChains", root or char)
	LegendKit.sfx("PactBrand", root or char)
	if root then
		Kit.floorLight(floorUnder(root.Position), CRIMSON, 12, 2, windUp + 0.3)
	end
	return {
		stop = function(cancelled: boolean)
			if cancelled then
				endAll(char, "fade")
				LegendKit.endAnim(char, 0.25)
			end
		end,
	}
end

-- ===== the whirl =====

function WarlordsFlail.whirl(data)
	local char: Model = data.caster
	if not char then
		return
	end
	LegendKit.startAnim(char, clip(), cfg().WindUp)
	makeLook(char)
	local f = makeFlail(char)
	f.whirl = { startAt = data.startAt, spinTime = data.spinTime, radius = data.ballRadius }
	f.mode = "whirl"
	f.trail.Enabled = true
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	LegendKit.sfx("FlailRoar", root)
	-- the fire tornado round the caster: two see-through funnels turning opposite ways
	local name = if Mesh.has("TwisterFunnel") then "TwisterFunnel" else "Funnel"
	local funnels = {}
	for _, spec in ipairs({ { LAVA, 0.6, 1, 1 }, { CRIMSON, 0.72, 0.8, -1.5 } }) do
		local p = LegendKit.meshPart(name, { Material = Enum.Material.Neon, Color = spec[1], Transparency = 1 })
		Common.cleanup(p, data.whirlTime + 2)
		table.insert(funnels, { part = p, alpha = spec[2], w = spec[3], dir = spec[4] })
	end
	local emAt = Instance.new("Attachment")
	emAt.Parent = root
	local ring = Common.emitter(
		emAt,
		Kit.flip("FireLoop", {
			Color = ColorSequence.new(EMBER, CRIMSON),
			Size = Common.nseq({ { 0, 3 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.4, 0.6),
			Speed = NumberRange.new(14, 20),
			SpreadAngle = Vector2.new(180, 8),
			EmissionDirection = Enum.NormalId.Right,
			Acceleration = Vector3.new(0, 14, 0),
			Rate = 40,
			LightEmission = 1,
		})
	)
	local light = Common.light(root, LAVA, data.reach * 2, 3)
	local t0 = os.clock()
	local turns = 0
	local lastScorch = -1
	Kit.every(function()
		local t = os.clock() - t0
		if t > data.whirlTime or not root.Parent or not f.alive then
			ring.Enabled = false
			Common.cleanup(emAt, 1)
			if light then
				light:Destroy()
			end
			for _, fn in ipairs(funnels) do
				Kit.fade(fn.part, 0.3)
			end
			return false
		end
		local fadeIn = math.clamp(t / 0.3, 0, 1) * math.clamp((data.whirlTime - t) / 0.3, 0, 1)
		local floor = floorUnder(root.Position)
		for _, fn in ipairs(funnels) do
			local r = data.reach * 0.62 * fn.w
			fn.part.Size = Vector3.new(r, 11, r)
			fn.part.CFrame = CFrame.new(floor + Vector3.new(0, 5.5, 0)) * CFrame.Angles(0, t * 5 * fn.dir, 0)
			fn.part.Transparency = 1 - (1 - fn.alpha) * fadeIn
		end
		ring.EmissionDirection = Enum.NormalId.Right
		emAt.CFrame = CFrame.Angles(0, -t * 2 * math.pi / data.spinTime, 0)
		-- a swoosh each turn, from the ball
		local turn = math.floor((workspace:GetServerTimeNow() - data.startAt) / data.spinTime)
		if turn > turns then
			turns = turn
			LegendKit.sfx("FlailSwing", f.ballAt or root.Position)
		end
		-- the scorched path
		if t - lastScorch > 0.3 then
			lastScorch = t
			Mesh.play("ScorchStar", {
				cf = Mesh.up(floor + Vector3.new(0, 0.05, 0)),
				scale = 2.2,
				time = 3,
				color = Color3.fromRGB(30, 20, 16),
				material = Enum.Material.Slate,
				alpha = { 0.25, 1 },
				hold = 0.5,
			})
		end
		return true
	end)
end

function WarlordsFlail.strike(data)
	local f = flails[data.caster]
	for _, v in ipairs(data.victims or {}) do
		Kit.hitOverlay(v, LAVA, 0.4)
		local vr = v:FindFirstChild("HumanoidRootPart") :: BasePart?
		if vr then
			LegendKit.sfx("FlailThud", vr.Position)
			LegendKit.sfx("FlailClank", vr.Position)
			local _, a = Common.anchor(CFrame.new(vr.Position), 1.5)
			Kit.starFlash(a, EMBER, 6, 2)
			Kit.sparks(a, 24, { color = LAVA, core = EMBER })
			Common.emitter(
				a,
				Kit.flip("FireBurstHD", {
					Color = ColorSequence.new(EMBER, CRIMSON),
					Size = Common.nseq({ { 0, 3 }, { 1, 5 } }),
					Lifetime = NumberRange.new(0.35, 0.5),
					Speed = NumberRange.new(4, 8),
					SpreadAngle = Vector2.new(180, 180),
					Rate = 0,
					LightEmission = 1,
				})
			):Emit(4)
			if near(vr.Position, 8) then
				LegendKit.shake(0.5, 0.25)
			end
		end
	end
	if f and f.ballAt and near(f.ballAt, 30) then
		LegendKit.shake(0.25, 0.15)
	end
end

function WarlordsFlail.slam(data)
	local char: Model = data.caster
	local at: Vector3 = data.at
	local f = char and flails[char]
	if char then
		LegendKit.startAnim(char, clip(), clip().slamAt)
	end
	if f then
		f.slam = { t0 = os.clock(), time = data.slamTime, from = f.ballAt or at, at = at }
		f.mode = "slam"
	end
	task.delay(data.slamTime, function()
		LegendKit.sfx("FlailSlam", at)
		LegendKit.sfx("PactFlare", at)
		Mesh.play("ShockRing", {
			cf = Mesh.up(at + Vector3.new(0, 0.3, 0)),
			scale = 1.5,
			grow = 6,
			time = 0.45,
			color = LAVA,
			colorTo = CRIMSON,
		})
		Mesh.play("Crater", {
			cf = Mesh.up(at - Vector3.new(0, 0.2, 0)),
			scale = 2.2,
			time = 3,
			color = Color3.fromRGB(30, 20, 16),
			material = Enum.Material.Slate,
			alpha = { 0, 1 },
			hold = 0.6,
		})
		Mesh.play("FlameCrown", {
			cf = Mesh.up(at + Vector3.new(0, 0.2, 0)),
			scale = 2.2,
			grow = 1.5,
			time = 0.6,
			color = EMBER,
			colorTo = CRIMSON,
			hold = 0.3,
		})
		local look = Ground.find(at + Vector3.new(0, 2, 0), Vector3.yAxis, 8)
		if look then
			Mesh.throwRocks(at, Vector3.yAxis, 3, look, 8, 1)
		end
		local _, a = Common.anchor(CFrame.new(at + Vector3.new(0, 1, 0)), 2)
		Kit.starFlash(a, EMBER, 12, 3)
		Kit.sparks(a, 40, { color = LAVA, core = EMBER })
		Common.smoke(a, 10, ASH, {})
		Kit.floorLight(at + Vector3.new(0, 2, 0), LAVA, 30, 5, 0.6)
		if near(at, 60) then
			LegendKit.shake(0.8, 0.4)
		end
		task.wait(0.35)
		if char then
			endAll(char, "crumble")
			LegendKit.aura(char, CRIMSON, LAVA, 3)
		end
	end)
end

function WarlordsFlail.fizzle(data)
	endAll(data.caster, "fade")
	if data.caster then
		LegendKit.endAnim(data.caster, 0.25)
	end
end

return WarlordsFlail
