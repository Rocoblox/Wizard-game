-- Form "WarlordFlail": Legendary D8 Warlord's Flail (Demon, a giant spiked flail, a walking fire whirl). Vault:
-- Wizard Legendary Abilities.md "Batch 4", W-072. The server decides every hit; clients draw (client
-- Fx/WarlordsFlail.luau).
--
-- Timeline after G (numbers in Config, PLACEHOLDER):
--   charge   WindUp s: horns and a mane of fire grow, the flail forms in both hands
--   whirl    WhirlTime s: the ball circles BallRadius studs out (one turn every SpinTime s) inside a fire tornado. The
--            caster walks and steers at WalkScale of their speed (CasterSpeed). Every enemy within Reach studs is
--            struck (Damage) and knocked aside along the spin; the same body again after RehitTime s. The 35 cap per
--            cast (W-065) stops the fourth strike.
--   slam     the flail slams the ground in front (a shock ring, no damage) and crumbles.
-- The ball's angle on every screen: (time since startAt) / SpinTime turns, from the caster's +X, turning toward +Z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local HitService = require(script.Parent.Parent.HitService)
local CasterSpeed = require(script.Parent.Parent.CasterSpeed)
local Kit = require(script.Parent.TechniqueKit)

local WarlordFlail = {}

function WarlordFlail.cast(ctx)
	local s = ctx.spell
	local root: BasePart = ctx.root
	if not CastCharge.wait(ctx) then
		return
	end
	if not Targets.isAlive(ctx.caster) then
		return
	end
	CasterSpeed.hold(ctx.caster, s.WalkScale, s.WhirlTime)
	Kit.send("WarlordsFlail", "whirl", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		warning = true, -- (the whirl doesn't break the arena)
		whirlTime = s.WhirlTime,
		spinTime = s.SpinTime,
		ballRadius = s.BallRadius,
		reach = s.Reach,
		startAt = workspace:GetServerTimeNow(),
	})
	local lastHit: { [Model]: number } = {}
	local t0 = os.clock()
	while os.clock() - t0 < s.WhirlTime do
		task.wait(0.05)
		if not root.Parent or not Targets.isAlive(ctx.caster) then
			Kit.send(
				"WarlordsFlail",
				"fizzle",
				{ caster = ctx.caster, spell = ctx.spellId, seq = ctx.seq, warning = true }
			)
			return
		end
		local hit = {}
		for _, victim in ipairs(Targets.all()) do
			local vRoot = victim ~= ctx.caster and Targets.isAlive(victim) and Targets.root(victim)
			if vRoot and os.clock() - (lastHit[victim] or -99) >= s.RehitTime then
				local off = vRoot.Position - root.Position
				local flat = Vector3.new(off.X, 0, off.Z)
				if flat.Magnitude <= s.Reach and off.Y > -6 and off.Y < s.HitHeight then
					lastHit[victim] = os.clock()
					-- knocked aside along the spin (the turning direction at the victim), and a little outward
					local away = if flat.Magnitude > 0.5 then flat.Unit else Kit.flat(root.CFrame.LookVector)
					local along = Vector3.new(-away.Z, 0, away.X)
					local dir = (along * 0.8 + away * 0.6).Unit
					local outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
						from = vRoot.Position - dir * 2,
						dir = dir,
						point = vRoot.Position,
						damage = s.Damage,
					})
					if outcome == "hit" then
						table.insert(hit, victim)
					end
				end
			end
		end
		if #hit > 0 then
			Kit.send("WarlordsFlail", "strike", {
				caster = ctx.caster,
				spell = ctx.spellId,
				seq = ctx.seq,
				warning = true,
				victims = hit,
			})
		end
	end
	-- the slam in front
	local face = Kit.flat(root.CFrame.LookVector)
	if face == Vector3.zero then
		face = Vector3.new(0, 0, -1)
	end
	local at = root.Position + face * 7
	at = Kit.ground(at, Kit.params(), 6, 20) or (at - Vector3.new(0, 3, 0))
	Kit.send("WarlordsFlail", "slam", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		warning = true,
		at = at,
		slamTime = s.SlamTime,
	})
end

return WarlordFlail
