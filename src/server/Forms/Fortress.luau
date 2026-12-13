-- Form "Fortress" (Rare Technique, Slam + Wall, cast in Arcane; Wizard Combo Spells §5 row 10):
-- "Walls rise in a ring around you."
-- After the charge Count wall segments burst up out of the ground in a closed ring StartRadius studs round the
-- caster. Like every wall (W-039) they advance: the ring widens to Radius over Advance.Time, shoving everyone it
-- runs into outward and hurting each of them once (W-040). Then the ring stands for Duration seconds as real
-- solid walls (players can't walk through, spells stop on them, like Arcane Wall). When its time is up every
-- segment rears and falls outward (W-040), hitting whoever is within Crash.Reach studs outside it.
-- Anyone standing inside StartRadius when it rises stays inside with the caster.
-- Every screen draws it (client Fx/Fortress.luau, "SpellStep" rise / crash).
-- Option Cluster (Epic Ice Fortress): as the walls fall, Cluster.Count shards fly out from the middle over them
-- (Forms/Cluster.burst; steps "shots" / "shotEnd" go to Fx/<spell id>.luau).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local HitService = require(script.Parent.Parent.HitService)
local RagdollService = require(script.Parent.Parent.RagdollService)
local Kit = require(script.Parent.TechniqueKit)

local Fortress = {}

local function wallsFolder(): Folder
	local f = workspace:FindFirstChild("SpellWalls")
	if not f then
		f = Instance.new("Folder")
		f.Name = "SpellWalls"
		f.Parent = workspace
	end
	return f :: Folder
end

-- the side length of a regular n-gon whose faces sit r studs from its centre, plus a little overlap
local function sideFor(r: number, n: number, thick: number): number
	return 2 * r * math.tan(math.pi / n) + thick * 0.9
end

function Fortress.cast(ctx)
	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	if not Targets.isAlive(ctx.caster) then
		return
	end
	local spell = ctx.spell
	local root: BasePart = ctx.root
	local params = Kit.params()
	local center = root.Position
	local floor = Kit.ground(center, params, 1, 10) or (center - Vector3.new(0, 3, 0))
	local n: number = spell.Count
	local r0: number, r1: number = spell.StartRadius, spell.Radius
	local adv = spell.Advance
	local thick: number = spell.Thickness
	local phase = math.atan2(root.CFrame.LookVector.X, root.CFrame.LookVector.Z) -- one wall straight ahead

	-- each segment: its outward direction, its foot height (the lower of the ground at the start and the end of
	-- its advance, so it never floats) and its extra height
	local segs = {}
	for i = 1, n do
		local a = phase + (i - 1) * (2 * math.pi / n)
		local out = Vector3.new(math.sin(a), 0, math.cos(a))
		local gA = Kit.ground(floor + out * r0, params, 6, 12)
		local gB = Kit.ground(floor + out * r1, params, 6, 12)
		local yA = if gA then gA.Y else floor.Y
		local yB = if gB then gB.Y else floor.Y
		local foot = math.min(yA, yB) - 0.5
		local h = spell.Height + math.abs(yA - yB) + 0.5
		local part = Instance.new("Part")
		part.Name = "Fortress"
		part.Anchored = true
		part.CanCollide = true
		part.CanQuery = true
		part.CanTouch = false
		part.CastShadow = false
		part.Transparency = 1 -- the look is drawn on every computer (client Fx/Fortress.luau)
		segs[i] = { out = out, foot = foot, h = h, part = part }
	end
	local function place(r: number)
		local w = sideFor(r, n, thick)
		for _, s in ipairs(segs) do
			local pos = Vector3.new(floor.X, s.foot + s.h / 2, floor.Z) + s.out * r
			s.part.Size = Vector3.new(w, s.h, thick)
			-- the face looks outward (LookVector = out), like a wall looking away from its caster
			s.part.CFrame = CFrame.lookAt(pos, pos + s.out)
		end
	end
	place(r0)
	for _, s in ipairs(segs) do
		s.part.Parent = wallsFolder()
	end

	local footList, heights, outs = {}, {}, {}
	for i, s in ipairs(segs) do
		footList[i], heights[i], outs[i] = s.foot, s.h, s.out
	end
	Kit.send("Fortress", "rise", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		center = Vector3.new(floor.X, floor.Y, floor.Z),
		outs = outs,
		feet = footList,
		heights = heights,
		r0 = r0,
		r1 = r1,
		advance = adv.Time,
		thick = thick,
		duration = spell.Duration,
		started = workspace:GetServerTimeNow(),
	})

	-- the advance (W-039): the ring widens, shoving outward whoever it reaches and hurting each once (W-040)
	local struck: { [Model]: boolean } = {}
	local lastPush: { [Model]: number } = {}
	local t0 = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local k = math.clamp((os.clock() - t0) / adv.Time, 0, 1)
		local r = r0 + (r1 - r0) * (1 - (1 - k) ^ 2)
		if not segs[1].part.Parent then
			conn:Disconnect()
			return
		end
		place(r)
		for _, victim in ipairs(Targets.all()) do
			local vRoot = victim ~= ctx.caster and Targets.root(victim)
			if vRoot and os.clock() - (lastPush[victim] or -9) >= 0.15 then
				local off = vRoot.Position - floor
				local d = Vector3.new(off.X, 0, off.Z).Magnitude
				-- just outside the moving face, and not someone who was already inside the ring when it rose
				if d <= r + thick / 2 + 2.5 and d >= r0 - 1 and off.Y <= spell.Height + 3 and off.Y >= -4 then
					lastPush[victim] = os.clock()
					local away = Kit.flat(off)
					if away == Vector3.zero then
						away = Vector3.new(1, 0, 0)
					end
					if adv.Damage > 0 and not struck[victim] then
						struck[victim] = true
						local outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
							from = vRoot.Position - away * 3,
							dir = away,
							damage = adv.Damage,
							noKnock = true, -- the shove below does the pushing
						})
						if outcome == "hit" then
							Kit.send("Fortress", "shove", {
								caster = ctx.caster,
								spell = ctx.spellId,
								seq = ctx.seq,
								victim = victim,
								dir = away,
							})
						end
					end
					RagdollService.knock(victim, away * adv.Push + Vector3.new(0, adv.Up, 0), 0, 0.2, nil)
				end
			end
		end
		if k >= 1 then
			conn:Disconnect()
		end
	end)

	task.wait(spell.Duration)

	-- the crash (W-040): every segment rears and falls outward; it stops blocking as soon as it starts to fall
	local c = spell.Crash
	for _, s in ipairs(segs) do
		s.part:Destroy()
	end
	Kit.send("Fortress", "crash", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		center = floor,
		outs = outs,
		feet = footList,
		heights = heights,
		r = r1,
		thick = thick,
		fall = c.Fall,
		reach = c.Reach,
	})
	if spell.Cluster then
		require(script.Parent.Cluster).burst(ctx, floor + Vector3.new(0, 3, 0), Vector3.yAxis)
	end
	task.wait(c.Fall)
	local knock = { Push = c.Push, Up = c.Up, Ragdoll = c.Ragdoll, Tumble = c.Tumble, PushTime = 0.2 }
	local victims: { Model } = {}
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and Targets.root(victim)
		if vRoot then
			local off = vRoot.Position - floor
			local d = Vector3.new(off.X, 0, off.Z).Magnitude
			if d >= r1 - 1 and d <= r1 + thick / 2 + c.Reach and off.Y <= spell.Height and off.Y >= -5 then
				local away = Kit.flat(off)
				local outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
					from = vRoot.Position - away * 3,
					dir = away,
					damage = c.Damage,
					knock = knock,
				})
				if outcome == "hit" then
					table.insert(victims, victim)
				end
			end
		end
	end
	Kit.send("Fortress", "crashHit", { -- the walls land: the bodies really hit flash (client Fx/Fortress.luau)
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		victims = victims,
	})
end

return Fortress
