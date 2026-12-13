-- Blink look (Light + Dash, Source "Feet", pose "Dash"; Phase E 2026-12-10, look rules in
-- Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1). The caster turns into light and is somewhere else: a flash,
-- the body is gone, a straight line of light streaks along the path, and they step out of a flash at the end.
-- Not a streak of the body itself with loops (Arcane Dash), fire (Blaze Dash), ice, wind, water, earth or a
-- lightning zig-zag: one clean, straight line of sunlight, golden after-images left where they vanished.
-- The movement and the hit are the server's (Forms/Dash.luau); this only draws.
--
-- In plain words, phase by phase:
--   charge   light gathers round the body: a soft glow at the chest, motes pulled in from all round, a thin halo
--            closing in round the waist, a glint just before (on the dasher's feet a faint sun etching).
--   vanish   a sun-flare at the chest (star, rays, lens streak), the body goes invisible (on every screen, drawn
--            only: LocalTransparencyModifier), a white-gold after-image of the body left standing and thinning
--            away, a halo ring snapping out on the floor, lit motes.
--   travel   a bright point of light with a lens streak races along the path; behind it a needle-thin white line
--            and a wider gold line hang in the air along the whole path and thin away from the start; motes shed
--            along it; anyone it passes flashes gold.
--   arrive   the body is back, a sun-flare at the chest, a halo ring rippling out on the floor with a dark twin,
--            streak sparks thrown forward, glints, motes settling.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Radiance = require(script.Parent.Radiance)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local Blink = {}

local WHITE = Radiance.WHITE

local function chestOf(char: Model, root: BasePart): Vector3
	local torso = char:FindFirstChild("UpperTorso") :: BasePart?
	return if torso and torso:IsA("BasePart") then torso.Position else root.Position + Vector3.new(0, 0.5, 0)
end

local function feetOf(root: BasePart): (Vector3, Vector3)
	local look = Ground.find(root.Position, Vector3.yAxis, 6)
	if look then
		return look.position, look.normal
	end
	return root.Position - Vector3.new(0, 3, 0), Vector3.yAxis
end

-- ===== charge =====

function Blink.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el = Common.element(data.spell)
	local h = Radiance.charge(data, windUp, {
		size = 0.3,
		corona = false,
		point = function(c: Model)
			local r = c:FindFirstChild("HumanoidRootPart") :: BasePart?
			return r and chestOf(c, r)
		end,
	})
	local feet, up = feetOf(root)
	local mark = Radiance.sunMark(feet, up, 5, el, { life = windUp + 0.4, alpha = 0.5, spin = 2 })
	-- a thin halo closing in round the waist
	Radiance.halo(Mesh.up(root.Position, Vector3.yAxis, 0), 2.6, 1.2, math.max(windUp, 0.1), el, { thick = 2 })
	if not h then
		return nil
	end
	local inner = h.stop
	function h.stop(cancelled: boolean)
		inner(cancelled)
		if cancelled and mark then
			mark.stop()
		end
	end
	return h
end

-- ===== the blink =====

-- A white-gold copy of the body where it is now, thinning away as it fades.
local function afterImage(char: Model, el, life: number)
	local parts = {}
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Transparency < 0.9 and p.Size.Magnitude < 8 then
			local ghost = Common.part({ Size = p.Size * 1.03, CFrame = p.CFrame, Color = WHITE, Transparency = 0.35 })
			table.insert(parts, { part = ghost, size = ghost.Size })
		end
	end
	Kit.every(function(_dt, t)
		local k = t / life
		if k >= 1 then
			for _, g in ipairs(parts) do
				g.part:Destroy()
			end
			return false
		end
		local c = WHITE:Lerp(el.Primary, math.min(k * 1.6, 1))
		for _, g in ipairs(parts) do
			g.part.Color = c
			g.part.Transparency = 0.35 + 0.65 * k
			g.part.Size = g.size * Vector3.new(1 - 0.7 * k, 1 + 0.15 * k, 1 - 0.7 * k)
			g.part.CFrame += Vector3.new(0, 1.5 * _dt, 0) -- rising a little as it goes
		end
		return true
	end)
end

-- hide / show the body on this screen (drawn only; the server still has it)
local function setHidden(char: Model, hidden: boolean)
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") or p:IsA("Decal") then
			(p :: any).LocalTransparencyModifier = if hidden then 1 else 0
		end
	end
end

function Blink.cast(data)
	local el, spell = Common.element(data.spell)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local dir: Vector3 = data.dir
	local budget = Kit.budget.new(root.Position, Kit.isMine(char))
	local lod = budget.lod
	local feet, up = feetOf(root)
	local startChest = chestOf(char, root)

	-- the vanish
	Radiance.flare(startChest, el, 8, { frames = 3 })
	afterImage(char, el, 0.45)
	if lod >= 0.5 then
		task.delay(0.05, function()
			afterImage(char, el, 0.3)
		end)
	end
	setHidden(char, true)
	Radiance.halo(Mesh.up(feet + up * 0.08, up, 0), 0.6, 4.5, 0.28, el, { color = WHITE, thick = 2 })
	Arcane.ring(Mesh.up(feet + up * 0.05, up, 0), 0.6, 3.8, 0.34, el.Dark, {
		thick = 1,
		alpha = 0.45,
		material = Enum.Material.SmoothPlastic,
	})
	Radiance.motes(startChest, 18, el, { speed = { 2, 5 }, life = { 0.6, 1.1 }, budget = budget })
	Common.sound("DashCast", root)
	Common.sound("FlashBurst", root)

	-- the travelling point of light and its line along the path
	local runner = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(startChest) })
	local ra = Instance.new("Attachment")
	ra.Parent = runner
	local glow = Common.emitter(ra, {
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		LockedToPart = true,
		Rate = 30,
		Color = Common.seq(WHITE, el.Secondary),
		LightEmission = 1,
		Size = NumberSequence.new(4),
		Transparency = Common.nseq({ { 0, 0.3 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.06, 0.1),
	})
	local shed = Common.emitter(ra, {
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.14 }, { 1, 0 } }),
		Speed = NumberRange.new(0.5, 2),
		SpreadAngle = Vector2.new(180, 180),
		Drag = 2,
		Acceleration = Vector3.new(0, 1, 0),
		Lifetime = NumberRange.new(0.6, 1.1),
		Rate = 140 * lod,
	})
	local light: PointLight? = nil
	if budget:take("lights", 1) > 0 then
		light = Common.light(runner, el.Light, 10, 1.4)
	end
	local startPart = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(startChest) })
	local la = Instance.new("Attachment")
	la.Parent = startPart
	local lineBeams = Kit.beam(la, ra, { el = el, width = 0.18, halo = 5, parent = startPart })

	local passed: { [Instance]: boolean } = {}
	local prev = startChest
	local finished = false
	local t0 = os.clock()
	local function arrive()
		finished = true
		setHidden(char, false)
		glow.Enabled = false
		shed.Enabled = false
		if light then
			Common.tween(light, 0.2, { Brightness = 0 })
		end
		Common.cleanup(runner, 1.3)
		-- the line hangs a moment, then thins away
		la.WorldPosition = startChest
		Kit.fade(lineBeams, 0.3, { delay = 0.06 })
		Common.cleanup(startPart, 0.6)
		if not root.Parent then
			return
		end
		local chest = chestOf(char, root)
		local f2, up2 = feetOf(root)
		Radiance.flare(chest, el, 7, { frames = 2 })
		Radiance.halo(Mesh.up(f2 + up2 * 0.08, up2, 0), 0.6, 5, 0.3, el, { color = WHITE, thick = 2 })
		Arcane.ring(Mesh.up(f2 + up2 * 0.05, up2, 0), 0.6, 4.2, 0.38, el.Dark, {
			thick = 1,
			alpha = 0.45,
			material = Enum.Material.SmoothPlastic,
		})
		Kit.sparks(chest, 18, {
			el = el,
			dir = dir,
			spread = 40,
			speed = { 30, 60 },
			life = { 0.12, 0.28 },
			gravity = 30,
			budget = budget,
		})
		Radiance.glints(chest, 6, el, { budget = budget })
		Radiance.motes(chest, 16, el, { speed = { 2, 5 }, life = { 0.6, 1.1 }, budget = budget })
		Radiance.sunMark(f2, up2, 4.5, el, { life = 1.2 })
		Common.sound("BodyLand", root)
	end
	Kit.every(function(_dt, t)
		if finished then
			return false
		end
		if not root.Parent then
			arrive()
			return false
		end
		local now = chestOf(char, root)
		runner.CFrame = CFrame.new(now)
		if t < 0.05 or math.random() < 0.35 then
			Radiance.streak(now, el, 4, 0.06)
		end
		-- anyone it passes flashes gold (look only; the server decides the hit)
		for _, victim in ipairs(Targets.all()) do
			local vr = victim ~= char and not passed[victim] and Targets.root(victim)
			if vr then
				local ab = now - prev
				local ap = vr.Position - prev
				local k = if ab.Magnitude > 1e-3 then math.clamp(ap:Dot(ab) / ab:Dot(ab), 0, 1) else 0
				if (prev + ab * k - vr.Position).Magnitude <= spell.HitRadius then
					passed[victim] = true
					Kit.hitOverlay(victim, el.Primary)
					Kit.starFlash(vr.Position, el.Secondary, 4, 2, { pop = false })
				end
			end
		end
		prev = now
		if os.clock() - t0 >= spell.DashTime + 0.03 then
			arrive()
			return false
		end
		return true
	end)
	-- safety: the body is never left hidden
	task.delay(spell.DashTime + 0.6, function()
		if char.Parent then
			setHidden(char, false)
		end
	end)
end

return Blink
