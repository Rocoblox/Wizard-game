-- Form "Dash" (Arcane Dash): the caster zips forward Distance studs in DashTime seconds; everyone within
-- HitRadius of the path is hit once and knocked aside. A player's own computer moves their body (it owns
-- it, like the Slam hop); the server moves dummies. The server checks the path the body really took.
-- Option EndSlam (Ram, Rare Technique): a slam where the dash ends (Forms/TechniqueKit.endSlam).
-- Option Comet (Comet, Rare Technique): the path hits nobody; it explodes where it ends (Forms/Comet.luau).
-- Option Bombs (Bomber Run, Rare Technique): the path hits nobody; bolts rain down behind it (Forms/BomberRun.luau).
-- Option Carry (Sandstorm Dash, Epic): a body it hits is swept up limp into the wind and whirled round, then thrown
-- out (Forms/WindCarry.luau), instead of the shove. Trail.Effect: the trail gives that effect (Blind) instead of Burn.
-- Option Crystals (Crystal Shock Dash, Epic wave 2): shock crystals spring up along the path (Forms/ShockCrystals).
-- Option Spikes (Glacier Dash, Epic wave 3): glacier spikes burst up along the path behind him (Forms/GlacierSpikes).
-- Option Split (Prism Dash, Epic wave 4): split copies of the streak run beside the path (Forms/PrismSplit).
-- Option Conduct (Chain Shock Dash, Epic wave 4): lightning races back down the path, jumping into everyone near it
-- (Forms/Conduct.path).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local Remotes = require(script.Parent.Parent.Remotes)
local HitService = require(script.Parent.Parent.HitService)
local StatusService = require(script.Parent.Parent.StatusService)
local Lance = require(script.Parent.Lance) -- Lance option (Rare Technique Lance)
local WindCarry = require(script.Parent.WindCarry) -- Carry option (Epic Sandstorm Dash)

local Dash = {}

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.zero
end

-- Distance from point p to the segment a-b.
local function toSegment(p: Vector3, a: Vector3, b: Vector3): number
	local ab = b - a
	local len2 = ab:Dot(ab)
	local t = if len2 > 1e-6 then math.clamp((p - a):Dot(ab) / len2, 0, 1) else 0
	return (p - (a + ab * t)).Magnitude
end

-- Push a body along at a set speed for a moment (used for dummies; players do it on their own computer).
function Dash.move(root: BasePart, velocity: Vector3, time: number)
	local att = root:FindFirstChild("RootAttachment") or Instance.new("Attachment", root)
	local lv = Instance.new("LinearVelocity")
	lv.Name = "DashVelocity"
	lv.Attachment0 = att :: Attachment
	lv.MaxForce = 1e6
	lv.VectorVelocity = velocity
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.Parent = root
	task.delay(time, function()
		lv:Destroy()
		root.AssemblyLinearVelocity = velocity * 0.15
	end)
end

