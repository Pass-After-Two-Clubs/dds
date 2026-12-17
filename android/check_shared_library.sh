#!/usr/bin/env bash
# Verify the Android ELF can be packaged and exposes the PBN table FFI API.
set -euo pipefail

if [[ $# != 3 ]]; then
    echo "Usage: $0 LLVM_READELF LIBDDS_SO arm64-v8a|x86_64" >&2
    exit 2
fi
export LC_ALL=C
readelf=$1
library=$2
case "$3" in
    arm64-v8a) machine=AArch64 ;;
    x86_64) machine='Advanced Micro Devices X86-64' ;;
    *) echo "Unsupported ABI: $3" >&2; exit 2 ;;
esac

header=$("$readelf" -h "$library")
if ! grep -Eq "Machine:[[:space:]]+$machine$" <<< "$header"; then
    echo "Expected an ELF for $3" >&2
    exit 1
fi
if ! grep -Eq 'Type:[[:space:]]+DYN' <<< "$header"; then
    echo "Expected a shared library" >&2
    exit 1
fi

# 16 KB Android devices require every ELF LOAD segment to be aligned.
segments=$("$readelf" -lW "$library")
alignments=$(awk '$1 == "LOAD" { print $NF }' <<< "$segments")
if [[ -z "$alignments" ]]; then
    echo "Missing ELF LOAD segments" >&2
    exit 1
fi
while read -r alignment; do
    if (( alignment < 16384 )); then
        echo "ELF LOAD segment alignment $alignment is below 16 KB" >&2
        exit 1
    fi
done <<< "$alignments"

symbols=$("$readelf" --dyn-syms --wide "$library")
for symbol in dds_c_create_solvercontext_default dds_c_calc_dd_table_pbn dds_c_destroy_solvercontext; do
    if ! awk -v symbol="$symbol" '
        $5 == "GLOBAL" && $7 != "UND" && $8 == symbol { found = 1 }
        END { exit !found }
    ' <<< "$symbols"; then
        echo "Missing exported FFI symbol: $symbol" >&2
        exit 1
    fi
done
