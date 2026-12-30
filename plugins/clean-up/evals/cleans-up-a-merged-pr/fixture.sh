set -euo pipefail

. "$(dirname "${BASH_SOURCE[0]}")/../shared/seed.sh"

merge_pr
finish_seed
