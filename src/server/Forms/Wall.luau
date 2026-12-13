-- Form "Wall" (Arcane Wall): a wall rises in front of the caster and stands for Duration seconds.
-- It is a real solid part on the server: players can't walk through it and spells hit it
-- (bolts stop on it, cones and blasts need a clear line through it). Every computer draws the glow.
-- Config options for combo walls:
--   Solid = false   you can walk (and shoot) through it; Bend / Douse change projectiles crossing it (Fields)
--   Effect / TouchEffects   effects given to anyone touching it (Fire Wall burns, Waterfall soaks + slows)
--   Repel           anyone near it is pushed away from it (Wind Wall)
--   RiseHit         anyone standing where it bursts up is hit once with the spell (Stone Wall: Launch)
--   Shelter         the caster heals a little while standing behind it (Light Barrier; shelter() below)
--   Gate            a gate of beams that hurts anyone inside it (Laser Gate; Forms/LaserGate.luau)
--   Crash.Spill     the crashed wall lies on the ground as a burning lava spill (Epic Lava Wall; Forms/MoltenSpill)
--   Crystals        a row of shock crystals stands where it shattered (Epic Crystal Shock Wall; Forms/ShockCrystals)
--   Split           it throws beams of light at the nearest body in front while it stands (Epic Prism Wall; Forms/PrismSplit)
--   Conduct         as it crashes its current leaps out to several bodies at once (Epic Chain Shock Wall; Forms/Conduct)
--   Advance.Carry   the sliding wall's wind sweeps up whoever it reaches (Epic wave 4 Storm Wall; Forms/WindCarry)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local StatusService = require(script.Parent.Parent.StatusService)
local Remotes = require(script.Parent.Parent.Remotes)
local RagdollService = require(script.Parent.Parent.RagdollService)
local Fields = require(script.Parent.Parent.Fields)
local LaserGate = require(script.Parent.LaserGate) -- Gate option (Rare Technique Laser Gate)
local HitService = require(script.Parent.Parent.HitService)
local WindCarry = require(script.Parent.WindCarry) -- Advance.Carry option (Epic wave 4 Storm Wall)

local RunService = game:GetService("RunService")

local Wall = {}

-- W-039: a wall slides forward (away from the caster) for Advance.Time seconds at Advance.Speed, shoving
-- anyone in front of it along, then stands. Same formula on every computer (client Fx/WallMove.luau).
local function advance(ctx, part: BasePart, cf: CFrame, size: Vector3)
	local a = ctx.spell.Advance
	if not a then
		return
	end
	local look = cf.LookVector
	local t0 = os.clock()
	local lastPush: { [Model]: number } = {}
	local struck: { [Model]: boolean } = {} -- W-040: the wall hurts each person it runs into once
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local t = math.min(os.clock() - t0, a.Time)
		if not part.Parent then
			conn:Disconnect()
			return
		end
		local now = part.CFrame
		part.CFrame = cf + look * (a.Speed * t)
		-- anyone just in front of the moving face is shoved along with it
		for _, victim in ipairs(Targets.all()) do
			local vRoot = victim ~= ctx.caster and Targets.root(victim)
			if vRoot and os.clock() - (lastPush[victim] or -9) >= 0.15 then
				local p = now:PointToObjectSpace(vRoot.Position)
				if
					p.Z <= size.Z / 2
					and p.Z >= -(size.Z / 2 + 3)
					and math.abs(p.X) <= size.X / 2 + 1
					and math.abs(p.Y) <= size.Y / 2 + 3
				then
					lastPush[victim] = os.clock()
					-- (Epic wave 4 Storm Wall) Advance.Carry: the first time the wall reaches a body its wind sweeps
					-- it up limp, whirls it round just ahead of where the wall will stop and throws it out
					-- (Forms/WindCarry, W-046), instead of the shove
					if a.Carry and not struck[victim] and WindCarry.canCarry(victim) then
						struck[victim] = true
						local outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
							from = vRoot.Position - look * 3,
							dir = look,
							damage = a.Damage,
							noKnock = true,
						})
						if outcome == "hit" then
							local ahead = a.Speed * (a.Time - t) + 3
							WindCarry.carry(victim, vRoot.Position + look * ahead, a.Carry, look)
							continue
						end
					end
					if WindCarry.isCarried(victim) then
						continue
					end
					if a.Damage and a.Damage > 0 and not struck[victim] then
						struck[victim] = true
						HitService.hit(ctx.caster, victim, ctx.spellId, {
							from = vRoot.Position - look * 3,
							dir = look,
							damage = a.Damage,
							noKnock = true, -- the shove below does the pushing
						})
					end
					RagdollService.knock(victim, look * a.Speed * a.Shove + Vector3.new(0, a.Up, 0), 0, 0.2, nil)
				end
			end
		end
		if t >= a.Time then
			conn:Disconnect()
		end
	end)
