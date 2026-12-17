#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# sandbox.sh — keep a full staging copy of the site under /sandbox/.
#
# The sandbox is a complete, self-contained copy of the live site's moving
# parts, so content and style changes can be previewed at /sandbox/ before
# they reach the real pages:
#
#   live                          sandbox copy
#   _data/{publications,preprints,profile,abstracts}.yml
#                                 _data/sandbox/*.yml     (site.data.sandbox.*)
#   _includes/nav.html, content/, themes/
#                                 _includes/sandbox/...
#   _layouts/default.html         _layouts/sandbox.html   (+ noindex, banner)
#   css/classic.css, treatise.css css/sandbox/*.css
#   js/pub-abstracts.js           js/sandbox/pub-abstracts.js
#
# The copies differ from the live files only by mechanical path rewrites
# (data namespace, include paths, asset URLs, internal links), plus lines in
# the sandbox layout tagged "sandbox-only", which promotion drops.
#
# Usage (from anywhere):
#   scripts/sandbox.sh reset     live -> sandbox  (discards sandbox edits)
#   scripts/sandbox.sh promote   sandbox -> live  (publishes sandbox edits)
#
# Edit only the sandbox copies while staging; run `promote` once approved.
# ---------------------------------------------------------------------------
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

DATA_FILES=(publications preprints profile abstracts)
CSS_FILES=(classic treatise)

# live -> sandbox rewrites
to_sandbox() {
	sed -E \
		-e 's/site\.data\./site.data.sandbox./g' \
		-e 's/include (content|themes)\//include sandbox\/\1\//g' \
		-e 's/include nav\.html/include sandbox\/nav.html/g' \
		-e 's#"themes/#"sandbox/themes/#g' \
		-e 's#"/css/(classic|treatise)\.css"#"/css/sandbox/\1.css"#g' \
		-e 's#"/js/pub-abstracts\.js"#"/js/sandbox/pub-abstracts.js"#g' \
		-e 's#href="/"#href="/sandbox/"#g' \
		-e 's#href="/(research|contact)/"#href="/sandbox/\1/"#g'
}

# sandbox -> live rewrites (exact inverse), dropping sandbox-only lines
to_live() {
	sed -E \
		-e '/sandbox-only/d' \
		-e 's/site\.data\.sandbox\./site.data./g' \
		-e 's/include sandbox\/(content|themes)\//include \1\//g' \
		-e 's/include sandbox\/nav\.html/include nav.html/g' \
		-e 's#"sandbox/themes/#"themes/#g' \
		-e 's#"/css/sandbox/(classic|treatise)\.css"#"/css/\1.css"#g' \
		-e 's#"/js/sandbox/pub-abstracts\.js"#"/js/pub-abstracts.js"#g' \
		-e 's#href="/sandbox/"#href="/"#g' \
		-e 's#href="/sandbox/(research|contact)/"#href="/\1/"#g'
}

# Copy every file under $1 to $2, piping through $3; $2 is emptied first.
copy_tree() {
	local src="$1" dst="$2" filter="$3"
	rm -rf "$dst"
	(cd "$src" && find . -type f ! -path './sandbox/*') | while read -r f; do
		mkdir -p "$dst/$(dirname "$f")"
		"$filter" < "$src/$f" > "$dst/$f"
	done
}

# The sandbox layout = live layout + sandbox-only lines (noindex, banner).
sandbox_layout() {
	to_sandbox < _layouts/default.html | awk '
		/<meta charset="utf-8">/ {
			print
			print "\t<meta name=\"robots\" content=\"noindex, nofollow\"> <!-- sandbox-only -->"
			next
		}
		/\{% seo %\}/ {
			print "\t{% if site.data.sandbox.options %}{% include sandbox-options.html part=\"head\" %}{% endif %} <!-- sandbox-only -->"
			print
			next
		}
		/^<body>/ {
			print
			print "\t<div class=\"sandbox-banner\">Sandbox preview &middot; not the live site &middot; <a href=\"{{ page.live_url | default: \x27/\x27 }}\">view live page</a>{% if site.data.sandbox.options %}{% include sandbox-options.html %}{% endif %}</div> <!-- sandbox-only -->"
			print "\t<style>.sandbox-banner { position: fixed; bottom: 0; left: 0; right: 0; z-index: 1000; padding: 6px 12px; text-align: center; font: 13px/1.4 system-ui, sans-serif; background: #b3261e; color: #fff; } .sandbox-banner a { color: #fff; text-decoration: underline; } body { padding-bottom: 32px; }</style> <!-- sandbox-only -->"
			next
		}
		{ print }'
}

reset() {
	mkdir -p _data/sandbox css/sandbox js/sandbox
	for f in "${DATA_FILES[@]}"; do cp "_data/$f.yml" "_data/sandbox/$f.yml"; done
	for f in "${CSS_FILES[@]}"; do cp "css/$f.css" "css/sandbox/$f.css"; done
	to_sandbox < js/pub-abstracts.js > js/sandbox/pub-abstracts.js

	rm -rf _includes/sandbox
	mkdir -p _includes/sandbox
	to_sandbox < _includes/nav.html > _includes/sandbox/nav.html
	copy_tree _includes/content _includes/sandbox/content to_sandbox
	copy_tree _includes/themes  _includes/sandbox/themes  to_sandbox

	sandbox_layout > _layouts/sandbox.html
	echo "Sandbox reset from live."
}

promote() {
	# Only the real data/CSS files: sandbox-only extras (options.yml,
	# trial stylesheets) stay in the sandbox.
	for f in "${DATA_FILES[@]}"; do cp "_data/sandbox/$f.yml" "_data/$f.yml"; done
	for f in "${CSS_FILES[@]}"; do cp "css/sandbox/$f.css" "css/$f.css"; done
	to_live < js/sandbox/pub-abstracts.js > js/pub-abstracts.js

	to_live < _includes/sandbox/nav.html > _includes/nav.html
	copy_tree _includes/sandbox/content _includes/content to_live
	copy_tree _includes/sandbox/themes  _includes/themes  to_live

	to_live < _layouts/sandbox.html > _layouts/default.html
	echo "Sandbox promoted to live. Review with: git diff"
}

case "${1:-}" in
	reset)   reset ;;
	promote) promote ;;
	*) echo "usage: $0 reset|promote" >&2; exit 1 ;;
esac
