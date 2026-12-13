-- Form "Fissure" (Rare Technique, Slam + Beam, cast in Arcane; Wizard Combo Spells §5 row 8):
-- "A crack races along the ground in a line, then bursts."
-- After the charge a crack runs from the caster's feet along the aim (flat), following the ground up and down
-- small slopes, at Speed studs/s for up to Length studs. It stops early at a wall, a spell wall or a drop.
-- BurstDelay seconds after it reaches its end the whole line bursts at once: everyone within Width/2 studs of the
-- line (and near its height) is hit once and thrown up, away from the line. The crack is the warning: it can be
-- seen and stepped off before it bursts. Every screen draws it (client Fx/Fissure.luau, "SpellStep").

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local HitService = require(script.Parent.Parent.HitService)
local Kit = require(script.Parent.TechniqueKit)
local Crater = require(script.Parent.Crater)

local Fissure = {}

local STEP = 3 -- studs between the points the crack follows

function Fissure.cast(ctx)
	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	if not Targets.isAlive(ctx.caster) then
		return
	end
	local spell = ctx.spell
	local root: BasePart = ctx.root
	local dir = Kit.aimDir(ctx)
	local params = Kit.params()

	-- the line, point by point along the ground
	local start = root.Position + dir * 2
	local g0, n0 = Kit.ground(start, params, 2, 10)
	if not g0 then
		return -- standing in the air: nothing to crack
	end
	local points = { g0 }
	local normals = { n0 }
	local prev = g0
	local steps = math.floor(spell.Length / STEP)
	for _ = 1, steps do
		local nextFlat = prev + dir * STEP
		-- a wall in the way (rays at knee height)?
		local wall = workspace:Raycast(prev + Vector3.new(0, 2.5, 0), dir * STEP, params)
		if wall then
			local stopAt = prev + dir * math.max(wall.Distance - 0.6, 0)
			if (stopAt - prev).Magnitude > 0.5 then
				table.insert(points, stopAt)
				table.insert(normals, normals[#normals])
			end
			break
		end
		local g, n = Kit.ground(nextFlat, params, 5, 6)
		if not g then
			break -- a drop: the crack ends at the edge
		end
		table.insert(points, g)
		table.insert(normals, n)
		prev = g
	end
	if #points < 2 then
		return
	end
	local length = (#points - 1) * STEP
	local travel = length / spell.Speed

	Kit.send("Fissure", "crack", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		points = points,
		normals = normals,
		dir = dir,
		travel = travel,
		burstDelay = spell.BurstDelay,
	})
	task.wait(travel + spell.BurstDelay)

	local victims: { Model } = {}
	local half = spell.Width / 2
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and Targets.root(victim)
		if vRoot then
			local best, bestPoint = math.huge, nil
			for i = 1, #points - 1 do
				local a, b = points[i], points[i + 1]
				-- flat distance to the segment; height checked apart (bodies stand ~3 studs over the ground)
				local p = Vector3.new(vRoot.Position.X, 0, vRoot.Position.Z)
				local d = Kit.toSegment(p, Vector3.new(a.X, 0, a.Z), Vector3.new(b.X, 0, b.Z))
				if d < best then
					best, bestPoint = d, a:Lerp(b, 0.5)
				end
			end
			if bestPoint and best <= half and math.abs(vRoot.Position.Y - bestPoint.Y) <= 8 then
				local side = Kit.flat(vRoot.Position - bestPoint)
				local away = side - dir * side:Dot(dir) -- straight off the line
				away = if away.Magnitude > 0.1 then away.Unit else Vector3.new(-dir.Z, 0, dir.X)
				local outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
					from = bestPoint,
					dir = away,
					point = vRoot.Position,
				})
				if outcome == "hit" then
					table.insert(victims, victim)
				end
			end
		end
	end
	if spell.Crater then -- (Epic Lava Crack) the line keeps burning: a patch every Crater.Radius * 1.8 studs
		local gap = math.max(spell.Crater.Radius * 1.8, 2)
		local lastAt: Vector3? = nil
		for _, p in ipairs(points) do
			if not lastAt or (p - lastAt).Magnitude >= gap then
				lastAt = p
				Crater.start(ctx, p)
			end
		end
	end
	Kit.send("Fissure", "burst", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		points = points,
		normals = normals,
		dir = dir,
		width = spell.Width,
		victims = victims,
	})
end

return Fissure
