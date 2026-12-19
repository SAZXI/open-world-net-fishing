-- Run against the proposed ZoneMapConfig module result.
return function(config)
 local function inside(x,z,poly)
  local hit=false
  local j=#poly
  for i=1,#poly do
   local a,b=poly[i],poly[j]
   if (a.Z>z)~=(b.Z>z) and x<(b.X-a.X)*(z-a.Z)/(b.Z-a.Z)+a.X then hit=not hit end
   j=i
  end
  return hit
 end
 local gaps,overlaps,misses,badSamples=0,0,0,0
 for x=-1297,2699,41 do
  for z=-4511,279,43 do
   local n=0
   for _,zone in config.ORDERED_ZONES do
    if inside(x,z,zone.Polygon) then n+=1 end
   end
   if n==0 then gaps+=1 elseif n>1 then overlaps+=1 end
  end
 end
 local rng=Random.new(492)
 for _,zone in config.ORDERED_ZONES do
  for _=1,100 do
   local x,z=config.SampleWaterPointInZone(zone.Id,rng,5)
   if not x or not z then misses+=1
   elseif not config.IsValidWaterPositionInZone(zone.Id,x,z,5) then badSamples+=1 end
  end
 end
 return {gaps=gaps,overlaps=overlaps,misses=misses,badSamples=badSamples}
end
