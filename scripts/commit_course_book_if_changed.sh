#!/bin/bash
#
# Commits and pushes the downloaded course book,
# but only if its content changed.
#
# Google Docs creates a slightly different .docx file at each download,
# even when the document did not change,
# so the content is compared with 'describe_document.sh'.
#
# Usage, from the root of this repo, after running
# 'convert_documents_to_markdown.sh':
#
#   ./scripts/commit_course_book_if_changed.sh
#
# Used by the GitHub Actions script.

set -euo pipefail

course_book_filename="Matlagningskurs.docx"

previous_course_book="$(mktemp --suffix=.docx)"
if ! git show "HEAD:${course_book_filename}" > "${previous_course_book}" 2> /dev/null; then
  echo "'${course_book_filename}' is new"
elif diff -q \
  <(./scripts/describe_document.sh "${previous_course_book}") \
  <(./scripts/describe_document.sh "${course_book_filename}") > /dev/null; then
  echo "The content of the course book did not change"
  rm -f "${previous_course_book}"
  git checkout -- "${course_book_filename}"
  exit 0
fi
rm -f "${previous_course_book}"

echo "The content of the course book changed: committing it"
git config user.name "github-actions[bot]"
git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
git add "${course_book_filename}"
git commit -m "Update ${course_book_filename} from Google Docs"
git push