-- The ground under a point (nil if there's none close below).
local function groundAt(p: Vector3, ignore: { Instance }): Vector3?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local r = workspace:Raycast(p + Vector3.new(0, 6, 0), Vector3.new(0, -40, 0), params)
	return r and r.Position
end

-- A trail left along the dash (Blaze Dash: fire that sets people alight; Ice Slide: slippery ice, slid on by
-- each player's own computer, client/IceTrail.luau). Every screen draws it from "DashTrail".
local function trail(ctx, from: Vector3, to: Vector3)
	local spell = ctx.spell
	local t = spell.Trail
	local a = groundAt(from, Targets.all()) or from
	local b = groundAt(to, Targets.all()) or to
	Remotes.SpellFx:FireAllClients("DashTrail", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		from = a,
		to = b,
		time = t.Time,
		width = t.Width,
		kind = t.Kind,
		grip = t.Grip,
	})
	if t.Kind == "Ice" then
		-- the slippery strip: an invisible marker the players' computers look for under their feet
		local folder = workspace:FindFirstChild("SpellTrails")
		if not folder then
			folder = Instance.new("Folder")
			folder.Name = "SpellTrails"
			folder.Parent = workspace
		end
		local len = (b - a).Magnitude
		local strip = Instance.new("Part")
		strip.Name = "IceTrail"
		strip.Anchored = true
		strip.CanCollide = false
		strip.CanQuery = false
		strip.CanTouch = false
		strip.Transparency = 1
		strip.Size = Vector3.new(t.Width, 1, math.max(len, 1) + t.Width * 0.5)
		strip.CFrame = CFrame.lookAt((a + b) / 2, (a + b) / 2 + flat(b - a + Vector3.new(0, 0, 1e-3)))
		strip:SetAttribute("Grip", t.Grip)
		strip.Parent = folder
		task.delay(t.Time, function()
			strip:Destroy()
		end)
	elseif t.Kind == "Fire" or t.Effect then -- (t.Effect: Epic Sandstorm Dash's sand trail blinds instead)
		local last: { [Model]: number } = {}
		local untilT = os.clock() + t.Time
		task.spawn(function()
			while os.clock() < untilT do
				for _, victim in ipairs(Targets.all()) do
					local vRoot = victim ~= ctx.caster and Targets.root(victim)
					if
						vRoot
						and toSegment(vRoot.Position - Vector3.new(0, 3, 0), a, b) <= t.Width / 2 + 1
						and os.clock() - (last[victim] or -99) >= t.Every
					then
						last[victim] = os.clock()
						StatusService.apply(victim, t.Effect or "Burn", ctx.caster)
					end
				end
				task.wait(0.2)
			end
		end)
	end
end

Dash.trail = trail -- (Lance's Trail option, Epic Fire Lance: Forms/Lance.luau)

-- Burrow: down into the ground, hidden and can't be hit, then bursts up under the aimed spot (up to
-- Burrow.Range away), launching everyone within Burrow.Radius. "BurrowDown" / "BurrowUp" are drawn everywhere.
local function burrow(ctx)
	local spell = ctx.spell
	local b = spell.Burrow
	local root: BasePart = ctx.root
	local start = root.Position
	local off = Vector3.new(ctx.aim.X - start.X, 0, ctx.aim.Z - start.Z)
	if off.Magnitude > b.Range then
		off = off.Unit * b.Range
	end
	local target = start + off
	local ground = groundAt(target, Targets.all())
	local hipY = start.Y - (groundAt(start, Targets.all()) or (start - Vector3.new(0, 3, 0))).Y
	local upAt = if ground then ground + Vector3.new(0, hipY, 0) else Vector3.new(target.X, start.Y, target.Z)
	ctx.caster:SetAttribute("Burrowed", true) -- HitService: can't be hit underground
	Remotes.SpellFx:FireAllClients("BurrowDown", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		from = start,
		to = upAt,
		time = b.Time,
	})
	root.Anchored = true
	task.wait(b.Time)
	if not root.Parent then
		return
	end
	local face = if off.Magnitude > 0.1 then off.Unit else flat(root.CFrame.LookVector)
	root.CFrame = CFrame.lookAt(upAt, upAt + face)
	root.Anchored = false
	root.AssemblyLinearVelocity = Vector3.new(0, 28, 0) -- pops up out of the ground
	ctx.caster:SetAttribute("Burrowed", false)
	Remotes.SpellFx:FireAllClients("BurrowUp", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		point = upAt - Vector3.new(0, hipY, 0),
		radius = b.Radius,
	})
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and Targets.root(victim)
		if vRoot then
			local d = Vector3.new(vRoot.Position.X - upAt.X, 0, vRoot.Position.Z - upAt.Z)
			if d.Magnitude <= b.Radius and math.abs(vRoot.Position.Y - upAt.Y) <= 6 then
				HitService.hit(ctx.caster, victim, ctx.spellId, {
					from = upAt - Vector3.new(0, 3, 0),
					dir = if d.Magnitude > 0.1 then d.Unit else face,
					point = vRoot.Position,
				})
			end
		end
	end
end

