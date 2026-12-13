-- Crystal Slam look (Epic pilot, Earth + Light + Slam = a Slam made of Crystal, Wizard Combo Spells §6; Heal).
-- Server: Forms/Slam.luau (SlamCharge / SlamImpact; option RingSpeed: the hit travels outward). Look rules: Phase
-- C/E (Docs/VfxReference/KIT.md). Colours: Config Elements.Crystal (honey-gold quartz, white-hot facets, dark rock).
-- Reads as Crystal ("sharp shining crystals shoot up", glassy honey skins with a Neon heart, Blender "QuartzSpire" /
-- "QuartzCluster", Fx/Crystal.luau) but is its own spell (W-038): not one tower of crystal on a far spot, but a
-- wave of crystal bursting out of the ground all round the caster, racing outward ring by ring with the hit.
-- Nothing huge or bright at the caster: the crystals next to them are small, they grow taller as the wave runs out.
--
-- In plain words, phase by phase:
--   charge   (pose "CrystalSlam": a hop with both fists raised high together, then driven down) Crystal's charge:
--            gold cracks creep out from the feet, stones lift, a small quartz cluster grows out of the floor at the
--            foot; plus a thin gold ring marking the edge of the slam.
--   impact   the fists hit: a small gold star at the feet, a thin white disc on the floor, a short warm world dim
--            (0.15 s). Then the wave: three rings of leaning quartz spires stab up out of the ground one after the
--            other as the hit races outward (RingSpeed), short ones near the caster, tall ones at the edge, each
--            white-hot on its first frames and cooling to honey gold, each ring with its own spray of gold sparks,
--            thrown rocks and dust; a spoked halo and a thin ring run out with it. Bodies flash gold as it reaches
--            them (BodyHit).
--   tail     lit motes and glints hang among the crystals; after ~1.6 s they glow white-hot again and shatter ring by
--            ring from the outside in (Kit.removeInOrder "ice"), leaving glittering shards and a cooling crack mark.
--   hit      a small gold glint and a gold flash on the body (once a second at most). The caster's heal glow
--            comes from the server's Heal (Fx/Heal.luau).
--
-- Interface: CrystalSlam.charge(data, windUp) (Fx/Slam.luau Own + Fx/Charge.luau OWN: the second call returns the
-- same handle), CrystalSlam.impact(data) (Fx/Slam.luau Own), CrystalSlam.hit(point, el, data) (BodyHit).

local Common = require(script.Parent.Common)
local Crystal = require(script.Parent.Crystal)
local Earth = require(script.Parent.Earth)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Radiance = require(script.Parent.Radiance)

local CrystalSlam = {}

local SPIRE = Vector3.new(0.85, 3.06, 0.78) -- QuartzSpire's Blender size
local HOLD = 1.6 -- seconds the crystals stand before they shatter

