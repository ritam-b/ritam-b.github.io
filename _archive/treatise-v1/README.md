# Archived design: "treatise" v1 (live until December 2026)

This is the original "new look" (treatise style) exactly as it was live
before the December 2026 redesign: aged-paper palette, EB Garamond body,
boxed publication panels, bordered ePrint/DOI buttons and plain numbering.

Because the folder name starts with `_`, Jekyll does not publish it. It is
kept only so the design can be brought back.

## Contents

| Archived file | Live location it came from |
|---|---|
| `css/treatise.css` | `css/treatise.css` |
| `_includes/themes/treatise/*.html` | `_includes/themes/treatise/` |
| `_includes/content/*.html` | `_includes/content/` (shared with the classic look) |

## Bringing it back

From the repository root.

**Preview it in the sandbox first** (recommended):

```bash
scripts/sandbox.sh reset          # sandbox := current live site
cp _archive/treatise-v1/css/treatise.css css/sandbox/treatise.css
for f in _archive/treatise-v1/_includes/themes/treatise/*.html; do
  sed -e 's/site\.data\./site.data.sandbox./g' \
      -e 's#include content/#include sandbox/content/#g' \
      -e 's#"/css/treatise\.css"#"/css/sandbox/treatise.css"#' \
      -e 's#href="/research/"#href="/sandbox/research/"#' \
      "$f" > "_includes/sandbox/themes/treatise/$(basename "$f")"
done
```

Check `/sandbox/`, then publish it with `scripts/sandbox.sh promote`.

**Or restore it on the live site directly:**

```bash
cp _archive/treatise-v1/css/treatise.css css/treatise.css
cp _archive/treatise-v1/_includes/themes/treatise/*.html _includes/themes/treatise/
```

## Notes

- Leave `_includes/content/` as it is now. The current partials still work
  with this design and add the arXiv button and abstracts for notes. The
  archived copies are kept for reference only.
- This stylesheet has no style for the arXiv button, which came later. To
  match the other buttons, add `.arxiv-link` to the `.doi-link, .eprint-link`
  rules in `css/treatise.css`.
- The whole site as it was is also in git history, at the merge of pull
  request #4 (commit `a18bb39`).
