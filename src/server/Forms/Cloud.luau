-- Form "Cloud" (Shadow Cloud, Shadow alone: "dark cloud that blocks vision inside", Wizard Base Spells).
-- A thick dark cloud bursts open on the aimed spot. Anyone inside when it bursts takes a small hit, and for
-- Duration seconds everyone inside it can barely see (their screen goes dark, client/ShadowVision.luau);
-- from outside you can't see through it either. Blind (the combo effect) is not added here.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local Remotes = require(script.Parent.Parent.Remotes)
local HitService = require(script.Parent.Parent.HitService)
local StatusService = require(script.Parent.Parent.StatusService)
local Pillar = require(script.Parent.Pillar)

local Cloud = {}

local function inside(point: Vector3, radius: number, height: number, pos: Vector3): boolean
	local o = pos - point
	return Vector3.new(o.X, 0, o.Z).Magnitude <= radius and o.Y > -3 and o.Y < height
end

-- W-040: a shadow tentacle lashes out of the cloud at one person inside it or within Lash.Reach studs of its
-- edge (never the caster), picked at random. Every screen draws it coming (SpellFx "CloudLash"); it lands
-- Lash.Windup seconds later if they are still in reach.
function Cloud.lash(ctx, point: Vector3)
	local spell = ctx.spell
	local lash = spell.Lash
	local reach = spell.Radius + lash.Reach
	local inReach = {}
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and Targets.root(victim)
		if vRoot and inside(point, reach, spell.Height + 2, vRoot.Position) then
			table.insert(inReach, victim)
		end
	end
	if #inReach == 0 then
		return
	end
	local victim = inReach[math.random(1, #inReach)]
	local vRoot = Targets.root(victim) :: BasePart
	local flatOff = Vector3.new(vRoot.Position.X - point.X, 0, vRoot.Position.Z - point.Z)
	local out = if flatOff.Magnitude > 0.1 then flatOff.Unit else Vector3.xAxis
	-- the tentacle comes out of the cloud's side facing them (from inside the cloud if they're in it)
	local fromDist = math.min(flatOff.Magnitude - 2, spell.Radius * 0.85)
	local from = point + out * math.max(fromDist, 0) + Vector3.new(0, spell.Height * 0.35, 0)
	Remotes.SpellFx:FireAllClients("CloudLash", {
		caster = ctx.caster,
		spell = ctx.spellId,
		point = point,
		from = from,
		victim = victim,
		windup = lash.Windup,
	})
	task.delay(lash.Windup, function()
		local r = Targets.root(victim)
		if r and Targets.isAlive(victim) and inside(point, reach + 2, spell.Height + 3, r.Position) then
			HitService.hit(ctx.caster, victim, ctx.spellId, {
				from = from,
				point = r.Position,
				damage = lash.Damage,
				knock = { Push = lash.Push, Up = lash.Up, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 },
			})
		end
	end)
end

function Cloud.cast(ctx)
	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	local spell = ctx.spell
	local point = Pillar.spot(ctx)
	Remotes.SpellFx:FireAllClients("CloudCast", {
		caster = ctx.caster,
		spell = ctx.spellId,
		point = point,
		seq = ctx.seq,
	})
	task.wait(spell.Travel) -- the cloud flies out from the hand to the spot
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and Targets.root(victim)
		if vRoot and inside(point, spell.Radius, spell.Height, vRoot.Position) then
			HitService.hit(ctx.caster, victim, ctx.spellId, { from = point, point = vRoot.Position })
		end
	end
	-- while it lasts: mark who is inside, so their own screen goes dark (the caster too: it's a real cloud)
	local untilT = os.clock() + spell.Duration
	local lash = spell.Lash
	local nextLash = if lash then os.clock() + lash.Every * 0.5 else math.huge
	-- Options (Rare, Steam: "a hot cloud that hides players inside and burns a little"):
	--   Vision = false  nobody's screen goes dark inside (the cloud's own look hides them; Steam draws a white fog)
	--   Tick = { Every, Effect }  everyone inside (never the caster) gets Effect again every Every seconds
	local tick = spell.Tick
	local nextTick = if tick then os.clock() + tick.Every else math.huge
	while os.clock() < untilT do
		if os.clock() >= nextTick then
			nextTick = os.clock() + tick.Every
			for _, victim in ipairs(Targets.all()) do
				local vRoot = victim ~= ctx.caster and Targets.root(victim)
				if
					vRoot
					and Targets.isAlive(victim)
					and not victim:GetAttribute("Ragdolled")
					and inside(point, spell.Radius, spell.Height, vRoot.Position)
				then
					StatusService.apply(victim, tick.Effect, ctx.caster)
				end
			end
		end
		if os.clock() >= nextLash and os.clock() < untilT - lash.Windup then
			nextLash = os.clock() + lash.Every
			Cloud.lash(ctx, point)
		end
		local stamp = workspace:GetServerTimeNow() + 0.35
		for _, char in ipairs(Targets.all()) do
			local root = Targets.root(char)
			if spell.Vision ~= false and root and inside(point, spell.Radius, spell.Height, root.Position) then
				char:SetAttribute("InShadowCloud", stamp)
			end
		end
		task.wait(0.2)
	end
end

return Cloud
