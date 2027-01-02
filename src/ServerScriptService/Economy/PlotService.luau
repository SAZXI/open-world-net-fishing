--!strict
-- Server-only showcase plot assignment for the redesigned Sunny Island.
local Players=game:GetService("Players")
local HttpService=game:GetService("HttpService")
local PlotAllocator=require(script.Parent:WaitForChild("PlotAllocator"))

local PlotService={}
local allocator=PlotAllocator.new(12)
local plots: { [number]: Instance }={}
local playersById: { [number]: Player }={}
local initialized=false
local publicDisplays: { [number]: string }={}

local function updatePilotSign(plot: Instance, player: Player?)
 local pilot=plot:FindFirstChild("OpenNetShed_Pilot")
 local sign=pilot and pilot:FindFirstChild("OwnerSign")
 local label=sign and sign:FindFirstChildWhichIsA("TextLabel",true)
 if label then label.Text=if player then player.DisplayName.."'s Base" else "Available Base" end
end

local function applyDisplay(plot: Instance, userId: number?)
 local slots=plot:FindFirstChild("ShowcaseSlots")
 if slots then slots:SetAttribute("PublicDisplay",if userId then publicDisplays[userId] else nil) end
end

local function publish(player: Player)
 local id=allocator.GetPlot(player.UserId)
 player:SetAttribute("ShowcasePlotId",id)
 player:SetAttribute("ShowcasePlotQueued",allocator.IsQueued(player.UserId))
 if id and plots[id] then
  plots[id]:SetAttribute("OwnerUserId",player.UserId)
  updatePilotSign(plots[id],player)
  applyDisplay(plots[id],player.UserId)
 end
end

local function addPlayer(player: Player)
 playersById[player.UserId]=player
 allocator.Assign(player.UserId)
 publish(player)
end

local function removePlayer(player: Player)
 playersById[player.UserId]=nil
 publicDisplays[player.UserId]=nil
 player:SetAttribute("PilotPublicDisplay",nil)
 local freed,promoted=allocator.Release(player.UserId)
 if freed and plots[freed] then
  plots[freed]:SetAttribute("OwnerUserId",0)
  updatePilotSign(plots[freed],nil)
  applyDisplay(plots[freed],nil)
 end
 if promoted then
  local nextPlayer=playersById[promoted]
  if nextPlayer then publish(nextPlayer) end
 end
end

function PlotService.PublishDisplay(player: Player, slots: { [number]: any })
 local display={}
 for index=1,3 do
  local slot=slots[index]
  if slot and slot.fish then
   local fish=slot.fish
   display[tostring(index)]={uid=fish.uid,fishId=fish.fishId,rarity=fish.rarity,weight=fish.weight,sizeTier=fish.sizeTier,mutations=fish.mutations}
  end
 end
 local encoded=HttpService:JSONEncode(display)
 publicDisplays[player.UserId]=encoded
 player:SetAttribute("PilotPublicDisplay",encoded)
 local id=allocator.GetPlot(player.UserId)
 if id and plots[id] and allocator.GetOwner(id)==player.UserId then applyDisplay(plots[id],player.UserId) end
end

function PlotService.GetOwnedPilotCrate(player: Player): BasePart?
 local id=allocator.GetPlot(player.UserId)
 if not id or allocator.GetOwner(id)~=player.UserId then return nil end
 local plot=plots[id]
 if not plot or not plot:IsDescendantOf(workspace) then return nil end
 local pilot=plot:FindFirstChild("OpenNetShed_Pilot")
 local crate=pilot and pilot:FindFirstChild("CatchCrate")
 return if crate and crate:IsA("BasePart") then crate else nil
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
 for _,plot in plots do
  plot:SetAttribute("OwnerUserId",0)
  applyDisplay(plot,nil)
  updatePilotSign(plot,nil)
  local pilot=plot:FindFirstChild("OpenNetShed_Pilot")
  if pilot then
  for name,action in {NetBench="Open Nets",CatchCrate="Open Catch Crate"} do
   local part=pilot:FindFirstChild(name)
   if part and part:IsA("BasePart") and not part:FindFirstChild("NetShedStationPrompt") then
    local prompt=Instance.new("ProximityPrompt")
    prompt.Name="NetShedStationPrompt"
    prompt.ActionText=action
    prompt.ObjectText=name
    prompt.MaxActivationDistance=10
    prompt.RequiresLineOfSight=false
    prompt:SetAttribute("Station",name)
    prompt.Parent=part
   end
  end
  end
 end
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
 -- The pilot aquarium has one physical interaction point for all three slots.
 local tank=plot:FindFirstChild("HarborAquarium")
 local station=tank and tank:FindFirstChild("AquariumInteraction")
 if station and station:IsA("BasePart") then return station end
 local slots=plot:FindFirstChild("ShowcaseSlots")
 local model=slots and slots:FindFirstChild("Slot"..slotIndex)
 local water=model and model:FindFirstChild("PoolWater")
 return if water and water:IsA("BasePart") then water else nil
end

return PlotService
