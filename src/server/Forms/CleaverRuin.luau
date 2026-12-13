-- Form "CleaverRuin": Legendary D4 Cleaver of Ruin (Demon, great axe, divide the arena). Vault: Wizard Legendary
-- Abilities.md "Batch 1", W-069. The server decides every hit and owns the wall; clients draw (client
-- Fx/CleaverOfRuin.luau).
--
-- Timeline after G (numbers in Config, PLACEHOLDER):
--   charge   WindUp s: magma cools into the axe in the caster's hands
--   warn     WarnTime s: a glowing line (Length x Width, starting Start studs in front, along the aim at the press)
--            shows on every screen; players can step off it
--   chop     ChopTime s: a small leap and the axe driven into the ground at the line's start
--   tear     TearTime s: the fissure races from the start to the end; everyone within Width / 2 + 1 of the torn part
--            takes Damage and is thrown sideways off the line (the side they stand on). Arena pieces break.
--   wall     each 6-stud stretch of the line grows a lava wall (WallHeight x WallThick) WallRise s after the tear has
--            passed it: a solid part in workspace.SpellWalls (blocks walking and spells) for WallStay s, then gone.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local HitService = require(script.Parent.Parent.HitService)
local Kit = require(script.Parent.TechniqueKit)

local CleaverRuin = {}

local SEGMENT = 6 -- studs of wall per piece (the Blender wall mesh is 6 long)

local function wallFolder(): Folder
	local f = workspace:FindFirstChild("SpellWalls")
	if not f then
		f = Instance.new("Folder")
		f.Name = "SpellWalls"
		f.Parent = workspace
	end
	return f :: Folder
end

function CleaverRuin.cast(ctx)
	local s = ctx.spell
	local root: BasePart = ctx.root
	local dir = Kit.aimDir(ctx) -- locked at the press
	if not CastCharge.wait(ctx) then
		return
	end
	if not Targets.isAlive(ctx.caster) then
		return
	end
	local params = Kit.params()
	local base = root.Position
	local g = Kit.ground(base, params, 2, 30)
	local groundY = if g then g.Y else base.Y - 3
	local a = Vector3.new(base.X, groundY, base.Z) + dir * s.Start
	local b = a + dir * s.Length
	-- the ground height along the line, one point per wall piece
	local count = math.max(1, math.floor(s.Length / SEGMENT + 0.5))
	local pieces = {}
	for i = 1, count do
		local mid = a + dir * ((i - 0.5) * s.Length / count)
		local p = Kit.ground(mid + Vector3.new(0, 10, 0), params, 6, 40)
		local y = if p then p.Y else groundY
		table.insert(pieces, Vector3.new(mid.X, y, mid.Z))
	end
	local heights = {}
	for i, p in ipairs(pieces) do
		heights[i] = p.Y
	end
	Kit.send("CleaverOfRuin", "warn", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		warning = true, -- (not a hit: ArenaBreak skips it)
		a = a,
		b = b,
		dir = dir,
		width = s.Width,
		heights = heights,
		warnTime = s.WarnTime,
		startAt = workspace:GetServerTimeNow(),
	})
	task.wait(s.WarnTime)
	if not root.Parent or not Targets.isAlive(ctx.caster) then
		return
	end
	Kit.send("CleaverOfRuin", "chop", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		warning = true,
		a = a,
		dir = dir,
		chopTime = s.ChopTime,
	})
	task.wait(s.ChopTime)
	if not root.Parent or not Targets.isAlive(ctx.caster) then
		return
	end

	-- the tear: hits as the front passes; the arena breaks along the whole line (from / to / width)
	Kit.send("CleaverOfRuin", "tear", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		from = a,
		to = b,
		width = s.Width,
		dir = dir,
		heights = heights,
		tearTime = s.TearTime,
		wallHeight = s.WallHeight,
		wallThick = s.WallThick,
		wallRise = s.WallRise,
		wallStay = s.WallStay,
	})
	local side = Vector3.new(-dir.Z, 0, dir.X)
	local done: { [Model]: boolean } = { [ctx.caster] = true }
	local raised = 0
	local walls: { BasePart } = {}
	local t0 = os.clock()
	while true do
		local t = os.clock() - t0
		local k = math.clamp(t / s.TearTime, 0, 1)
		local front = a + dir * (s.Length * k)
		for _, victim in ipairs(Targets.all()) do
			local vRoot = not done[victim] and Targets.root(victim)
			if vRoot then
				local flatPos = Vector3.new(vRoot.Position.X, a.Y, vRoot.Position.Z)
				local along = (flatPos - a):Dot(dir)
				local dy = vRoot.Position.Y - groundY
				if
					along >= -1
					and along <= s.Length * k + 1
					and Kit.toSegment(flatPos, a, front) <= s.Width / 2 + 1
					and dy > -6
					and dy < s.HitHeight
				then
					done[victim] = true
					local sign = if (flatPos - a):Dot(side) >= 0 then 1 else -1
					local away = side * sign
					HitService.hit(ctx.caster, victim, ctx.spellId, {
						from = vRoot.Position - away * 2,
						dir = away,
						point = vRoot.Position,
						damage = s.Damage,
					})
				end
			end
		end
		-- raise every wall piece the tear has passed WallRise s ago (solid once it has risen)
		local passed = math.floor((math.clamp((t - s.WallRise) / s.TearTime, 0, 1)) * count + 1e-6)
		while raised < passed do
			raised += 1
			local p = pieces[raised]
			local part = Instance.new("Part")
			part.Name = "CleaverWall"
			part.Anchored = true
			part.CanCollide = true
			part.CanQuery = true
			part.CanTouch = false
			part.Transparency = 1 -- drawn on every computer (client Fx/CleaverOfRuin.luau)
			part.CastShadow = false
			part.Size = Vector3.new(s.WallThick, s.WallHeight, s.Length / count + 0.2)
			part.CFrame = CFrame.lookAt(p, p + dir) + Vector3.new(0, s.WallHeight / 2, 0)
			part.Parent = wallFolder()
			table.insert(walls, part)
		end
		if t >= s.TearTime + s.WallRise then
			break
		end
		task.wait()
	end
	task.delay(s.WallStay, function()
		for _, w in ipairs(walls) do
			w:Destroy()
		end
	end)
end

return CleaverRuin
