--!strict
-- Studio Edit. Merge small groups with a timeout. SOURCE and TARGET are supplied
-- by the caller. A timed out group keeps its original native wedges.
local geometry=game:GetService("GeometryService")
local storage=game:GetService("ServerStorage")
local stage=storage:FindFirstChild("NativeFinalRiftBaked") or Instance.new("Folder")
stage.Name="NativeFinalRiftBaked";stage.Parent=storage
assert(not stage:FindFirstChild(TARGET))
local output=Instance.new("Folder");output.Name=TARGET;output.Parent=stage
local groups:{[string]:{BasePart}}={}
local span=24
for _,p in SOURCE:GetChildren() do
 if not p:IsA("BasePart") then continue end
 local key=math.floor(p.Position.X/span)..":"..math.floor(p.Position.Z/span)
 groups[key]=groups[key] or {}
 table.insert(groups[key],p)
end
local count,failed,processed=0,0,0
for key,parts in groups do
 local result:{BasePart}?=nil
 if #parts>1 then
  local others=table.clone(parts);table.remove(others,1)
  local done=false
  local worker=task.spawn(function()
   local ok,res=pcall(function()
    return geometry:UnionAsync(parts[1],others,{SplitApart=false,CollisionFidelity=Enum.CollisionFidelity.Default})
   end)
   if ok and #res>0 then result=res end
   done=true
  end)
  local deadline=os.clock()+3
  while not done and os.clock()<deadline do task.wait(.05) end
  if not done then pcall(task.cancel,worker) end
 end
 if result then
  for _,p in result do
   p.Name="TerrainPatch_"..key;p.Anchored=true;p.CanTouch=false;p.CastShadow=false
   if p:IsA("PartOperation") then p.UsePartColor=false end
   p.Parent=output;count+=1
  end
 else
  if #parts>1 then failed+=1 end
  for _,p in parts do local copy=p:Clone();copy.Parent=output;count+=1 end
 end
 processed+=1
 if processed%12==0 then
  storage.NativeBakeStatus:SetAttribute("FinalRiftGroups",processed)
  task.wait()
 end
end
return {parts=count,unmergedGroups=failed,groups=processed}
