-- Form "Bolt": a projectile flying straight from the spell's Source (usually the right palm, see
-- shared/Modules/CastPoint) toward the aim point.
-- The server flies its own copy and checks for hits every frame (a fat ray, "spherecast");
-- every computer draws the glowing bolt along the same path.
-- Options in the spell's Config entry:
--   Count / Spread  several projectiles fanned out (Ice Shards). Each gets its own number: seq * 10 + i.
--   Explode         on impact everyone within Explode.Radius is hit, weaker toward the edge (Arcane Orb).
--   Pull            the victim is pulled toward the caster instead of pushed away (Arcane Hook).
--   Zap             while flying it zaps anyone it passes near, Every s, each body at most every Again s
--                   (Ball Lightning). The orb still explodes on what it hits.
--   Carry           flies through bodies and carries everyone it touches along, then throws them (Wind Orb).
--   Trap            the victim is held in a floating bubble for Trap.Time seconds (Bubble).
--   Burst           (Rare: Rapid Fire) Burst.Count bolts one after another, Burst.Gap s apart, each from the hand
--                   where it is then, Burst.Spread degrees of scatter. Numbers: seq, then seq * 100 + i.
--   Cluster         (Rare: Cluster Bomb) where the orb explodes, small bolts fly out all round (Forms/Cluster).
--   Pin             (Rare: Pin) with Pull: a wall rises in the way and the victim is slammed into it (Forms/Pin).
--   Reel            (Epic: Frost Harpoon) with Pull: instead of one shove, the victim is reeled in steadily and stops
--                   Pull.StopAt studs in front of the caster, never on him (Forms/Reel).
--   Burst.Finisher  (Epic: Shadow Rapid Fire) the last bolt of the Burst is a big one with its own Damage, HitRadius
--                   and Knock (BoltFire carries big = true for the look).
--   Linger          (Epic: Steam Orb) where the orb explodes, a cloud stays and re-applies an effect (Forms/Linger).
--   Splatter        (Epic: Mud Hook) a caught body bursts in a splash that hits those next to it (Forms/Splatter).
--   AfterBurst      (Epic: Eclipse Bolt) where it strikes, darkness, then a burst of light that hits and blinds
--                   the others near it (Forms/AfterBurst).
--   Linger (no Explode) (Epic wave 1: Lava Bolt) a bolt without Explode leaves its Linger zone where it strikes a
--                   body or the ground too (a molten splash; Forms/Linger).
--   Crystals        (Epic wave 2: Crystal Shock) shock crystals stay where it strikes: a cluster (bolt), shards round
--                   the blast (Explode), or grown on the caught body (Pull) (Forms/ShockCrystals).
--   Molten          (Epic wave 1: Lava Hook) with Pull: the caught body is dragged through a streak of lava that
--                   burns whoever stands in it (Forms/MoltenTrail.drag).
--   Suck            (Epic wave 3: Blizzard Orb) while flying, the storm drags standing bodies within Suck.Radius in
--                   toward it (short shoves every 0.15 s) and gives each the spell's Effect at most every Suck.Every s.
--   Whiteout        (Epic wave 3: Blizzard Hook) a caught body is wrapped in its own small snowstorm that keeps
--                   slowing it and whoever comes near it (Forms/Whiteout).
--   IceDrag         (Epic wave 3: Freeze Hook) with Pull: the caught body is frozen (anchored), so it is dragged in
--                   ice and all, bowling into anyone in the way (Forms/IceDrag).
--   Mist            (Epic wave 3: Frostbite Bolt / Orb) a cold dark mist clings to the struck body (Shape cling) or
--                   stands where it struck / burst, biting harder the longer you stay in it (Forms/FrostbiteMist).
--   Split           (Epic wave 4: Prism Bolt) where it strikes, its light splits into a fan of beams that hit the
--                   next bodies along them (Forms/PrismSplit).
--   Conduct         (Epic wave 4: Chain Shock Bolt / Orb / Hook) Chain Shock's current chains on in the Form's own
--                   way: jumps that grow (Shape grow), a charged puddle (puddle), the caught body as a conductor
--                   (body) (Forms/Conduct).
--   Follow          (Epic wave 4: Storm Bolt) a small thundercloud tails the struck body and strikes the ground under
--                   it (Forms/StormFollow).
--   WindPull        (Epic wave 4: Storm Hook) with Pull: the caught body is swept up limp into the wind, whirled round
--                   Pull.StopAt studs in front of the caster and dropped there (Forms/WindCarry, W-046).
-- Walk-through walls on the way can bend it aside (Wind Wall) or put it out (Waterfall, Fire only): Fields.

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local Remotes = require(script.Parent.Parent.Remotes)
local HitService = require(script.Parent.Parent.HitService)
local DeflectService = require(script.Parent.Parent.DeflectService)
local StatusService = require(script.Parent.Parent.StatusService)
local RagdollService = require(script.Parent.Parent.RagdollService)
local Fields = require(script.Parent.Parent.Fields)
local CastPoint = require(Shared.Modules.CastPoint) -- (Rare Burst: each bolt leaves the hand where it is now)
local Cluster = require(script.Parent.Cluster) -- (Rare Cluster Bomb)
local Pin = require(script.Parent.Pin) -- (Rare Pin: a wall rises and the hook slams the victim into it)
local Reel = require(script.Parent.Reel) -- (Epic Frost Harpoon: reeled in steadily, stops in front of the caster)
local Linger = require(script.Parent.Linger) -- (Epic Steam Orb: a steam cloud stays where it bursts)
local Splatter = require(script.Parent.Splatter) -- (Epic Mud Hook: the catch splashes mud on those nearby)
local MoltenTrail = require(script.Parent.MoltenTrail) -- (Epic wave 1 Lava Hook: dragged through a streak of lava)
local WindCarry = require(script.Parent.WindCarry) -- (Epic wave 4 Storm Hook: option WindPull)

