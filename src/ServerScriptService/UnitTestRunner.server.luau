--!strict
-- Manual test entry point. Keep Disabled=true through the adjacent Rojo metadata file.
local ServerStorage = game:GetService("ServerStorage")
require(ServerStorage:WaitForChild("UnitTest"):WaitForChild("RunUnitTest"))()
