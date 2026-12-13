-- Receives "cast this spell" from players, checks it is allowed, and runs the spell's Form.
-- Checks: the spell exists and the player owns it, the caster is alive, standing (not
-- ragdolled), not busy with another cast, and the spell has cooled down.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Targets = require(Shared.Modules.Targets)
local CastPoint = require(Shared.Modules.CastPoint)
local Remotes = require(script.Parent.Remotes)
local DeflectService = require(script.Parent.DeflectService)
local PlayerSpells = require(script.Parent.PlayerSpells)
local CastCharge = require(script.Parent.CastCharge)

local Forms = {
	Bolt = require(script.Parent.Forms.Bolt),
	Push = require(script.Parent.Forms.Push),
	Slam = require(script.Parent.Forms.Slam),
	Stream = require(script.Parent.Forms.Stream),
	Pillar = require(script.Parent.Forms.Pillar),
	Wall = require(script.Parent.Forms.Wall),
	Zap = require(script.Parent.Forms.Zap),
	Punch = require(script.Parent.Forms.Punch), -- W-054: Strike alone, left click
	Beam = require(script.Parent.Forms.Beam),
	Dash = require(script.Parent.Forms.Dash),
	Cloud = require(script.Parent.Forms.Cloud),
	Flash = require(script.Parent.Forms.Flash),
	Rain = require(script.Parent.Forms.Rain),
	-- Rare Techniques with their own server shape (Laser Gate is a Wall, Lance a Dash)
	SkyBeam = require(script.Parent.Forms.SkyBeam),
	TractorBeam = require(script.Parent.Forms.TractorBeam),
	Dome = require(script.Parent.Forms.Dome),
	GiantDrop = require(script.Parent.Forms.GiantDrop),
	Vortex = require(script.Parent.Forms.Vortex),
	-- Rare: Lightning + Wind reactions (Storm, Magnet, Chain Shock, Black Thunder, Laser, Sandstorm/Hurricane,
	-- Smoke, Aurora)
	Storm = require(script.Parent.Forms.Storm),
	Magnet = require(script.Parent.Forms.Magnet),
	Chain = require(script.Parent.Forms.Chain),
	Mark = require(script.Parent.Forms.Mark),
	Laser = require(script.Parent.Forms.Laser),
	Swirl = require(script.Parent.Forms.Swirl),
	Screen = require(script.Parent.Forms.Screen),
	Aura = require(script.Parent.Forms.Aura),
	Pool = require(script.Parent.Forms.Pool), -- Rare: Lava's pool (Fire Reactions)
	-- Rare: Techniques 8-14 (Ram uses Dash + EndSlam)
	Fissure = require(script.Parent.Forms.Fissure),
	BounceBomb = require(script.Parent.Forms.BounceBomb),
	Fortress = require(script.Parent.Forms.Fortress),
	LeapSlam = require(script.Parent.Forms.LeapSlam),
	Crush = require(script.Parent.Forms.Crush),
	LaserOrb = require(script.Parent.Forms.LaserOrb),
	-- Rare: Techniques 1-7 (Rapid Fire / Cluster Bomb / Harpoon use Bolt, Comet uses Dash + Comet)
	Lob = require(script.Parent.Forms.Lob), -- Mortar, Volley
	Turret = require(script.Parent.Forms.Turret),
	-- Rare: Techniques 22-28 (Rolling Orb and Bomber Run use Dash, Pin uses Bolt, Bulldozer uses Wall)
	Grapple = require(script.Parent.Forms.Grapple),
	SkyLift = require(script.Parent.Forms.SkyLift),
	Cage = require(script.Parent.Forms.Cage),
	-- Rare: Frost reactions (Crystal Shock / Blizzard / Frostbite = IceField, Prism; Glacier uses Pillar, Freeze Zap)
	IceField = require(script.Parent.Forms.IceField),
	Prism = require(script.Parent.Forms.Prism),
	-- Legendaries (W-063): each has its own form
	SeraphVerdict = require(script.Parent.Forms.SeraphVerdict),
	ReaperHarvest = require(script.Parent.Forms.ReaperHarvest),
	-- Legendary batch 1 (W-069)
	HeavensLance = require(script.Parent.Forms.HeavensLance),
	CleaverRuin = require(script.Parent.Forms.CleaverRuin),
	ThroneHammer = require(script.Parent.Forms.ThroneHammer),
	InfernalFrenzy = require(script.Parent.Forms.InfernalFrenzy),
	ChainsAbyss = require(script.Parent.Forms.ChainsAbyss),
	Dawnbreaker = require(script.Parent.Forms.Dawnbreaker),
	BrimstoneTrident = require(script.Parent.Forms.BrimstoneTrident),
	ChoirBlades = require(script.Parent.Forms.ChoirBlades),
	-- Legendary batch 3 (W-071)
	HaloJudgement = require(script.Parent.Forms.HaloJudgement),
	HellfireLash = require(script.Parent.Forms.HellfireLash),
	MercyRadiance = require(script.Parent.Forms.MercyRadiance),
	PactEmbers = require(script.Parent.Forms.PactEmbers),
	-- Legendary batch 4 (W-072)
	AegisSanctum = require(script.Parent.Forms.AegisSanctum),
	WarlordFlail = require(script.Parent.Forms.WarlordFlail),
}

