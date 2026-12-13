-- Bomber Run look (Rare Technique, Rain + Dash, cast in Arcane, Source "Feet", pose "BomberRun"; Phase E wave 2).
-- "Dash forward while bolts rain down behind you" (Wizard Combo Spells §5 row 27). Server: Forms/Dash with option
-- Bombs (the body moves like a dash and hits nobody) + Forms/BomberRun (each bolt is called down behind the caster
-- and hits round where it lands).
--
-- Charge (Charge.luau OWN -> BomberRun.charge): a sprinter's crouch, one hand raised behind; energy gathers at the
--   feet (a small rune, rings tightening round the legs) and a rune circle opens in the sky above and behind the
--   caster, turning.
-- Run (Fx/Dash.luau Own -> BomberRun.cast): a star and a ring kicked over the floor; the sky rune follows overhead,
--   a little behind, while the body streaks low (pale after-images, speed lines, a thin glowing groove).
-- Each bolt (SpellStep "drop"): a small rune mark flashes on the ground where it will land; a white-cored bolt of
--   light (Kit.beam streak with a cyan rim and soft halo) shoots down out of the sky rune, slanting the way the
--   caster runs; on landing: star, glow mass, streak sparks, thin shock rings, a small gouge whose cracks cool to
--   navy, embers; the bodies near the blast flash blue (look only; the server decides the hit).

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local TechniqueFx = require(script.Parent.TechniqueFx)
local Targets = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Modules.Targets)

local BomberRun = {}

local WHITE = Arcane.WHITE
local SKY = 18 -- studs over the ground the sky rune hangs
local SKY_BACK = 5 -- studs behind the caster

local runes: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any
local skyAt: { [Instance]: Vector3 } = setmetatable({}, { __mode = "k" }) :: any

local function overhead(root: BasePart, dir: Vector3): Vector3
	local g = Ground.find(root.Position, Vector3.yAxis, 8)
	local y = (if g then g.position.Y else root.Position.Y - 3) + SKY
	local p = root.Position - dir * SKY_BACK
	return Vector3.new(p.X, y, p.Z)
end

function BomberRun.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local base = TechniqueFx.groundCharge(data, windUp, { sigil = 5, cage = 2.6, rings = 2, height = 0.5 })
	if not base or not root then
		return base
	end
	local el = Common.element(data.spell)
	local done = false
	local lv = root.CFrame.LookVector
	local fwd = Vector3.new(lv.X, 0, lv.Z)
	fwd = if fwd.Magnitude > 1e-3 then fwd.Unit else Vector3.zAxis
	local rune = TechniqueFx.skyRune(el, 7, function()
		if done or not root.Parent then
			return nil
		end
		return overhead(root, fwd)
	end)
	runes[char] = rune
	return {
		position = base.position,
		stop = function(cancelled: boolean)
			base.stop(cancelled)
			if cancelled then
				done = true
				rune.stop()
				runes[char] = nil
			else
				-- the run takes the rune over (cast); if no run comes, it goes by itself
				task.delay(1.5, function()
					if runes[char] == rune then
						done = true
						rune.stop()
						runes[char] = nil
					end
				end)
			end
		end,
	}
end

