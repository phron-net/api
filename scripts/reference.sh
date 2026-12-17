#!/usr/bin/env bash
# Write the Go reference artifact of the client library: scripts/reference.sh <output file>
# `publier extract go` reads the module's source (no Go toolchain, no network, no sign-in), so the
# reference on phron.net cannot drift from the code. Run by CI; each release attaches the file.
set -euo pipefail
out=$(realpath -m "${1:?usage: scripts/reference.sh <output file>}")
cd "$(dirname "$0")/.."
if ! command -v publier >/dev/null 2>&1; then
  export PUBLIER_INSTALL_DIR="${RUNNER_TEMP:-/tmp}/publier"
  curl -fsSL https://publier.net/install.sh | sh
  export PATH="$PUBLIER_INSTALL_DIR/bin:$PATH"
fi
mkdir -p "$(dirname "$out")"
publier extract go --no-parent -o "$out"
# The file is published: check it is the shape the reader takes and carries nothing private.
grep -q '"schemaVersion": *1' "$out" || { echo "::error::unexpected schemaVersion"; exit 1; }
grep -q 'phronv1connect' "$out" || { echo "::error::the connect package is missing"; exit 1; }
if grep -n -i -E '/home/|/runner/|cluster\.local|prod-euc' "$out"; then
  echo "::error::the Go reference names something private"; exit 1
fi
echo "ok: $(wc -c < "$out") bytes"
