--!strict
-- Discovers and runs test cases under ServerStorage.UnitTest.Cases.
-- Usage from Studio's server DataModel: require(ServerStorage.UnitTest.RunUnitTest)(filter?, timeout?)

local ServerStorage = game:GetService("ServerStorage")

local expect = {}
function expect.equal(actual: any, expected: any)
	if actual ~= expected then
		error(string.format("expected %s, got %s", tostring(expected), tostring(actual)), 2)
	end
end
function expect.truthy(value: any)
	if not value then error(string.format("expected truthy, got %s", tostring(value)), 2) end
end
function expect.falsy(value: any)
	if value then error(string.format("expected falsy, got %s", tostring(value)), 2) end
end
function expect.near(actual: number, expected: number, tolerance: number?)
	local allowed = tolerance or 1e-6
	if math.abs(actual - expected) > allowed then
		error(string.format("expected %s within %s of %s", tostring(actual), tostring(allowed), tostring(expected)), 2)
	end
end
function expect.throws(fn: () -> ())
	local ok, err = pcall(fn)
	if ok then error("expected the function to throw", 2) end
	return tostring(err)
end

local function runOne(fn: () -> (), timeout: number): (string, number, string?)
	local finished = false
	local succeeded = false
	local failure: any = nil
	local startedAt = os.clock()
	task.spawn(function()
		succeeded, failure = pcall(fn)
		finished = true
	end)
	local waited = 0
	while not finished and waited < timeout do
		waited += task.wait()
	end
	local elapsed = math.max(waited, os.clock() - startedAt)
	if not finished then return "timeout", elapsed, string.format("exceeded %.1fs", timeout) end
	if succeeded then return "pass", elapsed, nil end
	return "fail", elapsed, tostring(failure)
end

return function(filter: string?, timeoutSeconds: number?)
	local timeout = timeoutSeconds or 5
	local totals = { run = 0, passed = 0, failed = 0 }
	local startedAt = os.clock()
	local unitTest = ServerStorage:FindFirstChild("UnitTest")
	local cases = if unitTest then unitTest:FindFirstChild("Cases") else nil
	if not cases then error("ServerStorage.UnitTest.Cases is missing") end

	for _, caseModule in ipairs(cases:GetDescendants()) do
		if caseModule:IsA("ModuleScript") and (filter == nil or string.find(caseModule.Name, filter, 1, true)) then
			local required, caseFn = pcall(require, caseModule)
			if not required or type(caseFn) ~= "function" then
				totals.run += 1
				totals.failed += 1
				warn(string.format("[FAIL] %s | case module must return a function: %s", caseModule.Name, tostring(caseFn)))
			else
				local context = { expect = expect }
				function context.test(name: string, fn: () -> ())
					totals.run += 1
					local status, elapsed, message = runOne(fn, timeout)
					if status == "pass" then
						totals.passed += 1
						print(string.format("[PASS] %s > %s (%.3fs)", caseModule.Name, name, elapsed))
					else
						totals.failed += 1
						warn(string.format("[%s] %s > %s (%.3fs) | %s", string.upper(status), caseModule.Name, name, elapsed, message))
					end
				end
				local caseBuilt, caseError = pcall(caseFn, context)
				if not caseBuilt then
					totals.run += 1
					totals.failed += 1
					warn(string.format("[FAIL] %s | error while registering cases: %s", caseModule.Name, tostring(caseError)))
				end
			end
		end
	end

	print(string.format("[SUMMARY] %d run, %d passed, %d failed, %.3fs", totals.run, totals.passed, totals.failed, os.clock() - startedAt))
	return totals
end