local Bolt = {}

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.zero
end

-- The directions of all projectiles of one cast (same maths on the client, SpellInput).
function Bolt.directions(spell, dir: Vector3): { Vector3 }
	local count = spell.Count or 1
	if count <= 1 then
		return { dir }
	end
	local list = {}
	for i = 1, count do
		local angle = math.rad((i - (count + 1) / 2) * (spell.Spread or 8))
		table.insert(list, CFrame.Angles(0, angle, 0):VectorToWorldSpace(dir))
	end
	return list
end

function Bolt.subSeq(spell, seq: number, i: number): number
	return if (spell.Count or 1) > 1 then seq * 10 + i else seq
end

-- Everyone near the blast with nothing solid in between is hit; the force fades toward the edge.
local function explode(ctx, point: Vector3, normal: Vector3)
	local spell = ctx.spell
	local radius = spell.Explode.Radius
	local center = point + normal * 0.5
	for _, victim in ipairs(Targets.all()) do
		if victim ~= ctx.caster then
			local vRoot = Targets.root(victim)
			local offset = vRoot.Position - center
			local dist = offset.Magnitude
			if dist <= radius + 1.5 then
				-- only walls and the ground shield you from the blast, not other bodies
				local params = RaycastParams.new()
				params.FilterType = Enum.RaycastFilterType.Exclude
				params.FilterDescendantsInstances = Targets.all()
				if not workspace:Raycast(center, offset, params) then
					local k = math.clamp(dist / radius, 0, 1)
					local dir = flat(offset)
					HitService.hit(ctx.caster, victim, ctx.spellId, {
						from = center,
						dir = if dir == Vector3.zero then flat(-normal) else dir,
						force = 1 + (spell.Explode.EdgeForce - 1) * k,
						point = vRoot.Position,
					})
				end
			end
		end
	end
end

