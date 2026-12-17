#!/usr/bin/env bash
# Write the OpenAPI 3.1 description of the API: scripts/openapi.sh <output file>
# Run by CI (see README); not meant for a developer workstation. Each release attaches the file,
# and phron.net builds its API reference from the latest one.
set -euo pipefail
out=$(realpath -m "${1:?usage: scripts/openapi.sh <output file>}")
cd "$(dirname "$0")/.."
# shellcheck source=tools.env
source scripts/tools.env
export GOBIN="${RUNNER_TEMP:-/tmp}/phron-api-tools"
mkdir -p "$GOBIN"
export PATH="$GOBIN:$PATH"
go install "connectrpc.com/protoc-gen-connect-openapi@${CONNECT_OPENAPI}"
go install "github.com/bufbuild/buf/cmd/buf@${BUF}"
rm -rf openapi/dist
buf generate --template buf.gen.openapi.yaml
src=openapi/dist/phron.openapi.yaml
# The file is published: check it is the whole API and names nothing private.
ops=$(grep -c '^      operationId: zonhoren\.phron\.v1\.' "$src")
test "$ops" -ge 100 || { echo "::error::only $ops operations in the OpenAPI description"; exit 1; }
for svc in ServerService StorageService FileSystemService LoadBalancerService WorkspaceService; do
  grep -q "^      operationId: zonhoren\.phron\.v1\.${svc}\." "$src" || { echo "::error::${svc} is missing"; exit 1; }
done
if grep -n -i -E '/home/|/runner/|cluster\.local|prod-euc' "$src"; then
  echo "::error::the OpenAPI description names something private"; exit 1
fi
mkdir -p "$(dirname "$out")"
cp "$src" "$out"
rm -rf openapi/dist
echo "ok: ${ops} operations"
