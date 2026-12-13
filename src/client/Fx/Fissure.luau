-- Fissure look (Rare Technique, Slam + Beam, cast in Arcane, Source "Ground", pose "Fissure"; Phase E wave 2).
-- "A crack races along the ground in a line, then bursts" (Wizard Combo Spells §5 row 8). Server: Forms/Fissure.
--
-- Charge (Charge.luau OWN -> Fissure.charge): the wizard raises the right fist over the head and drops into a
--   crouch; a rune draws itself under the feet, thin rings spin low round the legs and tighten, sparks are drawn
--   down into the floor, small arcs crawl over it, a floor light grows.
-- Release (the fist hits the floor): a star and a white ground flash at the fist, a gold ring, dust.
-- The crack (SpellStep "crack"): a white-hot crack races along the line at the server's speed, zig-zagging a
--   little, with a wider blue glow and a dark scar; the ground heaves up beside it in broken slabs (Blender
--   FissureLip, in the ground's own colour), the racing tip spits streak sparks and gravel and leaves a trail of
--   dust; a rune lights at the far end when it gets there (where it will burst). Just before the burst the whole
--   line heats back to white and trembles (the warning beat).
-- Burst (SpellStep "burst"): the world dims for a beat (Kit.stage); the whole line erupts at once: crystal lances
--   of force stabbing up out of the crack at angles, a thin wall of light shooting up along it and thinning away,
--   rocks and slabs thrown up, dust rolling out both sides, a shock line of thin rings racing outward, the bodies
--   the server hit flash blue. Tail: the lances shatter in order into faceted splinters, the crack cools from
--   white to blue to near-black and stays a moment as a dark scar with embers rising.

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local TechniqueFx = require(script.Parent.TechniqueFx)

local Fissure = {}

local WHITE = Arcane.WHITE
local GOLD = Arcane.GOLD

-- the running crack of a cast, so the burst can find it (by caster .. seq)
local cracks: { [string]: { lines: { any }, lips: { BasePart }, done: boolean } } = {}

local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

-- ===== charge =====

function Fissure.charge(data, windUp: number)
	local handle = TechniqueFx.groundCharge(data, windUp, { sigil = 6.5, cage = 3.2 })
	if not handle then
		return nil
	end
	local char: Model = data.caster
	local el = Common.element(data.spell)
	-- the fist: energy wrapping the right hand as it rises (a small cage round the knuckles)
	local hand = char:FindFirstChild("RightHand") :: BasePart?
	local fistCage = hand
		and Arcane.gyro({
			count = 2,
			colors = { WHITE, el.Secondary },
			radius = 0.9,
			alpha = 0.3,
			spin = 9,
			centre = function()
				return if hand.Parent then hand.Position else nil
			end,
		})
	return {
		stop = function(cancelled: boolean)
			if fistCage then
				fistCage.stop()
			end
			handle.stop(cancelled)
			if not cancelled and hand and hand.Parent then
				-- the fist hits the floor
				local look = Ground.find(hand.Position, Vector3.yAxis, 6)
				local at = if look then look.position else hand.Position - Vector3.new(0, 1, 0)
				local up = if look then look.normal else Vector3.yAxis
				Kit.starFlash(at + up * 0.8, el.Secondary, 7, 3)
				Common.disc(at + up * 0.06, up, WHITE, 1.5, 6, 0.07, 0.05)
				Arcane.ring(Mesh.up(at + up * 0.1, up), 0.5, 5, 0.32, GOLD, { thick = 1.6, alpha = 0.1 })
				Arcane.ring(Mesh.up(at + up * 0.08, up), 0.5, 4, 0.36, el.Dark, {
					name = "RingBand",
					thick = 0.6,
					alpha = 0.35,
					material = Enum.Material.SmoothPlastic,
				})
				local dust = if look then look.color:Lerp(Arcane.DUST, 0.6) else Arcane.DUST
				Kit.flipBurst(at + up * 0.5, "DustBurst", 6, {
					Color = ColorSequence.new(dust),
					Speed = NumberRange.new(8, 14),
					Drag = 3,
					Size = Common.nseq({ { 0, 1.5 }, { 1, 4.5 } }),
					Transparency = Common.nseq({ { 0, 1 }, { 0.12, 0.4 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.7, 1),
				})
				Common.shake(0.3, 0.2, at, 40)
			end
		end,
	}
end

-- ===== the crack racing along the line =====

function Fissure.crack(data)
	local el = Common.element(data.spell)
	local points: { Vector3 } = data.points
	local normals: { Vector3 } = data.normals
	local dir: Vector3 = data.dir
	local travel: number = data.travel
	if not points or #points < 2 then
		return
	end
	local side = Vector3.new(-dir.Z, 0, dir.X)
	local budget = Kit.budget.new(points[1], Kit.isMine(data.caster))
	local lod = budget.lod
	local entry = { lines = {}, lips = {}, done = false }
	cracks[key(data)] = entry
	task.delay(travel + (data.burstDelay or 0.2) + 3, function()
		cracks[key(data)] = nil
	end)

	-- a jagged path: every point nudged sideways a little (the first and last stay put)
	local path = {}
	for i, p in ipairs(points) do
		local j = if i == 1 or i == #points then 0 else (math.random() - 0.5) * 0.9
		path[i] = p + side * j
	end
	local look0 = Ground.find(points[1], normals[1], 6)
	local groundColor = if look0 then look0.color else Arcane.DUST
	local rockLook = look0 and table.clone(look0)
	if rockLook then
		rockLook.color = look0.color:Lerp(Arcane.ROCK, 0.35)
	end

	-- the tip: an anchor that runs along the path with sparks and grit
	local tipPart, tipAtt = Common.anchor(CFrame.new(points[1]), travel + 1)
	local spit = Common.emitter(tipAtt, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.8 }, { 1, 2 } }),
		Color = Common.seq(WHITE, el.Secondary),
		LightEmission = 1,
		Brightness = 2,
		Size = Common.nseq({ { 0, 0.14 }, { 1, 0.02 } }),
		Speed = NumberRange.new(18, 34),
		SpreadAngle = Vector2.new(35, 35),
		Acceleration = Vector3.new(0, -60, 0),
		Lifetime = NumberRange.new(0.2, 0.4),
		Rate = math.floor(90 * lod),
	})
	local trailDust = Common.emitter(tipAtt, {
		Texture = Common.Tex.SmokeFlip or Common.Tex.Smoke,
		Color = ColorSequence.new(groundColor:Lerp(Arcane.DUST, 0.6)),
		LightEmission = 0,
		LightInfluence = 0,
		Speed = NumberRange.new(2, 5),
		SpreadAngle = Vector2.new(60, 60),
		Acceleration = Vector3.new(0, 1.5, 0),
		Size = Common.nseq({ { 0, 1.2 }, { 1, 3.5 } }),
		Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.6, 1),
		Rate = if lod >= 0.5 then 28 else 10,
	})
	local light = Kit.floorLight(points[1], el.Light, 10, 1.6, travel + 0.8, { budget = budget })
	Common.sound("PillarWarn", points[1])

	local segCount = #path - 1
	local made = 0
	local lipEvery = if lod >= 1 then 1 else 2
	Kit.every(function(_dt, t)
		local k = math.clamp(t / math.max(travel, 0.05), 0, 1)
		local reach = k * segCount
		-- the tip position along the path
		local i = math.min(math.floor(reach) + 1, segCount)
		local f = reach - (i - 1)
		local tip = path[i]:Lerp(path[i + 1], math.clamp(f, 0, 1))
		local n = normals[i] or Vector3.yAxis
		tipPart.CFrame = CFrame.lookAt(tip + n * 0.3, tip + n * 0.3 + dir + n * 0.9)
		local lp = light and light.Parent
		if lp and lp:IsA("BasePart") then
			lp.CFrame = CFrame.new(tip + n * 1.5)
		end
		-- lay every segment the tip has passed
		while made < math.min(math.floor(reach + 1e-3), segCount) do
			made += 1
			local a, b = path[made], path[made + 1]
			local nn = normals[made + 1] or n
			local line = TechniqueFx.crackLine(a, b, nn, el, { width = 0.26, life = travel + 2.4 - t })
			if line then
				table.insert(entry.lines, line)
			end
			-- a little star where each kink snaps open
			if made % 2 == 0 then
				Kit.starFlash(b + nn * 0.4, el.Secondary, 2.4, 2, { pop = false, streak = false })
			end
			-- the ground heaves up beside the crack (FissureLip slabs, in the ground's colour)
			if made % lipEvery == 0 then
				local mid = (a + b) / 2
				local seg = b - a
				local flat = Vector3.new(seg.X, 0, seg.Z)
				local fwd = if flat.Magnitude > 1e-3 then flat.Unit else dir
				local lip = Mesh.clone("FissureLip", {
					Material = if look0 then look0.material else Enum.Material.Slate,
					Color = groundColor:Lerp(Arcane.ROCK, 0.25),
				})
				if lip then
					local tpl = lip.Size
					local scale = Vector3.new(1.05, 1, seg.Magnitude / tpl.Z * 1.15)
					local size1 = tpl * scale
					local base = CFrame.lookAt(mid, mid + fwd, nn)
					lip.Size = size1
					lip.CFrame = base * CFrame.new(0, -size1.Y * 0.6, 0)
					table.insert(entry.lips, lip)
					-- pops up out of the floor in 0.08 s with a little overshoot
					Kit.every(function(_dt2, t2)
						if not lip.Parent then
							return false
						end
						local q = math.clamp(t2 / 0.08, 0, 1)
						local h = -size1.Y * 0.6 + size1.Y * 0.62 * (1 - (1 - q) ^ 3)
						lip.CFrame = base * CFrame.new(0, h, 0)
						return q < 1
					end)
				end
				if lod >= 0.5 and rockLook then
					Ground.pebbles(mid, nn, 1.5, rockLook, 2)
				end
			end
		end
		if k >= 1 then
			spit.Enabled = false
			trailDust.Enabled = false
			-- the far end: a rune where it will burst, and the line heats back up (the warning beat)
			local last = points[#points]
			Arcane.sigil(last, normals[#normals], 5, { el = el, life = (data.burstDelay or 0.15) + 0.2, spin = 3 })
			Kit.starFlash(last + Vector3.yAxis, el.Secondary, 5, 3, { pop = false })
			for _, line in ipairs(entry.lines) do
				line:heat((data.burstDelay or 0.15) + 0.12) -- white-hot and trembling until the burst
			end
			return false
		end
		return true
	end)
end

-- ===== the burst =====

local function lance(at: Vector3, up: Vector3, side: Vector3, el, tall: number): MeshPart?
	-- a crystal lance of force stabbing up out of the crack, leaning out to one side (point at the mesh's -Y)
	local lean = (up + side * (math.random() - 0.5) * 1.3).Unit
	local p = Arcane.neon("ArcaneLance", if math.random() < 0.35 then WHITE else el.Secondary, 0)
	if not p then
		return nil
	end
	local tpl = p.Size
	local s = tall / tpl.Y
	p.Size = tpl * s
	local cf = Mesh.along(at + lean * tall * 0.5 - lean * tall * 0.15, -lean, math.random() * 6.28)
	p.CFrame = cf * CFrame.new(0, tall * 0.4, 0)
	-- shoots up out of the ground in 0.06 s
	Kit.every(function(_dt, t)
		if not p.Parent then
			return false
		end
		local q = math.clamp(t / 0.06, 0, 1)
		p.CFrame = cf * CFrame.new(0, tall * 0.4 * (1 - q), 0)
		return q < 1
	end)
	return p
end

function Fissure.burst(data)
	local el = Common.element(data.spell)
	local points: { Vector3 } = data.points
	local normals: { Vector3 } = data.normals
	local dir: Vector3 = data.dir
	local width: number = data.width or 5
	if not points or #points < 2 then
		return
	end
	local side = Vector3.new(-dir.Z, 0, dir.X)
	local mid = points[math.max(1, math.floor(#points / 2))]
	local budget = Kit.budget.new(mid, Kit.isMine(data.caster))
	local lod = budget.lod
	local entry = cracks[key(data)]

	Kit.stage({ from = mid, hold = 0.18, worldOnly = true, tint = el.Light })
	Kit.floorLight(mid, el.Light, 16, 2.4, 0.6, { budget = budget })

	-- the lances, the light wall, the rocks: spread a few per frame (one stretch of crack each)
	local lances: { BasePart } = {}
	local calls = {}
	local look0 = Ground.find(points[1], normals[1], 6)
	local rockLook = look0 and table.clone(look0)
	if rockLook then
		rockLook.color = look0.color:Lerp(Arcane.ROCK, 0.6)
	end
	local every = if lod >= 1 then 1 else 2
	for i = 1, #points - 1, every do
		local a, b = points[i], points[i + 1]
		local n = normals[i] or Vector3.yAxis
		table.insert(calls, function()
			local c = (a + b) / 2
			Kit.starFlash(c + n * 1.2, el.Secondary, 6, 2, { pop = false })
			local count = if lod >= 1 then 2 else 1
			for _ = 1, count do
				local p = lance(c + (b - a) * (math.random() - 0.5), n, side, el, 3.5 + math.random() * 4)
				if p then
					table.insert(lances, p)
				end
			end
			-- the light wall: a thin upright sheet along this stretch, shooting up and thinning away
			local seg = b - a
			local wall = Common.part({
				Size = Vector3.new(0.3, 1, seg.Magnitude + 0.4),
				CFrame = CFrame.lookAt(c + n * 0.5, c + n * 0.5 + seg, n),
				Color = el.Secondary,
				Transparency = 0.15,
			})
			local core = Common.part({
				Size = Vector3.new(0.1, 1, seg.Magnitude + 0.4),
				CFrame = wall.CFrame,
				Color = WHITE,
			})
			local base = wall.CFrame
			local H = 9 + math.random() * 3
			Kit.every(function(_dt, t)
				local k = t / 0.32
				if k >= 1 or not wall.Parent then
					wall:Destroy()
					core:Destroy()
					return false
				end
				local h = 1 + (H - 1) * (1 - (1 - k) ^ 3)
				local thin = 1 - k
				wall.Size = Vector3.new(0.3 * thin + 0.02, h, seg.Magnitude + 0.4)
				wall.CFrame = base * CFrame.new(0, h / 2, 0)
				wall.Transparency = 0.15 + 0.85 * k ^ 1.5
				core.Size = Vector3.new(0.1 * thin + 0.01, h * 0.8, seg.Magnitude + 0.3)
				core.CFrame = base * CFrame.new(0, h * 0.4, 0)
				core.Transparency = k ^ 2
				return true
			end)
			if rockLook and math.random() < 0.6 * lod + 0.2 then
				Mesh.throwRocks(c, n, 1.5, rockLook, if lod >= 1 then 2 else 1, 0.9)
			end
		end)
	end
	Kit.spread(calls, 3)

	-- the shock line: thin rings racing out from points along the crack, dust rolling out both sides
	for i = 1, #points, if lod >= 1 then 3 else 5 do
		local p = points[i]
		local n = normals[i] or Vector3.yAxis
		Arcane.ring(Mesh.up(p + n * 0.1, n), 0.4, width * 0.8, 0.3, WHITE, { name = "RingBand", thick = 0.4 })
	end
	local dustJobs = {}
	for i = 1, #points, 2 do
		table.insert(dustJobs, { at = points[i] + Vector3.yAxis * 0.6, n = 3 })
	end
	local dustColor = if look0 then look0.color:Lerp(Arcane.DUST, 0.6) else Arcane.DUST
	Kit.emitMany(
		Kit.flip("DustBurst", {
			Color = ColorSequence.new(dustColor),
			Speed = NumberRange.new(width * 1.4, width * 2.2),
			Drag = 3.5,
			Acceleration = Vector3.new(0, 1.5, 0),
			Size = Common.nseq({ { 0, 2 }, { 1, 6 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.12, 0.4 }, { 1, 1 } }),
			Lifetime = NumberRange.new(1, 1.5),
			LightInfluence = 0,
			LightEmission = 0,
		}),
		dustJobs,
		{ lanes = 2, budget = budget }
	)
	task.delay(0.04, function()
		local jobs = {}
		for i = 1, #points, 2 do
			table.insert(jobs, function()
				Kit.sparks(points[i] + Vector3.yAxis * 0.4, 8, {
					el = el,
					color = el.Secondary,
					dir = Vector3.yAxis,
					spread = 40,
					speed = { 35, 70 },
					gravity = 70,
					budget = budget,
				})
			end)
		end
		Kit.spread(jobs, 3)
	end)
	TechniqueFx.flashVictims(data.victims, el, { budget = budget, dir = Vector3.yAxis, delay = 0.03 })

	-- the crack flares once more, then cools (its own timer); the heaved slabs sink back
	if entry then
		entry.done = true
		for _, line in ipairs(entry.lines) do
			line:heat(0.12) -- flares once more, then cools from white to blue to near-black
		end
		local lips = entry.lips
		task.delay(1.4, function()
			Kit.fade(lips, 0.5, { thin = "Y", ease = "in" })
		end)
	end
	-- the lances shatter in order from the caster's end, the tail of embers
	task.delay(0.5, function()
		Kit.removeInOrder(lances, 0.025, "energy", { el = el, budget = budget })
	end)
	task.delay(0.3, function()
		local jobs = {}
		for i = 1, #points, 3 do
			table.insert(jobs, { at = points[i] + Vector3.yAxis * 0.4, n = 3 })
		end
		Kit.emitMany(
			Arcane.embers(el, {
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(40, 40),
				Speed = NumberRange.new(3, 7),
				Acceleration = Vector3.new(0, 3, 0),
				Lifetime = NumberRange.new(0.8, 1.4),
			}),
			jobs,
			{ lanes = 2, budget = budget }
		)
	end)
	Common.sound("SlamImpact", mid)
	Common.sound("PillarRise", mid)
	Common.shake(0.55, 0.3, mid, 60)
end

return Fissure
