#!/bin/bash
#
# Describes the content of a .docx document: its text,
# followed by the width and height of each of its images.
#
# Google Docs creates a slightly different .docx file at each download,
# even when the document did not change: it numbers the images differently
# and re-encodes some of them. Comparing these descriptions,
# instead of the files themselves, shows if the content really changed.
#
# Usage:
#
#   ./scripts/describe_document.sh Matlagningskurs.docx
#
# Requires pandoc, unzip and file.

set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "ERROR: give exactly one .docx file"
  exit 1
fi

document="$1"

pandoc "${document}" --to=plain --wrap=none

echo "Image sizes:"
image_folder="$(mktemp -d)"
unzip -q "${document}" 'word/media/*' -d "${image_folder}" 2> /dev/null || true
if [[ -d "${image_folder}/word/media" ]]; then
  for image in "${image_folder}"/word/media/*; do
    file -b "${image}" | grep -oE '[0-9]+ ?x ?[0-9]+' | tail -1 | tr -d ' '
  done | sort
fi
rm -rf "${image_folder}"
