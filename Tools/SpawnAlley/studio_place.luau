-- Places the whole Spawn Alley in Workspace.SpawnAlley from the templates in
-- ReplicatedStorage.Assets.SpawnAlley (made by the studio_<Kit>.luau scripts first).
-- Not run directly: make_studio.py puts LAYOUT (Assets/Export/SpawnAlley/Layout.json) in front of it.
--
-- LAYOUT.instances: { module, pos, rot } in hub space (Roblox axes, origin = Config.Hub.Origin).
-- 'prop' markers inside a placed module (lantern strings, hooks with a prop) get that prop cloned there.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local ORIGIN = CFrame.new(Config.Hub.Origin)
local templates = ReplicatedStorage.Assets.SpawnAlley

-- rebuilt in the same place: the owner keeps it inside a folder/model in Workspace
local old = workspace:FindFirstChild("SpawnAlley", true)
local parent = (old and old.Parent) or workspace
if old then
	old:Destroy()
end
local alley = Instance.new("Model")
alley.Name = "SpawnAlley"

local function cf(pos, rot)
	return CFrame.new(pos[1], pos[2], pos[3], rot[1], rot[2], rot[3], rot[4], rot[5], rot[6], rot[7], rot[8], rot[9])
end

local missing = {}
local count = 0
local lights = 0

local function place(moduleName: string, at: CFrame, parent: Instance, depth: number, scale: number?, lightsOff: boolean?)
	local t = templates:FindFirstChild(moduleName)
	if not t then
		missing[moduleName] = true
		return
	end
	local m = t:Clone()
	if scale and scale ~= 1 then
		m:ScaleTo(scale)
	end
	m:PivotTo(at)
	if lightsOff then
		for _, d in m:GetDescendants() do
			if d:IsA("PointLight") then
				d:Destroy()
			end
		end
	end
	m.Parent = parent
	count += 1
	-- nested props (only one level deep)
	local markers = m:FindFirstChild("Markers")
	if markers and depth == 0 then
		for _, mk in markers:GetChildren() do
			local prop = mk:GetAttribute("prop")
			if mk:GetAttribute("Kind") == "prop" and prop then
				place(prop, mk.CFrame, m, depth + 1)
			end
		end
	end
end

local folders = {}
local function folderFor(group: string): Instance
	if not folders[group] then
		local f = Instance.new("Model")
		f.Name = group
		f.Parent = alley
		folders[group] = f
	end
	return folders[group]
end

for i, inst in LAYOUT.instances do
	place(inst.module, ORIGIN * cf(inst.pos, inst.rot), folderFor(inst.group or "Misc"), 0, inst.scale, inst.lights == false)
	if i % 40 == 0 then
		task.wait()
	end
end

-- vendor characters (ReplicatedStorage.Assets.HubVendors.<Spell|Forge>) at each shop's _Vendor marker,
-- feet on the marker, facing the street (the shop's front, -Z)
local vendors = ReplicatedStorage.Assets:FindFirstChild("HubVendors")
local vendorCount = 0
for _, shop in (folders.Shops and folders.Shops:GetChildren() or {}) do
	local id = shop.Name:match("^SHOP_(%a+)$")
	local mk = shop:FindFirstChild("Markers") and shop.Markers:FindFirstChild(shop.Name .. "_Vendor")
	local tpl = vendors and id and vendors:FindFirstChild(id)
	if mk and tpl then
		local v = tpl:Clone()
		local box, size = v:GetBoundingBox()
		local feet = v:GetPivot().Position.Y - (box.Position.Y - size.Y / 2)
		v:PivotTo(mk.CFrame * CFrame.new(0, feet, 0))
		for _, d in v:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = d.Name == "HumanoidRootPart"
			end
		end
		local hum = v:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		end
		game:GetService("CollectionService"):AddTag(v, "HubVendorNPC")
		v.Name = "Vendor_" .. id
		v.Parent = shop
		vendorCount += 1
	end
end

-- invisible boundary walls (assemble.py BOUNDS): keep players in the streets
local bounds = Instance.new("Folder")
bounds.Name = "Bounds"
for i, b in LAYOUT.bounds or {} do
	local w = Instance.new("Part")
	w.Name = "Bound" .. i
	w.Anchored = true
	w.Transparency = 1
	w.CanQuery = false
	w.CanTouch = false
	w.CastShadow = false
	w.Size = Vector3.new(b.size[1], b.size[2], b.size[3])
	w.CFrame = ORIGIN * CFrame.new(b.pos[1], b.pos[2], b.pos[3])
	w.Parent = bounds
end
bounds.Parent = alley

for _, d in alley:GetDescendants() do
	if d:IsA("PointLight") then
		lights += 1
	end
end

alley.Parent = parent
local miss = {}
for k in missing do
	table.insert(miss, k)
end
return ("placed %d modules, %d point lights, %d vendors; missing templates: %s"):format(count, lights, vendorCount, table.concat(miss, ", "))
