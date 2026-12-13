-- Crystal Shock Wall look (Epic wave 2, Frost + Lightning + Wall: "Wall that stops spells and players, made of Crystal
-- Shock"; Slow, Shock). Server: Forms/Wall.luau (WallUp, WallCrash; it slides forward, W-039, and the instant it stops,
-- W-046, it shatters in a discharge: Crash.Burst like Ice Wall) with option Crystals (Forms/ShockCrystals.luau, Shape
-- "row": a row of shock crystals stays standing where it shattered). Epic waves brief
-- (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Crystal Shock's palette and pieces (Fx/CrystalShockKit.luau), its own shape:
-- a packed wall of real quartz crystals (no Neon slab, no glass sheet) with current leaping between them, a charged
-- fence that walks forward and blows apart.
--
-- In plain words, phase by phase:
--   charge   (pose "CrystalShockWall": a crouch, both palms pushed down at the ground, then flung up) frost veins
--            spread along the line where the wall will rise, little arcs crackling over them faster and faster.
--   rise     a white strip flashes along its foot, a gold star, a cold floor light; the crystals erupt from the middle
--            outward over ~4 frames (tall ones behind, shorter ones leaning forward, splayed shards at the ends), each
--            flashing white and cooling to cyan ice; gold streak sparks off the top, frost at the foot.
--   advance  it slides forward scraping frost onto the ground; current leaps crystal to crystal across it and runs
--            up inside them, gold glints; anyone touching it flashes electric blue (once a second at most).
--   crash    the instant it stops: a beat (every crystal heats white, current racing through all of them), then it
--            blows apart: a big white + gold star, a short cold dim (world only), a jagged electric ring racing out to
--            the burst's reach, forks of lightning into the ground, the crystals shattering into chips one by one
--            under frost; out of the frost a row of crystals stands back up (the server's Crystals) and hums.
--   hit      the body flashes electric blue with current crawling over it (once a second at most), ice chips.
--
-- Interface: charge(data, windUp) (Fx/Charge.luau OWN), up(data) / crash(data, state) (Fx/Wall.luau Own), crystals /
-- touch (SpellStep from Forms/ShockCrystals), hit(point, el, data) (BodyHit via Fx/init.luau).

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Shock = require(script.Parent.Shock)
local WallMove = require(script.Parent.WallMove)
local CSK = require(script.Parent.CrystalShockKit)
local Targets = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Modules.Targets)

local CrystalShockWall = {}

local WHITE = CSK.WHITE
local ARC = CSK.ARC

-- ===== charge: frost veins along the wall's line =====

function CrystalShockWall.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local _, spell = Common.element(data.spell)
	local aim: Vector3? = data.aim
	local look = if aim then Vector3.new(aim.X - root.Position.X, 0, aim.Z - root.Position.Z) else Vector3.zero
	if look.Magnitude < 0.5 then
		look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	end
	look = look.Unit
	local center = root.Position + look * spell.Distance
	local g = Ground.find(center + Vector3.new(0, 3, 0), Vector3.yAxis, 12)
	local pos = if g then g.position else center - Vector3.new(0, 3, 0)
	local cf = CFrame.lookAt(pos, pos + look)
	local w = spell.Width
	return CSK.groundCharge(data, windUp, {
		points = function()
			local pts = {}
			for i = 1, 5 do
				table.insert(pts, (cf * CFrame.new(((i - 0.5) / 5 - 0.5) * w * 0.9, 0, 0)).Position)
			end
			return pts
		end,
		light = pos + Vector3.new(0, 0.5, 0),
		lightRange = w * 0.8,
		vein = 3.4,
	})
end

-- ===== the wall =====

-- Where every crystal stands, in the wall's foot frame (Y up, -Z forward, X along the width).
local function layout(w: number, h: number, t: number)
	local out = {}
	local function taper(x: number): number
		local u = math.abs(x) / (w / 2)
		return 1 - 0.45 * u ^ 2.5
	end
	local nBack = math.max(math.floor(w / 1.15), 4)
	for i = 1, nBack do
		local x = ((i - 0.5) / nBack - 0.5) * w + (math.random() - 0.5) * 0.4
		local lean = CFrame.Angles(math.rad(-3 + math.random() * 8), 0, math.rad((math.random() - 0.5) * 14))
		table.insert(out, {
			rel = CFrame.new(x, -0.3, t * 0.2) * lean * CFrame.Angles(0, math.random() * 6.3, 0),
			len = h * taper(x) * (0.85 + math.random() * 0.2),
			wide = 1.35,
			x = x,
		})
	end
	local nFront = math.max(math.floor(w / 1.6), 3)
	for i = 1, nFront do
		local x = ((i - 0.5) / nFront - 0.5) * w * 0.94 + (math.random() - 0.5) * 0.5
		local lean = CFrame.Angles(math.rad(-(10 + math.random() * 14)), 0, math.rad((math.random() - 0.5) * 22))
		table.insert(out, {
			rel = CFrame.new(x, -0.3, -t * 0.35) * lean * CFrame.Angles(0, math.random() * 6.3, 0),
			len = h * taper(x) * (0.5 + math.random() * 0.2),
			wide = 1.2,
			x = x,
		})
	end
	for _, side in ipairs({ -1, 1 }) do
		for j = 1, 2 do
			table.insert(out, {
				rel = CFrame.new(side * (w / 2 + 0.2), -0.2, (j - 1.5) * t)
					* CFrame.Angles(0, 0, -side * math.rad(28 + j * 12)),
				len = h * (0.28 + math.random() * 0.1),
				wide = 1.4,
				x = side * w / 2,
			})
		end
	end
	return out
end

function CrystalShockWall.up(data)
	local el = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local duration: number = data.duration
	local w, h, t = size.X, size.Y, size.Z
	local caster = data.caster
	local mine = Kit.isMine(caster)
	local budget = Kit.budget.new(cf.Position, mine)
	local m = WallMove.new(data)
	local bottom = cf * CFrame.new(0, -h / 2, 0)
	local anchor = Common.part({ Size = Vector3.one * 0.2, CFrame = cf, Transparency = 1 })
	m.add(anchor) -- keeps WallMove's loop (lean + advance) running for the whole wall

	-- f0: a white strip along the foot, a gold star, the floor light
	local strip = Common.part({
		Size = Vector3.new(w + 1, 0.08, t + 1),
		CFrame = bottom * CFrame.new(0, 0.06, 0),
		Color = WHITE,
		Material = Enum.Material.Neon,
	})
	Kit.afterFrames(2, function()
		strip.Color = el.Light
		strip.Transparency = 0.5
		strip.Size = Vector3.new(w + 2, 0.06, t + 2.4)
	end)
	Kit.afterFrames(4, function()
		strip:Destroy()
	end)
	Kit.starFlash(bottom.Position + Vector3.new(0, 1.5, 0), el.Secondary, w * 0.5, 3)
	local light = Kit.floorLight(bottom.Position, el.Light, w * 0.9, 1.8, duration + 1, { budget = budget, reach = 6 })
	Common.sound("WallUp", cf.Position)
	Common.sound("ShardImpact", cf.Position)
	Common.sound("ZapStrike", cf.Position)
	Common.shake(0.25, 0.2, cf.Position, 40)

	-- the crystals: erupting from the middle outward over ~4 frames
	local pieces = {}
	for _, s in ipairs(layout(w, h, t)) do
		local frame = 1 + math.floor(math.abs(s.x) / (w / 2) * 3 + 0.5)
		Kit.afterFrames(frame, function()
			local foot = m.vis() * CFrame.new(0, -h / 2, 0)
			local c = Frost.crystal("ShockCrystal", foot * s.rel, s.len, s.wide)
			if c then
				-- review 2026-12-10: 24 white Neon shells at once read as a huge opaque white cloud hiding the
				-- targets. The wall's crystals skip the shell: their white beat is the emissive glow inside the ice.
				c.shell.Transparency = 1
				c.shell.Parent = nil
				Frost.grow(c, { lavender = false })
				table.insert(pieces, { c = c, rel = s.rel })
			end
		end)
	end
	Kit.afterFrames(4, function()
		Kit.sparks(cf.Position + cf.UpVector * (h * 0.4), 20, {
			el = el,
			core = WHITE,
			color = el.Secondary,
			dir = Vector3.yAxis,
			spread = 50,
			gravity = 40,
			budget = budget,
		})
		-- a few small, see-through frost puffs at the foot (review 2026-12-10: never a cloud over the players)
		for i = 1, 3 do
			local x = ((i - 0.5) / 3 - 0.5) * w
			Frost.puff((bottom * CFrame.new(x, 0.5, -t)).Position, 1, 0.7, budget, {
				Transparency = Common.nseq({ { 0, 0.7 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.4, 0.6),
			})
		end
	end)
	task.delay(0.04, function()
		Kit.groundMark(
			"frost",
			bottom.Position,
			Vector3.yAxis,
			w * 0.9,
			{ el = el, budget = budget, life = duration + 1 }
		)
	end)

	local state = { mover = m, crashed = false, pieces = pieces, el = el, w = w, h = h, t = t }
	local nextArc, nextScrape, nextTouch, nextGlint = 0, 0.15, 0, 0
	Kit.every(function(dt, tt)
		if state.crashed or not anchor.Parent then
			return false
		end
		local vis = m.vis()
		local foot = vis * CFrame.new(0, -h / 2, 0)
		for _, pc in ipairs(pieces) do
			if pc.c.part.Parent then
				pc.c.setBase(foot * pc.rel)
			end
		end
		if light then
			light.Brightness = 1.2 + math.sin(tt * 9) * 0.3
		end
		-- current leaping crystal to crystal and running up inside them
		nextArc -= dt
		if nextArc <= 0 and #pieces > 1 then
			nextArc = 0.06 + math.random() * 0.05
			local a = pieces[math.random(1, #pieces)].c
			local b = pieces[math.random(1, #pieces)].c
			if a ~= b and a.part.Parent and b.part.Parent then
				local pa = a.part.Position:Lerp(a.tip(), 0.4 + math.random() * 0.5)
				local pb = b.part.Position:Lerp(b.tip(), 0.4 + math.random() * 0.5)
				if (pa - pb).Magnitude < 7 then
					Shock.bolt(pa, pb, 0.26, 0.09, false, ARC)
				end
			end
			if math.random() < 0.6 then
				CSK.current(pieces[math.random(1, #pieces)].c, nil, false)
			end
		end
		nextGlint -= dt
		if nextGlint <= 0 and #pieces > 0 then
			nextGlint = 0.3
			local c = pieces[math.random(1, #pieces)].c
			if c.part.Parent then
				Kit.starFlash(c.tip(), el.Secondary, 1.2, 2, { pop = false, streak = false })
			end
		end
		-- the advance scrapes frost onto the ground
		nextScrape -= dt
		if m.moving() and nextScrape <= 0 and tt > 0.2 then
			nextScrape = 0.3
			Kit.groundMark("frost", m.cf().Position - Vector3.new(0, h / 2, 0), Vector3.yAxis, w * 0.55, {
				el = el,
				life = 2.4,
			})
		end
		-- bodies touching it flash (once a second at most: CSK.overlay)
		nextTouch -= dt
		if nextTouch <= 0 then
			nextTouch = 0.2
			local c = m.cf()
			for _, body in ipairs(Targets.all()) do
				local r = body ~= caster and Targets.root(body)
				if r then
					local p = c:PointToObjectSpace(r.Position)
					if math.abs(p.X) <= w / 2 + 1.5 and math.abs(p.Z) <= t / 2 + 2 and math.abs(p.Y) <= h / 2 + 2 then
						CSK.overlay(body, el)
					end
				end
			end
		end
		return true
	end)

	function state.crash(d)
		if state.crashed then
			return
		end
		state.crashed = true
		local _, spell = Common.element(d.spell)
		local burst: number = d.burst or (spell.Crash and spell.Crash.Burst) or 10
		local fall: number = d.fall or 0.15
		local final: CFrame = d.cframe or m.cf()
		local mid = final.Position
		local foot = final * CFrame.new(0, -h / 2, 0)
		local cb = Kit.budget.new(mid, mine)
		-- the beat: every crystal heats white, current racing through all of them
		for _, pc in ipairs(pieces) do
			Frost.heatUp(pc.c, fall)
		end
		for i = 1, math.min(#pieces, 6) do
			task.delay((i - 1) * fall / 6, function()
				local pc = pieces[math.random(1, #pieces)]
				if pc then
					CSK.current(pc.c, el, true)
				end
			end)
		end
		Common.sound("ZapCharge", mid)
		task.delay(fall, function()
			Kit.starFlash(mid, WHITE, w * 0.35, 2, { pop = false })
			Kit.starFlash(mid, el.Secondary, w * 0.6, 3)
			Kit.stage({ from = mid, hold = 0.12, worldOnly = true, world = 0.2, tint = el.Light })
			Frost.groundFlash(foot.Position, Vector3.yAxis, w)
			Shock.ring(foot.Position + Vector3.new(0, 0.12, 0), Vector3.yAxis, 2, burst, 0.3, {
				color = WHITE,
				rim = ARC,
				dark = el.Dark,
			})
			for i = 1, (if cb.lod >= 0.5 then 5 else 3) do
				local x = ((i - 0.5) / 5 - 0.5) * w
				local from = (foot * CFrame.new(x, h * 0.5, 0)).Position
				local out = Frost.outDir(Vector3.yAxis, math.random() * 6.28)
				Shock.bolt(from, foot.Position + out * burst * 0.8, 0.28, 0.12, false, ARC)
			end
			local list = {}
			for _, pc in ipairs(pieces) do
				table.insert(list, pc.c.part)
			end
			Kit.removeInOrder(list, 0.012, "ice", { el = el, budget = cb })
			for i = -1, 1 do
				Frost.puff((foot * CFrame.new(i * w * 0.32, 0.6, 0)).Position, 1, 0.7, cb, {
					Transparency = Common.nseq({ { 0, 0.7 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.4, 0.6),
				})
			end
			Kit.sparks(mid, 24, { el = el, core = WHITE, color = el.Secondary, gravity = 40, budget = cb })
			if light then
				Kit.fade(light, 0.3)
			end
			anchor:Destroy()
			-- bodies inside the burst flash
			for _, body in ipairs(Targets.all()) do
				local r = body ~= caster and Targets.root(body)
				if r and (r.Position - mid).Magnitude <= burst then
					CSK.overlay(body, el)
				end
			end
			Common.sound("WallBreak", mid)
			Common.sound("ZapStrike", mid)
			Common.shake(0.5, 0.3, mid, 45)
		end)
	end
	return state
end

function CrystalShockWall.crash(data, state)
	if state and state.crash then
		state.crash(data)
	end
end

-- ===== the row of crystals left standing, a struck body =====

CrystalShockWall.crystals = CSK.field
CrystalShockWall.touch = CSK.touch

function CrystalShockWall.hit(point: Vector3, el, data)
	CSK.hit(point, el, data)
end

return CrystalShockWall