end

local folder: Folder?

local function getFolder(): Folder
	if not folder or folder.Parent == nil then
		local f = Instance.new("Folder")
		f.Name = "SpellWalls"
		f.Parent = workspace
		folder = f
	end
	return folder :: Folder
end

-- W-040: when its time is up the wall rears up and falls forward, crushing whoever is in front of it (Reach
-- studs out from its face), or, with Crash.Burst (Ice Wall), cracks and explodes, hitting everyone within Burst
-- studs of it. Every computer draws it (client Fx/Wall.luau "WallCrash").
function Wall.crash(ctx, part: BasePart, size: Vector3)
	local spell = ctx.spell
	local c = spell.Crash
	if not part.Parent then
		return
	end
	local cf = part.CFrame
	part:Destroy() -- it stops blocking as soon as it starts to fall
	if not c then
		return
	end
	Remotes.SpellFx:FireAllClients("WallCrash", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		cframe = cf,
		size = size,
		fall = c.Fall,
		reach = c.Reach,
		burst = c.Burst,
	})
	if c.Spill then -- (Epic Lava Wall) the molten wall stays on the ground as a burning spill: Forms/MoltenSpill.luau
		task.spawn(require(script.Parent.MoltenSpill).run, ctx, cf, size)
	end
	if spell.Crystals then -- (Epic wave 2 Crystal Shock Wall) a row of shock crystals stays where it shattered
		task.spawn(require(script.Parent.ShockCrystals).row, ctx, cf, size)
	end
	if spell.Mist then -- (Epic wave 3 Frostbite Wall) it breaks into a bank of mist that rolls on: Forms/FrostbiteMist
		task.spawn(require(script.Parent.FrostbiteMist).fromWall, ctx, cf, size)
	end
	if spell.Conduct then -- (Epic wave 4 Chain Shock Wall) its current leaps out to several bodies: Forms/Conduct
		task.spawn(require(script.Parent.Conduct).fan, ctx, cf, size)
	end
	task.wait(c.Fall)
	local knock = { Push = c.Push, Up = c.Up, Ragdoll = c.Ragdoll, Tumble = c.Tumble, PushTime = 0.2 }
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and Targets.root(victim)
		if vRoot then
			local p = cf:PointToObjectSpace(vRoot.Position)
			local hitIt, away
			if c.Burst then
				local flatOff = Vector3.new(p.X, 0, p.Z)
				hitIt = flatOff.Magnitude <= c.Burst and math.abs(p.Y) <= size.Y / 2 + 3
				away = if flatOff.Magnitude > 0.1 then cf:VectorToWorldSpace(flatOff.Unit) else cf.LookVector
			else
				-- in front of the face (object space -Z), out to Reach, along its width, near the ground
				hitIt = p.Z <= size.Z / 2
					and p.Z >= -(size.Z / 2 + c.Reach)
					and math.abs(p.X) <= size.X / 2 + 1
					and p.Y <= size.Y / 2
					and p.Y >= -size.Y / 2 - 3
				away = cf.LookVector
			end
			if hitIt then
				HitService.hit(ctx.caster, victim, ctx.spellId, {
					from = vRoot.Position - away * 3,
					dir = away,
					damage = c.Damage,
					knock = knock,
				})
			end
		end
	end
end

-- Light Barrier (Combo Spells twist: "heals you a little while you stand behind it"): while the wall stands, the
-- caster gets Shelter.Heal HP every Shelter.Every seconds when they are on their own side of it (behind its face),
-- within its width, up to Shelter.Depth studs back. W-034: small heals only. PLACEHOLDER numbers in Config.
function Wall.shelter(ctx, part: BasePart, size: Vector3)
	local s = ctx.spell.Shelter
	task.spawn(function()
		while part.Parent do
			task.wait(s.Every)
			local root = part.Parent and Targets.root(ctx.caster)
			if root then
				local p = part.CFrame:PointToObjectSpace(root.Position) -- the caster's side is +Z (the wall faces -Z)
				if p.Z > 0 and p.Z <= s.Depth and math.abs(p.X) <= size.X / 2 + 1 then
					StatusService.heal(ctx.caster, s.Heal)
				end
			end
		end
	end)
end