-- Shadow Step (Shadow + Dash, Combo Spells twist: "teleport forward and turn invisible for a moment"): the caster
-- is moved Step.Distance studs ahead at once (stopped short of walls), everyone within HitRadius of the line jumped
-- over is hit once, and the body is invisible to everyone else for Step.Invisible seconds (a server-time stamp
-- "VeiledUntil" that every screen reads: client/Fx/ShadowStep.luau). Invisible only: it can still be hit.
-- Every screen draws it from "DashCast" (with from / to), the caster's own as soon as the charge ends.
function Dash.stepTarget(root: BasePart, dir: Vector3, distance: number, ignore: { Instance }): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local from = root.Position
	local wall = workspace:Spherecast(from, 1.4, dir * distance, params)
	local reach = if wall then math.max(wall.Distance - 0.5, 0) else distance
	return from + dir * reach
end

local function step(ctx, dir: Vector3)
	local spell = ctx.spell
	local s = spell.Step
	local root: BasePart = ctx.root
	local from = root.Position
	local ignore = table.clone(Targets.all())
	local to = Dash.stepTarget(root, dir, s.Distance, ignore)
	local ground = groundAt(to, ignore)
	local hipY = from.Y - (groundAt(from, ignore) or (from - Vector3.new(0, 3, 0))).Y
	if ground and math.abs(ground.Y + hipY - to.Y) < 8 then
		to = Vector3.new(to.X, ground.Y + hipY, to.Z) -- follow the floor (small steps up or down)
	end
	local untilT = workspace:GetServerTimeNow() + spell.DashTime + s.Invisible
	ctx.caster:SetAttribute("VeiledUntil", untilT)
	Remotes.SpellFx:FireAllClients("DashCast", {
		caster = ctx.caster,
		spell = ctx.spellId,
		dir = dir,
		seq = ctx.seq,
		from = from,
		to = to,
	})
	task.wait(spell.DashTime) -- gone into the shadow
	if not root.Parent or not Targets.isAlive(ctx.caster) then
		return
	end
	root.CFrame = CFrame.lookAt(to, to + dir)
	root.AssemblyLinearVelocity = Vector3.zero
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and Targets.root(victim)
		if vRoot and toSegment(vRoot.Position, from, to) <= spell.HitRadius then
			local side = flat(vRoot.Position - to)
			HitService.hit(ctx.caster, victim, ctx.spellId, {
				from = from,
				dir = dir * 0.6 + (if side == Vector3.zero then Vector3.zero else side * 0.8),
				point = vRoot.Position,
			})
		end
	end
end

