-- Aurora look (Rare, Wind + Light: "glowing ribbons around you that speed you up", Wizard Combo Spells §4 row 22;
-- effect Speed). Server: Forms/Aura.luau (StatusService Speed on the caster + SpellFx "SpellStep" fx "Aurora", step
-- "unfurl"). Phase C/E look rules; Aurora's colours: Config Elements.Aurora (northern-lights green, cyan upper edge,
-- white-green core, night-teal dark). No pink.
--
-- In plain words, phase by phase:
--   charge   (pose "Aurora": arms crossed over the chest, head bowed) light gathers at the chest: thin green-cyan
--            ribbons spiral in round the body and tighten onto the chest, lit motes are drawn in, a soft glow grows
--            on the chest and a small green light grows on the floor.
--   unfurl   (the arms fling open and up) a 2-frame white-green star at the chest; a fan of pale crescents sweeps
--            out round the body; thin aurora curtains (soft see-through light rays) shoot up round the caster and
--            fade from the bottom; a razor ring races out over the ground; glints and motes hang in the air.
--   speed    (the Speed status, as long as it lasts: Aurora.status, called by Fx/ElementFx for effect "Speed")
--            three long translucent light ribbons (Trails) wind round the body in a slow helix, green at the bottom
--            fading to cyan at the top; while the body runs, short light streaks peel off the feet behind it and a
--            few motes are left hanging. At the end the ribbons let go and thin out.
-- Ribbons are trails, never solid Neon meshes (look lesson: big solid Neon reads as a toy).
--
-- Interface: Aurora.charge(data, windUp) (Fx/Charge.luau OWN), Aurora.unfurl(data) (SpellStep),
-- Aurora.status(victim, time) (Fx/ElementFx "Speed").

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Wind = require(script.Parent.Wind)
local Radiance = require(script.Parent.Radiance)

local Aurora = {}

local EL = Common.Config.Spells.Elements.Aurora
local WHITE = Color3.new(1, 1, 1)

local function chestOf(char: Model): BasePart?
	local p = char:FindFirstChild("UpperTorso")
		or char:FindFirstChild("Torso")
		or char:FindFirstChild("HumanoidRootPart")
	return if p and p:IsA("BasePart") then p else nil
end

-- ===== charge: ribbons tightening onto the chest =====

function Aurora.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local chest = chestOf(char)
	if not chest then
		return nil
	end
	local lod = Kit.budget.lod(chest.Position, Kit.isMine(char))
	local t0 = os.clock()
	local done = false
	local vortex = Wind.vortex({ n = if lod >= 0.5 then 5 else 3, color = el.Primary, life = windUp + 1 })
	local holder, att = Common.anchor(CFrame.new(chest.Position), windUp + 1.5)
	local glow = Common.emitter(att, {
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		Color = Common.seq(el.Core, el.Primary),
		LightEmission = 1,
		LightInfluence = 0,
		Size = NumberSequence.new(0.6),
		Transparency = Common.nseq({ { 0, 0.35 }, { 1, 0.85 } }),
		Lifetime = NumberRange.new(0.1, 0.14),
		Rate = 30,
		LockedToPart = true,
	})
	holder.Size = Vector3.one * 7
	local motes = Common.emitter(holder, {
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		LightInfluence = 0,
		Size = Common.nseq({ { 0, 0.14 }, { 1, 0.05 } }),
		Speed = NumberRange.new(-9, -6),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.4, 0.5),
		Rate = 30 * lod,
		LockedToPart = true,
	})
	Kit.starFlash(chest.Position, el.Primary, 1.6, 2, { pop = false, streak = false })
	local light = Kit.floorLight(chest.Position, el.Light, 10, 1.4, 0.5, { grow = windUp })
	Common.sound("BeamCharge", chest)
	Kit.every(function()
		if done or not chest.Parent then
			return false
		end
		local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		holder.CFrame = CFrame.new(chest.Position)
		vortex.update(chest.Position, 4 - 2.6 * e, 5 + 7 * e, 4 - 2 * e, 0)
		glow.Size = NumberSequence.new(0.6 + 1.6 * e)
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			glow.Enabled = false
			motes.Enabled = false
			vortex.stop()
			Common.cleanup(holder, 0.6)
			if cancelled then
				Kit.popLight(light, true)
				Radiance.motes(chest.Position, 8, el, { lod = lod, speed = { 3, 6 }, life = { 0.4, 0.7 } })
				Common.sound("CastFizzle", chest.Position)
			end
		end,
	}
