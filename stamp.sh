#!/usr/bin/env bash
set -uo pipefail

dir="${1:-.}"
cd "$dir" || {
  echo "Error: cannot cd into '$dir'" >&2
  exit 1
}

# The top-level description markdown is named after the directory itself.
dirname=$(basename "$PWD")
rip_md="${dirname}.md"

shopt -s nullglob
parquet_files=(*.parquet)
shopt -u nullglob

if ((${#parquet_files[@]} == 0)); then
  echo "Error: no .parquet files found in '$PWD'" >&2
  exit 1
fi

rc=0

for parquet in "${parquet_files[@]}"; do
  base="${parquet%.parquet}"
  maml="${base}.maml"
  md="${base}.md"

  # The .maml is mandatory.
  if [[ ! -f "$maml" ]]; then
    echo "ERROR: $parquet has no matching $maml -- skipping" >&2
    rc=1
    continue
  fi

  echo "==> $parquet: inserting maml"
  if ! dog --insert-metadata "$maml" maml "$parquet"; then
    echo "ERROR: failed to insert maml into $parquet" >&2
    rc=1
    continue
  fi

  # The per-table markdown is optional.
  if [[ -f "$md" ]]; then
    echo "==> $parquet: inserting table_description from $md"
    if ! dog --insert-metadata "$md" table_description "$parquet"; then
      echo "WARNING: failed to insert table_description into $parquet" >&2
      rc=1
    fi
  else
    echo "    (no $md, skipping table_description)"
  fi
done

# Top-level directory description goes into every parquet in one call.
if [[ -f "$rip_md" ]]; then
  echo "==> inserting rip_description from $rip_md into ${#parquet_files[@]} file(s)"
  if ! dog --insert-metadata "$rip_md" rip_description "${parquet_files[@]}"; then
    echo "ERROR: failed to insert rip_description" >&2
    rc=1
  fi
else
  echo "WARNING: expected top-level description '$rip_md' not found" >&2
  rc=1
fi

exit $rc
