#!/bin/bash
#
# Converts the course documents to Markdown pages for the Zensical website.
#
# The documents in the root of this repo are leading:
# the Markdown pages are generated from them and must not be edited.
# The generated pages are not in the GitHub repo (see .gitignore):
# the GitHub Actions script runs this script before building the website.
#
# Usage, from the root of this repo:
#
#   ./scripts/convert_documents_to_markdown.sh
#
# Requires pandoc.

set -euo pipefail

if [[ ! -f zensical.toml ]]; then
  echo "ERROR: run this script from the root of the repo"
  exit 1
fi

repo_url="https://github.com/richelbilderbeek/matlagningkurs"

# Converts one document to one Markdown page
#
# Arguments:
#   1. document filename, e.g. 'koeksregler.docx'
#   2. Markdown page name, e.g. 'koeksregler'
#   3. page title, e.g. 'Köksregler'
convert_document() {
  local document="$1"
  local page_name="$2"
  local title="$3"
  local markdown_filename="docs/${page_name}.md"
  local media_folder="${page_name}_media"

  echo "Converting '${document}' to '${markdown_filename}'"

  rm -rf "docs/${media_folder}"

  {
    # Used by overrides/partials/actions.html to link to the leading document
    echo "---"
    echo "source_document: ${document}"
    echo "---"
    echo ""
    echo "<!--"
    echo "  MACHINE-GENERATED FILE, DO NOT EDIT."
    echo ""
    echo "  This file is created by 'scripts/convert_documents_to_markdown.sh'"
    echo "  from '${document}'. Edit '${document}' instead."
    echo "-->"
    echo ""
    echo "# ${title}"
    echo ""
    echo "!!! warning \"Maskingenererad sida\""
    echo ""
    echo "    Denna sida är maskingenererad från"
    echo "    [\`${document}\`](${repo_url}/raw/main/${document})"
    echo "    och kan inte redigeras direkt."
    echo "    Ändra i originaldokumentet istället."
    echo ""
    # Run pandoc from within 'docs' so that image paths are relative
    # Raw HTML is allowed, so that tables with merged cells
    # become HTML tables instead of '[TABLE]'.
    # The empty anchors that LibreOffice adds are removed,
    # as are the fixed image sizes, so images fit on small screens.
    (cd docs && pandoc "../${document}" \
      --to=gfm \
      --wrap=none \
      --extract-media="${media_folder}") \
      | sed -E \
        -e 's|<span id="anchor[^"]*"></span>||g' \
        -e 's|(<img [^>]*) style="[^"]*"|\1|g'
  } > "${markdown_filename}"
}

convert_document "Matlagningskurs.docx" "kursboken" "Kursboken"
convert_document "lektionskort_foer_matlagningskursen.docx" "lektionskort" "Lektionskort"
convert_document "koeksregler.docx" "koeksregler" "Köksregler"
