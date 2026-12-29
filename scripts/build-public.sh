#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -ne 1 ] || [ -z "$1" ]; then
  echo "Usage: build-public.sh OUTPUT_DIRECTORY" >&2
  exit 2
fi

output_dir=$1
if [ "$output_dir" = "/" ] || [ "$output_dir" = "." ]; then
  echo "Refusing unsafe output directory." >&2
  exit 2
fi
if [[ "$output_dir" != /* ]]; then
  output_dir="$PWD/$output_dir"
fi

project_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$project_root"

mkdir -p "$output_dir"
if [ -L "$output_dir" ] || [ -n "$(find "$output_dir" -mindepth 1 -maxdepth 1 -print -quit)" ]; then
  echo "Output directory must be a real, empty directory." >&2
  exit 2
fi

cp public-site/index.html public-site/styles.css public-site/app.js images/logo.png "$output_dir/"
cp backend/catalog.json "$output_dir/catalog.json"
