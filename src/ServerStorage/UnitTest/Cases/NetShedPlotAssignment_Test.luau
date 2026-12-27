--!strict
local ServerScriptService = game:GetService("ServerScriptService")
local PlotAllocator = require(ServerScriptService.Economy.PlotAllocator)

return function(t)
	t.test("plot owners stay distinct and queued players inherit released plots", function()
		local allocator = PlotAllocator.new(12)
		for userId = 1, 12 do
			t.expect.equal(allocator.Assign(userId), userId)
			t.expect.equal(allocator.GetOwner(userId), userId)
		end
		t.expect.equal(allocator.Assign(13), nil)
		t.expect.truthy(allocator.IsQueued(13))
		local freed, promoted = allocator.Release(1)
		t.expect.equal(freed, 1)
		t.expect.equal(promoted, 13)
		t.expect.equal(allocator.GetOwner(1), 13)
		t.expect.equal(allocator.GetPlot(1), nil)
		t.expect.equal(allocator.GetPlot(13), 1)
		t.expect.equal(allocator.Assign(13), 1)
	end)

	t.test("queued departure cannot acquire a released plot", function()
		local allocator = PlotAllocator.new(1)
		allocator.Assign(1)
		allocator.Assign(2)
		allocator.Release(2)
		allocator.Release(1)
		t.expect.equal(allocator.GetOwner(1), nil)
		t.expect.equal(allocator.GetPlot(2), nil)
	end)
end
