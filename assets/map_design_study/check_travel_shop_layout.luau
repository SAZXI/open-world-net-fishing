return function(layout, zones)
 local result={waypointPairs=0,dockRoutes=0,failed=0,linksClear=0,shops=0}
 local function checkRoute(start,route)
  if not route then result.failed+=1;return end
  local last=start
  for _,p in route do
   if not layout.IsClear(last,p) then result.failed+=1 end
   last=p
  end
 end
 for _,a in layout.Waypoints do
  for _,b in layout.Waypoints do
   local route=layout.PlanRoute(a,b)
   checkRoute(a,route)
   result.waypointPairs+=1
  end
 end
 for id,dock in layout.Docks do
  for _,goal in layout.Waypoints do
   -- The authored dock exit is checked against geometry separately.
   checkRoute(dock.Exit,layout.PlanDockRoute(id,goal))
   result.dockRoutes+=1
  end
 end
 for _,link in layout.Links do
  if layout.IsClear(layout.Waypoints[link[1]],layout.Waypoints[link[2]]) then
   result.linksClear+=1
  else result.failed+=1 end
 end
 for id,shop in layout.Shops do
  local p=shop.Interaction
  if zones.GetZoneAtPosition(p.X,p.Z)~=id or not zones.IsInsideLandCutout(p.X,p.Z) then
   result.failed+=1
  end
  result.shops+=1
 end
 return result
end
