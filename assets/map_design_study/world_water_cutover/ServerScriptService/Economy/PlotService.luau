--!strict
-- Server-only showcase plot assignment for the redesigned Sunny Island.
local Players=game:GetService("Players")
local PlotAllocator=require(script.Parent:WaitForChild("PlotAllocator"))

local PlotService={}
local allocator=PlotAllocator.new(12)
local plots: { [number]: Instance }={}
local playersById: { [number]: Player }={}
local initialized=false

local function publish(player: Player)
 local id=allocator.GetPlot(player.UserId)
 player:SetAttribute("ShowcasePlotId",id)
 player:SetAttribute("ShowcasePlotQueued",allocator.IsQueued(player.UserId))
 if id and plots[id] then plots[id]:SetAttribute("OwnerUserId",player.UserId) end
end

local function addPlayer(player: Player)
 playersById[player.UserId]=player
 allocator.Assign(player.UserId)
 publish(player)
end

local function removePlayer(player: Player)
 playersById[player.UserId]=nil
 local freed,promoted=allocator.Release(player.UserId)
 if freed and plots[freed] then plots[freed]:SetAttribute("OwnerUserId",0) end
 if promoted then
  local nextPlayer=playersById[promoted]
  if nextPlayer then publish(nextPlayer) end
 end
end

function PlotService.Init(): boolean
 if initialized then return true end
 local sunny=workspace:FindFirstChild("SunnyIsland")
 local folder=sunny and sunny:FindFirstChild("Plots")
 if not folder then warn("Showcase plots are unavailable");return false end
 local found: { [number]: Instance }={}
 for id=1,12 do
  local plot=folder:FindFirstChild(string.format("Plot_%02d",id))
  local slots=plot and plot:FindFirstChild("ShowcaseSlots")
  if not plot or not slots then warn("Incomplete showcase plot",id);return false end
  for slot=1,3 do
   local model=slots:FindFirstChild("Slot"..slot)
   local water=model and model:FindFirstChild("PoolWater")
   if not water or not water:IsA("BasePart") then warn("Incomplete showcase slot",id,slot);return false end
  end
  found[id]=plot
 end
 plots=found
 for _,plot in plots do plot:SetAttribute("OwnerUserId",0) end
 initialized=true
 Players.PlayerAdded:Connect(addPlayer)
 Players.PlayerRemoving:Connect(removePlayer)
 for _,player in Players:GetPlayers() do addPlayer(player) end
 return true
end

function PlotService.GetOwnedSlot(player: Player,slotIndex: number): BasePart?
 if not initialized or slotIndex~=slotIndex or slotIndex<1 or slotIndex>3 or slotIndex%1~=0 then return nil end
 local id=allocator.GetPlot(player.UserId)
 if not id or allocator.GetOwner(id)~=player.UserId then return nil end
 local plot=plots[id]
 if not plot or not plot:IsDescendantOf(workspace) then return nil end
 local slots=plot:FindFirstChild("ShowcaseSlots")
 local model=slots and slots:FindFirstChild("Slot"..slotIndex)
 local water=model and model:FindFirstChild("PoolWater")
 return if water and water:IsA("BasePart") then water else nil
end

return PlotService
