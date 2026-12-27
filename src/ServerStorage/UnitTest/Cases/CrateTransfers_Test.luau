--!strict
local ServerScriptService = game:GetService("ServerScriptService")
local transfers = require(ServerScriptService.Economy.CrateTransfers)

return function(t)
	t.test("crate deposit and withdrawal preserve identity without duplicates", function()
		local fish = { uid = "fish-1", fishId = "Perch" }
		local bag, crate = { fish }, {}
		t.expect.truthy(transfers.Move(bag, crate, transfers.Capacity, fish.uid))
		t.expect.equal(#bag, 0)
		t.expect.equal(crate[1], fish)
		t.expect.falsy(transfers.Move(bag, crate, transfers.Capacity, fish.uid))
		t.expect.truthy(transfers.Move(crate, bag, 10, fish.uid))
		t.expect.equal(bag[1], fish)
		t.expect.equal(#crate, 0)
	end)
	t.test("full destination and invalid identity leave both lists unchanged", function()
		local bag, crate = {{ uid = "a" }}, {{ uid = "b" }}
		t.expect.falsy(transfers.Move(bag, crate, 1, "a"))
		t.expect.falsy(transfers.Move(bag, crate, 2, "unknown"))
		t.expect.falsy(transfers.Move(bag, crate, 2, nil))
		t.expect.equal(bag[1].uid, "a")
		t.expect.equal(crate[1].uid, "b")
	end)
end
