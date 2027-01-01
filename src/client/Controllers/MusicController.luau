-- Plays soft background music, one track after another, with a button that turns it on and off.
-- During show time, circus music takes its place for everyone who isn't on the track. See ShowService.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local TrickFloor = require(Shared:WaitForChild("TrickFloor"))
local SideBar = require(script.Parent.Parent:WaitForChild("SideBar"))
local Theme = require(script.Parent.Parent:WaitForChild("Theme"))

-- Instrumental tracks from APM, which Roblox licenses for any game to use.
local TRACKS = {
	1848233947, -- Light As A Feather
	1839580471, -- Happy Forever Ukulele
	1847612576, -- Cupcake Waltz
	9044626425, -- Bounce Round Bends
}
-- Also from APM. The second is only for if the first can't be loaded.
local SHOW_TRACKS = {
	1840443935, -- Entry Of The Gladiators
	1835924107, -- Happy Circus
}
local VOLUME = 0.15
local SHOW_VOLUME = 0.25
local FADE_PER_SECOND = 0.2
local LOAD_SECONDS = 10 -- skip a track that takes longer than this
local GAP_SECONDS = 1.5 -- between tracks

local MusicController = {}

local function createSound(name: string): Sound
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.Volume = 0
	sound.Parent = SoundService
	return sound
end

local function loadTrack(sound: Sound, track: number): boolean
	sound.SoundId = `rbxassetid://{track}`
	local waited = 0
	while not sound.IsLoaded and waited < LOAD_SECONDS do
		waited += task.wait(0.1)
	end
	if not sound.IsLoaded then
		warn(`Could not load music track {track}`)
	end
	return sound.IsLoaded
end

-- Ahead of time, so that it starts along with the countdown.
local function loadShowTrack(sound: Sound)
	for _, track in SHOW_TRACKS do
		if loadTrack(sound, track) then
			return
		end
	end
end

-- From the countdown until the end of the show, away from the track.
local function isAtShow(): boolean
	if not (Workspace:GetAttribute("ShowStartsAt") or Workspace:GetAttribute("ShowEndsAt")) then
		return false
	end
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and root:IsA("BasePart") and TrickFloor.isFreeChoice(root.Position)
end

local function playTracks(sound: Sound)
	local index = math.random(#TRACKS)
	while true do
		if loadTrack(sound, TRACKS[index]) then
			sound.TimePosition = 0
			sound:Play()
			while sound.IsPlaying do
				task.wait(0.5)
			end
		end
		index = index % #TRACKS + 1
		task.wait(GAP_SECONDS)
	end
end

function MusicController.start()
	local enabled = true

	local sound = createSound("Music")
	local showSound = createSound("ShowMusic")
	showSound.Looped = true

	local button = SideBar.addButton("🎵", Theme.BLUE, 3)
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
		button.BackgroundColor3 = if enabled then Theme.BLUE else Theme.GREY
	end)

	RunService.Heartbeat:Connect(function(deltaTime)
		local step = FADE_PER_SECOND * deltaTime
		local function fade(music: Sound, target: number)
			music.Volume += math.clamp(target - music.Volume, -step, step)
		end
		-- The normal music carries on if there's no show music to play.
		local showOn = showSound.IsLoaded and isAtShow()
		fade(sound, if enabled and not showOn then VOLUME else 0)
		fade(showSound, if enabled and showOn then SHOW_VOLUME else 0)
		if showOn and not showSound.IsPlaying then
			showSound.TimePosition = 0
			showSound:Play()
		elseif not showOn and showSound.IsPlaying and showSound.Volume == 0 then
			showSound:Stop()
		end
	end)
	task.spawn(loadShowTrack, showSound)
	task.spawn(playTracks, sound)
end

return MusicController
