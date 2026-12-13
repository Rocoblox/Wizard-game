-- Bolt option "IceDrag" (Epic wave 3: Freeze Hook = Frost + Hook + Water, "grabs a target and pulls them to you,
-- made of Freeze. Effect: Freeze"). Not a Form of its own: Forms/Bolt.luau hands a hook with IceDrag here after a
-- real hit (with Pull).
--
-- Why it is needed: Freeze anchors the caught body where it stands (StatusService, W-040), so the hook's normal pull
-- (a shove) can't move it. Instead the whole frozen body, crystals and all, is DRAGGED across the floor to the
-- caster on the rope (its anchored root is moved by the server, like a Bubble), stopping Pull.StopAt studs in front
-- of him (never on him, W-046). The drag ends before the freeze does, so StatusService frees the body as usual.
-- A body that wasn't frozen (immune, knocked down) was already pulled by the hook's normal shove: nothing to do.
--
-- New behaviour (PROPOSAL): the sliding frozen body bowls into anyone in its way: each other body (never the caster)
-- within IceDrag.Bump studs of it is hit once (IceDrag.Damage, a small shove aside, and the spell's Freeze through
-- HitService). Every screen draws it from the hook's rope (Fx/FreezeHook.luau) and SpellStep "bump".
-- Config: IceDrag = { Speed, Bump, Damage, Push } (studs/s, studs, damage, shove). All PLACEHOLDER.

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local Remotes = require(script.Parent.Parent.Remotes)
local HitService = require(script.Parent.Parent.HitService)

local IceDrag = {}

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

function IceDrag.drag(ctx, victim: Model)
	local d = ctx.spell.IceDrag
	local stopAt: number = ctx.spell.Pull.StopAt
	local caster: Model = ctx.caster
	local vRoot = Targets.root(victim)
	local frozenUntil = victim:GetAttribute("FrozenUntil") or 0
	local now = workspace:GetServerTimeNow()
	if not vRoot or not vRoot.Anchored or frozenUntil <= now then
		return -- not frozen: the hook's normal pull already moved it
	end
	local ends = frozenUntil - 0.15 -- let go a moment before the freeze ends (StatusService then unanchors)
	local sight = RaycastParams.new()
	sight.FilterType = Enum.RaycastFilterType.Exclude
	sight.FilterDescendantsInstances = Targets.all()
	local bumped: { [Model]: boolean } = { [victim] = true }
	local last = os.clock()
	while true do
		local dt = os.clock() - last
		last = os.clock()
		local cRoot = Targets.root(caster)
		if
			not cRoot
			or not vRoot.Parent
			or not Targets.isAlive(caster)
			or not Targets.isAlive(victim)
			or victim:GetAttribute("FrozenUntil") ~= frozenUntil -- a new freeze (or it ended): stop here
			or workspace:GetServerTimeNow() >= ends
		then
			break
		end
		local to = flat(cRoot.Position - vRoot.Position)
		local gap = to.Magnitude - stopAt
		if gap <= 0.3 then
			break
		end
		local stepLen = math.min(d.Speed * dt, gap)
		local move = to.Unit * stepLen
		-- a wall in the way stops the block (it never goes through)
		if workspace:Raycast(vRoot.Position, to.Unit * (stepLen + 1.8), sight) then
			break
		end
		vRoot.CFrame = vRoot.CFrame + move
		-- the sliding block bowls into anyone in its path
		for _, other in ipairs(Targets.all()) do
			local oRoot = other ~= caster and not bumped[other] and Targets.root(other)
			if oRoot and (oRoot.Position - vRoot.Position).Magnitude <= d.Bump then
				bumped[other] = true
				local side = flat(oRoot.Position - vRoot.Position)
				local outcome = HitService.hit(caster, other, ctx.spellId, {
					from = vRoot.Position,
					dir = if side.Magnitude > 0.2 then side else to,
					point = oRoot.Position,
					damage = d.Damage,
					knock = { Push = d.Push, Up = 4, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
				})
				Remotes.SpellFx:FireAllClients("SpellStep", {
					spell = ctx.spellId,
					fx = ctx.spellId,
					step = "bump",
					caster = caster,
					point = oRoot.Position,
					victim = other,
					outcome = outcome,
				})
			end
		end
		RunService.Heartbeat:Wait()
	end
end

return IceDrag
