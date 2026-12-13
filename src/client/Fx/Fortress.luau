-- Fortress look (Rare Technique, Slam + Wall, cast in Arcane, Source "Ground", pose "Fortress"; Phase E wave 2).
-- "Walls rise in a ring around you" (Wizard Combo Spells §5 row 10); walls advance and crash (W-039, W-040).
-- Server: Forms/Fortress (the solid invisible walls, the shove, the crash hits).
--
-- Charge (Charge.luau OWN -> Fortress.charge): the wizard crouches low with both palms down; a wide rune spins
--   under the feet, thin rings tighten round the legs, and a ring of short glowing cuts appears on the floor where
--   each wall will break out (the warning), cracks crawling outward from the feet to them.
-- Rise (SpellStep "rise"): the world dims for a beat; every wall bursts up out of the floor in two frames with a
--   star at its foot: battlemented rampart panels of dark arcane stone (Blender RampartPanel, hand-cut blocks
--   with real gaps) whose mortar glows white-hot and cools to electric blue (a Neon core inside the panel shows
--   through the gaps), slabs and grit flung up at each foot, a white ground flash and a gold ring round the caster.
-- Advance (W-039): the ring slides outward ploughing the ground: a furrow of dust and sparks at each wall's foot,
--   glowing cracks left behind; anyone it shoves flashes blue (SpellStep "shove").
-- Stand: the mortar breathes between blue and a deeper blue, small arcs crackle along the battlements, a soft
--   floor light inside.
-- Crash (SpellStep "crash", W-040): the mortar flares white, every wall rears back a little and topples outward,
--   pivoting on its outer foot; where it lands: a line of dust, a star, thin shock rings, rocks and stone blocks
--   thrown, cracks; then each slab breaks up in order into stone puffs and faceted splinters. SpellStep
--   "crashHit" flashes the bodies the server hit.

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local TechniqueFx = require(script.Parent.TechniqueFx)

local Fortress = {}

local WHITE = Arcane.WHITE
local GOLD = Arcane.GOLD
local STONE = Color3.fromRGB(34, 40, 62) -- dark arcane stone (navy-grey), reads against the glowing mortar

type Panel = { mesh: BasePart?, core: BasePart, out: Vector3, foot: number, h: number }
local forts: { [string]: { panels: { Panel }, center: Vector3, thick: number, alive: boolean, light: PointLight? } } =
	{}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

-- the side length of a regular n-gon whose faces sit r studs from its centre (same as the server)
local function sideFor(r: number, n: number, thick: number): number
	return 2 * r * math.tan(math.pi / n) + thick * 0.9
end

-- ===== charge =====

function Fortress.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local handle = TechniqueFx.groundCharge(data, windUp, { sigil = 9, cage = 3.6, rings = 3 })
	if not handle or not root then
		return handle
	end
	local el, spell = Common.element(data.spell)
	local floor = handle.position()
	local n: number = spell.Count or 6
	local r0: number = spell.StartRadius or 4
	local look = root.CFrame.LookVector
	local phase = math.atan2(look.X, look.Z)
	-- the warning: a short glowing cut on the floor where each wall will break out, cracks crawling to them
	local cuts = {}
	for i = 1, n do
		local a = phase + (i - 1) * (2 * math.pi / n)
		local out = Vector3.new(math.sin(a), 0, math.cos(a))
		local tang = Vector3.new(out.Z, 0, -out.X)
		local c = floor + out * r0
		local w = sideFor(r0, n, 1) * 0.45
		task.delay(windUp * 0.2 + i * 0.03, function()
			local cut = TechniqueFx.crackLine(c - tang * w, c + tang * w, Vector3.yAxis, el, {
				width = 0.2,
				life = windUp * 0.8 + 0.6,
			})
			if cut then
				table.insert(cuts, cut)
			end
			TechniqueFx.crackLine(floor + out * 0.8, c, Vector3.yAxis, el, { width = 0.12, life = windUp * 0.8 + 0.4 })
		end)
	end
	return {
		stop = function(cancelled: boolean)
			handle.stop(cancelled)
			if cancelled then
				for _, cut in ipairs(cuts) do
					cut:stop()
				end
			end
		end,
	}
end

-- ===== the walls =====

-- sink: studs the panel is still under the floor (p.h = fully buried, negative = overshooting up)
local function placePanel(p: Panel, center: Vector3, r: number, w: number, thick: number, sink: number)
	local pos = Vector3.new(center.X, p.foot + p.h / 2 - sink, center.Z) + p.out * r
	local cf = CFrame.lookAt(pos, pos + p.out)
	if p.mesh then
		p.mesh.Size = Vector3.new(w, p.h, thick)
		p.mesh.CFrame = cf
	end
	-- the glowing mortar: inside the block courses (not the battlements), thinner than every block
	p.core.Size = Vector3.new(w * 0.96, p.h * 0.8, thick * 0.6)
	p.core.CFrame = cf * CFrame.new(0, -p.h * 0.1, 0)
