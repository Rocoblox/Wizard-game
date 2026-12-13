-- Bulldozer look (Rare Technique, Wall + Dash, cast in Arcane, Source "Ground", pose "Bulldozer"; Phase E wave 2).
-- "A wall that moves forward, pushing everyone" (Wizard Combo Spells §5 row 25). Server: Forms/Wall with a long,
-- fast Advance (W-039: it drives forward carrying anyone in front along, hurting each once, W-040: then crashes
-- forward). WallMove moves the drawing with the server's wall (same formula).
--
-- Charge (Charge.luau OWN -> Bulldozer.charge): a low wide stance, both palms pushed toward the floor; energy
--   gathers at the feet (rune, rings) and a rune line draws itself across the floor where the wall will rise.
-- Rise (Fx/Wall.luau Own -> Bulldozer.up): a star and a split in the floor; a heavy, low wall surges up: a dark
--   see-through crystal slab (Blender "CrystalPanel", lit, not Neon) with a curved plough blade of force across
--   its front (Blender "PlowBlade", see-through cyan Neon) and a thin white-hot cutting edge along the blade's
--   teeth and the top.
-- Drive: it ploughs forward: sparks grinding off the cutting edge, a bow wave of dust rolling ahead of it and
--   thrown out to both sides, two glowing grooves cut into the floor behind it (cooling to navy), thin crescents
--   peeling off the blade's corners; anyone it scoops up flashes blue (look only; the server decides the hit).
-- Stand: the blade's glow breathes down toward navy.
-- Crash (server "WallCrash"): it rears and slams flat forward: a star along the landing line, the slab and blade
--   burst into crystal splinters, thin shock rings, cracks, dust and a navy puff; anyone under it flashes blue.

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local TechniqueFx = require(script.Parent.TechniqueFx)
local WallMove = require(script.Parent.WallMove)
local Targets = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Modules.Targets)

local Bulldozer = {}

local WHITE = Arcane.WHITE

-- ===== charge =====

