-- Reads short phrases aloud, for players who can't read yet. Players can turn it off.
-- Roblox limits how many new phrases can be made each minute, so finished ones are kept and
-- reused, and a phrase is skipped if there have been too many new ones.
local SoundService = game:GetService("SoundService")

local VOICE_ID = "4" -- American woman
local VOLUME = 1
local LATE_SECONDS = 4 -- too late to be worth saying
local NEW_PER_MINUTE = 5

local Speech = {}
local enabled = true
local output: AudioDeviceOutput? = nil
local phrases: { [string]: any } = {} -- AudioTextToSpeech, by text
local newTimes: { number } = {}
local current: any = nil

local function createPhrase(text: string): any
	while newTimes[1] and os.clock() - newTimes[1] > 60 do
		table.remove(newTimes, 1)
	end
	if #newTimes >= NEW_PER_MINUTE then
		return nil
	end
	table.insert(newTimes, os.clock())

	local speaker = output
	if not speaker then
		speaker = Instance.new("AudioDeviceOutput")
		speaker.Parent = SoundService
		output = speaker
	end
	local phrase = Instance.new("AudioTextToSpeech" :: any) :: any
	phrase.Text = text
	phrase.VoiceId = VOICE_ID
	phrase.Volume = VOLUME
	phrase.Parent = SoundService
	local wire = Instance.new("Wire")
	wire.SourceInstance = phrase
	wire.TargetInstance = speaker
	wire.Parent = phrase
	return phrase
end

function Speech.say(text: string)
	if not enabled then
		return
	end
	task.spawn(function()
		-- Speech is an extra, so the game carries on quietly if Roblox can't provide it.
		local worked, problem = pcall(function()
			local phrase = phrases[text] or createPhrase(text)
			if not phrase then
				return
			end
			phrases[text] = phrase
			if current then
				current:Pause()
			end
			current = phrase

			local asked = os.clock()
			if not phrase.IsLoaded then
				phrase:LoadAsync()
			end
			local isLate = os.clock() - asked > LATE_SECONDS
			if phrase.IsLoaded and not isLate and current == phrase and enabled then
				phrase.TimePosition = 0
				phrase:Play()
			end
		end)
		if not worked then
			warn(`Could not read aloud: {problem}`)
		end
	end)
end

function Speech.isSpeaking(): boolean
	return current ~= nil and current.IsPlaying == true
end

function Speech.isEnabled(): boolean
	return enabled
end

function Speech.setEnabled(value: boolean)
	enabled = value
	if not value and current then
		pcall(function()
			current:Pause()
		end)
		current = nil
	end
end

return Speech