local SpellService = {}

local spells = Config.Spells
local state: { [any]: { ready: { [string]: number }, busyUntil: number } } = {} -- by player, or by dummy model

local function now()
	return workspace:GetServerTimeNow()
end

-- A player may cast a spell they know and have equipped (or Block), see PlayerSpells.
function SpellService.owns(player: Player, spellId: string): boolean
	return PlayerSpells.canCast(player, spellId)
end

-- Seconds the caster can't start another spell.
local function busyTime(spell): number
	if spell.Busy then -- a spell that keeps the caster busy after its charge (Leap Slam's leap, Crush's pull, Sky Beam)
		return (spell.WindUp or 0) + spell.Busy
	end
	if spell.Form == "Slam" then
		return spell.WindUp
	elseif spell.Form == "Stream" then
		return spell.WindUp + spell.StreamTime
	elseif spell.Form == "Beam" then
		return spell.WindUp + spell.BeamTime
	elseif spell.Form == "Dash" then
		return spell.WindUp + spell.DashTime
	end
	return spell.WindUp or 0.1
end
SpellService.busyTime = busyTime

-- Where the spell leaves from: its Source on the body (the right palm, both hands, the fist..., W-042) with the
-- body turned toward the aim (the caster's computer turns the body the same way). See shared/Modules/CastPoint.
function SpellService.castOrigin(root: BasePart, aim: Vector3, spellId: string?): Vector3
	return CastPoint.origin(root, aim, spellId)
end

-- Also used by training dummies (player = nil).
function SpellService.cast(player: Player?, char: Model, spellId: string, aim: Vector3, seq: number): boolean
	local spell = spells.List[spellId]
	if not spell or not Targets.isAlive(char) or char:GetAttribute("Ragdolled") then
		return false
	end
	local key = player or char
	local s = state[key]
	if not s then
		s = { ready = {}, busyUntil = 0 }
		state[key] = s
	end
	local t = now()
	if t < s.busyUntil or t < (s.ready[spellId] or 0) - 0.1 then -- 0.1 s grace for lag
		return false
	end
	s.busyUntil = t + busyTime(spell)
	if spell.Category == "Ultimate" then
		-- Legendary / Mythic (W-059, W-064): uses up the meter, and the caster can't be touched while casting
		if player then
			PlayerSpells.setMeter(player, 0)
		end
		local castId = (char:GetAttribute("UltimateCastId") or 0) + 1
		char:SetAttribute("UltimateCastId", castId)
		char:SetAttribute("UltimateCasting", true)
		task.delay(spell.ImmuneTime or Config.Ultimate.DefaultImmuneTime, function()
			if char:GetAttribute("UltimateCastId") == castId then
				char:SetAttribute("UltimateCasting", nil)
			end
		end)
	end
	local stands = spell.Duration or 0
	if spell.Form == "Wall" and spell.Advance then -- a sliding wall falls when it stops (Forms/Wall.luau)
		stands = math.min(stands, spell.Advance.Time)
	end
	s.ready[spellId] = t + spell.Cooldown + stands

	local root = Targets.root(char)
	local ctx = {
		player = player,
		caster = char,
		root = root,
		spellId = spellId,
		spell = spell,
		aim = aim,
		seq = seq,
		origin = SpellService.castOrigin(root, aim, spellId),
	}
	-- players hop on their own computer; dummies (showcase, lab) hop here
	if not player and spell.Form == "Slam" and root then
		local v = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = Vector3.new(v.X * 0.3, spell.HopSpeed, v.Z * 0.3)
	end
	if spell.Form == "Deflect" then
		DeflectService.cast(char, root, aim - root.Position, spellId, seq)
	else
		CastCharge.begin(ctx) -- the charge at the spell's Source; a hit during it cancels the cast (W-037)
		task.spawn(Forms[spell.Form].cast, ctx)
	end
	return true
end

-- Forget a caster's cooldowns (the Spell Showcase wizard casts whenever asked).
function SpellService.resetCooldowns(key: Player | Model)
	state[key] = nil
end

-- A cast was cancelled by a hit during its charge (W-037): the caster is free to act, and the spell is ready
-- again after Charge.InterruptCooldown instead of its full cooldown.
local function onCancel(char: Model, spellId: string)
	local key = Players:GetPlayerFromCharacter(char) or char
	local s = state[key]
	if not s then
		return
	end
	local t = now()
	s.busyUntil = t
	s.ready[spellId] = t + spells.Charge.InterruptCooldown
end

function SpellService.start()
	CastCharge.onCancel = onCancel
	Remotes.CastSpell.OnServerEvent:Connect(function(player, spellId, aim, seq)
		if typeof(spellId) ~= "string" or typeof(aim) ~= "Vector3" or typeof(seq) ~= "number" then
			return
		end
		if aim ~= aim or aim.Magnitude > 1e6 then -- NaN or absurd
			return
		end
		if not SpellService.owns(player, spellId) then
			return
		end
		local char = player.Character
		if char then
			SpellService.cast(player, char, spellId, aim, seq)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		state[player] = nil
	end)
end

return SpellService
