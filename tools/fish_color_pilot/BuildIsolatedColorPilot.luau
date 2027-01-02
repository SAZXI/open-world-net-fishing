--!strict
-- Studio Edit only. Builds an isolated, in-memory Goby color pilot.
-- Requires the existing Fishnett_Refined_Goby_Pilot in ServerStorage.
-- Refuses to replace an existing pilot. No asset upload or active template edits.
local assets = game:GetService("AssetService")
local storage = game:GetService("ServerStorage")
local source = game:GetService("ReplicatedStorage"):WaitForChild("Assets"):WaitForChild("FishModels"):WaitForChild("Common"):WaitForChild("Fish_Goby")
local reference = storage:WaitForChild("Fishnett_Refined_Goby_Pilot")
local outputName = "Fishnett_Exact_Goby_Color_Pilot"
assert(not storage:FindFirstChild(outputName), "An isolated pilot already exists")
local original = source:FindFirstChildWhichIsA("MeshPart", true)
local approved = reference:FindFirstChildWhichIsA("MeshPart", true)
assert(original and approved, "Missing mesh")
local owned: { Instance } = {}
local retained: EditableMesh? = nil
local function keep<T>(object: T): T
    table.insert(owned, object :: any)
    return object
end
local function bounds(mesh: EditableMesh): (Vector3, Vector3)
    local low = Vector3.new(math.huge, math.huge, math.huge)
    local high = -low
    for _, vertex in mesh:GetVertices() do
        local p = mesh:GetPosition(vertex)
        low = low:Min(p)
        high = high:Max(p)
    end
    return low, high
end
local function build(): Instance
    local mesh = keep(assert(assets:CreateEditableMeshAsync(original.MeshContent, { FixedSize = true })))
    local target = keep(assert(assets:CreateEditableMeshAsync(approved.MeshContent, { FixedSize = true })))
    local low, high = bounds(mesh)
    local targetLow, targetHigh = bounds(target)
    local colors: { [number]: number } = {}
    for _, face in mesh:GetFaces() do
        local vertices, ids = mesh:GetFaceVertices(face), mesh:GetFaceColors(face)
        for i, vertex in vertices do
            assert(not colors[vertex] or colors[vertex] == ids[i], "Color seam requires corner mapping")
            colors[vertex] = ids[i]
        end
    end
    for vertex, colorId in colors do
        local p = mesh:GetPosition(vertex)
        local query = targetLow + (p - low) / (high - low) * (targetHigh - targetLow)
        local face, _, bary, i, j, k = target:FindClosestPointOnSurface(query)
        assert(face and i and j and k, "Projection failed")
        local ids, vertices = target:GetFaceColors(face), target:GetFaceVertices(face)
        local byVertex: { [number]: Color3 } = {}
        for corner, id in vertices do byVertex[id] = assert(target:GetColor(ids[corner])) end
        local a, b, c = byVertex[i], byVertex[j], byVertex[k]
        mesh:SetColor(colorId, Color3.new(a.R*bary.X+b.R*bary.Y+c.R*bary.Z,
            a.G*bary.X+b.G*bary.Y+c.G*bary.Z, a.B*bary.X+b.B*bary.Y+c.B*bary.Z))
    end
    local part = keep(assets:CreateMeshPartAsync(Content.fromObject(mesh)))
    local clone = keep(source:Clone())
    local output = assert(clone:FindFirstChildWhichIsA("MeshPart", true))
    output:ApplyMesh(part)
    output.TextureID = ""
    output.Color = approved.Color
    output.Size = original.Size
    local check = keep(assert(assets:CreateEditableMeshAsync(output.MeshContent)))
    local av, bv = mesh:GetVertices(), check:GetVertices()
    assert(#av == #bv and output.MeshSize == original.MeshSize, "Size or vertex count changed")
    for index, v in av do
        local w = bv[index]
        assert((mesh:GetPosition(v)-check:GetPosition(w)).Magnitude < 0.00001, "Position changed")
        local ab, bb = mesh:GetVertexBones(v), check:GetVertexBones(w)
        local aw, bw = mesh:GetVertexBoneWeights(v), check:GetVertexBoneWeights(w)
        assert(#ab == #bb, "Skin influence count changed")
        for j, bone in ab do
            assert(mesh:GetBoneName(bone) == check:GetBoneName(bb[j]) and math.abs(aw[j]-bw[j]) < 0.00001, "Skin weight changed")
        end
    end
    clone.Name = outputName
    clone.Parent = storage
    retained = mesh
    for i, object in owned do if object == clone then table.remove(owned, i); break end end
    return clone
end
local ok, result = pcall(build)
for _, object in owned do if object ~= retained then object:Destroy() end end
if not ok then error(result) end
return result
