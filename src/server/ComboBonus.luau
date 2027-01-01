-- Bonus wins for long combos: some for every few tricks, and more each time.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataService = require(script.Parent.Services.DataService)
local getBestPayout = require(script.Parent.getBestPayout)
local Shared = ReplicatedStorage.Shared
local Combos = require(Shared.Combos)

local PRIZE_PAYOUTS = 0.05 -- times the player's best section (see getBestPayout) and the bonus's size
local BIGGEST_BONUS = 5 -- bonuses in the same combo stop growing here

local ComboBonus = {}

-- Call this after every trick in a combo. The count is how many there have been so far.
function ComboBonus.pay(player: Player, count: number, position: Vector3)
	if count % Combos.SHORTEST ~= 0 then
		return
	end
	local size = math.min(count / Combos.SHORTEST, BIGGEST_BONUS)
	local prize = math.max(math.round(getBestPayout(player) * PRIZE_PAYOUTS * size), size)
	DataService.addWins(player, prize)
	Shared.Remotes.SmallWin:FireClient(player, position, prize)
end

return ComboBonus