end

-- ===== unfurl: the release =====

function Aurora.unfurl(data)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local chest = char and chestOf(char)
	if not chest then
		return
	end
	local c = chest.Position
	local budget = Kit.budget.new(c, Kit.isMine(char))
	local feet = c - Vector3.new(0, 3, 0)
	local g = Kit.findGround(c, Vector3.yAxis, 8, { char })
	if g then
		feet = g.position
	end
	Kit.starFlash(c, el.Primary, 5, 2, { core = el.Core })
	Common.sound("FlashBurst", c)
	-- a fan of pale crescents sweeping out round the body
	Wind.crescentRing(c - Vector3.new(0, 0.8, 0), Vector3.yAxis, if budget.lod >= 0.5 then 5 else 3, 4.5, {
		el = el,
		color = el.Secondary,
		core = true,
		time = 0.32,
		sweep = 1.3,
		alternate = true,
		budget = budget,
	})
	Wind.ring(CFrame.new(feet + Vector3.new(0, 0.1, 0)), 1, 11, 0.4, el.Primary, 0.25)
	-- aurora curtains: soft see-through rays shooting up round the caster, fading from the bottom
	local holder = Common.anchor(CFrame.new(feet), 2)
	local curtains = {}
	local n = if budget.lod >= 0.5 then 8 else 5
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + math.random() * 0.4
		local r = 2.2 + math.random() * 1.2
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(math.cos(a) * r, 0.2, math.sin(a) * r)
		a0.Parent = holder
		local a1 = Instance.new("Attachment")
		a1.Position = a0.Position + Vector3.new(0, 7 + math.random() * 4, 0)
		a1.Parent = holder
		local beams = Kit.beam(a0, a1, {
			color = if i % 2 == 0 then el.Primary else el.Secondary,
			core = el.Core,
			width = 0.12,
			halo = 6,
			alpha = 0.35,
			transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.3),
				NumberSequenceKeypoint.new(0.6, 0.55),
				NumberSequenceKeypoint.new(1, 1),
			}),
		})
		table.insert(curtains, { a0 = a0, a1 = a1, beams = beams })
	end
	local t0 = os.clock()
	Kit.every(function()
		local k = (os.clock() - t0) / 0.7
		if k >= 1 or not holder.Parent then
			for _, cu in ipairs(curtains) do
				Kit.fade(cu.beams, 0.15)
			end
			return false
		end
		for _, cu in ipairs(curtains) do
			-- the foot of each ray lifts off the ground, so it fades from the bottom up
			cu.a0.Position = Vector3.new(cu.a0.Position.X, 0.2 + k * k * 6, cu.a0.Position.Z)
		end
		return true
	end)
	task.delay(0.05, function()
		Radiance.glints(c, 10, el, { budget = budget, speed = { 6, 14 } })
	end)
	task.delay(0.12, function()
		Radiance.motes(c, 14, el, { budget = budget, speed = { 3, 7 }, life = { 0.9, 1.6 } })
	end)
end

-- ===== the Speed status: ribbons winding round the body =====

local active: { [Model]: { untilT: number } } = setmetatable({}, { __mode = "k" }) :: any

local function trail(parent: Instance, color: ColorSequence): (Trail, Attachment, Attachment)
	local a0 = Instance.new("Attachment")
	local a1 = Instance.new("Attachment")
	a0.Parent = parent
	a1.Parent = parent
	local t = Instance.new("Trail")
	t.Attachment0, t.Attachment1 = a0, a1
	t.Color = color
	t.LightEmission = 1
	t.LightInfluence = 0
	t.Brightness = 1.4
	t.FaceCamera = false
	t.Lifetime = 0.45
	t.MinLength = 0.05
	t.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(0.5, 0.6),
		NumberSequenceKeypoint.new(1, 1),
	})
	t.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.2) })
	t.Parent = parent
	return t, a0, a1
