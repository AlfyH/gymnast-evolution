-- Server entry point: loads every module in Services, then calls its start().
local Services = script.Parent.Services

for _, module in Services:GetChildren() do
	if module:IsA("ModuleScript") then
		local service = require(module)
		task.spawn(service.start)
	end
end
