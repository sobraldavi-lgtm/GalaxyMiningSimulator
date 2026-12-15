#!/bin/sh
# Monta e roda a simulação do ClientState: APIs falsas + módulo real + teste.
# Uso (na raiz do projeto): sh tools/run_clientstate_test.sh
set -e
out="${TMPDIR:-/tmp}/galaxy_clientstate_test.luau"
{
	cat tests/support/clientstate_mock.luau
	echo "function LoadClientState()"
	cat src/client/ClientState.luau
	echo "end"
	cat tests/clientstate.spec.luau
} > "$out"
luau "$out"
