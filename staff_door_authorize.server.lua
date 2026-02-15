local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local TextChatService = game:GetService("TextChatService")

local OWNER_NAME = "JJthest453"
local DOOR_NAME = "StaffDoor"

local AUTH_GROUP = "Authorized"
local DOOR_GROUP = "StaffDoorGroup"
local COMMAND_ALIAS = "/doorauthorize"

local doorInstance = workspace:WaitForChild(DOOR_NAME)

local function registerCollisionGroup(groupName)
	pcall(function()
		PhysicsService:RegisterCollisionGroup(groupName)
	end)
end

local function setCollisionGroupOnParts(root, groupName)
	if root:IsA("BasePart") then
		root.CollisionGroup = groupName
	end

	for _, obj in ipairs(root:GetDescendants()) do
		if obj:IsA("BasePart") then
			obj.CollisionGroup = groupName
		end
	end
end

registerCollisionGroup(AUTH_GROUP)
registerCollisionGroup(DOOR_GROUP)
PhysicsService:CollisionGroupSetCollidable(AUTH_GROUP, DOOR_GROUP, false)

setCollisionGroupOnParts(doorInstance, DOOR_GROUP)

local authorizedPlayers = {}

local function applyCollisionGroupToCharacter(character, groupName)
	setCollisionGroupOnParts(character, groupName)

	character.DescendantAdded:Connect(function(obj)
		if obj:IsA("BasePart") then
			obj.CollisionGroup = groupName
		end
	end)
end

local function sendSystemMessage(colorHex, message)
	local textChannels = TextChatService:FindFirstChild("TextChannels")
	local generalChannel = textChannels and textChannels:FindFirstChild("RBXGeneral")

	if generalChannel then
		generalChannel:DisplaySystemMessage(string.format("<b><font color=\"%s\">%s</font></b>", colorHex, message))
		return
	end

	warn(string.format("[StaffDoor] %s", message))
end

local function parseCommandTarget(rawText)
	local trimmed = string.match(rawText or "", "^%s*(.-)%s*$")
	if trimmed == "" then
		return ""
	end

	if string.sub(trimmed, 1, 1) == "/" then
		local _, afterCommand = string.match(trimmed, "^(%S+)%s*(.-)$")
		return string.match(afterCommand or "", "^%s*(.-)%s*$")
	end

	return trimmed
end

local function findPlayerByPartialName(nameInput)
	local trimmedName = string.match(nameInput or "", "^%s*(.-)%s*$")
	if trimmedName == "" then
		return nil, "Usage: /doorauthorize <playerName>"
	end

	local matches = {}
	local loweredInput = trimmedName:lower()

	for _, player in ipairs(Players:GetPlayers()) do
		if player.Name:lower():sub(1, #loweredInput) == loweredInput then
			table.insert(matches, player)
		end
	end

	if #matches == 1 then
		return matches[1]
	elseif #matches > 1 then
		return nil, "Multiple players match that name."
	else
		return nil, "No player found."
	end
end

local function authorizePlayer(player)
	if authorizedPlayers[player.UserId] then
		return
	end

	authorizedPlayers[player.UserId] = true

	if player.Character then
		applyCollisionGroupToCharacter(player.Character, AUTH_GROUP)
	end

	sendSystemMessage("#32CD32", string.format("%s has been authorized for the StaffDoor.", player.Name))
end

local function onPlayerAdded(player)
	if player.Name == OWNER_NAME then
		authorizedPlayers[player.UserId] = true
	end

	player.CharacterAdded:Connect(function(character)
		task.wait()
		if authorizedPlayers[player.UserId] then
			applyCollisionGroupToCharacter(character, AUTH_GROUP)
		end
	end)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
	onPlayerAdded(player)
end

local command = TextChatService:FindFirstChild("DoorAuthorizeCommand")
if not command then
	command = Instance.new("TextChatCommand")
	command.Name = "DoorAuthorizeCommand"
	command.PrimaryAlias = COMMAND_ALIAS
	command.Parent = TextChatService
end

command.Triggered:Connect(function(textSource, unfilteredText)
	if not textSource then
		return
	end

	local issuingPlayer = Players:GetPlayerByUserId(textSource.UserId)
	if not issuingPlayer then
		return
	end

	if issuingPlayer.Name ~= OWNER_NAME then
		return
	end

	local targetName = parseCommandTarget(unfilteredText)
	local targetPlayer, errorMessage = findPlayerByPartialName(targetName)
	if not targetPlayer then
		sendSystemMessage("#FF0000", errorMessage)
		return
	end

	authorizePlayer(targetPlayer)
end)
