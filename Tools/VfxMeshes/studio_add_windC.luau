-- Run in Studio's Edit mode (command bar or MCP execute_luau): adds the Phase C wind meshes (VfxKitWindC.fbx,
-- built by vfxkit_c_wind.py) to ReplicatedStorage.Assets.VfxMeshes, sized /100 like the rest of the kit, with the
-- same settings as an existing kit MeshPart. The two crescents get their arc centre as PivotOffset and as the
-- attribute PivotFrac (= pivot / Size), like the overhaul slashes.
local ASSET = 75100473477913 -- VfxKitWindC (asset_ids.json)
local PIVOTS = {
	WindWisp = Vector3.new(0, 0, 0.5),
	WindBlades = Vector3.new(0, 0.0495, 0.6167),
}

local folder = game.ReplicatedStorage.Assets.VfxMeshes
local ref = folder:FindFirstChild("WindArc") or folder:FindFirstChildWhichIsA("MeshPart")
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
		local p = PIVOTS[d.Name]
		if p then
			d.PivotOffset = CFrame.new(p)
			d:SetAttribute("PivotFrac", p / d.Size)
		end
		d.Parent = folder
		table.insert(added, d.Name .. " " .. tostring(d.Size))
	end
end
m:Destroy()
return table.concat(added, "\n")
