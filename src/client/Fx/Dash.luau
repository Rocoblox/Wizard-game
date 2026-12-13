-- Arcane Dash look (Dash alone): the ground cracks where the caster kicks off with a ring and a burst of dust,
-- then they streak forward leaving glowing after-images of their body, a light trail and speed lines, and a
-- puff of dust and energy where they stop.

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Mesh = require(script.Parent.Mesh)
local Ground = require(script.Parent.Ground)

local Dash = {}

-- Spells with their own dash look (W-038): each module may have cast(data), and for the twists trail(data)
-- (DashTrail: Blaze Dash's fire line, Ice Slide's ice), burrowDown(data) / burrowUp(data) (Burrow).
-- Missing entries or functions fall back to the Arcane look (or nothing, for the twists).
local OWN_NAMES = {
	"ArcaneDash",
	"BlazeDash",
	"IceSlide",
	"GaleDash",
	"WaveRide",
	"Burrow",
	"LightningDash",
	"Blink",
	"ShadowStep",
	"Ram", -- Rare Technique (Slam + Dash): the shield charge; its end slam comes by SpellStep (Fx/Ram.slam)
	"RollingOrb", -- Rare Technique (Orb + Dash): rolling inside a lattice orb
	"BomberRun", -- Rare Technique (Rain + Dash): the run; its bolts come by SpellStep (Fx/BomberRun.drop)
	"Comet", -- Rare Technique (Bolt + Dash): the flight as a comet; its blast comes by SpellStep (Fx/Comet.blast)
	"Lance", -- Rare Technique (Beam + Dash): the dash with a beam held ahead
	"FireLance", -- Epic pilot (Beam + Dash + Fire): a lance of fire held ahead; its burning path (trail)
	"SandstormDash", -- Epic pilot (Sandstorm + Dash): riding a sand devil; its sand trail comes by DashTrail
	"SteamDash", -- Epic wave 1, Steam: shot forward on a jet of steam; its steam trail comes by DashTrail
	"LavaDash", -- Epic wave 1, Lava: a surge of molten rock; its river of lava comes by DashTrail
	"PlasmaDash", -- Epic wave 1 (Plasma + Dash): a streak of plasma; its blast at the end by SpellStep
	"FirestormDash", -- Epic wave 1, Firestorm: riding a column of fire wind; its burning strip comes by DashTrail
	"DarkFlameDash", -- Epic wave 2, Dark Flame: a streak of black fire; its burning line comes by DashTrail
	"SolarFlareDash", -- Epic wave 2, Solar Flare: a streak of sunfire; its flare at the end by SpellStep
	"CrystalShockDash", -- Epic wave 2, Crystal Shock: a streak of cold current; its crystals along the path by SpellStep
	"GeyserDash", -- Epic wave 2, Geyser: riding a jet of water; its ring of geysers at the end by SpellStep
	"GlacierDash", -- Epic wave 3, Glacier: skating on ice; its row of spikes along the path by SpellStep
	"BlizzardDash", -- Epic wave 3, Blizzard: blown forward in a gust of snow; its snow lane comes by DashTrail
	"FreezeDash", -- Epic wave 3, Freeze: skimming on a rush of freezing water; its frozen streak comes by DashTrail
	"FrostbiteDash", -- Epic wave 3, Frostbite: a cold shadow wrapped in dark mist; its strip of mist comes by SpellStep
}
local Own = {}
for _, name in ipairs(OWN_NAMES) do
	local m = script.Parent:FindFirstChild(name)
	if m then
		Own[name] = require(m) :: any
	end
end

local function own(spellId: string, fn: string)
	local m = Own[spellId]
	if not m then -- an Epic module with OwnSteps (EPIC_BUILD_GUIDE)
		local s = script.Parent:FindFirstChild(spellId)
		local mod = s and s:IsA("ModuleScript") and (require(s) :: any)
		m = if type(mod) == "table" and mod.OwnSteps then mod else nil
	end
	return m and m[fn]
end

-- A glowing copy of the body where it is right now, fading away.
local function afterImage(char: Model, el)
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Transparency < 0.9 and p.Size.Magnitude < 8 then
			local ghost = Common.part({
				Size = p.Size,
				CFrame = p.CFrame,
				Color = el.Secondary,
				Material = Enum.Material.ForceField,
			})
			Common.tween(ghost, 0.3, { Transparency = 1, Size = p.Size * 0.9 })
			Common.cleanup(ghost, 0.35)
		end
	end
end

function Dash.trail(data)
	local f = own(data.spell, "trail")
	if f then
		f(data)
	end
end

function Dash.burrowDown(data)
	local f = own(data.spell, "burrowDown")
	if f then
		f(data)
	end
end

function Dash.burrowUp(data)
	local f = own(data.spell, "burrowUp")
	if f then
		f(data)
	end
end

