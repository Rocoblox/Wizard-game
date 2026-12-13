-- Cluster Bomb's burst (Phase E, Rare Technique Bolt + Orb, Wizard Combo Spells section 5): "an orb that bursts
-- into bolts flying outward". The orb itself is a normal Bolt with Explode (Forms/Bolt.luau, option Cluster calls
-- Cluster.burst where it explodes). Here Cluster.Count small bolts fly out from the blast all round, evenly spaced
-- with a random turn, tipped up by Cluster.Rise, each a server-flown bolt (Forms/Shot.luau) with its own numbers;
-- one body can be hit by at most Cluster.MaxHitsEach of them.
-- Message ("SpellStep", fx = the spell id: Fx/<SpellId>.luau): "shots" (every bolt at once); each ends with "shotEnd" (Shot.luau).

local Remotes = require(script.Parent.Parent.Remotes)
local Shot = require(script.Parent.Shot)
local Chain = require(script.Parent.Chain) -- (Epic Lightning Cluster Bomb: Cluster.Chain, each hit arcs on)

local Cluster = {}

function Cluster.burst(ctx, point: Vector3, normal: Vector3)
	local c = ctx.spell.Cluster
	local from = point + normal * 1.2
	local turn = math.random() * math.pi * 2
	local list = {}
	for i = 1, c.Count do
		local a = turn + (i - 1) / c.Count * math.pi * 2
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		-- hitting a wall: the bolts fan out of the wall's face instead of into it
		if normal.Y < 0.6 then
			out = (out - normal * out:Dot(normal) * 1.5).Unit
		end
		table.insert(list, { tag = i, from = from, dir = (out + Vector3.new(0, c.Rise, 0)).Unit })
	end
	Remotes.SpellFx:FireAllClients("SpellStep", {
		fx = ctx.spellId,
		step = "shots",
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		list = list,
	})
	local hits = {}
	local o = {
		Speed = c.Speed,
		Range = c.Range,
		HitRadius = c.HitRadius,
		Damage = c.Damage,
		Knock = c.Knock,
		hits = hits,
		MaxHitsEach = c.MaxHitsEach,
	}
	-- (Epic Lightning Cluster Bomb) a bolt that really hits a body jumps on to the nearest other body within
	-- Chain.Reach (chaining Shock, Forms/Chain.luau; each body is struck by the arcs at most once per cast)
	if c.Chain then
		local done: { [Model]: boolean } = {}
		o.onHit = function(victim: Model)
			if done[victim] then
				return
			end
			done[victim] = true
			Chain.jump(ctx, victim, done, c.Chain)
		end
	end
	for _, s in ipairs(list) do
		Shot.fly(ctx, s.from, s.dir, o, s.tag)
	end
end

return Cluster