function Bulldozer.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local base = TechniqueFx.groundCharge(data, windUp, { sigil = 6, cage = 3, rings = 2, height = 0.5 })
	if not base or not root then
		return base
	end
	local el, spell = Common.element(data.spell)
	local lv = root.CFrame.LookVector
	local fwd = Vector3.new(lv.X, 0, lv.Z)
	fwd = if fwd.Magnitude > 1e-3 then fwd.Unit else Vector3.zAxis
	local at = root.Position + fwd * spell.Distance
	local look = Ground.find(at, Vector3.yAxis, 8)
	local floor = if look then look.position else at - Vector3.new(0, 3, 0)
	local cf = CFrame.lookAt(floor + Vector3.new(0, 0.06, 0), floor + Vector3.new(0, 0.06, 0) + fwd)
	local w = spell.Width
	local line = Common.part({ Size = Vector3.new(0.05, 0.05, 0.12), CFrame = cf, Color = WHITE })
	local glow =
		Common.part({ Size = Vector3.new(0.05, 0.03, 0.6), CFrame = cf, Color = el.Secondary, Transparency = 0.55 })
	local done = false
	Kit.every(function(_dt, t)
		if done or not line.Parent then
			return false
		end
		local k = math.clamp(t / math.max(windUp * 0.7, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		line.Size = Vector3.new(math.max(w * e, 0.05), 0.05, 0.12)
		glow.Size = Vector3.new(math.max(w * e, 0.05), 0.03, 0.6 + 0.3 * math.sin(t * 25))
		return t < windUp + 2
	end)
	local cleared = false
	local function clear()
		done = true
		if not cleared then
			cleared = true
			Kit.fade({ line, glow }, 0.15, { thin = "Z" })
		end
	end
	task.delay(windUp + 0.2, clear)
	return {
		position = base.position,
		stop = function(cancelled: boolean)
			base.stop(cancelled)
			if cancelled then
				clear()
			end
		end,
	}
end

-- ===== the wall =====

function Bulldozer.up(data)
	local el = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local duration: number = data.duration
	local adv = data.advance
	local char: Model? = data.caster
	local budget = Kit.budget.new(cf.Position, Kit.isMine(char))
	local lod = budget.lod
	local m = WallMove.new(data)
	local w, h, t = size.X, size.Y, size.Z
	local look = cf.LookVector
	local right = cf.RightVector
	local bottom = cf * CFrame.new(0, -h / 2, 0)
	local life = duration + 4
	local state = { mover = m, crashed = false }

	-- the rise: a star, the floor splits
	Kit.starFlash(bottom.Position + Vector3.new(0, 1, 0), el.Secondary, 8, 3)
	TechniqueFx.crackLine(bottom.Position - right * (w / 2), bottom.Position + right * (w / 2), Vector3.yAxis, el, {
		width = 0.3,
		life = 1.4,
	})

	-- the slab, the blade, the white-hot edges (offsets from the drawn wall centre)
	local items: { { part: BasePart, off: CFrame } } = {}
	local function add(p: BasePart?, off: CFrame)
		if p then
			Common.cleanup(p, life)
			table.insert(items, { part = p, off = off })
		end
	end
	local slab = Mesh.clone("CrystalPanel", {
		Material = Enum.Material.SmoothPlastic,
		Color = el.Primary:Lerp(el.Dark, 0.3),
		Transparency = 0.55,
		Reflectance = 0.2,
	}) or Common.part({
		Color = el.Primary:Lerp(el.Dark, 0.4),
		Material = Enum.Material.SmoothPlastic,
		Transparency = 0.6,
	})
	slab.Size = Vector3.new(w, h * 1.06, t * 1.2)
	add(slab, CFrame.new(0, h * 0.03, 0))
	local blade = Arcane.neon("PlowBlade", el.Secondary, 0.62)
	local bladeH = h * 0.7
	if blade then
		blade.Size = Vector3.new(w * 1.04, bladeH, math.max(bladeH * 0.37, 0.8))
		add(blade, CFrame.new(0, -h / 2 + bladeH / 2, -(t / 2 + blade.Size.Z * 0.45)))
	end
	local edgeZ = -(t / 2 + (if blade then blade.Size.Z * 0.9 else 0.3))
	add(Common.part({ Size = Vector3.new(w * 1.04, 0.1, 0.12), Color = WHITE }), CFrame.new(0, -h / 2 + 0.15, edgeZ))
	add(Common.part({ Size = Vector3.new(w, 0.1, t * 0.5), Color = WHITE }), CFrame.new(0, h / 2, 0))
	local function placeRise(k: number)
		local v = m.vis() * CFrame.new(0, -h * (1 - k), 0)
		for _, it in ipairs(items) do
			it.part.CFrame = v * it.off
		end
	end
	placeRise(0)

	-- the drive: grinding sparks off the cutting edge, a bow wave of dust, grooves behind
	local front, frontAtt = Common.anchor(bottom, duration + 1)
	front.Size = Vector3.new(w, 0.2, 0.4)
	frontAtt:Destroy()
	local grind = Common.emitter(front, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 3 }, { 1, 2 } }),
		Color = Common.seq(WHITE, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.14 }, { 1, 0.03 } }),
		Speed = NumberRange.new(18, 34),
		SpreadAngle = Vector2.new(35, 35),
		EmissionDirection = Enum.NormalId.Top,
		Acceleration = Vector3.new(0, -60, 0),
		Lifetime = NumberRange.new(0.15, 0.35),
		Rate = 0,
	})
	local groundLook = Ground.find(bottom.Position + Vector3.yAxis, Vector3.yAxis, 5)
	local dustColor = if groundLook then groundLook.color:Lerp(Arcane.DUST, 0.6) else Arcane.DUST
	local bow = Common.emitter(front, {
		Texture = Common.Tex.SmokeFlip or Common.Tex.Smoke,
		Color = ColorSequence.new(dustColor),
		LightEmission = 0,
		LightInfluence = 0,
		EmissionDirection = Enum.NormalId.Top,
		Speed = NumberRange.new(4, 9),
		SpreadAngle = Vector2.new(60, 60),
		Acceleration = Vector3.new(0, 2, 0),
		Drag = 2,
		Size = Common.nseq({ { 0, 1.6 }, { 1, 4.5 } }),
		Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.5, 0.9),
		Rate = 0,
	})
	local grooveL = bottom.Position - right * (w * 0.35)
	local grooveR = bottom.Position + right * (w * 0.35)
	local scooped: { [Instance]: boolean } = {}
	local grown, driving = false, false
	local nextBow = 0
	Kit.every(function(dt, age)
		if state.crashed or not slab.Parent then
			grind.Enabled = false
			bow.Enabled = false
			return false
		end
		if not grown then
			local k = math.clamp(age / 0.15, 0, 1)
			placeRise(1 - (1 - k) ^ 3)
			if k >= 1 then
				grown = true
				for _, it in ipairs(items) do
					m.add(it.part, false, true)
				end
				Kit.sparks(bottom.Position + Vector3.new(0, h, 0), 14, {
					el = el,
					color = el.Secondary,
					dir = Vector3.yAxis,
					spread = 60,
					speed = { 20, 40 },
					gravity = 40,
					budget = budget,
				})
			end
		end
		local moving = adv ~= nil and m.moving()
		local c = m.cf()
		local foot = c * CFrame.new(0, -h / 2, edgeZ)
		front.CFrame = foot * CFrame.Angles(math.rad(-50), 0, 0) -- top tipped forward: sprays up and ahead
		if moving ~= driving then
			driving = moving
			grind.Rate = if moving then 120 * lod else 0
			bow.Rate = if moving and lod >= 0.5 then 40 else 0
		end
		if moving then
			local l = c * CFrame.new(-w * 0.35, -h / 2, 0)
			local r = c * CFrame.new(w * 0.35, -h / 2, 0)
			if (l.Position - grooveL).Magnitude > 2.2 then
				TechniqueFx.crackLine(grooveL, l.Position, Vector3.yAxis, el, { width = 0.18, life = 1.4 })
				TechniqueFx.crackLine(grooveR, r.Position, Vector3.yAxis, el, { width = 0.18, life = 1.4 })
				grooveL, grooveR = l.Position, r.Position
			end
			nextBow -= dt
			if nextBow <= 0 and lod >= 0.5 then
				nextBow = 0.08
				local sgn = if math.random() < 0.5 then -1 else 1
				local p = (c * CFrame.new(sgn * w / 2, -h * 0.2, edgeZ)).Position
				local side = right * sgn
				Kit.slash(CFrame.lookAt(p, p + (side + look * 0.4)) * CFrame.Angles(0, 0, math.rad(80)), {
					el = el,
					color = if math.random() < 0.5 then WHITE else el.Secondary,
					size = 3,
					time = 0.16,
					hold = 0.1,
					sweep = sgn * 0.6,
					drift = side * 14 + look * 8,
				})
			end
			-- anyone scooped up by the blade (look only)
			for _, victim in ipairs(Targets.all()) do
				local vr = victim ~= char and not scooped[victim] and Targets.root(victim)
				if vr then
					local p = c:PointToObjectSpace(vr.Position)
					if
						p.Z <= t / 2
						and p.Z >= -(t / 2 + 3)
						and math.abs(p.X) <= w / 2 + 1
						and math.abs(p.Y) <= h / 2 + 3
					then
						scooped[victim] = true
						TechniqueFx.flashVictims({ victim }, el, { dir = look, budget = budget, size = 5 })
					end
				end
			end
		elseif grown and blade then
			-- standing: the blade's glow breathes down toward navy
			local k = math.clamp((age - (if adv then adv.Time else 0)) / 1.2, 0, 1)
			blade.Color = el.Secondary:Lerp(el.Dark, 0.5 * k * (0.7 + 0.3 * math.sin(age * 5)))
		end
		return age < life
	end)
	Common.sound("WallUp", cf.Position)
	Common.sound("DashCast", cf.Position)

	-- the crash
	function state.crash(d)
		if state.crashed then
			return
		end
		state.crashed = true
		if not grown then
			grown = true
			placeRise(1)
			for _, it in ipairs(items) do
				m.add(it.part, false, true)
			end
		end
		if blade then
			Common.tween(blade, 0.12, { Transparency = 0.4, Color = el.Secondary })
		end
		m.crash(d, function()
			local zone, zw, zl = WallMove.zone(d)
			local g = Ground.find(zone.Position + Vector3.new(0, 1, 0), Vector3.yAxis, 5)
			local up = if g then g.normal else Vector3.yAxis
			local at = if g then g.position + up * 0.1 else zone.Position
			for _, x in ipairs({ -zw * 0.3, 0, zw * 0.3 }) do
				Kit.starFlash((zone * CFrame.new(x, 0.8, 0)).Position, el.Secondary, 7, 3, { pop = x == 0 })
			end
			Arcane.shockRings(at, up, math.max(zw, zl) * 0.75, el, 0.34)
			Kit.floorLight(at, el.Light, 14, 2.2, 0.5, { budget = budget })
			Arcane.overlayNear(at, math.max(zw, zl) * 0.6, char, TechniqueFx.overlay(el), 0)
			for _ = 1, (if lod >= 1 then 10 elseif lod >= 0.5 then 6 else 3) do
				local pos = (zone * CFrame.new((math.random() - 0.5) * zw, 0.5, (math.random() - 0.5) * zl)).Position
				Arcane.shatter(pos, 1, el, { dir = up, spread = 0.6, speed = { 12, 26 }, scale = 1.1, time = 0.8 })
			end
			if g then
				for _, x in ipairs({ -zw * 0.3, zw * 0.3 }) do
					Ground.crack(
						(zone * CFrame.new(x, 0, 0)).Position,
						up,
						zl * 0.7,
						{ glow = el.Primary, glowCore = WHITE, glowTime = 0.8, life = 2.5 }
					)
				end
			end
			local _, att = Common.anchor(zone * CFrame.new(0, 0.4, 0) * CFrame.Angles(-math.pi / 2, 0, 0), 2.5)
			Kit.flipBurst(att, "DustBurst", 10, {
				Color = ColorSequence.new(dustColor),
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(80, 80),
				Speed = NumberRange.new(8, 16),
				Drag = 3,
				Size = Common.nseq({ { 0, 2.5 }, { 1, 7 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.12, 0.45 }, { 1, 1 } }),
				Lifetime = NumberRange.new(1, 1.4),
			}, { budget = budget })
			Kit.flipBurst(
				att,
				"SmokeRoll",
				3,
				Arcane.smoke(el.Dark, {
					Size = Common.nseq({ { 0, 2 }, { 1, 5 } }),
					Speed = NumberRange.new(2, 5),
					Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.8, 1.1),
				}),
				{ budget = budget }
			)
			for _, it in ipairs(items) do
				it.part:Destroy()
			end
			Common.shake(0.5, 0.3, zone.Position, 45)
			Common.sound("WallBreak", zone.Position)
		end)
	end
	return state
end

function Bulldozer.crash(data, state)
	if state and state.crash then
		state.crash(data)
	end
end

return Bulldozer
