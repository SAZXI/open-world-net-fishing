-- Shared helper for the Studio Edit seabed build.
local function triangle(parent:Instance,name:string,a:Vector3,b:Vector3,c:Vector3,color:Color3)
 local ab,ac,bc=b-a,c-a,c-b
 if ab.Magnitude>ac.Magnitude and ab.Magnitude>bc.Magnitude then
  c,a=a,c
 elseif ac.Magnitude>bc.Magnitude and ac.Magnitude>ab.Magnitude then
  a,b=b,a
 end
 ab,ac,bc=b-a,c-a,c-b
 if bc.Magnitude<0.01 or ac:Cross(ab).Magnitude<0.01 then return end
 local right=ac:Cross(ab).Unit
 local up=bc:Cross(right).Unit
 local back=bc.Unit
 local height=math.abs(ab:Dot(up))
 local function wedge(suffix:string,size:Vector3,cf:CFrame)
  if size.Y<0.01 or size.Z<0.01 then return end
  local p=Instance.new("WedgePart")
  p.Name=name.."_"..suffix
  p.Size=size
  p.CFrame=cf
  p.Anchored=true
  p.CanTouch=false
  p.Material=Enum.Material.Plastic
  p.Color=color
  p.Parent=parent
 end
 wedge("A",Vector3.new(0.3,height,math.abs(ab:Dot(back))),CFrame.fromMatrix((a+b)/2,right,up,back))
 wedge("B",Vector3.new(0.3,height,math.abs(ac:Dot(back))),CFrame.fromMatrix((a+c)/2,-right,up,-back))
end
return triangle
