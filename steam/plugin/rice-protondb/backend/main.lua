-- ProtonDB ratings for the Monochrome Rice theme. Pages in Steam may not read protondb.com themselves
-- (CORS), so the theme asks here: Millennium.callServerMethod("rice-protondb", "get_rating", { "620" }).
-- The idea comes from github.com/unicxrn/protondb-millennium (MIT), which does this for store pages.
local fs         = require("fs")
local http       = require("http")
local json       = require("json")
local logger     = require("logger")
local millennium = require("millennium")
local utils      = require("utils")

local KEEP  = 24 * 3600 -- a rating is asked for again after a day
local RETRY = 5 * 60    -- and after a failure, after five minutes
local MAX   = 1000      -- games kept in the file

local file  = fs.join(utils.get_backend_path(), "ratings.json")
local cache = nil

local function load_cache()
    if cache then return end
    cache = {}
    if not fs.exists(file) then return end
    local ok, data = pcall(function() return json.decode(utils.read_file(file)) end)
    if ok and type(data) == "table" then cache = data end
end

local function save_cache()
    local n, oldest = 0, nil
    for id, r in pairs(cache) do
        n = n + 1
        if not oldest or r.at < cache[oldest].at then oldest = id end
    end
    if n > MAX then cache[oldest] = nil end
    local ok, err = pcall(function() utils.write_file(file, json.encode(cache)) end)
    if not ok then logger:warn("could not save ratings: " .. tostring(err)) end
end

local function fetch(id)
    local ok, res = pcall(http.get, "https://www.protondb.com/api/v1/reports/summaries/" .. id .. ".json", {
        timeout = 10,
        headers = { ["User-Agent"] = "macos-monochrome-rice (rice-protondb)" },
    })
    if not ok or not res then return nil end
    if res.status == 404 then return { tier = "none" } end -- nobody has reported on this game
    if res.status ~= 200 then return nil end
    local good, d = pcall(json.decode, res.body)
    if not good or type(d) ~= "table" or type(d.tier) ~= "string" then return nil end
    return { tier = d.tier, score = d.score, total = d.total, trend = d.trendingTier, confidence = d.confidence }
end

-- Called by the theme. Returns JSON: { tier, score, total, trend, confidence }, tier "none" for a game
-- without reports, or { error = true } when ProtonDB cannot be reached and nothing is stored.
function get_rating(appid)
    local id = tostring(appid)
    if not id:match("^%d+$") then return '{"error":true}' end
    load_cache()
    local now, old = os.time(), cache[id]
    if not old or now >= old.next then
        local r = fetch(id)
        if r then
            r.at, r.next = now, now + KEEP
        else
            r = old or { error = true, at = now }
            r.next = now + RETRY
        end
        cache[id] = r
        save_cache()
        old = r
    end
    return json.encode(old)
end

-- A short log of how the theme gets on with store and community pages, next to the rice's other logs.
-- It starts anew with each start of Steam.
local log_file, log_lines = nil, 0
function report(text)
    if log_lines >= 500 then return "" end
    pcall(function()
        local line = os.date("%H:%M:%S ") .. tostring(text):gsub("%c", " "):sub(1, 2000) .. "\n"
        if not log_file then
            local dir = fs.join(utils.getenv("HOME"), ".local/state/monochrome-macos-rice/logs")
            if not fs.exists(dir) then fs.create_directories(dir) end
            log_file = fs.join(dir, "steam-theme.log")
            utils.write_file(log_file, line)
        else
            utils.append_file(log_file, line)
        end
        log_lines = log_lines + 1
    end)
    return ""
end

return {
    on_load = function() millennium.ready() end,
    on_unload = function() end,
    on_frontend_loaded = function() end,
}
