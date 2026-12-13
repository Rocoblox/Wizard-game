-- Run in Studio's Edit mode (command bar or MCP execute_luau): adds the Phase C Lightning meshes
-- (VfxKitCLightning.fbx, asset 107823024516627, built by vfxkit_c_lightning.py) to ReplicatedStorage.Assets.VfxMeshes,
-- sized /100 like the rest of the kit, with the same settings as an existing kit MeshPart. Replaces only these four.
local ASSET = 107823024516627
local NAMES = { ArcBurst = true, JaggedRing = true, CoilTunnel = true, ArcCage = true }

local folder = game.ReplicatedStorage.Assets.VfxMeshes
local ref = folder:FindFirstChild("LightningForkA") or folder:FindFirstChildWhichIsA("MeshPart")
local m = game:GetService("InsertService"):LoadAsset(ASSET)
local added = {}
for _, d in ipairs(m:GetDescendants()) do
	if d:IsA("MeshPart") and NAMES[d.Name] then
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
