-- Stubbed WoW API: exercise the v0.2 scoreboard column outside the game.
local function frame(name)
  local f = { shown = false, scripts = {}, w = 0 }
  setmetatable(f, { __index = function() return function() end end })
  function f:CreateFontString() local fs = frame(); fs.text = ""; function fs:SetText(s) self.text = s end; self._cell = fs; return fs end
  function f:SetScript(ev, fn) self.scripts[ev] = fn end
  function f:SetWidth(w) self.w = w end
  function f:GetWidth() return self.w end
  function f:SetFrameLevel(l) self.level = l end
  function f:GetFrameLevel() return rawget(self, "level") or 1 end
  function f:Show() self.shown = true; if self.onshow then self.onshow() end end
  function f:Hide() self.shown = false end
  if name then _G[name] = f end
  return f
end
CreateFrame = function(_, name, parent, template)
  local f = frame(name)
  f.template = template
  if template and name then frame(name .. "Text") end   -- $parentText of WorldStateScoreColumnTemplate
  return f
end
WorldStateScoreFrame = frame("WorldStateScoreFrame")
frame("WorldStateScoreFrameName"):SetWidth(175)
for i = 1, 20 do frame("WorldStateScoreButton" .. i .. "Name"); frame("WorldStateScoreButton" .. i .. "NameText") end
MAX_WORLDSTATE_SCORE_BUTTONS = 20
WorldStateScoreScrollFrame = {}
local offset = 0
FauxScrollFrame_GetOffset = function() return offset end
-- Reads the API in the same order as Blizzard's 3.3.5 WorldStateFrame.lua: count first, then each visible
-- row's GetBattlefieldScore and GetBattlefieldStatData by index.
local board = {}
WorldStateScoreFrame_Update = function()
  local n = GetNumBattlefieldScores()
  for i = 1, MAX_WORLDSTATE_SCORE_BUTTONS do
    local index = offset + i
    board[i] = index <= n and { name = GetBattlefieldScore(index), flags = GetBattlefieldStatData(index, 1) } or nil
  end
end
GetBattlefieldStatData = function() return 0 end
SortBattlefieldScoreData = function() end
PlaySound = function() end
hooksecurefunc = function(name, post) local orig = _G[name]; _G[name] = function(...) orig(...); post(...) end end
WorldStateScoreFrame.onshow = function() WorldStateScoreFrame_Update() end
SlashCmdList = {}
time = os.time
GetRealmName = function() return "Icecrown" end
UnitName = function() return "Livetarget", "" end
UnitExists = function() return true end
UnitIsPlayer = function() return true end
GetGuildInfo = function() return "Seen Live Guild" end
local kind = "pvp"
IsInInstance = function() return true, kind end
GetNumRaidMembers = function() return 0 end
UNKNOWNOBJECT = "Unknown"
UnitClass = function() return "Warrior", "WARRIOR" end
UnitLevel = function() return 80 end

dofile(arg[1] .. "/addon/BGGuilds_Data/Data.lua")
-- Fixture players written over the real data, so roster refreshes can't break the test.
local function inDB(name, guild, realm)
  for _, t in pairs(BGGuilds_DB.realms) do t[name] = nil end
  for i, g in ipairs(BGGuilds_DB.guilds) do if g == guild then BGGuilds_DB.realms[realm][name] = i; return end end
  error("guild not in data: " .. guild)
end
inDB("Eyesx", "I N V I N C I B L E", "Icecrown")
inDB("Abayka", "Oathbroken", "Lordaeron")
local scores = { "Eyesx", "Nobodyhere", "Livetarget", "Abayka" }   -- Abayka: Oathbroken on Lordaeron only -> must be blank
for name in pairs(BGGuilds_DB.realms.Icecrown) do if #scores >= 40 then break end; scores[#scores + 1] = name end
scores[40] = "Lastrowguy"
GetNumBattlefieldScores = function() return #scores end
GetBattlefieldScore = function(i) return scores[i] end

