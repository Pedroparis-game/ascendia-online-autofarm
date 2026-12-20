#!/bin/sh
# Roda a simulacao do hub fora do Roblox (precisa do binario `luau`: https://github.com/luau-lang/luau/releases).
# Monta: ambiente Roblox simulado + mundo de teste + script (dentro de uma funcao) + testes.
set -e
DIR=$(cd "$(dirname "$0")" && pwd)
OUT=$(mktemp -d)/combined.luau
{ cat "$DIR/prelude.luau"; cat "$DIR/world.luau"; echo "local function SCRIPT()"; cat "$DIR/../src/AscendiaAutofarm.lua"; echo; echo "end"; cat "$DIR/tests.luau"; } > "$OUT"
luau "$OUT"