function Wall.cast(ctx)
	local spell = ctx.spell
	local root: BasePart = ctx.root
	local look = Vector3.new(ctx.aim.X - root.Position.X, 0, ctx.aim.Z - root.Position.Z)
	if look.Magnitude < 0.5 then
		look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	end
	look = look.Unit
	local center = root.Position + look * spell.Distance

	-- stand it on the ground under that spot
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = { getFolder() }
	for _, t in ipairs(Targets.all()) do
		table.insert(ignore, t)
	end
	params.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(center + Vector3.new(0, 4, 0), Vector3.new(0, -14, 0), params)
	local groundY = if hit then hit.Position.Y else root.Position.Y - 3
	local cf = CFrame.lookAt(
		Vector3.new(center.X, groundY + spell.Height / 2, center.Z),
		Vector3.new(center.X + look.X, groundY + spell.Height / 2, center.Z + look.Z)
	)
	local size = Vector3.new(spell.Width, spell.Height, spell.Thickness)

	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	if not Targets.isAlive(ctx.caster) then
		return
	end
	-- owner (2026-12-10): a wall that slides forward falls the instant it stops moving (no standing time after)
	local life = if spell.Advance then math.min(spell.Duration, spell.Advance.Time) else spell.Duration
	local part = Instance.new("Part")
	part.Name = "ArcaneWall"
	part.Anchored = true
	local solid = spell.Solid ~= false
	part.CanCollide = solid
	part.CanQuery = solid
	part.CanTouch = false
	part.Transparency = 1 -- the look is drawn on every computer (src/client/Fx/Wall.luau)
	part.CastShadow = false
	part.Size = size
	part.CFrame = cf
	part.Parent = getFolder()
	if not solid then
		Fields.add(part, ctx.caster, spell)
	end
	Remotes.SpellFx:FireAllClients("WallUp", {
		caster = ctx.caster,
		spell = ctx.spellId,
		cframe = cf,
		size = size,
		duration = life,
		seq = ctx.seq,
		advance = spell.Advance,
	})
	advance(ctx, part, cf, size)
	if spell.Split then -- (Epic wave 4 Prism Wall) it throws beams of light at bodies in front: Forms/PrismSplit
		task.spawn(require(script.Parent.PrismSplit).wall, ctx, part, size)
	end
	if spell.Gate then
		LaserGate.run(ctx, part, size)
	end
	if spell.Shelter then
		Wall.shelter(ctx, part, size)
	end
	if spell.Attract then -- (Epic wave 4 Magnet Wall) bodies in front are dragged into its face: Forms/MagnetField
		task.spawn(require(script.Parent.MagnetField).wall, ctx, part, size)
	end
	task.delay(life, function()
		Wall.crash(ctx, part, size)
	end)
	-- a combo wall (Fire Wall, Ice Wall...): anyone touching it gets the Element's effect, at most once
	-- every EffectEvery seconds (W-035: "Wall that stops spells and players, in Fire. Adds Burn.")
	if spell.RiseHit then
		local reach = size + Vector3.new(spell.TouchRange * 2, 2, spell.TouchRange * 2)
		for _, victim in ipairs(Targets.all()) do
			local vRoot = victim ~= ctx.caster and Targets.root(victim)
			if vRoot then
				local p = cf:PointToObjectSpace(vRoot.Position)
				if math.abs(p.X) <= reach.X / 2 and math.abs(p.Y) <= reach.Y / 2 and math.abs(p.Z) <= reach.Z / 2 then
					local away = cf.LookVector * (if p.Z >= 0 then -1 else 1)
					HitService.hit(ctx.caster, victim, ctx.spellId, { from = vRoot.Position - away * 3, dir = away })
				end
			end
		end
	end
	local effects = spell.TouchEffects or (if spell.Effect and not spell.RiseHit then { spell.Effect } else nil)
	if effects or spell.Repel then
		local last: { [Model]: number } = {}
		local reach = size + Vector3.new(spell.TouchRange * 2, 2, spell.TouchRange * 2)
		while part.Parent do
			for _, victim in ipairs(Targets.all()) do
				local vRoot = victim ~= ctx.caster and Targets.root(victim)
				if vRoot and os.clock() - (last[victim] or -99) >= spell.EffectEvery then
					local p = part.CFrame:PointToObjectSpace(vRoot.Position)
					if
						math.abs(p.X) <= reach.X / 2
						and math.abs(p.Y) <= reach.Y / 2
						and math.abs(p.Z) <= reach.Z / 2
					then
						if not victim:GetAttribute("Ragdolled") then
							last[victim] = os.clock()
							for _, effect in ipairs(effects or {}) do
								StatusService.apply(victim, effect, ctx.caster)
							end
							if spell.Repel then -- blown back off the side they are on
								local away = part.CFrame.LookVector * (if p.Z >= 0 then -1 else 1)
								local r = spell.Repel
								RagdollService.knock(
									victim,
									away * r.Push + Vector3.new(0, r.Up, 0),
									0,
									r.PushTime,
									nil
								)
							end
						end
					end
				end
			end
			task.wait(0.2)
		end
	end
end

return Wall
