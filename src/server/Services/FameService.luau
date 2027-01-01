-- The Wall of Fame behind the leotards: the strongest players and the best show scores, across every
-- server. Boards are parts tagged "FameBoard" with a "Board" attribute, "Strength" or "Show".
-- Players who are here now are always counted, so the boards still work if nothing can be loaded.
local CollectionService = game:GetService("CollectionService")
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataService = require(script.Parent.DataService)
local formatNumber = require(ReplicatedStorage.Shared.formatNumber)

local BOARD_TAG = "FameBoard"
local PLACES = 5
local REFRESH_SECONDS = 5 -- for players in this server
local SYNC_SECONDS = 90 -- for saving, and for loading everyone else
local PIXELS_PER_STUD = 40

local ICONS = { Strength = "💪", Show = "💯" }
local MEDALS = { "🥇", "🥈", "🥉", "⭐", "⭐" }
local GOLD = Color3.fromRGB(255, 205, 70)
local CARD = Color3.fromRGB(104, 64, 134)
local WHITE = Color3.new(1, 1, 1)

type Scores = { [number]: number } -- by user Id
type Entry = { userId: number, score: number }
type Card = { face: ImageLabel, name: TextLabel, score: TextLabel, shown: string }

local FameService = {}
local saved: { [string]: Scores } = { Strength = {}, Show = {} } -- the best from every server
local written: { [string]: Scores } = { Strength = {}, Show = {} } -- what this server last saved
local bestShows: Scores = {} -- in this server
local names: { [number]: string } = {}
local boards: { [BasePart]: { Card } } = {}
local hasWarned = false

-- While testing, scores go on a separate wall, so that the real one starts out fair.
local function getStore(board: string): OrderedDataStore
	local prefix = if DataService.isTesting() then "FameTest_" else "Fame_"
	return DataStoreService:GetOrderedDataStore(prefix .. board)
end

local function try(callback: () -> ()): boolean
	local worked, problem = pcall(callback)
	if not worked and not hasWarned then
		hasWarned = true
		warn(`The Wall of Fame only shows players in this server for now: {problem}`)
	end
	return worked
end

-- A score of 0 is only saved over an older one.
local function save(board: string, userId: number, score: number)
	local last = written[board][userId]
	if userId <= 0 or last == score or (score <= 0 and not last) then
		return
	end
	local worked = try(function()
		local store = getStore(board)
		if board == "Show" then
			store:UpdateAsync(tostring(userId), function(best)
				return math.max(tonumber(best) or 0, score)
			end)
		else
			store:SetAsync(tostring(userId), score)
		end
	end)
	if worked then
		written[board][userId] = score
	end
end

local function savePlayer(player: Player, strength: number)
	save("Strength", player.UserId, strength)
	local show = bestShows[player.UserId]
	if show then
		save("Show", player.UserId, show)
	end
end

local function load(board: string)
	try(function()
		local page = getStore(board):GetSortedAsync(false, PLACES):GetCurrentPage()
		local scores: Scores = {}
		for _, item in page do
			local userId = tonumber(item.key)
			if userId then
				scores[userId] = item.value
			end
		end
		saved[board] = scores
	end)
end

-- Best first.
local function getTop(board: string): { Entry }
	local scores = table.clone(saved[board])
	if board == "Strength" then
		for _, player in Players:GetPlayers() do
			local strength = DataService.getFameStrength(player)
			if strength then
				scores[player.UserId] = strength
			end
		end
	else
		for userId, score in bestShows do
			scores[userId] = math.max(scores[userId] or 0, score)
		end
	end

	local top: { Entry } = {}
	for userId, score in scores do
		if score > 0 then
			table.insert(top, { userId = userId, score = score })
		end
	end
	table.sort(top, function(a, b)
		if a.score ~= b.score then
			return a.score > b.score
		end
		return a.userId < b.userId
	end)
	for index = #top, PLACES + 1, -1 do
		top[index] = nil
	end
	return top
end

local function getName(userId: number): string
	local player = Players:GetPlayerByUserId(userId)
	if player then
		names[userId] = player.Name
	elseif not names[userId] then
		local worked, name = pcall(function()
			return Players:GetNameFromUserIdAsync(userId)
		end)
		if not worked then
			return ""
		end
		names[userId] = name
	end
	return names[userId]