-- a quartz crystal: a glassy honey skin with a Neon heart just inside it (Crystal's recipe)
local function quartz(name: string, el, size: Vector3): (BasePart, BasePart?)
	local skin = Mesh.clone(name, {
		Material = Enum.Material.Glass,
		Color = el.Primary:Lerp(el.Dark, 0.15),
		Transparency = 0.2,
		Reflectance = 0.25,
	})
	if not skin then
		local p = Common.part({ Color = el.Primary, Size = size * Vector3.new(0.5, 1, 0.5) })
		return p, nil
	end
	skin.Size = size
	local heart = Mesh.clone(name, { Material = Enum.Material.Neon, Color = el.Core })
	if heart then
		heart.Size = size * 0.86
	end
	return skin, heart
end

local function follow(skin: BasePart, heart: BasePart?)
	if heart then
		heart.CFrame = skin.CFrame
		heart.Size = skin.Size * 0.86
	end
end

-- ===== charge =====

local active: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any

function CrystalSlam.charge(data, windUp: number?)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el, spell = Common.element(data.spell)
	local wu: number = windUp or data.windUp or spell.WindUp or 0.5
	local old = active[char]
	if old and os.clock() - old.t0 < 0.25 then
		return old
	end
	local inner = Crystal.charge(data, wu)
	-- a thin gold ring marking the edge of the slam, faintly pulsing
	local g = Ground.find(root.Position, Vector3.yAxis, 8)
	local ring = g and Mesh.clone("RingThin", { Material = Enum.Material.Neon, Color = el.Primary, Transparency = 0.6 })
	if ring and g then
		local s = ring.Size
		local r = spell.Radius
		ring.Size = Vector3.new(s.X * r, s.Y * 2, s.Z * r)
		ring.CFrame = Mesh.up(g.position + g.normal * 0.08, g.normal)
		Common.cleanup(ring, wu + 1)
		local t0 = os.clock()
		Kit.every(function()
			if not ring.Parent then
				return false
			end
			ring.Transparency = 0.6 + 0.15 * math.sin((os.clock() - t0) * 14)
			return true
		end)
	end
	local handle = { t0 = os.clock() }
	local done = false
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		if active[char] == handle then
			active[char] = nil
		end
		if inner then
			inner.stop(cancelled)
		end
		if ring then
			Kit.fade(ring, if cancelled then 0.3 else 0.08, { thin = "XZ" })
		end
	end
	active[char] = handle
	return handle
end

-- ===== impact: the crystal wave =====

function CrystalSlam.impact(data)
	local el, spell = Common.element(data.spell)
	local center: Vector3 = data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius or spell.Radius
	local speed: number = spell.RingSpeed or 45
	local budget = Kit.budget.new(center, Kit.isMine(data.caster))
	local lod = budget.lod
	local look = Ground.find(center + n, n, 4)
		or { position = center, normal = n, color = Earth.ROCK, material = Enum.Material.Slate }
	local old = data.caster and active[data.caster]
	if old then
		old.stop(false)
	end

	-- frame one: a small star at the feet (nothing huge at the caster), a thin white disc, a short warm dim
	Kit.starFlash(center + n * 0.8, el.Primary, 5, 2, { core = el.Core })
	Common.disc(center + n * 0.08, n, el.Core, 1.5, r * 0.6, 0.08, 0.1)
	Kit.stage({ from = center, hold = 0.15, worldOnly = true, tint = el.Light, desaturate = 0.1 })
	Kit.floorLight(center, el.Light, r * 0.9, 1.6, 0.6, { budget = budget })
	Common.sound("SlamImpact", center)
	Common.sound("ShardImpact", center)
	Common.shake(0.6, 0.3, center, 50)
	-- the halo and a thin ring run out with the wave
	Radiance.halo(Mesh.up(center + n * 0.2, n), 1.5, r * 1.1, r / speed + 0.1, el)
	Mesh.play("RingThin", {
		cf = Mesh.up(center + n * 0.12, n),
		scale = Vector3.new(1.5, 4, 1.5),
		grow = Vector3.new(r * 0.75, 0.15, r * 0.75),
		time = r / speed + 0.15,
		hold = 0.3,
		color = el.Secondary,
		alpha = { 0, 1 },
	})
	Earth.dustRoll(center, n, r * 1.1, { budget = budget, jets = 8 })

	-- the wave: three rings of leaning spires, each when the hit reaches it
	local rings = {
		{ at = 0.3, count = 6, len = { 1.6, 2.4 } },
		{ at = 0.62, count = 9, len = { 2.8, 4 } },
		{ at = 0.92, count = 12, len = { 4, 6 } },
	}
	local byRing: { { BasePart } } = {}
	local hearts: { BasePart } = {}
	for ri, ring in ipairs(rings) do
		local count = math.max(3, math.floor(ring.count * (if lod >= 1 then 1 elseif lod >= 0.5 then 0.6 else 0.35)))
		local dist = r * ring.at
		local list: { BasePart } = {}
		byRing[ri] = list
		local phase = math.random() * math.pi * 2
		task.delay(dist / speed, function()
			local ringHearts: { BasePart } = {}
			for i = 1, count do
				local a = phase + (i / count) * math.pi * 2 + (math.random() - 0.5) * 0.35
				local out = Vector3.new(math.cos(a), 0, math.sin(a))
				local g = Ground.find(center + out * dist * (0.92 + math.random() * 0.16) + n * 2, n, 6)
				if g then
					local len = ring.len[1] + math.random() * (ring.len[2] - ring.len[1])
					local size = SPIRE * (len / SPIRE.Y)
					local skin, heart = quartz("QuartzSpire", el, size)
					skin.CastShadow = ri > 1
					local up = (g.normal + out * (0.45 + math.random() * 0.4)).Unit
					local stand = Mesh.along(g.position - g.normal * 0.3 + up * size.Y * 0.5, up, math.random() * 6.28)
					local sunk = stand - up * size.Y * 1.05
					skin.CFrame = sunk
					follow(skin, heart)
					table.insert(list, skin)
					if heart then
						table.insert(hearts, heart)
						table.insert(ringHearts, heart)
					end
					local s0 = os.clock()
					Kit.every(function()
						if not skin.Parent then
							return false
						end
						local k = math.clamp((os.clock() - s0) / 0.06, 0, 1)
						skin.CFrame = sunk:Lerp(stand, 1 - (1 - k) ^ 3)
						follow(skin, heart)
						return k < 1
					end)
				end
			end
			if #ringHearts > 0 then
				Kit.crystalGlow(ringHearts :: any, { el = el, hold = 1.3, flash = 0.05, toColor = 0.2 })
			end
			-- each ring: a few small stars on it, gold sparks, thrown rocks
			for k = 1, if lod >= 0.5 then 3 else 1 do
				local a = phase + k * 2.1
				local p = center + Vector3.new(math.cos(a), 0, math.sin(a)) * dist + n * 1.2
				Kit.starFlash(p, el.Primary, 2.5 + ri, 2, { pop = false, streak = false })
			end
			Kit.sparks(center + n * 0.8, 10 + ri * 6, {
				el = el,
				dir = n,
				spread = 75,
				speed = { 30 + ri * 15, 60 + ri * 20 },
				life = { 0.2, 0.4 },
				gravity = 70,
				budget = budget,
			})
			Earth.debris(center + Vector3.new(math.cos(phase), 0, math.sin(phase)) * dist, n, 2 + ri, {
				look = look,
				size = { 0.4, 0.9 },
				speed = { 8, 16 },
				up = { 22, 36 },
				budget = budget,
			})
			Common.sound(if ri == 3 then "PillarRise" else "ShardCast", center)
		end)
	end
	Kit.groundMark("magma", center, n, r * 1.2, { el = el, coolTime = HOLD + 0.6 })

	-- tail: motes and glints among the crystals; then white-hot again and they shatter, outside ring first
	task.delay(0.45, function()
		Radiance.motes(center + n * 2.5, 14, el, { budget = budget })
		Radiance.glints(center + n * 3, 8, el, { budget = budget })
	end)
	task.delay(HOLD - 0.15, function()
		if #hearts > 0 then
			local g2 = Kit.crystalGlow(hearts :: any, { el = el, flash = 0.03, toColor = 0.1 })
			task.delay(0.2, function()
				g2:stop()
			end)
		end
	end)
	task.delay(HOLD, function()
		for _, h in ipairs(hearts) do
			h:Destroy()
		end
		local order = {}
		for ri = #byRing, 1, -1 do
			for _, p in ipairs(byRing[ri]) do
				table.insert(order, p)
			end
		end
		Kit.removeInOrder(order, 0.025, "ice", { el = el, budget = budget })
		local _, att = Common.anchor(CFrame.lookAt(center + n, center + n * 3), 2)
		Common.shards(att, 12, el.Secondary, { Speed = NumberRange.new(8, 18) })
		Common.sound("ShardImpact", center)
	end)
end

-- ===== a struck body =====

local lastHit: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any
function CrystalSlam.hit(point: Vector3, el, data)
	local victim = data and data.victim
	if not victim then
		return
	end
	local now = os.clock()
	if now - (lastHit[victim] or -10) < 1 then
		return
	end
	lastHit[victim] = now
	Kit.starFlash(point, el.Primary, 3, 2, { pop = false, streak = false })
	Kit.hitOverlay(victim, el.Primary, 0.45)
	Radiance.glints(point, 4, el, { lod = Kit.budget.lod(point, Kit.isMine(nil, victim)) })
end

return CrystalSlam
