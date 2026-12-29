#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -ne 1 ] || [ -z "$1" ]; then
  echo "Usage: package-roku.sh OUTPUT_ZIP" >&2
  exit 2
fi

project_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
output_path=$1
if [[ "$output_path" != /* ]]; then
  output_path="$PWD/$output_path"
fi

if [ -e "$output_path" ]; then
  echo "Refusing to overwrite existing output: $output_path" >&2
  exit 2
fi

command -v zip >/dev/null || {
  echo "The zip utility is required to create a Roku package." >&2
  exit 1
}

files=(
  manifest
  main.brs
  config.json
  components/HomeScene.brs
  components/HomeScene.xml
  components/CatalogTask.brs
  components/CatalogTask.xml
  components/PosterCard.brs
  components/PosterCard.xml
  images/logo.png
  images/splash_hd.jpg
)

for file in "${files[@]}"; do
  if [ ! -f "$project_root/$file" ]; then
    echo "Required Roku package file is missing: $file" >&2
    exit 1
  fi
done

mkdir -p "$(dirname -- "$output_path")"
(
  cd "$project_root"
  zip -q -X "$output_path" "${files[@]}"
)
