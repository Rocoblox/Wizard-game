-- Form "HaloJudgement": Legendary A7 Halo of Judgement (Angel, a giant saw-toothed halo thrown like a chakram).
-- Vault: Wizard Legendary Abilities.md "Batch 3", W-071. The server decides every hit; clients draw (client
-- Fx/HaloOfJudgement.luau).
--
-- Timeline after G (numbers in Config, PLACEHOLDER):
--   charge   WindUp s: the halo forms over the caster's head and grows
--   warn     WarnTime s: a white line along the aim locked at the press (Reach studs) on every screen
--   throw    the halo flies out along the line (OutTime s), hangs spinning (HangTime s) and flies back to the caster
--            (BackTime s). It passes through walls and breaks what is on the line (BreakPower). Everyone within
--            Width studs of the line is cut once on the way out and once on the way back: Damage each time,
--            knocked aside (Knockback).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local HitService = require(script.Parent.Parent.HitService)
local ArenaBreak = require(script.Parent.Parent.ArenaBreak)
local Kit = require(script.Parent.TechniqueKit)

local HaloJudgement = {}

local HEIGHT = 1.5 -- studs over the root the halo flies

-- One pass of the halo from `a` to `b()` (b is read every step: the way back chases the caster) in `time` s.
-- Hits everyone within Width of the part of the line it has swept, once.
local function pass(ctx, a: Vector3, b: () -> Vector3, time: number, travel: Vector3, back: boolean)
	local s = ctx.spell
	local done = { [ctx.caster] = true }
	local prev = a
	local t0 = os.clock()
	while true do
		RunService.Heartbeat:Wait()
		local k = math.clamp((os.clock() - t0) / time, 0, 1)
		local p = a:Lerp(b(), k)
		if (p - prev).Magnitude > 0.05 then
			ArenaBreak.line(prev, p, s.Width * 0.6, s.BreakPower)
		end
		for _, victim in ipairs(Targets.all()) do
			local vRoot = not done[victim] and Targets.root(victim)
			if vRoot then
				local off = vRoot.Position.Y - p.Y
				if off > -s.HitHeight and off < s.HitHeight then
					local flatV = Vector3.new(vRoot.Position.X, 0, vRoot.Position.Z)
					local d = Kit.toSegment(flatV, Vector3.new(prev.X, 0, prev.Z), Vector3.new(p.X, 0, p.Z))
					if d <= s.Width then
						done[victim] = true
						-- knocked aside, away from the line, and a little along the halo's way
						local ab = Kit.flat(p - prev)
						local along = if ab == Vector3.zero then travel else ab
						local rel = flatV - Vector3.new(prev.X, 0, prev.Z)
						local side = rel - along * rel:Dot(along)
						side = if side.Magnitude > 0.2 then side.Unit else along:Cross(Vector3.yAxis)
						local dir = Kit.flat(side + along * 0.5)
						HitService.hit(ctx.caster, victim, ctx.spellId, {
							from = vRoot.Position - dir * 2,
							dir = dir,
							point = vRoot.Position,
							damage = s.Damage,
						})
						Kit.send("HaloOfJudgement", "cut", {
							caster = ctx.caster,
							spell = ctx.spellId,
							seq = ctx.seq,
							warning = true, -- (the line already breaks the arena)
							victim = victim,
							at = vRoot.Position,
							back = back,
						})
					end
				end
			end
		end
		prev = p
		if k >= 1 then
			return p
		end
	end
end

function HaloJudgement.cast(ctx)
	local s = ctx.spell
	local root: BasePart = ctx.root
	local dir = Kit.aimDir(ctx) -- locked at the press
	local start = root.Position + Vector3.new(0, HEIGHT, 0)
	if not CastCharge.wait(ctx) then
		return
	end
	if not Targets.isAlive(ctx.caster) then
		return
	end
	start = root.Position + Vector3.new(0, HEIGHT, 0)
	local far = start + dir * s.Reach
	Kit.send("HaloOfJudgement", "warn", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		warning = true, -- (not a hit: ArenaBreak skips it)
		from = start,
		to = far,
		dir = dir,
		width = s.Width,
		warnTime = s.WarnTime,
		startAt = workspace:GetServerTimeNow(),
	})
	task.wait(s.WarnTime)
	if not root.Parent or not Targets.isAlive(ctx.caster) then
		return
	end
	start = root.Position + Vector3.new(0, HEIGHT, 0)
	far = start + dir * s.Reach
	Kit.send("HaloOfJudgement", "throw", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		warning = true,
		from = start,
		to = far,
		dir = dir,
		outTime = s.OutTime,
		hangTime = s.HangTime,
		backTime = s.BackTime,
		stay = s.LineStay,
	})
	-- (the halo is already flying: it finishes even if the caster falls)
	pass(ctx, start, function()
		return far
	end, s.OutTime, dir, false)
	task.wait(s.HangTime)
	local home = start
	pass(ctx, far, function()
		if root.Parent then
			home = root.Position + Vector3.new(0, HEIGHT, 0)
		end
		return home
	end, s.BackTime, -dir, true)
	Kit.send("HaloOfJudgement", "catch", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		warning = true,
		at = home,
	})
end

return HaloJudgement