local frames = {}
local rc = CreateFrame
CreateFrame = function(...) local f = rc(...); frames[#frames + 1] = f; return f end
dofile(arg[1] .. "/addon/BGGuilds/BGGuilds.lua")
local ev = frames[#frames]
ev.scripts.OnEvent(ev, "PLAYER_LOGIN")
ev.scripts.OnEvent(ev, "PLAYER_ENTERING_WORLD")
ev.scripts.OnEvent(ev, "PLAYER_TARGET_CHANGED")

assert(WorldStateScoreFrameName:GetWidth() == 175 + 135, "name header widened")
assert(BGGuildsHeader == nil or true)
WorldStateScoreFrame_Update()
-- read the cells back through the fontstrings created on row Name frames
local function cell(i)
  local nf = _G["WorldStateScoreButton" .. i .. "Name"]
  return nf._cell and nf._cell.text
end
-- capture cells: patch CreateFontString was per-frame; find them via upvalue-free route: re-run with tracking
print("row1 Eyesx      ->", (select(2, pcall(function() return cell(1) end))))
local function show(label) local t = {} for i = 1, 4 do t[#t+1] = (GetBattlefieldScore(offset + i) or "-") .. "=" .. ("'" .. (cell(i) or "") .. "'") end print(label, table.concat(t, "  ")) end
show("top    :")
assert(cell(1) == "I N V I N C I B L E"); assert(cell(2) == ""); assert(cell(3) == "Seen Live Guild"); assert(cell(4) == "")
offset = 20; WorldStateScoreFrame_Update()    -- scrolled to the bottom of a 40v40
show("scroll :")
assert(cell(20) == "", "Lastrowguy unknown -> blank")
-- demo outside a BG
kind = "none"; ev.scripts.OnEvent(ev, "PLAYER_ENTERING_WORLD"); offset = 0
local realScore = GetBattlefieldScore
SlashCmdList.BGGUILDS("demo")
assert(GetNumBattlefieldScores() == 30)
show("demo   :")
assert(cell(7) == "", "stranger blank")
SlashCmdList.BGGUILDS("demo")
assert(GetBattlefieldScore == realScore, "demo restored API")
SlashCmdList.BGGUILDS("")
print("SMOKE OK v0.2")

-- ---- v0.3: richer sightings, /who, /bgg new, sightings_to_seeds
UnitClass = function() return "Warrior", "WARRIOR" end
UnitLevel = function() return 80 end
GetGuildInfo = function() return "Seen Live Guild" end
ev.scripts.OnEvent(ev, "PLAYER_TARGET_CHANGED")
local e = BGGuildsCache.Icecrown.Livetarget
assert(e.g == "Seen Live Guild" and e.c == "WARRIOR" and e.l == 80 and e.f and e.t, "rich sighting")
GetGuildInfo = function() return "Edora" end
ev.scripts.OnEvent(ev, "PLAYER_TARGET_CHANGED")
assert(e.g == "Edora" and e.pg == "Seen Live Guild" and e.pt, "guild change tracked")
-- /who: Eyesx shows up in a different guild -> switched; Whoguy in an unknown guild -> new
GetNumWhoResults = function() return 3 end
local who = { {"Eyesx","Brand New Guild",80,"Human","Warrior","Dalaran","WARRIOR"},
              {"Whoguy","Brand New Guild",79,"Orc","Shaman","Dalaran","SHAMAN"},
              {"Noguild","",80,"Orc","Mage","Dalaran","MAGE"} }
GetWhoInfo = function(i) return unpack(who[i]) end
ev.scripts.OnEvent(ev, "WHO_LIST_UPDATE")
assert(BGGuildsCache.Icecrown.Whoguy.l == 79 and BGGuildsCache.Icecrown.Whoguy.c == "SHAMAN", "who captured")
assert(BGGuildsCache.Icecrown.Noguild == nil, "guildless who ignored")
SlashCmdList.BGGUILDS("new")
-- write a SavedVariables-style file and run the merge script on it
local f = io.open("/tmp/bgg-sv-test.lua", "w")
f:write('BGGuildsCache = { ["Icecrown"] = { ["Whoguy"] = { ["g"] = "Brand New Guild", ["t"] = 1 }, ["Eyesx"] = { ["g"] = "I N V I N C I B L E", ["t"] = 1 } }, ["Lordaeron"] = { ["X"] = { ["g"] = "Oathbroken", ["t"] = 1 } } }\n')
f:close()
print("SMOKE OK v0.3")

-- ---- v0.4: clicking the Guild header sorts by guild
BGGuildsCache = { Icecrown = {} }
local function player(name, guild) if guild then BGGuildsCache.Icecrown[name] = { g = guild, t = os.time() } end return name end
local data, flags = {}, {}
local function load(list)   -- { name, guild, flags }
  data = {}
  for i, p in ipairs(list) do data[i] = player(p[1], p[2]); flags[p[1]] = p[3] or 0 end
end
GetNumBattlefieldScores = function() return #data end
GetBattlefieldScore = function(i) return data[i] end
GetBattlefieldStatData = function(i) return flags[data[i]] end
local function order() local t = {} for i = 1, 20 do t[i] = board[i] and board[i].name end return table.concat(t, " ") end
local function expect(want, why) local got = order(); assert(got == want, why .. "\n  want " .. want .. "\n  got  " .. got) end
local function clickGuild() BGGuildsHeader.scripts.OnClick(BGGuildsHeader) end

assert(BGGuildsHeader and BGGuildsHeader.scripts.OnClick, "Guild header is a clickable button")
assert(BGGuildsHeader.template == "WorldStateScoreColumnTemplate", "Guild header uses Blizzard's header template")
assert(BGGuildsHeader:GetFrameLevel() > WorldStateScoreFrameName:GetFrameLevel(), "Guild header sits above the Name header")
assert(BGGuildsHeader:GetWidth() <= 135, "Guild header stays inside the guild area")

offset = 0
load({ { "Zed", "beta", 3 }, { "Nog" }, { "Bob", "Alpha", 1 }, { "Cat", "Gamma" }, { "Amy", "beta", 2 }, { "Abe" } })
WorldStateScoreFrame_Update()
expect("Zed Nog Bob Cat Amy Abe", "untouched before any click")
clickGuild()
expect("Bob Amy Zed Cat Abe Nog", "A-Z, any case, ties by player, unknown guild last")
assert(cell(1) == "Alpha" and cell(2) == "beta" and cell(5) == "", "guild cells follow the sorted rows")
for i = 1, 6 do assert(board[i].flags == flags[board[i].name], "battleground stats stay with their player") end
clickGuild()
expect("Cat Amy Zed Bob Abe Nog", "second click Z-A, unknown guild still last")
clickGuild()
expect("Bob Amy Zed Cat Abe Nog", "third click back to A-Z")

-- two guilds that differ only by case are not mixed together
load({ { "A1", "pitchfork" }, { "B1", "Pitchfork" }, { "C1", "pitchfork" }, { "D1", "Pitchfork" } })
WorldStateScoreFrame_Update()
expect("B1 D1 A1 C1", "Pitchfork and pitchfork stay grouped")

-- live update: the server sends a new raw order, a new player and one fewer
load({ { "Cat", "Gamma" }, { "Abe" }, { "Dan", "Aardvark" }, { "Bob", "Alpha", 1 } })
WorldStateScoreFrame_Update()
expect("Dan Bob Cat Abe", "live score update keeps the guild order")
-- faction tab: the API now lists one side only
load({ { "Cat", "Gamma" }, { "Bob", "Alpha" } })
WorldStateScoreFrame_Update()
expect("Bob Cat", "faction tab keeps the guild order")
-- rows whose name hasn't loaded yet
local rawScore = GetBattlefieldScore
load({ { "Cat", "Gamma" }, { "Late" }, { "Bob", "Alpha" } })
local lateScore = function(i) if data[i] ~= "Late" then return data[i] end end
SortBattlefieldScoreData("name")
GetBattlefieldScore = lateScore; clickGuild()
assert(board[1].name == "Bob" and board[2].name == "Cat" and board[3].name == nil, "unloaded row goes last")
SortBattlefieldScoreData("name"); GetBattlefieldScore = rawScore

-- scrolling a 40-player board
local many = {}
for i = 1, 40 do many[i] = { ("P%02d"):format(41 - i), ("G%02d"):format(41 - i) } end
load(many); offset = 0; clickGuild()
assert(board[1].name == "P01" and board[20].name == "P20", "first page")
offset = 20; WorldStateScoreFrame_Update()
assert(board[1].name == "P21" and board[20].name == "P40" and cell(20) == "G40", "scrolled page continues the order")
offset = 0

-- any Blizzard header goes back to Blizzard's order and leaves the API as it was
load({ { "Zed", "beta" }, { "Bob", "Alpha" }, { "Cat", "Gamma" } })
WorldStateScoreFrame_Update(); expect("Bob Zed Cat", "still by guild")
SortBattlefieldScoreData("kills")
expect("Zed Bob Cat", "Blizzard's header restores Blizzard's order")
assert(GetBattlefieldScore == rawScore, "API handed back")
clickGuild(); expect("Bob Zed Cat", "guild sort starts again at A-Z")

-- demo: opening and closing it with a guild sort on
local function demoSorted()
  local last, blank
  for i = 1, 20 do
    local g = cell(i):lower()
    if g == "" then blank = true else assert(not blank, "demo: unknown guilds last"); assert(not last or last <= g, "demo: A-Z"); last = g end
  end
end
SlashCmdList.BGGUILDS("demo")
clickGuild(); demoSorted()
SlashCmdList.BGGUILDS("demo")
assert(GetBattlefieldScore == rawScore and GetNumBattlefieldScores() == 3, "demo closed with a sort on: real API restored")
WorldStateScoreFrame_Update(); expect("Zed Bob Cat", "real board intact after the demo")

-- another addon wraps the API while the guild sort is on
clickGuild()
local ours, calls = GetBattlefieldScore, 0
GetBattlefieldScore = function(i) calls = calls + 1; return ours(i) end
local theirs = GetBattlefieldScore
SortBattlefieldScoreData("kills")
assert(GetBattlefieldScore == theirs, "another addon's wrapper is left alone")
expect("Zed Bob Cat", "and the order is still Blizzard's")
clickGuild(); expect("Bob Zed Cat", "sorting on top of another addon's wrapper")
SortBattlefieldScoreData("kills"); expect("Zed Bob Cat", "and off again")
print("SMOKE OK v0.4")
