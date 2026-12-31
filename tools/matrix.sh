#!/bin/bash
# Runs the balance matrix in six processes at once: tools/matrix.sh [hero class]
N=6; T=$(mktemp -d)
for i in $(seq 1 $N); do lune run tools/balance matrix $i/$N $1 > "$T/$i" 2>&1 & done; wait
cat "$T"/* | sort; rm -rf "$T"
