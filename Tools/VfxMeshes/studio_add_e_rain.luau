-- Run in Studio's Edit mode (command bar or MCP execute_luau): adds the Phase E Rain-column meshes (VfxKitERain.fbx,
-- built by vfxkit_e_rain.py) to ReplicatedStorage.Assets.VfxMeshes, sized /100 like the rest of the kit, with the
-- same settings as an existing kit MeshPart. MeteorRock/MeteorCore and Overhang/OverhangCore share their boxes, so
-- the game gives each pair the same CFrame and Size.
local ASSET = 88196319201199 -- VfxKitERain (asset_ids.json)

local folder = game.ReplicatedStorage.Assets.VfxMeshes
local ref = folder:FindFirstChild("Boulder") or folder:FindFirstChildWhichIsA("MeshPart")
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