function Dash.cast(data)
	local ownCast = own(data.spell, "cast")
	if ownCast then
		ownCast(data)
		return
	end
	local el, spell = Common.element(data.spell)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local dir: Vector3 = data.dir

	-- the kick-off: a cracked, scorched spot, a flat ring, dust thrown back
	local look = Ground.find(root.Position, Vector3.yAxis, 6)
	local feet = if look then look.position else root.Position - Vector3.new(0, 3, 0)
	if look then
		Ground.crack(look.position, look.normal, 5, { glow = el.Primary, glowCore = el.Core, glowTime = 0.6 })
	end
	local _, flatAtt = Common.anchor(CFrame.lookAt(feet + Vector3.new(0, 0.2, 0), feet + Vector3.new(0, 2, 0)), 2)
	Common.sharpRing(flatAtt, el.Secondary, el.Dark, 1, 9, 0.3)
	Common.starFlash(flatAtt, el.Core, 5, 0.1)
	local _, backAtt =
		Common.anchor(CFrame.lookAt(feet + Vector3.new(0, 0.6, 0), feet + Vector3.new(0, 0.6, 0) - dir), 2)
	Common.flipSmoke(backAtt, 6, if look then look.color:Lerp(Color3.fromRGB(150, 145, 140), 0.5) else el.Dark, {
		Size = Common.nseq({ { 0, 1.5 }, { 1, 5 } }),
		Speed = NumberRange.new(10, 18),
		SpreadAngle = Vector2.new(35, 15),
		EmissionDirection = Enum.NormalId.Front,
		Transparency = Common.nseq({ { 0, 0.3 }, { 1, 0.85 } }),
	})

	-- 3D kick-off: a thin shockwave on the ground, an upright air front, a cone of air rings left behind,
	-- and air crescents cut by the body
	Mesh.energy("ThinRing", {
		cf = Mesh.up(feet + Vector3.new(0, 0.1, 0), Vector3.yAxis),
		scale = Vector3.new(0.8, 2, 0.8),
		grow = Vector3.new(5, 1, 5),
		time = 0.3,
		hold = 0.05,
	}, el)
	Mesh.play("ShockFront", {
		cf = Mesh.up(feet, Vector3.yAxis),
		scale = Vector3.new(0.8, 4, 0.8),
		grow = Vector3.new(4, 0.5, 4),
		time = 0.25,
		hold = 0,
		color = el.Secondary,
		alpha = { 0.35, 1 },
	})
	for i = 0, 2 do
		task.delay(i * 0.06, function()
			if not root.Parent then
				return
			end
			Mesh.play("ThinRing", { -- sonic-boom rings the body leaves behind as it accelerates
				cf = Mesh.up(root.Position, dir),
				scale = Vector3.new(1.2, 3, 1.2),
				grow = Vector3.new(2.2, 1, 2.2),
				time = 0.3,
				hold = 0,
				color = el.Secondary,
				alpha = { 0.25 + i * 0.15, 1 },
			})
			Mesh.play("WindArc", {
				cf = CFrame.lookAt(root.Position, root.Position + dir)
					* CFrame.Angles(0, 0, (math.random() - 0.5) * 1.2),
				scale = Vector3.new(1.4, 1.6, 1.2),
				grow = Vector3.new(1.8, 1, 1.4),
				vel = dir * 30,
				drag = 4,
				time = 0.3,
				hold = 0.1,
				color = el.Core,
				alpha = { 0.35, 1 },
			})
		end)
	end

	-- the streak: trail and speed lines on the body, after-images along the way
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 1.2, 0)
	a0.Parent = root
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -1.6, 0)
	a1.Parent = root
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.25
	trail.LightEmission = 1
	trail.Color = Common.seq(el.Core, el.Secondary, el.Primary)
	trail.Transparency = Common.nseq({ { 0, 0.2 }, { 1, 1 } })
	trail.Parent = root
	local center = Instance.new("Attachment")
	center.Parent = root
	local lines = Common.emitter(center, { -- speed lines streaming back
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.9 }, { 1, 2.9 } }),
		Rate = 120,
		Color = Common.seq(el.Core, el.Secondary),
		Size = Common.nseq({ { 0, 0.25 }, { 1, 0.05 } }),
		Speed = NumberRange.new(10, 20),
		Lifetime = NumberRange.new(0.12, 0.2),
		SpreadAngle = Vector2.new(25, 25),
		EmissionDirection = Enum.NormalId.Back,
		Shape = Enum.ParticleEmitterShape.Box,
	})
	local specks = Common.emitter(center, {
		Texture = Common.Tex.Specs,
		Rate = 60,
		Color = Common.seq(el.Core, el.Secondary),
		Size = Common.nseq({ { 0, 0.22 }, { 1, 0 } }),
		Speed = NumberRange.new(2, 6),
		Lifetime = NumberRange.new(0.2, 0.4),
		SpreadAngle = Vector2.new(180, 180),
	})
	local light = Common.light(root, el.Light, 12, 2.5)
	Common.sound("DashCast", root, el)

	local t0 = os.clock()
	local nextGhost = 0
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		local t = os.clock() - t0
		nextGhost -= dt
		if nextGhost <= 0 and t < spell.DashTime then
			nextGhost = 0.045
			afterImage(char, el)
		end
		if t >= spell.DashTime then
			conn:Disconnect()
			lines.Enabled = false
			specks.Enabled = false
			Common.tween(light, 0.2, { Brightness = 0 })
			trail.Enabled = false
			task.delay(0.4, function()
				for _, o in ipairs({ a0, a1, trail, center, light }) do
					o:Destroy()
				end
			end)
			-- the stop: dust and a burst of energy
			if root.Parent then
				local stopLook = Ground.find(root.Position, Vector3.yAxis, 6)
				local p = if stopLook then stopLook.position else root.Position - Vector3.new(0, 3, 0)
				local _, att =
					Common.anchor(CFrame.lookAt(p + Vector3.new(0, 0.5, 0), p + Vector3.new(0, 0.5, 0) + dir), 2)
				Common.flipSmoke(
					att,
					5,
					if stopLook then stopLook.color:Lerp(Color3.fromRGB(150, 145, 140), 0.5) else el.Dark,
					{
						Size = Common.nseq({ { 0, 1.5 }, { 1, 4.5 } }),
						Speed = NumberRange.new(6, 12),
						SpreadAngle = Vector2.new(50, 20),
						EmissionDirection = Enum.NormalId.Front,
						Transparency = Common.nseq({ { 0, 0.35 }, { 1, 0.9 } }),
					}
				)
				Common.specks(att, 14, el.Core, el.Dark, { Speed = NumberRange.new(8, 18) })
			end
		end
	end)
end

return Dash
