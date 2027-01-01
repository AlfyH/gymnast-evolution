-- Client entry point: loads every module in Controllers, then calls its start().
local Controllers = script.Parent:WaitForChild("Controllers")

for _, module in Controllers:GetChildren() do
	if module:IsA("ModuleScript") then
		local controller = require(module)
		task.spawn(controller.start)
	end
end