end

function Fortress.rise(data)
	local el = Common.element(data.spell)
	local center: Vector3 = data.center
	local outs: { Vector3 } = data.outs
	local n = #outs
	local r0, r1 = data.r0, data.r1
	local thick: number = data.thick
	local budget = Kit.budget.new(center, Kit.isMine(data.caster))
	local lod = budget.lod
	local elapsed = math.max(workspace:GetServerTimeNow() - (data.started or workspace:GetServerTimeNow()), 0)

	Kit.stage({ from = center, hold = 0.15, worldOnly = true, tint = el.Light })
	Kit.starFlash(center + Vector3.new(0, 2, 0), el.Secondary, 12, 3)
	Common.disc(center + Vector3.new(0, 0.08, 0), Vector3.yAxis, WHITE, 3, r0 * 2.4, 0.08, 0.05)
	Arcane.ring(
		Mesh.up(center + Vector3.new(0, 0.12, 0), Vector3.yAxis),
		1,
		r0 * 1.4,
		0.4,
		GOLD,
		{ thick = 2, alpha = 0.1 }
	)
	Arcane.shockRings(center, Vector3.yAxis, r0 * 1.6, el, 0.3)
	local light = Kit.floorLight(center, el.Light, 14, 1.6, data.duration + 1, { budget = budget })

	local look = Ground.find(center, Vector3.yAxis, 8)
	local rockLook = look and table.clone(look)
	if rockLook then
		rockLook.color = look.color:Lerp(Arcane.ROCK, 0.5)
	end
	local panels: { Panel } = {}
	local fort = { panels = panels, center = center, thick = thick, alive = true, light = light }
	forts[key(data)] = fort
	local w0 = sideFor(r0, n, thick)
	for i, out in ipairs(outs) do
		local h = data.heights[i]
		local mesh = Mesh.clone("RampartPanel", {
			Material = Enum.Material.Slate,
			Color = STONE,
		})
		local core = Common.part({ Color = WHITE, Size = Vector3.one })
		if not mesh then -- without the mesh: a plain dark stone slab round the glowing core
			mesh = Common.part({ Material = Enum.Material.Slate, Color = STONE, Size = Vector3.one })
			core.Transparency = 0.6
		end
		local p: Panel = { mesh = mesh, core = core, out = out, foot = data.feet[i], h = h }
		panels[i] = p
		placePanel(p, center, r0, w0, thick, h)
		-- the burst out of the floor at its foot
		local foot = Vector3.new(center.X, p.foot + 0.5, center.Z) + out * r0
		Kit.starFlash(foot + Vector3.new(0, 1.5, 0), el.Secondary, 7, 2, { pop = false })
		if rockLook then
			Ground.rubble(foot, Vector3.yAxis, 2.5, rockLook, if lod >= 1 then 4 else 2)
			if lod >= 0.5 then
				Mesh.throwRocks(foot, Vector3.yAxis, 1.5, rockLook, 2, 0.8)
			end
		end
	end
	local dustColor = if look then look.color:Lerp(Arcane.DUST, 0.6) else Arcane.DUST
	local dustJobs = {}
	for _, p in ipairs(panels) do
		table.insert(dustJobs, { at = Vector3.new(center.X, p.foot + 0.6, center.Z) + p.out * r0, n = 4 })
	end
	Kit.emitMany(
		Kit.flip("DustBurst", {
			Color = ColorSequence.new(dustColor),
			Speed = NumberRange.new(6, 12),
			Drag = 3,
			Acceleration = Vector3.new(0, 2, 0),
			Size = Common.nseq({ { 0, 2 }, { 1, 6 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.12, 0.4 }, { 1, 1 } }),
			Lifetime = NumberRange.new(1, 1.4),
			LightInfluence = 0,
			LightEmission = 0,
		}),
		dustJobs,
		{ lanes = 2, budget = budget }
	)
	Kit.sparks(center + Vector3.new(0, 1, 0), 30, { el = el, speed = { 30, 70 }, gravity = 60, budget = budget })
	Common.sound("WallUp", center)
	Common.sound("PillarRise", center)
	Common.shake(0.5, 0.3, center, 50)

	-- the plough furrow at each wall's foot while it advances (one emitter for the whole ring)
	local _, plowAtt = Common.anchor(CFrame.new(center), data.advance + 1.5)
	local plow = Common.emitter(plowAtt, {
		Texture = Common.Tex.SmokeFlip or Common.Tex.Smoke,
		Color = ColorSequence.new(dustColor),
		LightEmission = 0,
		LightInfluence = 0,
		Speed = NumberRange.new(3, 7),
		SpreadAngle = Vector2.new(50, 50),
		EmissionDirection = Enum.NormalId.Top,
		Acceleration = Vector3.new(0, 1, 0),
		Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
		Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.6, 0.9),
	})
	local lastR = r0
	local riseT = 0.12
	local cracked = {}
	Kit.every(function(dt, t)
		if not fort.alive then
			return false
		end
		local now = elapsed + t
		-- rising out of the floor (first 0.12 s), with a little overshoot
		local q = math.clamp(t / riseT, 0, 1)
		local over = if q < 1 then 0 else math.max(0, 0.25 * math.sin(math.clamp((t - riseT) / 0.12, 0, 1) * math.pi))
		local k = math.clamp(now / data.advance, 0, 1)
		local r = r0 + (r1 - r0) * (1 - (1 - k) ^ 2)
		local w = sideFor(r, n, thick)
		for i, p in ipairs(panels) do
			local lift = p.h * (1 - (1 - q) ^ 3)
			placePanel(p, center, r, w, thick, p.h - lift - over)
			-- the mortar: white-hot on the rise, cooling to blue, then breathing
			local c
			-- (review 2026-12-10: shorter white-hot beat and a dimmer steady glow; the bright grid read as neon toy bricks)
			if t < 0.12 then
				c = WHITE:Lerp(el.Secondary, t / 0.12)
			elseif t < 0.4 then
				c = el.Secondary:Lerp(el.Primary:Lerp(el.Dark, 0.5), (t - 0.12) / 0.28)
			else
				local breathe = 0.5 + 0.5 * math.sin(t * 3 + i)
				c = el.Primary:Lerp(el.Dark, 0.5 + 0.25 * breathe)
			end
			p.core.Color = c
		end
		-- the advance: ploughing dust and cracks left behind
		if k < 1 and r - lastR > 0.6 then
			for i, p in ipairs(panels) do
				local footAt = Vector3.new(center.X, p.foot + 0.3, center.Z) + p.out * r
				plowAtt.WorldCFrame = CFrame.new(footAt)
				plow:Emit(if lod >= 1 then 2 else 1)
				if not cracked[i] or lod >= 1 then
					cracked[i] = true
					local a = Vector3.new(center.X, p.foot, center.Z) + p.out * lastR
					TechniqueFx.crackLine(a, a + p.out * (r - lastR), Vector3.yAxis, el, { width = 0.14, life = 1.2 })
				end
			end
			lastR = r
		elseif k >= 1 and plow.Enabled then
			plow.Enabled = false
		end
		-- small arcs crackling along the battlements while it stands
		if t > 0.4 and lod >= 0.5 and math.random() < dt * 6 then
			local p = panels[math.random(1, n)]
			local top = Vector3.new(center.X, p.foot + p.h, center.Z) + p.out * r
			local tang = Vector3.new(p.out.Z, 0, -p.out.X)
			local a = top + tang * (math.random() - 0.5) * w * 0.8
			local b = a + tang * (math.random() - 0.5) * 2.5 + Vector3.new(0, 0.4, 0)
			Common.arc(a, b, WHITE, 0.05, 0.06, 0.4, 3)
			Common.arc(a, b, el.Secondary, 0.12, 0.05, 0.4, 3)
		end
		if t > data.duration + data.advance + 2 then -- safety: the crash never came
			fort.alive = false
			for _, p in ipairs(panels) do
				if p.mesh then
					p.mesh:Destroy()
				end
				p.core:Destroy()
			end
			return false
		end
		return true
	end)
