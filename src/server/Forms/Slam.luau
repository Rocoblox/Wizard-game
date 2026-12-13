-- Form "Slam": the caster hops up and slams the ground; everyone around is launched up and away
-- and ragdolled (Force Slam). Closer to the centre = stronger (spell.EdgeForce at the edge).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local Remotes = require(script.Parent.Parent.Remotes)
local HitService = require(script.Parent.Parent.HitService)
local Crater = require(script.Parent.Crater) -- (Epic wave 1 Lava Slam: option Crater, the molten ground left behind)
local WindCarry = require(script.Parent.WindCarry) -- (Epic wave 1 Firestorm Slam: option Carry)

local Slam = {}

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.zero
end

function Slam.cast(ctx)
	local spell = ctx.spell
	Remotes.SpellFx:FireAllClients("SlamCharge", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		windUp = spell.WindUp,
	})

	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	if not Targets.isAlive(ctx.caster) then
		return
	end

	-- find the ground under the caster
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { ctx.caster }
	local rootPos = ctx.root.Position
	local ground = workspace:Raycast(rootPos, Vector3.new(0, -14, 0), params)
	local center = if ground then ground.Position else rootPos - Vector3.new(0, 3, 0)
	local normal = if ground then ground.Normal else Vector3.yAxis

	Remotes.SpellFx:FireAllClients("SlamImpact", {
		caster = ctx.caster,
		spell = ctx.spellId,
		point = center,
		normal = normal,
		radius = spell.Radius,
		grounded = ground ~= nil,
	})
	-- option Crater (Epic wave 1: Lava Slam; same option as Fire Mortar's, Forms/Crater.luau): the blow cracks the
	-- ground open and a pool of lava wells up round the caster for Crater.Duration s; walking in it keeps you burning
	if spell.Crater and ground then
		Crater.start(ctx, center)
	end

	for _, victim in ipairs(Targets.all()) do
		if victim ~= ctx.caster then
			local vRoot = Targets.root(victim)
			local offset = vRoot.Position - center
			local dist = offset.Magnitude
			if dist <= spell.Radius then
				local force = 1 + (spell.EdgeForce - 1) * (dist / spell.Radius)
				local dir = flat(offset)
				if dir == Vector3.zero then
					dir = flat(ctx.root.CFrame.LookVector)
				end
				local function strike()
					-- option Carry (Epic wave 1: Firestorm Slam): the blast catches the body in a whirl of fire wind
					-- (Forms/WindCarry, W-046) instead of the shove: lifted limp, whirled round, thrown outward
					local carry = spell.Carry and WindCarry.canCarry(victim)
					local outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
						from = center + Vector3.new(0, 2, 0),
						dir = dir,
						force = force,
						point = vRoot.Position,
						noKnock = carry or nil,
					})
					local now = carry and outcome == "hit" and Targets.root(victim)
					if now then -- whirled round a point just inside it, so the throw goes outward
						WindCarry.carry(victim, now.Position - dir * 2, spell.Carry)
					end
				end
				-- option RingSpeed (studs/s; Firestorm, a Rare Fire Reaction): the hit travels outward as a spinning
				-- wall, so each body is hit when the wall reaches it (if still inside the radius then)
				if spell.RingSpeed then
					task.delay(dist / spell.RingSpeed, function()
						local r = Targets.root(victim)
						if r and (r.Position - center).Magnitude <= spell.Radius + 3 then
							strike()
						end
					end)
				else
					strike()
				end
			end
		end
	end
	-- option AfterBurst (Epic Plasma Slam, Forms/AfterBurst.luau): the plasma left in the crater collapses, then
	-- bursts a second time, hitting whoever is still near (downed bodies are skipped by HitService)
	if spell.AfterBurst then
		task.spawn(require(script.Parent.AfterBurst).run, ctx, center, normal, nil)
	end
	-- option Crystals (Epic wave 2 Crystal Shock Slam, Forms/ShockCrystals.luau): a ring of shock crystals punches up
	-- round the caster and stands; touching one shocks you
	if spell.Crystals and ground then
		task.spawn(require(script.Parent.ShockCrystals).ring, ctx, center)
	end
	-- option Mist (Epic wave 3 Frostbite Slam, Forms/FrostbiteMist.luau): the cold clings round the caster for a while
	-- and bites anyone who stays near him, harder the longer they stay
	if spell.Mist then
		task.spawn(require(script.Parent.FrostbiteMist).aura, ctx)
	end
	-- option Split (Epic wave 4 Prism Slam, Forms/PrismSplit.luau): a crystal over the slam throws beams of light out
	-- all round, turning like a lighthouse; each hits the first body along it
	if spell.Split then
		task.spawn(require(script.Parent.PrismSplit).spokes, ctx, center)
	end
	-- option Repulse (Epic wave 4 Magnet Slam, Forms/MagnetField.luau): everyone near is dragged in to the caster,
	-- then the field flips and throws them out
	if spell.Repulse then
		task.spawn(require(script.Parent.MagnetField).slam, ctx, center, normal)
	end
	-- option Conduct (Epic wave 4 Chain Shock Slam, Forms/Conduct.luau, Shape loop): the current runs out of the
	-- caster, round every body in the circle and back into him, Laps times
	if spell.Conduct then
		task.spawn(require(script.Parent.Conduct).loop, ctx)
	end
end

return Slam
