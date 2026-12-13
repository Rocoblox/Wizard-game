-- Run in Studio's Edit mode (command bar or MCP execute_luau): adds the Epic pilot meshes (VfxKitEpicTech2.fbx,
-- built by vfxkit_epic_tech2.py) to ReplicatedStorage.Assets.VfxMeshes, sized /100 like the rest of the kit, with the
-- same settings as an existing kit MeshPart: EpicRampart(+Core), EpicWindGlobe, EpicSunCrown, EpicFlameLance, EpicIceBars.
local ASSET = 76368594525749 -- VfxKitEpicTech2 (asset_ids.json)

local folder = game.ReplicatedStorage.Assets.VfxMeshes
local ref = folder:FindFirstChild("ArcaneLance") or folder:FindFirstChildWhichIsA("MeshPart")
local m = game:GetService("InsertService"):LoadAsset(ASSET)
local added = {}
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
return table.concat(added, "\n")
