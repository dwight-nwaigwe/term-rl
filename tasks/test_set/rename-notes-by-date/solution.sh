cd notes && for f in *; do d=$(sed -n 's/^Date: //p' "$f" | head -1); mv -- "$f" "${d}_$f"; done
