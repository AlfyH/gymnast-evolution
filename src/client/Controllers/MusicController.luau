-- Plays soft background music, one track after another, with a button that turns it on and off.
-- It gets quieter while something is being read aloud.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Speech = require(script.Parent.Parent:WaitForChild("Speech"))

-- Instrumental tracks from APM, which Roblox licenses for any game to use.
local TRACKS = {
	1848233947, -- Light As A Feather
	1839580471, -- Happy Forever Ukulele
	1847612576, -- Cupcake Waltz
	9044626425, -- Bounce Round Bends
	9040050371, -- Twinkle Twinkle
}
local VOLUME = 0.15
local SPEAKING_VOLUME = 0.04
local FADE_PER_SECOND = 0.2
local LOAD_SECONDS = 10 -- skip a track that takes longer than this
local GAP_SECONDS = 1.5 -- between tracks

local MusicController = {}

local function playTracks(sound: Sound)
	local index = math.random(#TRACKS)
	while true do
		sound.SoundId = `rbxassetid://{TRACKS[index]}`
		local waited = 0
		while not sound.IsLoaded and waited < LOAD_SECONDS do
			waited += task.wait(0.1)
		end
		if sound.IsLoaded then
			sound.TimePosition = 0
			sound:Play()
			while sound.IsPlaying do
				task.wait(0.5)
			end
		else
			warn(`Could not load music track {TRACKS[index]}`)
		end
		index = index % #TRACKS + 1
		task.wait(GAP_SECONDS)
	end
end

function MusicController.start()
	local enabled = true

	local sound = Instance.new("Sound")
	sound.Name = "Music"
	sound.Volume = 0
	sound.Parent = SoundService

	local gui = Instance.new("ScreenGui")
	gui.Name = "Music"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local button = Instance.new("TextButton")
	button.Name = "MusicButton"
	button.Position = UDim2.new(0, 74, 0.35, -62) -- beside the reading aloud button
	button.Size = UDim2.fromOffset(54, 54)
	button.BackgroundColor3 = Color3.fromRGB(30, 30, 45)
	button.BackgroundTransparency = 0.25
	button.TextSize = 30
	button.Text = "🎵"
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = button
	local cross = Instance.new("TextLabel") -- over the note while the music is off
	cross.Size = UDim2.fromScale(1, 1)
	cross.BackgroundTransparency = 1
	cross.TextSize = 38
	cross.Text = "🚫"
	cross.Visible = false
	cross.Parent = button
	button.Activated:Connect(function()
		enabled = not enabled
		cross.Visible = not enabled
	end)
	button.Parent = gui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	RunService.Heartbeat:Connect(function(deltaTime)
		local target = if not enabled
			then 0
			elseif Speech.isSpeaking() then SPEAKING_VOLUME
			else VOLUME
		local step = FADE_PER_SECOND * deltaTime
		sound.Volume += math.clamp(target - sound.Volume, -step, step)
	end)
	task.spawn(playTracks, sound)
end

return MusicController
