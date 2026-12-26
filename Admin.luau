local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")

local admin = {}
admin.Admins = {496861222}
admin.Prefix = ":"

local BanStore = DataStoreService:GetDataStore("AdminBans")

local function GetUserId(name: string): number?
	local success, result = pcall(Players.GetUserIdFromNameAsync, Players, name)
	if success then
		return result
	end
	return nil
end

local function GetHumanoid(player: Player): Humanoid?
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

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

function admin.IsAdmin(player: Player): boolean
	return table.find(admin.Admins, player.UserId) ~= nil
end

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

local function UnbanUser(userId: number): boolean
	local success = pcall(function()
		BanStore:RemoveAsync(tostring(userId))
	end)
	return success
end

local function CheckBan(player: Player)
	local success, data = pcall(function()
		return BanStore:GetAsync(tostring(player.UserId))
	end)

	if success and data then
		player:Kick("You are banned: " .. data.Reason)
	end
end

admin.Commands = {
	Kill = function(Args: {string}, Executor: Player)
		if not Args[1] then return end

		for _, target in GetPlayersFromString(Args[1], Executor) do
			local humanoid = GetHumanoid(target)
			if humanoid and humanoid.Health > 0 then
				humanoid.Health = 0
			end
		end
	end,

	Kick = function(Args: {string}, Executor: Player)
		if not Args[1] then return end

		for _, target in GetPlayersFromString(Args[1], Executor) do
			target:Kick(Args[2] or "No reason given")
		end
	end,

	Ban = function(Args: {string}, Executor: Player)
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

	Unban = function(Args: {string}, Executor: Player)
		if not Args[1] then return end

		local userId = GetUserId(Args[1])
		if userId then
			UnbanUser(userId)
		end
	end,

	Bring = function(Args: {string}, Executor: Player)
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
}

admin.CommandInfo = {
	Kill = { Name = "Kill", ArgCount = 1 },
	Kick = { Name = "Kick", ArgCount = 2 },
	Ban = { Name = "Ban", ArgCount = 2 },
	Unban = { Name = "Unban", ArgCount = 1 },
	Bring = { Name = "Bring", ArgCount = 1 },
}

local function FindCommand(name: string): string?
	for commandName in admin.CommandInfo do
		if commandName:lower() == name:lower() then
			return commandName
		end
	end
	return nil
end

function admin.Parse(message: string): (string?, {string}?)
	message = message:gsub("^%s*/[eE]%s+", "") -- ignore a leading /e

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
		-- Every arg except the last gets one word
		for i = 1, math.min(argCount - 1, #words) do
			args[i] = words[i]
		end

		if #words >= argCount then
			args[argCount] = table.concat(words, " ", argCount)
		end
	end

	return commandName, args
end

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
