-- Lance (Rare Technique Beam + Dash, cast in Arcane; Wizard Combo Spells §5: "dash forward with a beam pointed
-- ahead"). A Dash with the option Lance = { Reach, Width } in Config: Forms/Dash.luau hands the cast to Lance.run.
-- The caster zips forward like any dash (a player's own computer moves the body, the server moves dummies) with a
-- beam held Reach studs out in front. Everyone the beam or the body passes (within Width of the beam, HitRadius of
-- the body's path) is hit once and thrown forward and aside. A Block wave or a Dome stops the beam's tip where it
-- meets it. Option Trail (Epic Fire Lance): a burning line is left along the path (Dash's trail). Every screen
-- draws it from "DashCast" (client Fx/Dash.luau Own -> Fx/Lance.luau).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local Remotes = require(script.Parent.Parent.Remotes)
local HitService = require(script.Parent.Parent.HitService)
local DeflectService = require(script.Parent.Parent.DeflectService)

local Lance = {}

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.zero
end

local function toSegment(p: Vector3, a: Vector3, b: Vector3): number
	local ab = b - a
	local len2 = ab:Dot(ab)
	local t = if len2 > 1e-6 then math.clamp((p - a):Dot(ab) / len2, 0, 1) else 0
	return (p - (a + ab * t)).Magnitude
end

-- Dash: the Forms/Dash module (passed in, so the two files don't require each other).
function Lance.run(ctx, dir: Vector3, Dash)
	local spell = ctx.spell
	local l = spell.Lance
	local root: BasePart = ctx.root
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
	local hit: { [Model]: boolean } = {}
	local stopped = false -- the tip met a Block wave or a Dome: it reaches no further this dash
	local prev = if ctx.player then root.Position - dir * 4 else root.Position
	local extra = if ctx.player then 0.3 else 0.1
	local startPos = root.Position
	local start = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local now = root.Position
		local tip = now + dir * l.Reach
		if not stopped then
			local blocker, at = DeflectService.catch(ctx.caster, now, tip)
			if blocker and at then
				stopped = true
				DeflectService.deflected(blocker, at, now, ctx.spellId)
			end
		end
		if stopped then
			tip = now + dir * 1.5
		end
		for _, victim in ipairs(Targets.all()) do
			if victim ~= ctx.caster and not hit[victim] then
				local vRoot = Targets.root(victim)
				if
					vRoot
					and (
						toSegment(vRoot.Position, prev + dir * l.Reach, tip) <= l.Width
						or toSegment(vRoot.Position, prev, tip) <= l.Width
						or toSegment(vRoot.Position, prev, now) <= spell.HitRadius
					)
				then
					hit[victim] = true
					local side = flat(vRoot.Position - now)
					side = side - dir * side:Dot(dir)
					HitService.hit(ctx.caster, victim, ctx.spellId, {
						from = now,
						dir = dir * 0.8 + (if side.Magnitude > 1e-3 then side.Unit * 0.5 else Vector3.zero),
						point = vRoot.Position,
					})
				end
			end
		end
		prev = now
		if os.clock() - start > spell.DashTime + extra or not Targets.isAlive(ctx.caster) then
			conn:Disconnect()
			-- option Trail (Epic Fire Lance): the path is left burning (Forms/Dash.luau trail, Kind "Fire")
			if spell.Trail and Dash.trail and Targets.isAlive(ctx.caster) then
				Dash.trail(ctx, startPos, root.Position)
			end
		end
	end)
end

return Lance
