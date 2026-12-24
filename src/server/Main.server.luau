local Players = game:GetService("Players")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Chaos")
local C = require(shared:WaitForChild("Catalog"))
local Rules = require(shared:WaitForChild("Rules"))
local Engine = require(script.Parent:WaitForChild("Engine"))(C, Rules)
Players.CharacterAutoLoads = false
local remote = Instance.new("RemoteEvent")
remote.Name = "Match"
local rng = Random.new()
local function now()
	return workspace:GetServerTimeNow()
end
local match
local session, botAt = 0, 0
local seats, joined, limits = {}, {}, {}
local function count()
	local n = 0
	for i = 1, C.seats do
		if seats[i] then
			n += 1
		end
	end
	return n
end
local function seatFor(player)
	for i = 1, C.seats do
		if seats[i] == player then
			return i
		end
	end
	return 0
end
local function fill()
	for _, player in ipairs(Players:GetPlayers()) do
		if not joined[player] or seatFor(player) ~= 0 then
			continue
		end
		for i = 1, C.seats do
			if not seats[i] then
				seats[i] = player
				break
			end
		end
	end
end
local function start()
	session += 1
	match = Engine.new(function(n)
		return rng:NextInteger(1, n)
	end, now())
	botAt = now() + 1
end
local function send(player, err)
	local seat = seatFor(player)
	local s = if match then match:view(seat) else { phase = "lobby", seat = seat, players = {} }
	s.session, s.error, s.count = session, err, count()
	for i = 1, C.seats do
		local member = seats[i]
		local p = s.players[i] or {}
		p.name = if member
			then member.DisplayName
			elseif match then ({ "미르", "단비", "루카", "모카" })[i] .. " · BOT"
			else "참가 대기"
		s.players[i] = p
	end
	remote:FireClient(player, s)
end
local function broadcast()
	for player in pairs(joined) do
		if player.Parent == Players then
			send(player)
		end
	end
end
local function reset()
	match = nil
	seats = {}
	fill()
	if count() == C.seats then
		start()
	end
	broadcast()
end
Players.PlayerRemoving:Connect(function(player)
	joined[player], limits[player] = nil, nil
	local seat = seatFor(player)
	if seat ~= 0 then
		seats[seat] = nil
	end
	if not match or count() == 0 then
		reset()
	else
		broadcast()
	end
end)

remote.OnServerEvent:Connect(function(player, action)
	if type(action) ~= "table" then
		return
	end
	local t = now()
	local rate = limits[player]
	if not rate or t - rate.t >= 1 then
		rate = { t = t, n = 0 }
		limits[player] = rate
	end
	rate.n += 1
	if rate.n > 10 then
		return
	end
	if action.op == "hello" then
		if joined[player] then
			send(player)
			return
		end
		joined[player] = true
		if not match then
			fill()
			if count() == C.seats then
				start()
			end
		end
		broadcast()
		return
	end
	local seat = seatFor(player)
	if seat == 0 or action.session ~= session then
		return
	end
	if not match then
		if action.op == "practice" and seat == 1 then
			start()
			broadcast()
		end
		return
	end
	if match.phase == "over" then
		return
	end
	local err = match:command(seat, action, t)
	if err then
		send(player, err)
		return
	end
	broadcast()
end)
remote.Parent = shared

while true do
	task.wait(0.15)
	if not match then
		continue
	end
	local t = now()
	if match.phase == "over" then
		if t >= match.deadline then
			reset()
		end
	elseif match:tick(t) then
		botAt = t + 1
		broadcast()
	elseif t >= botAt then
		if match.active > 0 then
			local slot = match.active
			if not seats[slot] then
				match:bot(slot, t)
				broadcast()
			end
			botAt = t + 1.25
		else
			local changed = false
			for i, p in ipairs(match.players) do
				if not seats[i] and not p.ready and match.active == 0 then
					match:bot(i, t)
					changed = true
				end
			end
			if changed then
				broadcast()
			end
			botAt = t + 0.8
		end
	end
end
