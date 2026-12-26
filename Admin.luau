local Players = game:GetService("Players")

local admin = {}
admin.Admins = {496861222}
admin.Prefix = ":"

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

admin.Commands = {
	Kill = function(Args: {string}, Executor: Player)
		if not Args[1] then return end

		for _, target in GetPlayersFromString(Args[1], Executor) do
			local character = target.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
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
}

admin.CommandInfo = {
	Kill = { 
		Name = "Kill", 
		ArgCount = 1 
	},
	Kick = { 
		Name = "Kick",
		ArgCount = 2 
	},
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
	message = message:gsub("^%s*/[eE]%s+", "")-- /e thingy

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

return admin
