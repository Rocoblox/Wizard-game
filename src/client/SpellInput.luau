-- Casting from the keyboard, gamepad or the on-screen buttons (Q-W01, placeholder W-025).
--   1 / 2 / 3 / 4 cast the ability in that slot toward the mouse; F raises the Block; left click punches (W-054).
--   G casts the Legendary / Mythic in the Ultimate slot once its meter is full (W-059, Config.Ultimate).
--   On phones, spells go where the middle of the screen points.
-- The cast is drawn straight away on this computer, then the server checks it and tells
-- everyone else.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local CastPoint = require(Shared.Modules.CastPoint)
local Fx = require(script.Parent.Fx)
local Common = require(script.Parent.Fx.Common)

local SpellInput = {}

local player = Players.LocalPlayer
local spells = Config.Spells
local controls = Config.Controls

local seq = 0
local readyAt: { [string]: number } = {}
local busyUntil = 0
local castRemote: RemoteEvent

-- slot -> spell id. Filled from the server (PlayerSpells) and changed in the Spellbook.
SpellInput.Loadout = {
	Defence = "Block",
	Basic = "Punch",
} :: { [any]: string }

SpellInput.OnCast = Instance.new("BindableEvent") -- (spellId, totalCooldown) for the hotbar
SpellInput.LoadoutChanged = Instance.new("BindableEvent") -- the hotbar rebuilds

-- Take the loadout from the server's data (slots arrive as "1".."4").
function SpellInput.setLoadout(fromServer: { [string]: string })
	local new = { Defence = "Block", Basic = "Punch" } :: { [any]: string }
	for slot = 1, Config.Shop.AttackSlots do
		local id = fromServer[tostring(slot)]
		if id and spells.List[id] then
			new[slot] = id
		end
	end
	local ult = fromServer.Ultimate
	if ult and spells.List[ult] then
		new.Ultimate = ult -- the G slot (W-059)
	end
	SpellInput.Loadout = new
	SpellInput.LoadoutChanged:Fire()
end

local function busyTime(spell): number
	if spell.Busy then -- busy after the charge too (Leap Slam's leap, Crush's pull; same as server SpellService)
		return (spell.WindUp or 0) + spell.Busy
	end
	if spell.Form == "Stream" then
		return spell.WindUp + spell.StreamTime
	elseif spell.Form == "Beam" then
		return spell.WindUp + spell.BeamTime
	elseif spell.Form == "Dash" then
		return spell.WindUp + spell.DashTime
	end
	return spell.WindUp or 0.12
end

local function aimPoint(useCenter: boolean): Vector3
	-- testing only: a fixed aim point set by the developer (Studio play tests)
	local testAim = player:GetAttribute("TestAim")
	if typeof(testAim) == "Vector3" then
		return testAim
	end
	local cam = workspace.CurrentCamera
	local screen = if useCenter then cam.ViewportSize / 2 else UserInputService:GetMouseLocation()
	local ray = cam:ViewportPointToRay(screen.X, screen.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character, Common.Folder }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * controls.MaxAimDistance, params)
	return if hit then hit.Position else ray.Origin + ray.Direction * controls.MaxAimDistance
end

-- The Ultimate meter, 0..1 (the server keeps it on the player, W-067).
function SpellInput.ultimateMeter(): number
	return math.clamp((player:GetAttribute("UltimateMeter") or 0) / Config.Ultimate.MeterMax, 0, 1)
end

function SpellInput.cooldownLeft(spellId: string): number
	return math.max((readyAt[spellId] or 0) - os.clock(), 0)
end