local function fly(ctx, dir: Vector3, seq: number)
	local spell = ctx.spell
	local origin: Vector3 = ctx.origin
	if (spell.Carry or spell.Roll) and flat(dir) ~= Vector3.zero then
		dir = flat(dir) -- a tornado (or a rolling boulder) travels flat along the ground
	end

	Remotes.SpellFx:FireAllClients("BoltFire", {
		caster = ctx.caster,
		spell = ctx.spellId,
		origin = origin,
		dir = dir,
		seq = seq,
		big = ctx.big, -- (Epic Shadow Rapid Fire: the Burst's finishing bolt)
	})

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = if spell.Carry then Targets.all() else { ctx.caster }

	local pos = origin
	local crossed: { [BasePart]: boolean } = {}
	local carried: { [Model]: boolean } = {}
	local orbitAt: { [Model]: number } = {} -- where round the funnel each carried body is
	local nextCarry = 0
	local nextZap = 0
	local nextSuck = 0
	local suckedAt: { [Model]: number } = {}
	local zappedAt: { [Model]: number } = {}
	local traveled = 0
	local conn
	local function finish(point: Vector3, normal: Vector3, victim: Model?, outcome: string?)
		conn:Disconnect()
		Remotes.SpellFx:FireAllClients("BoltEnd", {
			caster = ctx.caster,
			seq = seq,
			spell = ctx.spellId,
			point = point,
			normal = normal,
			victim = victim,
			outcome = outcome,
		})
	end

	-- Wind Orb: everyone it touches is caught and carried along with it, then thrown out at the end
	local function carry(dt: number)
		nextCarry -= dt
		for _, victim in ipairs(Targets.all()) do
			local vRoot = victim ~= ctx.caster and Targets.root(victim)
			if vRoot and not carried[victim] then
				local off = vRoot.Position - pos
				if Vector3.new(off.X, 0, off.Z).Magnitude <= spell.Carry.Radius and math.abs(off.Y) <= 7 then
					carried[victim] = HitService.hit(
						ctx.caster,
						victim,
						ctx.spellId,
						{ from = pos, dir = dir, noKnock = true }
					) == "hit"
					if carried[victim] then
						-- W-040: caught limp, swept up and spun (it stays down kb.Ragdoll s after it lands)
						orbitAt[victim] = math.atan2(off.Z, off.X)
						RagdollService.knock(
							victim,
							Vector3.new(0, spell.Carry.Lift * 2, 0),
							spell.Knockback.Ragdoll,
							0,
							"Spin"
						)
					end
				end
			end
		end
		if nextCarry > 0 then
			return
		end
		nextCarry = 0.1
		local c = spell.Carry
		for victim, on in pairs(carried) do
			local vRoot = on and Targets.root(victim)
			if vRoot and victim:GetAttribute("Ragdolled") then
				-- whirled round the funnel: aim for a point circling it, a few studs up, and keep spinning
				orbitAt[victim] = (orbitAt[victim] or 0) + c.Spin * 0.1 * 0.35
				local a = orbitAt[victim]
				local goal = pos + Vector3.new(math.cos(a) * c.Orbit, c.Rise, math.sin(a) * c.Orbit)
				local v = dir * spell.Speed + (goal - vRoot.Position) * c.Pull
				RagdollService.steer(victim, v, Vector3.new(0, c.Spin, 0))
			elseif vRoot then -- (couldn't be knocked down: dragged along standing, as before)
				local toward = pos - vRoot.Position
				local v = dir * spell.Speed + Vector3.new(toward.X, 0, toward.Z) * c.Pull
				RagdollService.knock(victim, v + Vector3.new(0, c.Lift, 0), 0, 0.2, nil)
			end
		end
	end
	-- Ball Lightning: a bolt of lightning leaps from the orb to the nearest body in reach
	local function zap(dt: number)
		nextZap -= dt
		if nextZap > 0 then
			return
		end
		local z = spell.Zap
		local best, bestDist = nil, z.Reach
		for _, victim in ipairs(Targets.all()) do
			local vRoot = victim ~= ctx.caster and Targets.root(victim)
			if vRoot and os.clock() - (zappedAt[victim] or -math.huge) >= z.Again then
				local d = (vRoot.Position - pos).Magnitude
				if d <= bestDist then
					best, bestDist = victim, d
				end
			end
		end
		if not best then
			return
		end
		nextZap = z.Every
		zappedAt[best] = os.clock()
		Remotes.SpellFx:FireAllClients("OrbZap", {
			caster = ctx.caster,
			seq = seq,
			spell = ctx.spellId,
			from = pos,
			victim = best,
		})
		HitService.hit(ctx.caster, best, ctx.spellId, { from = pos, damage = z.Damage, knock = z.Knock })
	end
	local function release()
		local kb = spell.Knockback
		for victim, on in pairs(carried) do
			if on and Targets.root(victim) then
				local v, ragdoll, tumble = StatusService.shapeHit(
					spell.Effect,
					dir * kb.Push + Vector3.new(0, kb.Up, 0),
					kb.Ragdoll,
					kb.Tumble
				)
				RagdollService.knock(victim, v, ragdoll, kb.PushTime, tumble)
			end
		end
	end

	-- (Epic wave 3 Blizzard Orb) Suck: the storm drags standing bodies near it in toward it as it flies
	local function suck(dt: number)
		nextSuck -= dt
		if nextSuck > 0 then
			return
		end
		nextSuck = 0.15
		local s = spell.Suck
		for _, victim in ipairs(Targets.all()) do
			local vRoot = victim ~= ctx.caster and Targets.root(victim)
			if vRoot and Targets.isAlive(victim) and not RagdollService.isProtected(victim) then
				local off = pos - vRoot.Position
				local fo = Vector3.new(off.X, 0, off.Z)
				local d = fo.Magnitude
				if d <= s.Radius and d > 1.5 and math.abs(off.Y) <= 8 then
					local k = 1 - d / s.Radius -- stronger close in
					RagdollService.knock(victim, fo.Unit * s.Pull * (0.5 + 0.5 * k), 0, 0.2, nil)
					if os.clock() - (suckedAt[victim] or -math.huge) >= s.Every then
						suckedAt[victim] = os.clock()
						StatusService.apply(victim, spell.Effect, ctx.caster)
					end
				end
			end
		end
	end

	conn = RunService.Heartbeat:Connect(function(dt)
		local step = math.min(spell.Speed * dt, spell.Range - traveled)
		-- a walk-through wall on the way? (Wind Wall bends it aside, a Waterfall puts out fire)
		local field, at = Fields.cross(pos, pos + dir * step, ctx.caster, crossed)
		if field and at then
			crossed[field.part] = true
			if field.spell.Douse and ctx.spell.Element == "Fire" then
				release()
				finish(at, -dir, nil, "doused")
				return
			elseif field.spell.Bend then
				-- turn toward the wall's nearer end, so it is blown around the wall
				local side = field.part.CFrame:PointToObjectSpace(at).X
				local angle = math.rad(field.spell.Bend) * (if side >= 0 then -1 else 1)
				dir = CFrame.Angles(0, angle, 0):VectorToWorldSpace(dir)
				pos = at
				Remotes.SpellFx:FireAllClients("BoltBend", { caster = ctx.caster, seq = seq, pos = at, dir = dir })
				return
			end
		end
		if spell.Carry then
			carry(dt)
		end
		if spell.Zap then
			zap(dt)
		end
		if spell.Suck then
			suck(dt)
		end
		-- an enemy's deflect wave in the way? (W-032)
		local blocker, at = DeflectService.catch(ctx.caster, pos, pos + dir * step)
		if blocker and at then
			DeflectService.deflected(blocker, at, origin, ctx.spellId)
			finish(at, -dir, blocker, "blocked")
			return
		end
		local result = workspace:Spherecast(pos, ctx.hitRadius or spell.HitRadius, dir * step, params)
		if result then
			local victim = Targets.fromPart(result.Instance)
			local outcome
			if spell.Explode then
				-- a body touched with its deflect wave out still deflects the orb (W-032)
				if victim and HitService.isBlocked(victim, pos) then
					outcome = HitService.hit(ctx.caster, victim, ctx.spellId, { from = pos, dir = dir })
				else
					explode(ctx, result.Position, result.Normal)
					outcome = "explode"
				end
			elseif victim then
				local info = { from = pos, dir = dir, point = result.Position, damage = ctx.damage, knock = ctx.knock }
				if spell.Pull and ctx.root then
					-- pull toward the caster, just far enough to stop StopAt studs in front of them
					local back = ctx.root.Position - Targets.root(victim).Position
					local kb = spell.Knockback
					info.dir = back
					info.pull = true -- a pull, not a push (StatusService: Knockback doesn't make it overshoot)
					info.force =
						math.clamp((flat(back):Dot(back) - spell.Pull.StopAt) / (kb.Push * kb.PushTime), 0, 1.5) -- already close: no pull
					info.noKnock = spell.Reel ~= nil -- (Epic Frost Harpoon: Forms/Reel does the moving)
				end
				-- (Epic wave 4 Storm Hook) WindPull: the wind does the moving (below), if this body can be carried
				local windPull = spell.WindPull and spell.Pull and ctx.root and WindCarry.canCarry(victim)
				if windPull then
					info.noKnock = true
				end
				outcome = HitService.hit(ctx.caster, victim, ctx.spellId, info)
				if outcome == "hit" and windPull then -- swept up and whirled in front of the caster
					local look = flat(Targets.root(victim).Position - ctx.root.Position)
					look = if look == Vector3.zero then flat(ctx.root.CFrame.LookVector) else look
					WindCarry.carry(victim, ctx.root.Position + look * spell.Pull.StopAt, spell.WindPull, look)
				end
				if outcome == "hit" and spell.Follow then -- (Epic wave 4 Storm Bolt) a thundercloud tails the body
					task.spawn(require(script.Parent.StormFollow).start, ctx, victim)
				end
				if outcome == "hit" and spell.Trap then
					StatusService.trap(victim, spell.Trap)
				end
				if outcome == "hit" and spell.Pin then
					task.spawn(Pin.slam, ctx, victim) -- (Rare Pin)
				end
				if outcome == "hit" and spell.Reel and spell.Pull then
					task.spawn(Reel.drag, ctx, victim, seq) -- (Epic Frost Harpoon)
				end
				if outcome == "hit" and spell.Splatter then
					task.spawn(Splatter.burst, ctx, victim, result.Position) -- (Epic Mud Hook)
				end
				if outcome == "hit" and spell.Whiteout then -- (Epic wave 3 Blizzard Hook) its own small snowstorm
					task.spawn(require(script.Parent.Whiteout).wrap, ctx, victim)
				end
				if outcome == "hit" and spell.Molten and spell.Pull then
					task.spawn(MoltenTrail.drag, ctx, victim) -- (Epic wave 1 Lava Hook)
				end
				if outcome == "hit" and spell.IceDrag and spell.Pull then -- (Epic wave 3 Freeze Hook) the frozen
					task.spawn(require(script.Parent.IceDrag).drag, ctx, victim) -- body dragged in, ice and all
				end
				-- (Epic wave 4 Magnet Bolt / Hook, Forms/MagnetField.luau) Magnetise: the struck body becomes a magnet
				-- the others clash into; Wake (with Pull): the bodies near the catch are dragged along after it
				if outcome == "hit" and spell.Magnetise then
					task.spawn(require(script.Parent.MagnetField).magnetise, ctx, victim)
				end
				if outcome == "hit" and spell.Wake and spell.Pull then
					task.spawn(require(script.Parent.MagnetField).wake, ctx, victim)
				end
			end
			release()
			finish(result.Position, result.Normal, victim, outcome)
			if spell.Cluster and outcome == "explode" then
				Cluster.burst(ctx, result.Position, result.Normal) -- (Rare Cluster Bomb)
			end
			if
				spell.Linger
				and (outcome == "explode" or (not spell.Explode and (outcome == nil or outcome == "hit")))
			then
				task.spawn(Linger.start, ctx, result.Position) -- (Epic Steam Orb; Epic wave 1 Lava Bolt: no Explode)
			end
			if spell.AfterBurst and outcome ~= "blocked" then -- (Epic Eclipse Bolt) dark, then a burst of light
				task.spawn(require(script.Parent.AfterBurst).run, ctx, result.Position, result.Normal, victim)
			end
			if spell.Crystals and outcome ~= "blocked" then -- (Epic wave 2 Crystal Shock) shock crystals stay
				task.spawn(
					require(script.Parent.ShockCrystals).fromBolt,
					ctx,
					result.Position,
					result.Normal,
					victim,
					outcome
				)
			end
			if spell.Mist then -- (Epic wave 3 Frostbite) a cold mist that bites harder the longer you stay
				task.spawn(
					require(script.Parent.FrostbiteMist).fromBolt,
					ctx,
					result.Position,
					result.Normal,
					victim,
					outcome
				)
			end
			if spell.Conduct and outcome ~= "blocked" then -- (Epic wave 4 Chain Shock) the current chains on its own way
				task.spawn(
					require(script.Parent.Conduct).fromBolt,
					ctx,
					result.Position,
					result.Normal,
					victim,
					outcome
				)
			end
			if spell.Split and outcome ~= "blocked" then -- (Epic wave 4 Prism Bolt) its light splits into a fan
				task.spawn(require(script.Parent.PrismSplit).fromBolt, ctx, result.Position, result.Normal, dir, victim)
			end
			return
		end
		pos += dir * step
		traveled += step
		if traveled >= spell.Range - 1e-3 then
			if spell.Explode then
				explode(ctx, pos, -dir)
				finish(pos, -dir, nil, "explode")
				if spell.Cluster then
					Cluster.burst(ctx, pos, Vector3.yAxis) -- (Rare Cluster Bomb)
				end
				if spell.Linger then
					task.spawn(Linger.start, ctx, pos) -- (Epic Steam Orb)
				end
				if spell.Crystals then -- (Epic wave 2 Crystal Shock Orb) shards thrown out round the blast
					task.spawn(require(script.Parent.ShockCrystals).fromBolt, ctx, pos, -dir, nil, "explode")
				end
				if spell.Mist then -- (Epic wave 3 Frostbite Orb) the mist stands where it burst
					task.spawn(require(script.Parent.FrostbiteMist).fromBolt, ctx, pos, -dir, nil, "explode")
				end
				if spell.Conduct then -- (Epic wave 4 Chain Shock Orb) the charged puddle where it burst
					task.spawn(require(script.Parent.Conduct).fromBolt, ctx, pos, -dir, nil, "explode")
				end
			else
				release()
				finish(pos, -dir, nil, nil)
			end
		end
	end)
end

function Bolt.cast(ctx)
	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	local origin: Vector3 = ctx.origin
	local dir = ctx.aim - origin
	if dir.Magnitude < 1 then
		dir = ctx.root.CFrame.LookVector
	end
	local burst = ctx.spell.Burst
	if burst then -- (Rare Rapid Fire) a quick stream of small bolts from the hand, stops if knocked down
		local rng = Random.new()
		for i = 1, burst.Count do
			if i > 1 then
				task.wait(burst.Gap + (if burst.Finisher and i == burst.Count then burst.Finisher.Pause or 0 else 0))
				if not ctx.root.Parent or not Targets.isAlive(ctx.caster) or ctx.caster:GetAttribute("Ragdolled") then
					return
				end
			end
			local shot = table.clone(ctx)
			shot.origin = if i == 1 then origin else CastPoint.origin(ctx.root, ctx.aim, ctx.spellId)
			local d = ctx.aim - shot.origin
			d = if d.Magnitude < 1 then ctx.root.CFrame.LookVector else d.Unit
			local fin = burst.Finisher
			if fin and i == burst.Count and burst.Count > 1 then -- (Epic Shadow Rapid Fire) the big last bolt, aimed true
				shot.big, shot.damage, shot.knock, shot.hitRadius = true, fin.Damage, fin.Knock, fin.HitRadius
			elseif i > 1 then
				local s = math.rad(burst.Spread)
				-- scatter round the aim line itself (yaw and a little pitch in the bolt's own frame)
				local frame = CFrame.lookAt(Vector3.zero, d)
				d = (frame * CFrame.Angles(rng:NextNumber(-s, s) * 0.5, rng:NextNumber(-s, s), 0)).LookVector
			end
			fly(shot, d, if i == 1 then ctx.seq else ctx.seq * 100 + i)
		end
		return
	end
	for i, d in ipairs(Bolt.directions(ctx.spell, dir.Unit)) do
		fly(ctx, d, Bolt.subSeq(ctx.spell, ctx.seq, i))
	end
end

return Bolt
