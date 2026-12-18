--!strict
return function(t)
	local selection = require(game:GetService("ServerScriptService").NetCasting.HaulPreviewSelection)
	local expect = t.expect

	t.test("haul preview selects rare fish beyond the first three without reordering catches", function()
		local catches = {
			{ fishId = "Minnow", mutations = {} },
			{ fishId = "Sardine", mutations = {} },
			{ fishId = "Mullet", mutations = {} },
			{ fishId = "BluefinTuna", mutations = { "Gold" } },
		}
		local preview = selection.Select(catches, 3)
		expect.equal(#preview, 3)
		expect.equal(preview[1].fishId, "BluefinTuna")
		expect.equal(preview[2].fishId, "Mullet")
		expect.equal(catches[1].fishId, "Minnow")
		expect.equal(catches[4].fishId, "BluefinTuna")
	end)

	t.test("haul preview breaks ties by mutations then original order", function()
		local catches = {
			{ fishId = "Minnow", mutations = {} },
			{ fishId = "Sardine", mutations = { "Gold", "Frost" } },
			{ fishId = "Minnow", mutations = { "Gold" } },
			{ fishId = "Sardine", mutations = { "Frost" } },
		}
		local preview = selection.Select(catches, 3)
		expect.equal(preview[1], catches[2])
		expect.equal(preview[2], catches[3])
		expect.equal(preview[3], catches[4])
		expect.equal(#selection.Select(catches, 0), 0)
		expect.equal(#selection.Select({}, 3), 0)
	end)
end