function BomberRun.cast(data)
	local el, spell = Common.element(data.spell)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local dir: Vector3 = data.dir
	local dashTime: number = spell.DashTime
	local budget = Kit.budget.new(root.Position, Kit.isMine(char))
	local lod = budget.lod

	-- the kick-off
	local look0 = Ground.find(root.Position, Vector3.yAxis, 6)
	local feet = if look0 then look0.position else root.Position - Vector3.new(0, 3, 0)
	local up0 = if look0 then look0.normal else Vector3.yAxis
	Kit.starFlash(feet + up0 * 0.8, el.Secondary, 7, 3)
	Arcane.ring(Mesh.up(feet + up0 * 0.08, up0), 0.6, 5.5, 0.26, WHITE, { name = "RingBand", thick = 0.5 })
	Kit.flipBurst(feet + up0 * 0.6 - dir, "DustBurst", 6, {
		Color = ColorSequence.new(if look0 then look0.color:Lerp(Arcane.DUST, 0.6) else Arcane.DUST),
		Speed = NumberRange.new(8, 14),
		Drag = 3,
		Size = Common.nseq({ { 0, 1.5 }, { 1, 4.5 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.12, 0.4 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.7, 1.1),
	}, { budget = budget })
	Common.sound("DashCast", root)

	-- the sky rune follows overhead, a little behind
	local old = runes[char]
	if old then
		old.stop()
	end
	local endAt = dashTime + 0.45
	local t0 = os.clock()
	local rune = TechniqueFx.skyRune(el, 7, function()
		if not root.Parent or os.clock() - t0 > endAt then
			return nil
		end
		local p = overhead(root, dir)
		skyAt[char] = p
		return p
	end)
	runes[char] = rune
	task.delay(endAt - 0.25, function()
		rune.stop()
		if runes[char] == rune then
			runes[char] = nil
		end
	end)

	-- the run: speed lines, after-images, a groove
	local center = Instance.new("Attachment")
	center.Parent = root
	local lines = Common.emitter(center, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 3 }, { 1, 3 } }),
		Rate = 90 * lod,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.12 }, { 1, 0.03 } }),
		Speed = NumberRange.new(14, 24),
		Lifetime = NumberRange.new(0.1, 0.18),
		SpreadAngle = Vector2.new(20, 20),
		EmissionDirection = Enum.NormalId.Back,
		Shape = Enum.ParticleEmitterShape.Box,
	})
	local prevGroove = feet
	local nextGhost = 0
	Kit.every(function(dt, t)
		if not root.Parent or t > dashTime + 0.05 then
			lines.Enabled = false
			task.delay(0.3, function()
				center:Destroy()
			end)
			return false
		end
		local look = Ground.find(root.Position, Vector3.yAxis, 6)
		if look and (look.position - prevGroove).Magnitude > 2.2 then
			TechniqueFx.crackLine(prevGroove, look.position, look.normal, el, { width = 0.12, life = 1 })
			prevGroove = look.position
		end
		nextGhost -= dt
		if nextGhost <= 0 and lod >= 0.5 then
			nextGhost = if lod >= 1 then 0.07 else 0.12
			TechniqueFx.ghost(char, el, 0.2)
		end
		return true
	end)
end

-- One bolt called down (server "SpellStep" drop): data.point (on the ground), data.dir, data.fall, data.i, data.count.
function BomberRun.drop(data)
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local dir: Vector3 = data.dir or Vector3.zAxis
	local fall: number = data.fall or 0.35
	local char: Model? = data.caster
	local budget = Kit.budget.new(point, Kit.isMine(char))
	local lod = budget.lod
	local g = Ground.find(point + Vector3.yAxis, Vector3.yAxis, 4)
	local up = if g then g.normal else Vector3.yAxis
	local radius: number = (spell.Bombs and spell.Bombs.Radius) or 4

	-- the mark where it will land
	local mark = Kit.groundMark("rune", point, up, radius * 1.4, { el = el, life = fall + 0.1 })
	-- the bolt: out of the sky rune (or straight above), slanting the way the caster runs
	local from = (char and skyAt[char]) or (point + Vector3.new(0, SKY, 0) - dir * 4)
	from = from + Vector3.new((math.random() - 0.5) * 2, 0, (math.random() - 0.5) * 2)
	Kit.starFlash(from, el.Secondary, 3.5, 2, { pop = false, streak = false })
	local holder = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(from) })
	local head = Instance.new("Attachment")
	head.Parent = holder
	local tail = Instance.new("Attachment")
	tail.Parent = holder
	local beams = Kit.beam(tail, head, { el = el, width = 0.22, halo = 4, taper = 1.6, parent = holder })
	Common.sound("RainDrop", point)
	Kit.every(function(_dt, t)
		local k = math.clamp(t / fall, 0, 1)
		local e = k * k -- speeding up as it falls
		local pos = from:Lerp(point, e)
		local back = from:Lerp(point, math.max(e - 0.3, 0))
		head.WorldPosition = pos
		tail.WorldPosition = back
		if k >= 1 then
			Kit.fade(beams, 0.08)
			Common.cleanup(holder, 0.2)
			return false
		end
		return true
	end)

	task.delay(fall, function()
		if mark then
			mark:stop()
		end
		Kit.impact(point, {
			el = el,
			normal = up,
			size = 0.65,
			sparks = 24,
			embers = 8,
			smoke = lod >= 0.5,
			light = data.i == 1 or data.i == data.count, -- one modest light, at the first and last drop only
			lightRange = 10,
			lightBrightness = 1.6,
			mark = "gouge",
			markSize = radius * 0.9,
			budget = budget,
			sound = "BoltImpact",
			shake = 0.2,
		})
		Arcane.shockRings(point, up, radius, el, 0.25)
		-- the bodies near the blast flash blue, at most twice a second each (look only)
		local near = {}
		for _, victim in ipairs(Targets.all()) do
			local vr = victim ~= char and Targets.root(victim)
			if vr then
				local o = vr.Position - point
				if Vector3.new(o.X, 0, o.Z).Magnitude <= radius and o.Y > -2 and o.Y < 7 then
					table.insert(near, victim)
				end
			end
		end
		TechniqueFx.flashVictims(near, el, { budget = budget, dir = up, minGap = 0.5 })
	end)
end

return BomberRun
