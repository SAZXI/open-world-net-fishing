-- Edit mode. Organize the existing art-copy pool parts for plot integration.
local plots=game:GetService("ServerStorage").HorizonBlockout_Staging.SunnyIsland.Art_9_1.Plots
local pending={}
for id=1,12 do
 local name=string.format("Plot_%02d",id)
 local plot=plots:FindFirstChild(name)
 assert(plot,"Missing "..name)
 assert(not plot:FindFirstChild("ShowcaseSlots"),"Already staged: "..name)
 local pools={}
 for slot=1,3 do
  local pool=plot:FindFirstChild(name.."_Showcase_"..slot)
  assert(pool and pool:IsA("BasePart"),"Missing pool "..name.."/"..slot)
  table.insert(pools,pool)
 end
 table.insert(pending,{plot=plot,pools=pools,id=id})
end
for _,entry in pending do
 entry.plot:SetAttribute("PlotId",entry.id)
 entry.plot:SetAttribute("OwnerUserId",0)
 local folder=Instance.new("Folder");folder.Name="ShowcaseSlots";folder.Parent=entry.plot
 for slot,pool in entry.pools do
  local model=Instance.new("Model");model.Name="Slot"..slot
  pool.Name="PoolWater";pool.CanCollide=false;pool.CanTouch=false
  pool.Parent=model;model.PrimaryPart=pool
  model:SetAttribute("SlotIndex",slot)
  model.Parent=folder
 end
end
return {plots=#pending,slots=#pending*3}
