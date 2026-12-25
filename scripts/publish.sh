#!/usr/bin/env bash
# Publish build/BuildAContraptionForPets.rbxl to Roblox with an Open Cloud API key.
#
# Usage:
#   ROBLOX_API_KEY=... ROBLOX_PLACE_ID=... ./scripts/publish.sh
#   ROBLOX_API_KEY=... ROBLOX_PLACE_ID=... SAVE_ONLY=1 ./scripts/publish.sh
#
# Needs an API key made under your user account at
# https://create.roblox.com/dashboard/credentials with the "universe" API and the
# "publish" operation (universe:publish) on the experience; SAVE_ONLY=1 needs
# "universe-places" with the "write" operation instead. ROBLOX_UNIVERSE_ID is
# only needed if the Assets API refuses the key and the older Places v1
# endpoint has to be tried as a fallback.
set -euo pipefail

FILE="${1:-build/BuildAContraptionForPets.rbxl}"

: "${ROBLOX_API_KEY:?set ROBLOX_API_KEY}"
: "${ROBLOX_PLACE_ID:?set ROBLOX_PLACE_ID}"

if [ ! -f "$FILE" ]; then
	echo "place file not found: $FILE (build it with: rojo build default.project.json --output $FILE)" >&2
	exit 1
fi

published=true
if [ "${SAVE_ONLY:-0}" = "1" ]; then
	published=false
fi

# json_get <file> <key.path> — prints a value from a JSON file, empty if absent.
json_get() {
	python3 - "$1" "$2" <<'PY'
import json, sys
value = json.load(open(sys.argv[1]))
for part in sys.argv[2].split('.'):
    if isinstance(value, dict) and part in value:
        value = value[part]
    else:
        value = None
        break
if value is None:
    print('')
elif isinstance(value, bool):
    print('true' if value else 'false')
else:
    print(value)
PY
}

echo "Uploading $FILE to place $ROBLOX_PLACE_ID (published=$published)"
body=$(mktemp)
status=$(curl -sS -o "$body" -w '%{http_code}' -X PATCH \
	"https://apis.roblox.com/assets/v1/assets/${ROBLOX_PLACE_ID}" \
	-H "x-api-key: ${ROBLOX_API_KEY}" \
	-F "request={\"assetId\": ${ROBLOX_PLACE_ID}, \"assetType\": \"Place\", \"published\": ${published}}" \
	-F "fileContent=@${FILE};type=application/octet-stream")
echo "HTTP $status: $(cat "$body")"

if [ "$status" = "200" ] || [ "$status" = "202" ]; then
	path=$(json_get "$body" path)
	if [ -z "$path" ]; then
		echo "upload returned no operation" >&2
		exit 1
	fi
	for _ in $(seq 1 60); do
		op=$(mktemp)
		curl -sS -o "$op" "https://apis.roblox.com/assets/v1/${path}" -H "x-api-key: ${ROBLOX_API_KEY}"
		if [ "$(json_get "$op" 'done')" = "true" ]; then
			cat "$op"
			echo
			if [ -n "$(json_get "$op" error.code)" ]; then
				echo "publish failed: $(json_get "$op" error.message)" >&2
				exit 1
			fi
			echo "Published place $ROBLOX_PLACE_ID version $(json_get "$op" response.revisionId) (isPublished=$(json_get "$op" response.isPublished))"
			exit 0
		fi
		sleep 5
	done
	echo "timed out waiting for the publish operation" >&2
	exit 1
fi

# The Assets API can reject keys that only have the older Places scopes; try
# Places v1 when the universe id is known.
if [ -n "${ROBLOX_UNIVERSE_ID:-}" ]; then
	version=Published
	if [ "$published" = "false" ]; then
		version=Saved
	fi
	echo "Retrying with the Places v1 endpoint (universe ${ROBLOX_UNIVERSE_ID}, ${version})"
	resp=$(mktemp)
	status=$(curl -sS -o "$resp" -w '%{http_code}' -X POST \
		"https://apis.roblox.com/universes/v1/${ROBLOX_UNIVERSE_ID}/places/${ROBLOX_PLACE_ID}/versions?versionType=${version}" \
		-H "x-api-key: ${ROBLOX_API_KEY}" \
		-H "Content-Type: application/octet-stream" \
		--data-binary "@${FILE}")
	echo "HTTP $status: $(cat "$resp")"
	if [ "$status" = "200" ]; then
		echo "Published place $ROBLOX_PLACE_ID version $(json_get "$resp" versionNumber)"
		exit 0
	fi
fi

echo "Publish failed" >&2
exit 1
