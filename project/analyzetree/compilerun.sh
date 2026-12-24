#!/bin/bash
set -euo pipefail

if [[ $# != 1 || ! $1 =~ ^(0|[1-9][0-9]{0,9})$ ]] || (( $1 > 2147483647 )); then
    echo "Usage: $0 EVENT_COUNT (0 for all events, maximum 2147483647)" >&2
    exit 2
fi

cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
for tool in make clang++ root-config root; do
    command -v "$tool" >/dev/null || { echo "Missing command: $tool" >&2; exit 1; }
done

data="$PWD/../data"
for input in "$data/data.root" "$data/reactionplane_resolution_rxnp.txt"; do
    [[ -f "$input" && -r "$input" ]] || { echo "Cannot read $input" >&2; exit 1; }
done

make -C src ../bin/analyzetree
mkdir -p out
run=$(mktemp -d "out/run-$1-XXXXXXXX")
mkdir "$run/data" "$run/figs"
echo "Output directory: $PWD/$run"

# The analysis writes fit plots relative to its working directory.
program="$PWD/bin/analyzetree"
(
    cd "$run/data"
    "$program" "$data/data.root" analyzetree.root \
        "$data/reactionplane_resolution_rxnp.txt" "$1" 40
)
root -l -b -q "plot_analyzetree.C(\"$run/data/analyzetree.root\",\"$run/figs\")"
