#!/usr/bin/env bash
# Add the players seen in game to the guild data: copy every account's BGGuilds.lua from the PC, merge, rebuild, test.
# Usage: crawl/refresh.sh   (the PC's WTF share must be mounted; then ./release.sh publishes)
set -euo pipefail
cd "$(dirname "$0")/.."
WTF="${BGG_WTF:-/Volumes/WoWWTF}"
TODAY=$(date +%Y-%m-%d)
SNAP="data/sightings-$TODAY"
mkdir -p "$SNAP"
n=0
for f in "$WTF"/Account/*/SavedVariables/BGGuilds.lua; do
  [[ -f "$f" ]] || { echo "no BGGuilds.lua under $WTF (is the PC share mounted?)"; exit 1; }
  acc=$(basename "$(dirname "$(dirname "$f")")")
  cp "$f" "$SNAP/$acc.lua"; n=$((n + 1))
done
# every snapshot ever taken, so a player stays known after the addon forgets him
luajit crawl/sightings_to_tsv.lua data/sightings-*/*.lua > data/sightings.tsv
echo "$n accounts, $(wc -l < data/sightings.tsv | tr -d ' ') sightings"
python3 -I crawl/build_data.py addon/BGGuilds_Data/Data.lua --sightings data/sightings.tsv data/seed-*/
sed -i '' "s/^## Version: .*/## Version: $TODAY/" addon/BGGuilds_Data/BGGuilds_Data.toc
luajit -bl addon/BGGuilds_Data/Data.lua >/dev/null
luajit test/smoke.lua "$PWD" | tail -1
