--!strict
-- Server-only allocation. Each physical plot has at most one owner.
local PlotAllocator = {}

function PlotAllocator.new(capacity: number)
 assert(capacity >= 1 and capacity % 1 == 0)
 local owners: { [number]: number } = {}
 local plots: { [number]: number } = {}
 local queued: { [number]: boolean } = {}
 local waiting: { number } = {}

 local function assign(userId: number, plotId: number): number
  owners[plotId]=userId
  plots[userId]=plotId
  queued[userId]=nil
  return plotId
 end

 local allocator = {}
 function allocator.Assign(userId: number): number?
  if plots[userId] then return plots[userId] end
  if queued[userId] then return nil end
  for id=1,capacity do
   if not owners[id] then return assign(userId,id) end
  end
  queued[userId]=true
  table.insert(waiting,userId)
  return nil
 end

 function allocator.Release(userId: number): (number?, number?)
  if queued[userId] then
   queued[userId]=nil
   local index=table.find(waiting,userId)
   if index then table.remove(waiting,index) end
   return nil,nil
  end
  local plotId=plots[userId]
  if not plotId then return nil,nil end
  plots[userId]=nil
  owners[plotId]=nil
  local nextUser=table.remove(waiting,1)
  if nextUser then assign(nextUser,plotId) end
  return plotId,nextUser
 end

 function allocator.GetPlot(userId: number): number? return plots[userId] end
 function allocator.GetOwner(plotId: number): number? return owners[plotId] end
 function allocator.IsQueued(userId: number): boolean return queued[userId] == true end
 return allocator
end

return table.freeze(PlotAllocator)
