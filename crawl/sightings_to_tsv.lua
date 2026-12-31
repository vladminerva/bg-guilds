-- Print every player in one or more SavedVariables BGGuilds.lua files: realm, name, guild, last seen (unix time).
-- Usage: luajit crawl/sightings_to_tsv.lua <BGGuilds.lua> [...] > sightings.tsv   (build_data.py --sightings reads it)
for i = 1, #arg do
  local env = {}
  setfenv(assert(loadfile(arg[i])), env)()
  for realm, t in pairs(env.BGGuildsCache or {}) do
    for name, e in pairs(t) do
      if e.g and e.g ~= "" and e.t then print(("%s\t%s\t%s\t%d"):format(realm, name, e.g, e.t)) end
    end
  end
end
