-- Form "SkyBeam" (Rare Technique Beam + Rain, cast in Arcane; Wizard Combo Spells §5: "a beam from the sky that you
-- steer for a moment"). After the charge a rune circle marks the aimed spot (within Range) for Warning seconds, then a
-- beam strikes down onto it from the sky for BeamTime seconds. While it burns, its spot slides toward where the caster
-- aims now (the caster's computer sends it: Remotes.SteerAim, client Fx/SkyBeam.luau) at SteerSpeed studs/s, never
-- further than Range from the caster. Every Tick seconds everyone within Radius of the spot is hit (Damage each).
-- The caster is busy while steering (Config Busy = Warning + BeamTime); knocked down or dead, the beam ends.
-- Dummies (Showcase, Lab) steer it toward the nearest body in reach.
-- Every screen draws it from "SpellStep" (client Fx/SkyBeam.luau): "warn", "move" (about 10 per second), "stop".

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local Remotes = require(script.Parent.Parent.Remotes)
local HitService = require(script.Parent.Parent.HitService)
local Pillar = require(script.Parent.Pillar)

local SkyBeam = {}

local steer: { [Player]: Vector3 } = {}

Remotes.SteerAim.OnServerEvent:Connect(function(player, aim)
	if typeof(aim) == "Vector3" and aim == aim and aim.Magnitude < 1e6 then
		steer[player] = aim
	end
end)
Players.PlayerRemoving:Connect(function(player)
	steer[player] = nil
end)

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- The ground under a point (or the point itself when there's none close).
local function ground(p: Vector3): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = Targets.all()
	local hit = workspace:Raycast(p + Vector3.new(0, 15, 0), Vector3.new(0, -60, 0), params)
	return if hit then hit.Position else p
end

-- Where the caster wants the beam now.
local function goalOf(ctx, spot: Vector3): Vector3
	if ctx.player then
		return steer[ctx.player] or ctx.aim
	end
	local best, bestD = nil, ctx.spell.Range
	for _, t in ipairs(Targets.all()) do
		local r = t ~= ctx.caster and Targets.root(t)
		if r then
			local d = flat(r.Position - ctx.root.Position).Magnitude
			if d <= bestD then
				best, bestD = r.Position, d
			end
		end
	end
	return best or spot
end

function SkyBeam.cast(ctx)
	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	local spell = ctx.spell
	local spot = Pillar.spot(ctx)
	if ctx.player then
		steer[ctx.player] = nil -- start from the aim of the cast itself
	end
	local base = {
		fx = "SkyBeam",
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
	}
	local function send(phase: string, extra)
		local data = table.clone(base)
		data.step = phase
		for k, v in pairs(extra) do
			data[k] = v
		end
		Remotes.SpellFx:FireAllClients("SpellStep", data)
	end
	send("warn", { point = spot, warning = spell.Warning, time = spell.BeamTime, radius = spell.Radius })
	task.wait(spell.Warning)
	local t0 = os.clock()
	local last = t0
	local nextTick = 0
	local nextSend = 0
	while os.clock() - t0 < spell.BeamTime do
		task.wait()
		local now = os.clock()
		local dt = now - last
		last = now
		if not Targets.isAlive(ctx.caster) or ctx.caster:GetAttribute("Ragdolled") then
			break -- knocked down: the beam goes out
		end
		-- slide toward the aim, never further than Range from the caster
		local to = flat(goalOf(ctx, spot) - spot)
		local stepLen = math.min(to.Magnitude, spell.SteerSpeed * dt)
		local moved = if stepLen > 1e-3 then spot + to.Unit * stepLen else spot
		local fromCaster = flat(moved - ctx.root.Position)
		if fromCaster.Magnitude > spell.Range then
			moved = ctx.root.Position + fromCaster.Unit * spell.Range
		end
		spot = ground(Vector3.new(moved.X, spot.Y, moved.Z))
		nextSend -= dt
		if nextSend <= 0 then
			nextSend = 0.1
			send("move", { point = spot })
		end
		nextTick -= dt
		if nextTick <= 0 then
			nextTick = spell.Tick
			for _, victim in ipairs(Targets.all()) do
				local vRoot = victim ~= ctx.caster and Targets.root(victim)
				if vRoot then
					local o = vRoot.Position - spot
					local side = flat(o)
					if side.Magnitude <= spell.Radius and o.Y > -2 and o.Y < 9 then
						HitService.hit(ctx.caster, victim, ctx.spellId, {
							from = spot + Vector3.new(0, 30, 0), -- straight down from the sky
							dir = if side.Magnitude > 0.1 then side.Unit else flat(vRoot.CFrame.LookVector),
							point = vRoot.Position,
						})
					end
				end
			end
		end
	end
	send("stop", { point = spot })
end

return SkyBeam
