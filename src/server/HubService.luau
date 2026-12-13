-- The hub (spawn alley): vendors and the spawn pad (W-016 / W-017 / W-018).
-- The alley itself is a saved model, Workspace.SpawnAlley (built from Blender by Tools/SpawnAlley).
--   * every part tagged "HubVendor" (attribute ShopId = "Spell" / "Wand" / "Forge") gets a prompt;
--     using it tells that player's screen to open the shop window (Remotes.OpenShop)
--   * vendor characters tagged "HubVendorNPC" loop an idle animation
--   * SpawnLocations tagged "HubSpawn" are switched on or off by Config.Hub.SpawnInHub

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(script.Parent.Remotes)

local HubService = {}

local cfg = Config.Hub

local function setupVendor(spot: Instance)
	-- the templates in ReplicatedStorage carry the same tag: only the placed alley counts
	if
		not spot:IsA("BasePart")
		or not spot:IsDescendantOf(workspace)
		or spot:FindFirstChildOfClass("ProximityPrompt")
	then
		return
	end
	local shopId = spot:GetAttribute("ShopId")
	local shop = cfg.Shops[shopId]
	if not shop then
		warn("[HubService] unknown ShopId on " .. spot:GetFullName())
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = shop.Title
	prompt.ActionText = shop.Action
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = cfg.PromptDistance
	prompt.RequiresLineOfSight = false
	prompt.Style = Enum.ProximityPromptStyle.Default
	prompt.Parent = spot
	prompt.Triggered:Connect(function(player)
		Remotes.OpenShop:FireClient(player, shopId, spot.Position)
	end)
end

local function updateSpawns()
	local hubSpawns = CollectionService:GetTagged("HubSpawn")
	for i = #hubSpawns, 1, -1 do
		if not hubSpawns[i]:IsDescendantOf(workspace) then
			table.remove(hubSpawns, i)
		end
	end
	local useHub = cfg.SpawnInHub and #hubSpawns > 0
	for _, s in hubSpawns do
		if s:IsA("SpawnLocation") then
			s.Enabled = useHub
		end
	end
	-- the Spell Lab's own spawn is only used when the hub spawn is off
	local lab = workspace:FindFirstChild("SpellLab")
	local labSpawn = lab and lab:FindFirstChild("LabSpawn")
	if labSpawn and labSpawn:IsA("SpawnLocation") then
		labSpawn.Enabled = not useHub
	end
end

-- vendor characters (tagged "HubVendorNPC" by Tools/SpawnAlley) loop the idle animation
local function setupVendorNPC(npc: Instance)
	if not npc:IsDescendantOf(workspace) then
		return
	end
	local hum = npc:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end
	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = hum
	local anim = Instance.new("Animation")
	anim.AnimationId = cfg.VendorIdleAnimation
	local track = animator:LoadAnimation(anim)
	track.Looped = true
	track:Play()
end

function HubService.start()
	for _, spot in CollectionService:GetTagged("HubVendor") do
		setupVendor(spot)
	end
	CollectionService:GetInstanceAddedSignal("HubVendor"):Connect(setupVendor)
	updateSpawns()
	CollectionService:GetInstanceAddedSignal("HubSpawn"):Connect(updateSpawns)
	for _, npc in CollectionService:GetTagged("HubVendorNPC") do
		task.spawn(setupVendorNPC, npc)
	end
	CollectionService:GetInstanceAddedSignal("HubVendorNPC"):Connect(setupVendorNPC)
end

return HubService