end

-- someone the moving wall ran into (W-040): a flash on them and a burst where it struck
function Fortress.shove(data)
	local el = Common.element(data.spell)
	TechniqueFx.flashVictims({ data.victim }, el, { dir = data.dir, size = 5 })
end

-- ===== the crash (W-040): every wall topples outward =====

function Fortress.crash(data)
	local el = Common.element(data.spell)
	local fort = forts[key(data)]
	forts[key(data)] = nil
	local center: Vector3 = data.center
	local r: number = data.r
	local thick: number = data.thick
	local fall: number = data.fall
	local budget = Kit.budget.new(center, Kit.isMine(data.caster))
	local lod = budget.lod
	if not fort then
		return
	end
	fort.alive = false
	if fort.light then
		Kit.fade(fort.light, fall + 0.3)
	end
	local n = #fort.panels
	local w = sideFor(r, n, thick)
	local look = Ground.find(center, Vector3.yAxis, 8)
	local rockLook = look and table.clone(look)
	if rockLook then
		rockLook.color = STONE:Lerp(look.color, 0.3)
		rockLook.material = Enum.Material.Slate
	end
	local dustColor = if look then look.color:Lerp(Arcane.DUST, 0.6) else Arcane.DUST
	Common.sound("WallBreak", center)

	local pieces: { BasePart } = {}
	for _, p in ipairs(fort.panels) do
		if p.mesh then
			table.insert(pieces, p.mesh)
		end
		table.insert(pieces, p.core)
	end
	local REAR = 0.12 -- seconds rearing back before it falls
	Kit.every(function(_dt, t)
		local landed = t >= REAR + fall
		for _, p in ipairs(fort.panels) do
			-- pivot on the outer bottom edge: rear back a little (toward the caster), then fall outward flat
			local pivotPos = Vector3.new(center.X, p.foot, center.Z) + p.out * (r + thick / 2)
			local base = CFrame.lookAt(pivotPos, pivotPos + p.out)
			local angle
			if t < REAR then
				angle = -math.rad(8) * math.sin(t / REAR * math.pi * 0.5)
			else
				local q = math.clamp((t - REAR) / fall, 0, 1)
				angle = -math.rad(8) + (math.rad(90) + math.rad(8)) * q * q -- accelerating like a real fall
			end
			-- rotate round the pivot's X axis (tipping the top outward = toward the look direction)
			local cf = base * CFrame.Angles(-angle, 0, 0) * CFrame.new(0, p.h / 2, thick / 2)
			if p.mesh and p.mesh.Parent then
				p.mesh.CFrame = cf
			end
			if p.core.Parent then
				p.core.CFrame = cf * CFrame.new(0, -p.h * 0.1, 0)
				p.core.Color = if t < REAR
					then WHITE
					else el.Secondary:Lerp(el.Primary, math.clamp(t / (REAR + fall), 0, 1))
			end
		end
		if landed then
			return false
		end
		return true
	end)
	-- the landing: a line of dust, a star, shock rings, rocks and blocks, cracks; then the slabs break up
	task.delay(REAR + fall, function()
		Kit.stage({ from = center, hold = 0.1, worldOnly = true, tint = el.Light })
		local calls = {}
		for _, p in ipairs(fort.panels) do
			table.insert(calls, function()
				local land = Vector3.new(center.X, p.foot, center.Z) + p.out * (r + thick / 2 + p.h * 0.55)
				local tang = Vector3.new(p.out.Z, 0, -p.out.X)
				Kit.starFlash(land + Vector3.new(0, 1, 0), el.Secondary, 7, 2, { pop = false })
				Arcane.ring(Mesh.up(land + Vector3.new(0, 0.1, 0), Vector3.yAxis), 0.5, 5, 0.3, WHITE, {
					name = "RingBand",
					thick = 0.4,
				})
				TechniqueFx.crackLine(land - tang * w * 0.45, land + tang * w * 0.45, Vector3.yAxis, el, {
					width = 0.2,
					life = 1.4,
				})
				Kit.flipBurst(land + Vector3.new(0, 0.6, 0), "DustBurst", if lod >= 1 then 6 else 3, {
					Color = ColorSequence.new(dustColor),
					Speed = NumberRange.new(8, 16),
					Drag = 3,
					Acceleration = Vector3.new(0, 1.5, 0),
					Size = Common.nseq({ { 0, 2 }, { 1, 6 } }),
					Transparency = Common.nseq({ { 0, 1 }, { 0.12, 0.4 }, { 1, 1 } }),
					Lifetime = NumberRange.new(1, 1.4),
					LightInfluence = 0,
					LightEmission = 0,
				}, { budget = budget })
				Kit.sparks(land + Vector3.new(0, 0.4, 0), 10, {
					el = el,
					color = el.Secondary,
					dir = p.out + Vector3.new(0, 1, 0),
					spread = 50,
					speed = { 30, 60 },
					gravity = 60,
					budget = budget,
				})
				if rockLook then
					Mesh.throwRocks(land, Vector3.yAxis, 2, rockLook, if lod >= 1 then 3 else 1, 0.9)
				end
			end)
		end
		Kit.spread(calls, 2)
		Common.sound("SlamImpact", center)
		Common.shake(0.55, 0.3, center, 60)
		task.delay(0.35, function()
			local shards = {}
			for i = 1, math.min(n, 4) do
				shards[i] = function()
					local p = fort.panels[i]
					local at = Vector3.new(center.X, p.foot + 0.6, center.Z) + p.out * (r + p.h * 0.5)
					Arcane.shatter(at, 3, el, { dir = Vector3.yAxis, spread = 1, speed = { 10, 22 }, scale = 0.7 })
				end
			end
			Kit.spread(shards, 2)
			Kit.removeInOrder(pieces, 0.04, "stone", { el = el, budget = budget })
		end)
	end)
end

function Fortress.crashHit(data)
	local el = Common.element(data.spell)
	TechniqueFx.flashVictims(data.victims, el, { dir = Vector3.yAxis, size = 5 })
end

-- (Epic Ice Fortress restyles the standing panels: Fx/FrostFortress.luau)
Fortress.forts = forts

return Fortress
