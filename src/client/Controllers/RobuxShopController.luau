-- The Robux shop: a window opened from a button at the side of the screen, and a circle in the lobby
-- for each item, which offers it to players who stand still on it. Nothing is offered otherwise.
-- Circles are parts tagged "RobuxCircle" with an "Item" attribute matching a Key in RobuxShop.
-- The server hands everything over (see RobuxShopService).
local CollectionService = game:GetService("CollectionService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Passes = require(Shared:WaitForChild("Passes"))
local RobuxShop = require(Shared:WaitForChild("Config"):WaitForChild("RobuxShop"))
local Remotes = Shared:WaitForChild("Remotes")
local usePass = Remotes:WaitForChild("UsePass") :: RemoteEvent
local testPurchase = Remotes:WaitForChild("TestPurchase") :: RemoteEvent
local ProductDisplay = require(script.Parent.Parent:WaitForChild("ProductDisplay"))
local SideBar = require(script.Parent.Parent:WaitForChild("SideBar"))
local StoreWindow = require(script.Parent.Parent:WaitForChild("StoreWindow"))
local Theme = require(script.Parent.Parent:WaitForChild("Theme"))

local ROBUX = utf8.char(0xE002) -- the Robux symbol in Roblox's fonts
local RETRY_SECONDS = 5
local CIRCLE_TAG = "RobuxCircle"
local HOLD_SECONDS = 1.2 -- standing still on a circle for this long, so that walking over it is safe
local CIRCLE_REACH = 6 -- how far above a circle still counts as being on it
local PRODUCT_HEIGHT = 7.9 -- where the feet of a real product go, just over the words
local SIGN_HEIGHT = 7 -- how far above a circle the middle of its sign floats
local FILL_COLOR = Color3.fromRGB(255, 240, 200)

-- One item, shared by its row in the window and its circle.
type Offer = {
	item: RobuxShop.Item,
	getText: () -> string,
	isAvailable: () -> boolean,
	buy: () -> (),
	onChange: (() -> ()) -> (), -- calls back whenever the other answers might have changed
}

local RobuxShopController = {}

local function canShow(item: RobuxShop.Item): boolean
	return item.Id ~= 0 or RunService:IsStudio()
end

-- The price for this player, which can depend on where they live. Yields, and returns nil if it
-- isn't for sale.
local function getPrice(item: RobuxShop.Item): number?
	local infoType = if item.Kind == "Pass" then Enum.InfoType.GamePass else Enum.InfoType.Product
	while true do
		local worked, info = pcall(function()
			return MarketplaceService:GetProductInfoAsync(item.Id, infoType)
		end)
		if worked then
			return if info.IsForSale == false then nil else info.PriceInRobux
		end
		task.wait(RETRY_SECONDS)
	end
end

local function createOffer(player: Player, item: RobuxShop.Item): Offer
	local isTest = item.Id == 0
	local price: number? = nil
	local priceText = if isTest then "🔧 🆓" else "⏳"
	local callbacks: { () -> () } = {}
	local function changed()
		for _, callback in callbacks do
			callback()
		end
	end

	-- A show can't be started while one is on, and wins can't be given if progress isn't saving.
	local function isAvailable(): boolean
		if Passes.owns(player, item.Key) then
			return false
		end
		if item.Key == "StartShow" and not Workspace:GetAttribute("ShowNextAt") then
			return false
		end
		local needsSaving = item.Kind == "Product" and not isTest
		return (isTest or price ~= nil) and not (needsSaving and player:GetAttribute("NotSaving"))
	end

	Passes.onChange(player, item.Key, changed)
	player:GetAttributeChangedSignal("NotSaving"):Connect(changed)
	Workspace:GetAttributeChangedSignal("ShowNextAt"):Connect(changed)
	if not isTest then
		task.spawn(function()
			price = getPrice(item)
			priceText = if price then `{ROBUX} {price}` else "🔒"
			changed()
		end)
	end

	return {
		item = item,
		getText = function()
			return if Passes.owns(player, item.Key) then "✅" else priceText
		end,
		isAvailable = isAvailable,
		buy = function() -- Roblox shows the price and asks before taking anything
			if not isAvailable() then
				return
			elseif isTest then
				testPurchase:FireServer(item.Key)
			elseif item.Kind == "Pass" then
				MarketplaceService:PromptGamePassPurchase(player, item.Id)
			else
				MarketplaceService:PromptProductPurchase(player, item.Id)
			end
		end,
		onChange = function(callback)
			table.insert(callbacks, callback)
		end,
	}
end

local function addRow(player: Player, list: ScrollingFrame, order: number, offer: Offer)
	local item = offer.item
	local button, fill = StoreWindow.createRow(list, order, {
		name = item.Name,
		icon = item.Icon,
		detail = item.Detail,
		color = item.Color,
		accent = item.Accent,
		rainbow = item.Rainbow,
	})
	local track = fill.Parent :: Frame
	track.Visible = false -- nothing to save up for

	local function refresh()
		local isOff = Passes.owns(player, item.Key) and not Passes.isUsing(player, item.Key)
		button.Text = if isOff then "👆" else offer.getText()
		button.BackgroundColor3 = if isOff
			then Theme.BLUE
			elseif offer.isAvailable() then Theme.GREEN
			else Theme.GREY
		button.AutoButtonColor = offer.isAvailable()
			or (item.CanSwitch == true and Passes.owns(player, item.Key))
	end
	button.Activated:Connect(function()
		if not Passes.owns(player, item.Key) then
			offer.buy()
		elseif item.CanSwitch then
			usePass:FireServer(item.Key, not Passes.isUsing(player, item.Key))
		end
	end)
	offer.onChange(refresh)
	refresh()
end

local function addSign(player: Player, circle: BasePart, offer: Offer)
	-- Offsets on a sign turn with its part, and circles lie on their side, so this holds it up.
	local holder = Instance.new("Attachment")
	holder.Name = "SignHolder"
	holder.Parent = circle
	holder.WorldPosition = circle.Position + Vector3.yAxis * SIGN_HEIGHT

	local gui = Instance.new("BillboardGui")
	gui.Name = "Sign"
	gui.Size = UDim2.fromScale(4.7, 4.2)
	gui.MaxDistance = 80
	local function addLine(top: number, height: number, text: string, color: Color3): TextLabel
		local label = Instance.new("TextLabel")
		label.Position = UDim2.fromScale(0, top)
		label.Size = UDim2.fromScale(1, height)
		label.BackgroundTransparency = 1
		label.TextColor3 = color
		label.TextStrokeTransparency = 0.3
		label.Font = Theme.FONT
		label.TextScaled = true
		label.Text = text
		label.Parent = gui
		return label
	end
	local item = offer.item
	if ProductDisplay.has(item.Key) then
		local feet = circle.Position + Vector3.yAxis * PRODUCT_HEIGHT
		ProductDisplay.show(item.Key, feet, circle)
	else
		addLine(0, 0.36, item.Icon, Theme.TEXT)
	end
	addLine(0.36, 0.25, item.SignTitle, Theme.YELLOW)
	addLine(0.61, 0.16, item.SignText, Theme.TEXT)
	local price = addLine(0.78, 0.22, "", Theme.TEXT)
	local function refresh()
		local isOwned = Passes.owns(player, item.Key)
		price.Text = if isOwned
			then "✅ Yours"
			elseif item.Id == 0 then "Free test"
			else offer.getText()
	end
	offer.onChange(refresh)
	refresh()
	gui.Parent = holder
end

-- Fills in the circle the player is standing still on, then offers its item, once for each visit.
local function watchCircles(player: Player, circles: { [BasePart]: Offer })
	local fill = Instance.new("Part")
	fill.Name = "CircleFill"
	fill.Shape = Enum.PartType.Cylinder
	fill.Anchored = true
	fill.CanCollide = false
	fill.CanTouch = false
	fill.CanQuery = false
	fill.CastShadow = false
	fill.Color = FILL_COLOR
	fill.Material = Enum.Material.SmoothPlastic

	local current: BasePart? = nil
	local stillFor = 0
	local wasOffered = false
	RunService.Heartbeat:Connect(function(deltaTime)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = humanoid and humanoid.RootPart
		local found: BasePart? = nil
		if humanoid and root and humanoid.Health > 0 and not root.Anchored then
			for circle in circles do
				local offset = root.Position - circle.Position
				local across = offset * Vector3.new(1, 0, 1)
				if
					across.Magnitude <= circle.Size.Y / 2
					and offset.Y >= 0
					and offset.Y <= CIRCLE_REACH
				then
					found = circle
				end
			end
		end
		if found ~= current then
			current, stillFor, wasOffered = found, 0, false
		end

		local offer = current and circles[current]
		if
			not current
			or not offer
			or not humanoid
			or wasOffered
			or humanoid.MoveDirection.Magnitude > 0
			or not offer.isAvailable()
		then
			stillFor = 0
			fill.Parent = nil
			return
		end
		stillFor += deltaTime
		local width = current.Size.Y * math.min(stillFor / HOLD_SECONDS, 1)
		fill.Size = Vector3.new(current.Size.X, width, width)
		fill.CFrame = current.CFrame + Vector3.yAxis * 0.03
		fill.Parent = Workspace
		if stillFor >= HOLD_SECONDS then
			wasOffered = true
			offer.buy()
		end
	end)
end

function RobuxShopController.start()
	local player = Players.LocalPlayer
	local offers: { Offer } = {}
	for _, item in RobuxShop do
		if canShow(item) then
			table.insert(offers, createOffer(player, item))
		end
	end

	local circles: { [BasePart]: Offer } = {}
	local function setUpCircle(circle: Instance)
		for _, offer in offers do
			if circle:IsA("BasePart") and offer.item.Key == circle:GetAttribute("Item") then
				circles[circle] = offer
				addSign(player, circle, offer)
				return
			end
		end
		local model = circle.Parent
		if model and model:IsA("Model") then
			model:Destroy() -- not for sale yet
		end
	end
	CollectionService:GetInstanceAddedSignal(CIRCLE_TAG):Connect(setUpCircle)
	CollectionService:GetInstanceRemovedSignal(CIRCLE_TAG):Connect(function(circle)
		circles[circle :: BasePart] = nil
	end)
	for _, circle in CollectionService:GetTagged(CIRCLE_TAG) do
		setUpCircle(circle)
	end
	if #offers == 0 then
		return
	end
	watchCircles(player, circles)

	local gui = Instance.new("ScreenGui")
	gui.Name = "RobuxShop"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 10
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")
	local window, message, list = StoreWindow.createWindow(gui, `🛍️ {ROBUX} Robux Shop`)
	message.Text = "These cost Robux. Ask a grown-up first!"
	for order, offer in offers do
		addRow(player, list, order, offer)
	end

	local openButton = SideBar.addButton("🛍️", Theme.GREEN, 4)
	openButton.Activated:Connect(function()
		window.Visible = not window.Visible
		if window.Visible then
			Theme.pop(window, 0.85)
		end
	end)
end

return RobuxShopController
