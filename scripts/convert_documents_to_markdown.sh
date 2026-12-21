#!/bin/bash
#
# Converts the course documents to Markdown pages for the Zensical website.
#
# The documents are leading:
# the Markdown pages are generated from them and must not be edited.
#
# The course book is a read-only Google Doc. As a first step,
# this script downloads it to 'Matlagningskurs.docx',
# so that the document is under version control.
# All other steps work from that local document.
# The generated pages are not in the GitHub repo (see .gitignore):
# the GitHub Actions script runs this script before building the website.
#
# Usage, from the root of this repo:
#
#   ./scripts/convert_documents_to_markdown.sh
#
# Requires curl and pandoc.

set -euo pipefail

if [[ ! -f zensical.toml ]]; then
  echo "ERROR: run this script from the root of the repo"
  exit 1
fi

repo_url="https://github.com/richelbilderbeek/matlagningkurs"

# The course book, shared as 'Anyone with the link: Viewer'
course_book_google_doc_url="https://docs.google.com/document/d/121ZobPkcb7urQQOHf5zmyBkdKwDrk3tipoyCZQESNSw/edit?usp=drivesdk"
course_book_download_url="https://docs.google.com/document/d/121ZobPkcb7urQQOHf5zmyBkdKwDrk3tipoyCZQESNSw/export?format=docx"
course_book_filename="Matlagningskurs.docx"

# Step 1: download the course book from Google Docs
echo "Downloading the course book from '${course_book_google_doc_url}' to '${course_book_filename}'"
temporary_filename="$(mktemp)"
curl --fail --silent --show-error --location \
  --output "${temporary_filename}" "${course_book_download_url}"
if ! unzip -tq "${temporary_filename}" > /dev/null; then
  echo "ERROR: the download is not a .docx file."
  echo "Is the Google Doc still shared as 'Anyone with the link: Viewer'?"
  rm -f "${temporary_filename}"
  exit 1
fi
mv "${temporary_filename}" "${course_book_filename}"

# Removes all lines from the Markdown heading
# that contains the given text, including that heading.
# Keeps all lines if the text is empty.
remove_from_heading() {
  local heading_text="$1"
  if [[ -z "${heading_text}" ]]; then
    cat
    return
  fi
  # Reads all input, so that earlier commands in the pipe can finish
  awk -v heading_text="${heading_text}" '
    /^#/ && index($0, heading_text) > 0 { is_removing = 1 }
    !is_removing { print }
  '
}

# Keeps only the section under the Markdown heading
# with exactly the given text, without that heading itself.
# The section ends at the next heading of the same or a higher level
# (empty headings are ignored).
# Keeps all lines if the text is empty.
keep_only_section() {
  local heading_text="$1"
  if [[ -z "${heading_text}" ]]; then
    cat
    return
  fi
  # Reads all input, so that earlier commands in the pipe can finish
  awk -v heading_text="${heading_text}" '
    function heading_level(line) { match(line, /^#+/); return RLENGTH }
    function heading_title(line) {
      sub(/^#+[ \t]*/, "", line); sub(/[ \t]+$/, "", line); return line
    }
    /^#/ {
      if (is_in_section && heading_level($0) <= section_level && heading_title($0) != "") {
        is_in_section = 0; is_done = 1
      }
      if (!is_in_section && !is_done && heading_title($0) == heading_text) {
        is_in_section = 1; section_level = heading_level($0); next
      }
    }
    is_in_section { print }
  '
}

# Removes the section under the Markdown heading
# with exactly the given text, including that heading.
# The section ends at the next heading of the same or a higher level
# (empty headings are ignored).
# Keeps all lines if the text is empty.
remove_section() {
  local heading_text="$1"
  if [[ -z "${heading_text}" ]]; then
    cat
    return
  fi
  # Reads all input, so that earlier commands in the pipe can finish
  awk -v heading_text="${heading_text}" '
    function heading_level(line) { match(line, /^#+/); return RLENGTH }
    function heading_title(line) {
      sub(/^#+[ \t]*/, "", line); sub(/[ \t]+$/, "", line); return line
    }
    /^#/ {
      if (is_in_section && heading_level($0) <= section_level && heading_title($0) != "") {
        is_in_section = 0
      }
      if (!is_in_section && heading_title($0) == heading_text) {
        is_in_section = 1; section_level = heading_level($0)
      }
    }
    !is_in_section { print }
  '
}

# Converts one document to one Markdown page
#
# Arguments:
#   1. document filename, e.g. 'Matlagningskurs.docx'
#   2. Markdown page name, e.g. 'koeksregler'
#   3. page title, e.g. 'Köksregler'
#   4. optional: the heading from which all text is removed,
#      e.g. 'Vad lagas när? HT 2026'. That heading and all below it
#      are not shown on the page. Use '' to keep all
#   5. optional: the heading of the only section to show,
#      e.g. 'Köksregler'. Use '' to show all sections
#   6. optional: the heading of a section to remove,
#      e.g. 'Anteckningar våren 2027'. Use '' to remove none
convert_document() {
  local document="$1"
  local page_name="$2"
  local title="$3"
  local first_removed_heading="${4:-}"
  local section_heading="${5:-}"
  local removed_section_heading="${6:-}"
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
    # Empty headings are removed.
    # The empty anchors that LibreOffice adds are removed,
    # as are the fixed image sizes, so images fit on small screens.
    (cd docs && pandoc "../${document}" \
      --to=gfm \
      --wrap=none \
      --extract-media="${media_folder}") \
      | sed -E \
        -e '/^#+[[:space:]]*$/d' \
        -e 's|<span id="anchor[^"]*"></span>||g' \
        -e 's|(<img [^>]*) style="[^"]*"|\1|g' \
      | keep_only_section "${section_heading}" \
      | remove_from_heading "${first_removed_heading}" \
      | remove_section "${removed_section_heading}"
  } > "${markdown_filename}"
}

# Step 2: convert the local documents
convert_document "${course_book_filename}" "planer" "Matlagningsplaner våren 2027" "Vad lagas när? HT 2026" "" "Anteckningar våren 2027"
convert_document "lektionskort_foer_matlagningskursen.docx" "lektionskort" "Lektionskort"
convert_document "${course_book_filename}" "koeksregler" "Köksregler" "" "Köksregler"
