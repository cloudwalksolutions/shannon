set -euo pipefail

CHARTS="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

ok()  { printf '  ok   %s\n' "$*"; }
die() { printf '\nerror: %s\n' "$*" >&2; exit 1; }
