return function(PlotAllocator)
 local a=PlotAllocator.new(12)
 local failures=0
 local function check(ok) if not ok then failures+=1 end end
 for user=1,60 do
  local id=a.Assign(user)
  check(if user<=12 then id==user else id==nil and a.IsQueued(user))
 end
 check(a.Assign(1)==1)
 check(a.Assign(13)==nil)
 a.Release(15)
 local freed,nextUser=a.Release(1)
 check(freed==1 and nextUser==13 and a.GetPlot(13)==1 and a.GetOwner(1)==13)
 freed,nextUser=a.Release(2)
 check(freed==2 and nextUser==14)
 freed,nextUser=a.Release(3)
 check(freed==3 and nextUser==16)
 check(not a.IsQueued(15) and a.GetPlot(15)==nil)
 return {failures=failures}
end
