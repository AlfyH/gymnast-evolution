-- Client entry point: loads every module in Controllers, then calls its start().
local Controllers = script.Parent:WaitForChild("Controllers")

for _, module in Controllers:GetChildren() do
	if module:IsA("ModuleScript") then
		-- Each loads on its own, so that one getting stuck doesn't stop the others.
		task.spawn(function()
			local controller = require(module) :: any
			controller.start()
		end)
	end
end
