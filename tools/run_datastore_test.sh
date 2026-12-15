#!/bin/sh
# Monta e roda a simulação do DataService: APIs falsas + módulo real + teste.
# Uso (na raiz do projeto): sh tools/run_datastore_test.sh
set -e
out="${TMPDIR:-/tmp}/galaxy_datastore_test.luau"
{
	cat tests/support/datastore_mock.luau
	echo "function LoadDataService()"
	cat src/server/DataService.luau
	echo "end"
	cat tests/datastore.spec.luau
} > "$out"
luau "$out"