end

function Aurora.status(victim: Model, time: number)
	local root = victim:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or time <= 0 then
		return
	end
	local state = active[victim]
	if state then
		state.untilT = math.max(state.untilT, os.clock() + time)
		return
	end
	state = { untilT = os.clock() + time }
	active[victim] = state
	local el = EL
	local lod = Kit.budget.lod(root.Position, Kit.isMine(victim))
	local holder = Common.part({ Size = Vector3.one * 0.2, CFrame = root.CFrame, Transparency = 1 })
	local ribbons = {}
	local n = if lod >= 0.5 then 3 else 2
	for i = 1, n do
		local t, a0, a1 = trail(holder, ColorSequence.new(el.Primary, el.Secondary))
		table.insert(ribbons, { trail = t, a0 = a0, a1 = a1, phase = (i - 1) * math.pi * 2 / n, tilt = i })
	end
	-- a thin white core trail inside the first ribbon (the white-hot core of the light)
	local coreTrail, c0, c1 = trail(holder, ColorSequence.new(WHITE, el.Core))
	coreTrail.Lifetime = 0.25
	-- light streaks peeling off the feet while running
	local feetAtt = Instance.new("Attachment")
	feetAtt.Position = Vector3.new(0, -2.6, 0.6)
	feetAtt.Parent = root
	local streaks = Common.emitter(feetAtt, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 4 }, { 1, 2 } }),
		Color = Common.seq(el.Core, el.Primary),
		LightEmission = 1,
		LightInfluence = 0,
		Size = Common.nseq({ { 0, 0.07 }, { 1, 0 } }),
		Speed = NumberRange.new(3, 6),
		EmissionDirection = Enum.NormalId.Back,
		SpreadAngle = Vector2.new(25, 10),
		Acceleration = Vector3.new(0, 1.5, 0),
		Lifetime = NumberRange.new(0.3, 0.45),
		Rate = 0,
	})
	local nextMote = 0
	Kit.every(function(_dt, t)
		if not root.Parent or os.clock() > state.untilT then
			for _, r in ipairs(ribbons) do
				r.trail.Enabled = false
			end
			coreTrail.Enabled = false
			streaks.Enabled = false
			active[victim] = nil
			task.delay(0.6, function()
				holder:Destroy()
				feetAtt:Destroy()
			end)
			return false
		end
		local pos = root.Position
		holder.CFrame = CFrame.new(pos)
		for _, r in ipairs(ribbons) do
			-- a slow helix: each ribbon circles the body while bobbing from the knees to above the head
			local a = t * 4.2 + r.phase
			local h = math.sin(t * 1.7 + r.phase * 1.3) * 1.8 + 0.3
			local rad = 1.9 + 0.25 * math.sin(t * 3 + r.tilt)
			local p = Vector3.new(math.cos(a) * rad, h, math.sin(a) * rad)
			r.a0.Position = p - Vector3.new(0, 0.45, 0)
			r.a1.Position = p + Vector3.new(0, 0.45, 0)
			if r == ribbons[1] then
				c0.Position = p - Vector3.new(0, 0.06, 0)
				c1.Position = p + Vector3.new(0, 0.06, 0)
			end
		end
		local hum = victim:FindFirstChildOfClass("Humanoid")
		local running = hum and hum.MoveDirection.Magnitude > 0.2
		streaks.Rate = if running then 26 * lod else 0
		if running and t >= nextMote and lod >= 0.5 then
			nextMote = t + 0.35
			Radiance.motes(pos - Vector3.new(0, 1.5, 0), 3, el, { lod = lod, speed = { 0.5, 1.5 }, life = { 0.6, 1 } })
		end
		return true
	end)
end

return Aurora
