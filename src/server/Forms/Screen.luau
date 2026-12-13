-- Form "Screen" (Smoke = Wind + Shadow, a Rare Reaction cast alone; Wizard Combo Spells §4 row 21):
-- "A smoke screen; you're hidden inside it". Effect: Blind.
--
-- In plain words: after the charge, the caster slams a burst of smoke down at their own feet. A wall of thick
-- dark smoke rolls out round that spot (Radius, Height) and stands for Duration seconds:
--   * while the CASTER stands inside it they are hidden: "SmokeHiddenUntil" (a server time) on the caster tells
--     every screen to fade them out (client Fx/Smoke.luau). Hidden only: they can still be hit.
--   * anyone else inside it is Blinded, again every BlindEvery seconds while they stay in (their screen goes dark,
--     Shadow's Blind, client/ShadowVision.luau).
-- No damage, no push: it hides and blinds. Every screen draws it (SpellFx "SpellStep").

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local Remotes = require(script.Parent.Parent.Remotes)
local StatusService = require(script.Parent.Parent.StatusService)

local Screen = {}

local function inside(point: Vector3, radius: number, height: number, pos: Vector3): boolean
	local o = pos - point
	return Vector3.new(o.X, 0, o.Z).Magnitude <= radius and o.Y > -3 and o.Y < height
end

function Screen.cast(ctx)
	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	local spell = ctx.spell
	local root = ctx.root :: BasePart
	-- the smoke stands where the caster was (on the floor under them)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = Targets.all()
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -12, 0), params)
	local point = if hit then hit.Position else root.Position - Vector3.new(0, 3, 0)
	Remotes.SpellFx:FireAllClients("SpellStep", {
		spell = ctx.spellId,
		fx = ctx.spellId,
		step = "burst",
		caster = ctx.caster,
		point = point,
		radius = spell.Radius,
		height = spell.Height,
		duration = spell.Duration,
	})
	local t0 = os.clock()
	local blindAt: { [Model]: number } = {}
	while os.clock() - t0 < spell.Duration do
		local stamp = workspace:GetServerTimeNow() + 0.35
		for _, char in ipairs(Targets.all()) do
			local r = Targets.root(char)
			if r and Targets.isAlive(char) and inside(point, spell.Radius, spell.Height, r.Position) then
				if char == ctx.caster then
					char:SetAttribute("SmokeHiddenUntil", stamp)
				elseif os.clock() >= (blindAt[char] or 0) then
					blindAt[char] = os.clock() + spell.BlindEvery
					StatusService.apply(char, "Blind", ctx.caster)
				end
			end
		end
		task.wait(0.15)
	end
	Remotes.SpellFx:FireAllClients(
		"SpellStep",
		{ spell = ctx.spellId, fx = ctx.spellId, step = "fade", caster = ctx.caster }
	)
end

return Screen
