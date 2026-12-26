--[[
	Loads and saves one record per key, safely.

	Only one server may write a record at a time. A server claims it when loading
	and gives it up when done. If another server never gave it up (it crashed),
	the claim is taken over after a wait, and the old server can no longer write.

	The store passed in is a Roblox DataStore, or anything with the same
	UpdateAsync, which is how the tests run without the real one.
]]

local ProfileStore = {}
ProfileStore.__index = ProfileStore

local DEFAULTS = {
	attempts = 5, -- per request, waiting longer each time
	retryWait = 1,
	claimAttempts = 6, -- while another server holds the record
	claimWait = 5,
}

local REFUSED = "if API access is not enabled" -- in Studio, and trying again will not change that

local function copy(value)
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for key, item in value do
		result[key] = copy(item)
	end
	return result
end
ProfileStore.copy = copy

-- Adds anything new to an old save, without touching what is there.
local function fillIn(data, template)
	for key, value in template do
		if data[key] == nil then
			data[key] = copy(value)
		elseif type(value) == "table" and type(data[key]) == "table" then
			fillIn(data[key], value)
		end
	end
	return data
end

ProfileStore.fillIn = fillIn

function ProfileStore.new(store, serverId, template, options)
	local self = setmetatable({ store = store, serverId = serverId, template = template }, ProfileStore)
	for name, default in DEFAULTS do
		self[name] = options and options[name] or default
	end
	return self
end

-- Runs one change, trying again if the service is having trouble.
function ProfileStore:update(key, change)
	local problem
	for attempt = 1, self.attempts do
		local ok, result = pcall(self.store.UpdateAsync, self.store, key, change)
		if ok then
			return true, result
		end
		problem = result
		if string.find(tostring(result), REFUSED, 1, true) then
			break
		elseif attempt < self.attempts then
			task.wait(self.retryWait * 2 ^ (attempt - 1))
		end
	end
	return false, problem
end

--[[
	Returns a profile. When loading failed, profile.canSave is false: it holds a
	fresh start to play with, and the real record is left exactly as it was.
]]
function ProfileStore:load(key, userId)
	local profile = { key = key, userId = userId, canSave = false, data = copy(self.template) }
	for attempt = 1, self.claimAttempts do
		local isTaken = false
		local ok, record = self:update(key, function(old)
			isTaken = false
			old = old or {}
			local owner = old.server
			if owner and owner ~= self.serverId and attempt < self.claimAttempts then
				isTaken = true
				return nil -- leaves the record alone
			end
			old.server = self.serverId
			return old, { userId }
		end)
		if not ok then
			profile.problem = tostring(record)
			return profile
		end
		if not isTaken and record then
			profile.canSave = true
			profile.data = fillIn(copy(record.data or {}), self.template)
			return profile
		end
		task.wait(self.claimWait)
	end
	profile.problem = "another server still has this save"
	return profile
end

-- Returns true once saved. With isLast, other servers may claim it afterwards.
function ProfileStore:save(profile, isLast)
	while profile.saving do
		task.wait()
	end
	if not profile.canSave then
		return false
	end
	profile.saving = true
	local isMine = true
	local snapshot = copy(profile.data)
	local ok = self:update(profile.key, function(old)
		old = old or {}
		isMine = old.server == self.serverId
		if not isMine then
			return nil -- another server took over; writing now would undo its work
		end
		old.data = snapshot
		if isLast then
			old.server = nil
		end
		return old, { profile.userId }
	end)
	if not isMine or (ok and isLast) then
		profile.canSave = false
	end
	profile.saving = false
	return ok and isMine
end

-- Claims a record that was let go of, for someone who was about to leave and did not. Only
-- works while no other server has it.
function ProfileStore:reclaim(profile)
	local ok, record = self:update(profile.key, function(old)
		old = old or {}
		if old.server and old.server ~= self.serverId then
			return nil
		end
		old.server = self.serverId
		return old, { profile.userId }
	end)
	profile.canSave = ok and record ~= nil
	return profile.canSave
end

return ProfileStore
