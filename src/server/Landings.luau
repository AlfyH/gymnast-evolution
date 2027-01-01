-- Tells other services whenever a player finishes something outside the track: landing a trick, or
-- getting off equipment such as the swinging rings. The name is the trick's Id or the equipment's.
type Callback = (player: Player, name: string, position: Vector3) -> ()

local Landings = {}
local callbacks: { Callback } = {}

function Landings.connect(callback: Callback)
	table.insert(callbacks, callback)
end

function Landings.fire(player: Player, name: string, position: Vector3)
	for _, callback in callbacks do
		task.spawn(callback, player, name, position)
	end
end

return Landings
