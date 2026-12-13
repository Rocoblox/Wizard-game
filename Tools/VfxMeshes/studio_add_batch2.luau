-- Run in Studio's Edit mode (command bar or MCP execute_luau): adds the Legendary batch 2 meshes (VfxKitChains/Dawn/Trident/Choir.fbx,
-- built by vfxkit_legend_batch2.py) to ReplicatedStorage.Assets.VfxMeshes, sized /100 like the rest of the kit.
local ASSETS = { 139652918351535, 71453638722524, 122907296599645, 94550258710855 } -- VfxKitChains, Dawn, Trident, Choir (asset_ids.json)

local folder = game.ReplicatedStorage.Assets.VfxMeshes
local ref = folder:FindFirstChild("SeraphBlade") or folder:FindFirstChildWhichIsA("MeshPart")
local added = {}
for _, asset in ipairs(ASSETS) do
	local m = game:GetService("InsertService"):LoadAsset(asset)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("MeshPart") then
			local old = folder:FindFirstChild(d.Name)
			if old then
				old:Destroy()
			end
			d.Size = d.Size / 100
			d.CFrame = CFrame.identity
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.CastShadow = false
			if ref then
				d.Material = ref.Material
				d.Color = ref.Color
				d.DoubleSided = ref.DoubleSided
				d.RenderFidelity = ref.RenderFidelity
				d.CollisionFidelity = ref.CollisionFidelity
			end
			d.Parent = folder
			table.insert(added, d.Name .. " " .. tostring(d.Size))
		end
	end
	m:Destroy()
end
return table.concat(added, "\n")