function Dash.cast(ctx)
	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	local spell = ctx.spell
	local root: BasePart = ctx.root
	if spell.Burrow then
		burrow(ctx)
		return
	end
	local dir = flat(ctx.aim - root.Position)
	if dir == Vector3.zero then
		dir = flat(root.CFrame.LookVector)
	end
	if spell.Lance then
		Lance.run(ctx, dir, Dash) -- a beam held out ahead while dashing (Forms/Lance.luau)
		return
	end
	if spell.Step then
		step(ctx, dir)
		return
	end
	local startPos = root.Position
	Remotes.SpellFx:FireAllClients("DashCast", {
		caster = ctx.caster,
		spell = ctx.spellId,
		dir = dir,
		seq = ctx.seq,
	})
	if not ctx.player then
		root.CFrame = CFrame.lookAt(root.Position, root.Position + dir)
		Dash.move(root, dir * (spell.Distance / spell.DashTime), spell.DashTime)
	end
	if spell.EndSlam then
		-- Ram (Slam + Dash, Rare Technique): a slam where the charge ends (Forms/TechniqueKit.endSlam, Fx/Ram.luau)
		-- (a player's own computer moves the body: give its last position a moment to arrive)
		task.delay(spell.DashTime + (if ctx.player then 0.12 else 0.05), function()
			require(script.Parent.TechniqueKit).endSlam(ctx, dir)
		end)
	end
	if spell.Comet then
		-- Comet (Bolt + Dash, Rare Technique): the flight hits nobody, it explodes where it ends (Forms/Comet.luau)
		require(script.Parent.Comet).arm(ctx, dir)
	end
	if spell.Bombs then
		-- Bomber Run (Rain + Dash, Rare Technique): the body hits nobody, bolts rain down behind it (Forms/BomberRun.luau)
		task.spawn(require(script.Parent.BomberRun).run, ctx, dir)
	end

	local hit: { [Model]: boolean } = {}
	-- a player's dash already started on their computer before this message arrived: count a little of
	-- the path behind them too, and keep checking a bit after it should have ended
	local prev = if ctx.player then root.Position - dir * 4 else root.Position
	local extra = if ctx.player then 0.3 else 0.1
	local start = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local now = root.Position
		for _, victim in ipairs(Targets.all()) do
			if victim ~= ctx.caster and not hit[victim] and not spell.Comet and not spell.Bombs then
				local vRoot = Targets.root(victim)
				if toSegment(vRoot.Position, prev, now) <= spell.HitRadius then
					hit[victim] = true
					local side = flat(vRoot.Position - now)
					-- (Epic Sandstorm Dash) Carry: the wind catches the body instead of the shove (Forms/WindCarry)
					local carry = spell.Carry and WindCarry.canCarry(victim)
					local outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
						from = prev,
						dir = dir * 0.6 + (if side == Vector3.zero then Vector3.zero else side * 0.8),
						point = vRoot.Position,
						noKnock = carry or nil,
					})
					if carry and outcome == "hit" then
						-- whirled round a point just ahead of where it was caught, in the dasher's wake
						WindCarry.carry(victim, vRoot.Position + dir * 2, spell.Carry)
					end
				end
			end
		end
		prev = now
		-- a little longer than the dash so the last stretch is checked after it lands
		if os.clock() - start > spell.DashTime + extra or not Targets.isAlive(ctx.caster) then
			conn:Disconnect()
			if spell.Trail and Targets.isAlive(ctx.caster) then
				trail(ctx, startPos, root.Position)
			end
			-- (Epic wave 2 Crystal Shock Dash) shock crystals spring up along the path behind the caster
			if spell.Crystals and Targets.isAlive(ctx.caster) then
				local endAt = root.Position - dir * (spell.Crystals.Gap or 3)
				if (endAt - startPos):Dot(dir) > 1 then
					task.spawn(require(script.Parent.ShockCrystals).line, ctx, startPos, endAt, "trail")
				end
			end
			-- (Epic wave 4 Prism Dash) split copies of the streak run beside the path (Forms/PrismSplit)
			if spell.Split and Targets.isAlive(ctx.caster) then
				task.spawn(require(script.Parent.PrismSplit).dash, ctx, startPos, root.Position, dir, hit)
			end
			-- (Epic wave 3 Frostbite Dash) the path stays a strip of cold mist that bites harder the longer you stay
			if spell.Mist and Targets.isAlive(ctx.caster) then
				task.spawn(require(script.Parent.FrostbiteMist).strip, ctx, startPos, root.Position)
			end
			-- (Epic wave 4 Chain Shock Dash) lightning races back down the path into everyone near it
			if spell.Conduct and Targets.isAlive(ctx.caster) then
				task.spawn(require(script.Parent.Conduct).path, ctx, startPos, root.Position)
			end
			-- (Epic wave 3 Glacier Dash) glacier spikes burst up along the path behind the caster, chasing him
			if spell.Spikes and Targets.isAlive(ctx.caster) then
				local endAt = root.Position - dir * (spell.Spikes.StopShort or 4)
				if (endAt - startPos):Dot(dir) > 1 then
					task.spawn(require(script.Parent.GlacierSpikes).row, ctx, startPos, endAt, "trail")
				end
			end
			-- (Epic wave 4 Magnet Dash) bodies near the path are dragged after the caster (Forms/MagnetField)
			if spell.Drag and Targets.isAlive(ctx.caster) then
				task.spawn(require(script.Parent.MagnetField).dash, ctx, startPos, root.Position)
			end
		end
	end)
end

return Dash
