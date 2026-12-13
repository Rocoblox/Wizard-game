-- Bolt option "AfterBurst" (Epic pilot 2026-12-10: Eclipse Bolt = Bolt + Light + Shadow, "Fast, dodgeable
-- projectile, made of Eclipse. Effect: Blind, big damage."). Not a Form of its own: Forms/Bolt.luau hands a bolt
-- with AfterBurst here when it strikes something (a body, the ground or a wall; not when it is deflected).
--
-- In plain words: Eclipse's own behaviour ("the area goes dark, then bursts with light") carried into the Bolt's
-- shape. The bolt hits like a bolt (big damage + Blind on the body it strikes). Where it struck, darkness hangs for
-- AfterBurst.Delay seconds (a short warning), then bursts with light: everyone else within AfterBurst.Radius (never
-- the caster, never the body the bolt already struck, never a downed body) takes AfterBurst.Damage, a small shove
-- (AfterBurst.Knock) and is Blinded (the spell's Effect, through HitService). Every screen draws it from SpellStep
-- steps "dark" and "burst" (client Fx/<spell id>.luau). Numbers: Config Spells, all PLACEHOLDER.
-- AfterBurst.Follow = true (Epic wave 2 Dark Flame Bolt): it flares from the struck body where it is by then.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local Remotes = require(script.Parent.Parent.Remotes)
local HitService = require(script.Parent.Parent.HitService)

local AfterBurst = {}

function AfterBurst.run(ctx, point: Vector3, normal: Vector3, struck: Model?)
	local a = ctx.spell.AfterBurst
	local center = point + normal * 0.5
	Remotes.SpellFx:FireAllClients("SpellStep", {
		spell = ctx.spellId,
		fx = ctx.spellId,
		step = "dark",
		caster = ctx.caster,
		point = point,
		normal = normal,
		radius = a.Radius,
		delay = a.Delay,
		victim = if a.Follow then struck else nil, -- (Follow: the fire clings to this body)
	})
	task.wait(a.Delay)
	-- option Follow (Epic wave 2: Dark Flame Bolt): the black fire clung to the struck body, so it flares up wherever
	-- that body is now (if it is still there), not where the bolt struck; the clinging body itself is never hit again
	local held = a.Follow and struck and Targets.root(struck)
	if held then
		point, normal = held.Position, Vector3.yAxis
		center = point
	end
	local hits = {}
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and victim ~= struck and Targets.root(victim)
		if vRoot then
			local o = vRoot.Position - center
			if o.Magnitude <= a.Radius + 1.5 then
				local f = Vector3.new(o.X, 0, o.Z)
				local outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
					from = center,
					dir = if f.Magnitude > 0.2 then f else -normal,
					point = vRoot.Position,
					damage = a.Damage,
					knock = a.Knock,
				})
				table.insert(hits, { victim = victim, outcome = outcome })
			end
		end
	end
	Remotes.SpellFx:FireAllClients("SpellStep", {
		spell = ctx.spellId,
		fx = ctx.spellId,
		step = "burst",
		caster = ctx.caster,
		point = point,
		normal = normal,
		radius = a.Radius,
		hits = hits,
	})
end

return AfterBurst
