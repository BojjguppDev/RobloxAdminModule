-- SERVICES
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local Debris = game:GetService("Debris")	

local admin = {}
admin.Admins = {496861222}
admin.Prefix = ":" -- What to put before the command

local BanStore = DataStoreService:GetDataStore("AdminBans") -- For Player Babs

-- Gets the user Id from their name
local function GetUserId(name: string): number?
	local success, result = pcall(Players.GetUserIdFromNameAsync, Players, name)
	if success then
		return result
	end
	return nil
end

-- checks for players humanoid and if there is it returns it
local function GetHumanoid(player: Player): Humanoid?
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

-- Gets the player object from the players name also checks for keywords like all
local function GetPlayersFromString(name: string, executor: Player): {Player}
	local lowered = name:lower()

	if lowered == "all" then
		return Players:GetPlayers()
	elseif lowered == "others" then
		local list = {}
		for _, player in Players:GetPlayers() do
			if player ~= executor then
				table.insert(list, player)
			end
		end
		return list
	elseif lowered == "me" then
		return {executor}
	end

	for _, player in Players:GetPlayers() do
		if player.Name:lower() == lowered then
			return {player}
		end
	end

	return {}
end

--looks at admin table and returns if the user is an admin
function admin.IsAdmin(player: Player): boolean
	return table.find(admin.Admins, player.UserId) ~= nil
end

--Adds player to the ban data store
local function BanUser(userId: number, reason: string, bannedBy: Player): boolean
	local success = pcall(function()
		BanStore:SetAsync(tostring(userId), {
			Reason = reason,
			BannedBy = bannedBy.UserId,
			Time = os.time(),
		})
	end)
	return success
end

--Checks if player is in ban data store and removes them
local function UnbanUser(userId: number): boolean
	local success = pcall(function()
		BanStore:RemoveAsync(tostring(userId))
	end)
	return success
end

--Checks if player is banned
local function CheckBan(player: Player)
	local success, data = pcall(function()
		return BanStore:GetAsync(tostring(player.UserId))
	end)

	if success and data then
		player:Kick("You are banned: " .. data.Reason)
	end
end

-- all of the commands functions
admin.Commands = {
	Kill = function(Args: {string}, Executor: Player)-- takes 1 arg and checks if they are able to be killed
		if not Args[1] then return end

		for _, target in GetPlayersFromString(Args[1], Executor) do
			local humanoid = GetHumanoid(target)
			if humanoid and humanoid.Health > 0 then
				humanoid.Health = 0
			end
		end
	end,

	Kick = function(Args: {string}, Executor: Player)-- take 1 arg and an optional second and kicks them
		if not Args[1] then return end

		for _, target in GetPlayersFromString(Args[1], Executor) do
			target:Kick(Args[2] or "No reason given")
		end
	end,

	Ban = function(Args: {string}, Executor: Player)-- Takes 2 args and checks for the user and kicks them if they are online and if not just adds them to the data store
		if not Args[1] then return end

		local userId = GetUserId(Args[1])
		if not userId then
			warn("Ban: no Roblox user named " .. Args[1])
			return
		end

		if table.find(admin.Admins, userId) then return end

		local reason = Args[2] or "No reason given"
		if BanUser(userId, reason, Executor) then
			local online = Players:GetPlayerByUserId(userId)
			if online then
				online:Kick("You were banned: " .. reason)
			end
		end
	end,

	Unban = function(Args: {string}, Executor: Player)-- checks for user and unbans
		if not Args[1] then return end

		local userId = GetUserId(Args[1])
		if userId then
			UnbanUser(userId)
		end
	end,

	Bring = function(Args: {string}, Executor: Player) -- takes another player and tps them to the executors location
		if not Args[1] then return end

		local character = Executor.Character
		if not character then return end

		local destination = character:GetPivot() * CFrame.new(0, 0, -5)

		for _, target in GetPlayersFromString(Args[1], Executor) do
			if target ~= Executor and target.Character then
				target.Character:PivotTo(destination)
			end
		end
	end,
	
	To = function(Args: {string}, Executor: Player) -- moves the executor to the location of the selected player
		if not Args[1] then return end
		
		local character = Executor.Character
		if not character then return end

		for _, target in GetPlayersFromString(Args[1], Executor) do
			if target ~= Executor and target.Character then
				character:PivotTo(target.Character:GetPivot())
			end
		end
	end,
	
	Explode = function(Args: {string}, Executor: Player) -- Creates an explosion at the selected players location
		if not Args[1] then return end

		for _, target in GetPlayersFromString(Args[1], Executor) do
			local character = target.Character
			if not character then continue end

			local explosion = Instance.new("Explosion")
			explosion.Position = character:GetPivot().Position
			explosion.BlastRadius = 10
			explosion.BlastPressure = 500000
			explosion.DestroyJointRadiusPercent = 1
			explosion.ExplosionType = Enum.ExplosionType.NoCraters
			explosion.Parent = workspace

			Debris:AddItem(explosion, 3)
		end
	end,
}

-- all info for when parsing the command like the name and how many arguments are expected
admin.CommandInfo = {
	Kill = { Name = "Kill", ArgCount = 1 },
	Kick = { Name = "Kick", ArgCount = 2 },
	Ban = { Name = "Ban", ArgCount = 2 },
	Unban = { Name = "Unban", ArgCount = 1 },
	Bring = { Name = "Bring", ArgCount = 1 },
	To = { Name = "To", ArgCount = 1},
	Explode = { Name = "Explode", ArgCount = 1 },
}

--searches the command info table for a certain command
local function FindCommand(name: string): string?
	for commandName in admin.CommandInfo do
		if commandName:lower() == name:lower() then
			return commandName
		end
	end
	return nil
end

--Checks for prefix removes it and sees what command it is then seperates the string accordingly 
function admin.Parse(message: string): (string?, {string}?)
	message = message:gsub("^%s*/[eE]%s+", "") -- idk how but this is the /e ignore

	if message:sub(1, #admin.Prefix) ~= admin.Prefix then
		return nil, nil
	end

	local words = {}
	for word in message:sub(#admin.Prefix + 1):gmatch("%S+") do
		table.insert(words, word)
	end

	local typedName = table.remove(words, 1)
	if not typedName then return nil, nil end

	local commandName = FindCommand(typedName)
	if not commandName then return nil, nil end

	local argCount = admin.CommandInfo[commandName].ArgCount
	local args = {}

	if argCount > 0 then
		for i = 1, math.min(argCount - 1, #words) do
			args[i] = words[i]
		end

		if #words >= argCount then
			args[argCount] = table.concat(words, " ", argCount)
		end
	end

	return commandName, args
end

--checks if executor is an admin and parses command and runs it
function admin.Run(player: Player, message: string)
	if not admin.IsAdmin(player) then return end

	local commandName, args = admin.Parse(message)
	if commandName and args then
		local command = admin.Commands[commandName]
		if command then
			command(args, player)
		end
	end
end

--starts all services
function admin.Start()
	local function setup(player: Player)
		task.spawn(CheckBan, player)
		player.Chatted:Connect(function(message)
			admin.Run(player, message)
		end)
	end

	Players.PlayerAdded:Connect(setup)
	for _, player in Players:GetPlayers() do
		task.spawn(setup, player)
	end
end

return admin
