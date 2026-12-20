# matlagningkurs

Website: <https://richelbilderbeek.github.io/matlagningkurs/>

Swedish cooking course as part of the
[Lördagskurser](https://uppsala-makerspace.github.io/loerdagskurser/)
at [Uppsala Makerspace](https://www.uppsalamakerspace.se/).

Document   |File
-----------|--------------------------------------------------------------
Lesson card|[Lesson card (`.pdf`)](lektionskort_foer_matlagningskursen.pdf)
Rules      |[Rules (`.docx`)](Matlagningskurs.docx)

The documents are leading.
The course book is a
[read-only Google Doc](https://docs.google.com/document/d/121ZobPkcb7urQQOHf5zmyBkdKwDrk3tipoyCZQESNSw/edit?usp=drivesdk),
which the script below first downloads to `Matlagningskurs.docx`.
The GitHub Actions script commits that file when it changed,
so that the course book is under version control.
The pages of the website are machine-generated from these documents
by [scripts/convert_documents_to_markdown.sh](scripts/convert_documents_to_markdown.sh),
which is run by the GitHub Actions script.
These generated Markdown files are not in this repo.

To build the website locally (requires `curl` and `pandoc`):

```bash
./scripts/convert_documents_to_markdown.sh
zensical serve
```