end

local function createLabel(parent: Instance, text: string, top: number, height: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Position = UDim2.fromScale(0.04, top)
	label.Size = UDim2.fromScale(0.92, height)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextColor3 = WHITE
	label.TextScaled = true
	label.Text = text
	label.Parent = parent
	return label
end

-- From top to bottom: a medal, the player's face, their name and their score.
local function createCard(gui: Instance, place: number): Card
	local frame = Instance.new("Frame")
	frame.Name = `Place{place}`
	frame.Position = UDim2.fromScale(0.145 + (place - 1) * 0.17, 0.04)
	frame.Size = UDim2.fromScale(0.16, 0.92)
	frame.BackgroundColor3 = CARD
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 16)
	corner.Parent = frame

	createLabel(frame, MEDALS[place], 0.03, 0.19)
	local face = Instance.new("ImageLabel")
	face.Name = "Face"
	face.AnchorPoint = Vector2.new(0.5, 0)
	face.Position = UDim2.fromScale(0.5, 0.23)
	face.Size = UDim2.fromScale(0.94, 0.42)
	face.ScaleType = Enum.ScaleType.Fit
	face.BackgroundTransparency = 1
	face.Parent = frame
	local name = createLabel(frame, "", 0.67, 0.12)
	local score = createLabel(frame, "❔", 0.8, 0.17)
	score.TextColor3 = GOLD
	frame.Parent = gui
	return { face = face, name = name, score = score, shown = "" }
end

local function setUpBoard(board: Instance)
	local icon = ICONS[board:GetAttribute("Board") :: string]
	if not icon or not board:IsA("BasePart") then
		warn(`{board:GetFullName()} needs a Board attribute of Strength or Show`)
		return
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Fame"
	gui.Face = Enum.NormalId.Right -- towards the shop
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PIXELS_PER_STUD
	local label = createLabel(gui, icon, 0.25, 0.5)
	label.Position = UDim2.fromScale(0.01, 0.25)
	label.Size = UDim2.fromScale(0.125, 0.5)
	local cards = {}
	for place = 1, PLACES do
		cards[place] = createCard(gui, place)
	end
	gui.Parent = board
	boards[board] = cards
end

local function refresh()
	for board, cards in boards do
		local top = getTop(board:GetAttribute("Board") :: string)
		for place, card in cards do
			local entry = top[place]
			local name = if entry then getName(entry.userId) else ""
			local shown = if entry then `{entry.userId} {name} {entry.score}` else ""
			if card.shown ~= shown then
				card.shown = shown
				card.face.Image = if entry
					then `rbxthumb://type=AvatarHeadShot&id={entry.userId}&w=150&h=150`
					else ""
				card.name.Text = name
				card.score.Text = if entry then formatNumber(entry.score) else "❔"
			end
		end
	end
end

-- What a player scored in a show. Only their best one counts.
function FameService.addShowScore(player: Player, points: number)
	local userId = player.UserId
	bestShows[userId] = math.max(bestShows[userId] or 0, math.floor(points))
end

local function sync()
	for _, player in Players:GetPlayers() do
		local strength = DataService.getFameStrength(player)
		if strength then
			savePlayer(player, strength)
		end
	end
	for board in saved do
		load(board)
	end
end

function FameService.start()
	for _, board in CollectionService:GetTagged(BOARD_TAG) do
		setUpBoard(board)
	end
	-- Someone who leaves between saves is saved by what the wall last knew about them.
	local lastStrength: { [Player]: number } = {}
	Players.PlayerRemoving:Connect(function(player)
		local strength = DataService.getFameStrength(player) or lastStrength[player]
		lastStrength[player] = nil
		if strength then
			savePlayer(player, strength)
			saved.Strength[player.UserId] = strength -- keeps them up until the next load
		end
	end)

	task.spawn(function()
		while true do
			sync()
			task.wait(SYNC_SECONDS)
		end
	end)
	while true do
		for _, player in Players:GetPlayers() do
			lastStrength[player] = DataService.getFameStrength(player)
		end
		refresh()
		task.wait(REFRESH_SECONDS)
	end
end

return FameService
