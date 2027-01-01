-- Which Robux passes a player has, from attributes set by the server: "Pass_<key>" when they own one
-- and "PassOff_<key>" when they have switched it off. Keys are in Config.RobuxShop.
local Passes = {}

function Passes.owns(player: Player, key: string): boolean
	return player:GetAttribute("Pass_" .. key) == true
end

function Passes.isUsing(player: Player, key: string): boolean
	return Passes.owns(player, key) and player:GetAttribute("PassOff_" .. key) ~= true
end

-- How much a doubling pass multiplies by.
function Passes.getBoost(player: Player, key: string): number
	return if Passes.owns(player, key) then 2 else 1
end

-- Calls back whenever a pass is bought, or switched on or off.
function Passes.onChange(player: Player, key: string, callback: () -> ())
	player:GetAttributeChangedSignal("Pass_" .. key):Connect(callback)
	player:GetAttributeChangedSignal("PassOff_" .. key):Connect(callback)
end

return Passes