function SpellInput.cast(spellId: string?, useCenter: boolean?)
	if not spellId then
		return
	end
	local spell = spells.List[spellId]
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not spell or not root or not hum or hum.Health <= 0 or char:GetAttribute("Ragdolled") then
		return
	end
	local t = os.clock()
	if t < busyUntil or t < (readyAt[spellId] or 0) then
		return
	end
	if spell.Category == "Ultimate" and SpellInput.ultimateMeter() < 0.999 then
		return -- the meter isn't full yet (W-059)
	end
	local aim = aimPoint(useCenter or UserInputService.TouchEnabled and not UserInputService.MouseEnabled)

	-- turn the body toward the aim
	local flatAim = Vector3.new(aim.X, root.Position.Y, aim.Z)
	local facing = root.CFrame
	if (flatAim - root.Position).Magnitude > 0.5 then
		facing = CFrame.lookAt(root.Position, flatAim)
		root.CFrame = facing
	end

	seq += 1
	local total = spell.Cooldown + (spell.Duration or 0)
	readyAt[spellId] = t + total
	busyUntil = t + busyTime(spell)

	local data = { caster = char, spell = spellId, seq = seq }
	-- every attack spell starts with a charge at its Source (palm, fist, ground..., W-037, W-042); a hit during it cancels the cast
	if spell.Form ~= "Deflect" then
		Fx.predictCharge({ caster = char, spell = spellId, seq = seq, windUp = spell.WindUp })
	end
	local windUp = spell.WindUp or 0
	if spell.Form == "Bolt" then
		local origin = CastPoint.fromFacing(facing, spellId)
		local dir = aim - origin
		local main = if dir.Magnitude > 1 then dir.Unit else facing.LookVector
		-- several projectiles fanned out (Ice Shards): same maths and numbering as the server (Forms/Bolt)
		local count = spell.Count or 1
		local mySeq = seq
		Common.afterCharge(char, windUp, function() -- released at the hand when the charge is full
			local now = root.CFrame
			local from = CastPoint.fromFacing(CFrame.lookAt(now.Position, now.Position + facing.LookVector), spellId)
			for i = 1, count do
				local angle = if count > 1 then math.rad((i - (count + 1) / 2) * (spell.Spread or 8)) else 0
				Fx.predict("Bolt", {
					caster = char,
					spell = spellId,
					seq = if count > 1 then mySeq * 10 + i else mySeq,
					origin = from,
					dir = CFrame.Angles(0, angle, 0):VectorToWorldSpace(main),
				})
			end
		end)
	elseif spell.Form == "Push" then
		local d = Vector3.new(aim.X - root.Position.X, 0, aim.Z - root.Position.Z)
		data.dir = if d.Magnitude > 0.1 then d.Unit else facing.LookVector
		Fx.predict("Gust", data)
	elseif spell.Form == "Slam" then
		data.windUp = spell.WindUp
		local v = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = Vector3.new(v.X * 0.3, spell.HopSpeed, v.Z * 0.3)
		Fx.predict("Slam", data)
	elseif spell.Form == "Stream" then
		local d = Vector3.new(aim.X - root.Position.X, 0, aim.Z - root.Position.Z)
		data.dir = if d.Magnitude > 0.1 then d.Unit else facing.LookVector
		Fx.predict("Stream", data)
	elseif spell.Form == "Beam" then
		local origin = CastPoint.fromFacing(facing, spellId)
		local dir = aim - origin
		data.dir = if dir.Magnitude > 1 then dir.Unit else facing.LookVector
		-- stand still while the beam fires
		hum.WalkSpeed = 0
		local beamStart = os.clock()
		task.delay(spell.WindUp + spell.BeamTime, function()
			if hum.Parent and not Common.cancelledSince(char, beamStart) then
				hum.WalkSpeed = game:GetService("StarterPlayer").CharacterWalkSpeed
			end
		end)
		Fx.predict("Beam", data)
	elseif spell.Form == "Dash" then
		local d = Vector3.new(aim.X - root.Position.X, 0, aim.Z - root.Position.Z)
		data.dir = if d.Magnitude > 0.1 then d.Unit else facing.LookVector
		-- this computer owns the body, so it moves it (like the Slam hop) - once the charge is full
		local dashData = data
		Fx.markPredicted("Dash", seq)
		Common.afterCharge(char, windUp, function()
			local att = root:FindFirstChild("RootAttachment") :: Attachment?
			if not att or not root.Parent then
				return
			end
			local lv = Instance.new("LinearVelocity")
			lv.Attachment0 = att
			lv.MaxForce = 1e6
			lv.VectorVelocity = data.dir * (spell.Distance / spell.DashTime)
			lv.RelativeTo = Enum.ActuatorRelativeTo.World
			lv.Parent = root
			task.delay(spell.DashTime, function()
				lv:Destroy()
				root.AssemblyLinearVelocity = data.dir * (spell.Distance / spell.DashTime) * 0.15
			end)
			Fx.predict("Dash", dashData)
		end)
	elseif spell.Form == "Zap" then
		Fx.predict("Zap", data) -- where it lands comes from the server
	elseif spell.Form == "Deflect" then
		data.duration = spell.Duration
		data.dir = Vector3.new(facing.LookVector.X, 0, facing.LookVector.Z).Unit
		Fx.predict("Block", data)
	end
	castRemote:FireServer(spellId, aim, seq)
	SpellInput.OnCast:Fire(spellId, total)
end

function SpellInput.castSlot(slot: number | string, useCenter: boolean?)
	SpellInput.cast(SpellInput.Loadout[slot], useCenter)
end

function SpellInput.start()
	castRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("CastSpell")
	-- the server cancelled my cast (I was hit while charging, W-037): free to act again, short cooldown
	Fx.MyCastCancelled.Event:Connect(function(data)
		local t = os.clock()
		busyUntil = t
		readyAt[data.spell] = t + data.cooldown
		SpellInput.OnCast:Fire(data.spell, data.cooldown)
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum and hum.WalkSpeed == 0 then
			hum.WalkSpeed = game:GetService("StarterPlayer").CharacterWalkSpeed
		end
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		for slot, keys in pairs(controls.Slots) do
			if input.KeyCode == keys.Key or input.KeyCode == keys.Pad then
				SpellInput.castSlot(slot, input.UserInputType == Enum.UserInputType.Gamepad1)
				return
			end
		end
		local ult = Config.Ultimate
		if input.KeyCode == ult.Key or input.KeyCode == ult.Pad then
			SpellInput.castSlot("Ultimate", input.UserInputType == Enum.UserInputType.Gamepad1) -- W-059
			return
		end
		if input.KeyCode == controls.Block.Key or input.KeyCode == controls.Block.Pad then
			SpellInput.castSlot("Defence", input.UserInputType == Enum.UserInputType.Gamepad1)
		elseif input.UserInputType == controls.Punch.Mouse or input.KeyCode == controls.Punch.Pad then
			SpellInput.castSlot("Basic", input.UserInputType == Enum.UserInputType.Gamepad1) -- the Punch (W-054)
		end
	end)
	-- forget cooldowns when respawning
	player.CharacterAdded:Connect(function()
		readyAt = {}
		busyUntil = 0
	end)
end

return SpellInput
