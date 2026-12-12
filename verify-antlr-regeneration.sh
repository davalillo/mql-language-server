#!/usr/bin/env bash
# Verify that the ANTLR generated parser sources are reproducible from the
# grammars alone.
#
# The generated tree (src/Parser/Generated/) is gitignored, so there is no
# committed copy to diff against: the invariant that matters is that the build
# regenerates the parser from the .g4 files, deterministically. This script
# deletes the generated subtrees and rebuilds twice, then compares the two
# regenerations:
#
#   pass 1 vs pass 2 identical  -> PASS: regeneration is deterministic.
#   pass 1 vs pass 2 differ     -> FAIL: the build produces different output
#                                  from the same grammars (non-reproducible).
#   either build fails          -> FAIL: regeneration did not happen.
#
# A pre-existing tree that differs from pass 1 is reported, not failed: after a
# grammar edit the on-disk tree is expected to be stale, and the build refreshes
# it. Set VERIFY_ANTLR_STRICT=1 to turn that report into a failure (useful in CI
# to catch a generated tree that was hand-edited instead of regenerated).
set -euo pipefail

SERVER_CSPROJ="src/MqlLanguageServer.Server.csproj"
GENERATED_DIR="src/Parser/Generated"
MQL4_GRAMMAR="src/Mql4/Grammar/Mql4Grammar.g4"
MQL5_GRAMMAR="src/Mql5/Grammar/Mql5Grammar.g4"
STRICT="${VERIFY_ANTLR_STRICT:-0}"

fail() {
    echo "❌ Error: $*" >&2
    exit 1
}

echo "=================================================="
echo "ANTLR Regeneration Verification"
echo "=================================================="
echo ""

# Guard: must run from the repository root, with both grammars present.
[ -f "$SERVER_CSPROJ" ] || fail "Run this script from the project root directory ($SERVER_CSPROJ not found)"
[ -f "$MQL4_GRAMMAR" ] || fail "Grammar file not found: $MQL4_GRAMMAR"
[ -f "$MQL5_GRAMMAR" ] || fail "Grammar file not found: $MQL5_GRAMMAR"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

# SHA-256 of every file under GENERATED_DIR, one "hash  path" line per file,
# sorted by path. An empty manifest is written when the directory is absent.
snapshot() {
    local manifest="$1"
    if [ -d "$GENERATED_DIR" ]; then
        find "$GENERATED_DIR" -type f -print0 | sort -z | xargs -0r sha256sum > "$manifest"
    else
        : > "$manifest"
    fi
}

# Regenerate from the grammars alone: drop the generated subtrees and rebuild
# without incremental state. Writes a manifest for the result.
regenerate() {
    local label="$1"
    local manifest="$2"
    local log="$TMP_DIR/build-$label.log"

    echo "🗑️  [$label] Removing $GENERATED_DIR/Mql4 and $GENERATED_DIR/Mql5"
    rm -rf "$GENERATED_DIR/Mql4" "$GENERATED_DIR/Mql5"

    echo "🔨 [$label] nix develop -c dotnet build $SERVER_CSPROJ -c Release --no-incremental"
    if ! nix develop -c dotnet build "$SERVER_CSPROJ" -c Release --no-incremental > "$log" 2>&1; then
        echo "❌ [$label] Regeneration failed: the build did not succeed. Build output (tail):" >&2
        tail -n 40 "$log" >&2
        exit 1
    fi
    echo "   [$label] Build succeeded"

    snapshot "$manifest"
    local count
    count="$(wc -l < "$manifest")"
    echo "   [$label] $count generated file(s)"
    echo ""

    if [ "$count" -eq 0 ]; then
        fail "[$label] Regeneration produced no files under $GENERATED_DIR"
    fi
}

report_difference() {
    local label="$1"
    local first="$2"
    local second="$3"
    local first_paths="$TMP_DIR/$label.first.paths"
    local second_paths="$TMP_DIR/$label.second.paths"
    local added removed changed

    cut -d' ' -f3- "$first" > "$first_paths"
    cut -d' ' -f3- "$second" > "$second_paths"

    added="$(comm -13 "$first_paths" "$second_paths" || true)"
    removed="$(comm -23 "$first_paths" "$second_paths" || true)"
    changed="$(comm -12 "$first_paths" "$second_paths" | while IFS= read -r path; do
        first_hash="$(grep -F -- "  $path" "$first" | cut -d' ' -f1)"
        second_hash="$(grep -F -- "  $path" "$second" | cut -d' ' -f1)"
        if [ "$first_hash" != "$second_hash" ]; then
            printf '%s\n' "$path"
        fi
    done)"

    if [ -n "$added" ]; then
        echo "   Added files:"
        while IFS= read -r path; do echo "     + $path"; done <<< "$added"
    fi
    if [ -n "$removed" ]; then
        echo "   Removed files:"
        while IFS= read -r path; do echo "     - $path"; done <<< "$removed"
    fi
    if [ -n "$changed" ]; then
        echo "   Changed files:"
        while IFS= read -r path; do echo "     ~ $path"; done <<< "$changed"
    fi
}

echo "📸 Snapshotting the generated tree currently on disk ..."
EXISTING_MANIFEST="$TMP_DIR/existing.manifest"
snapshot "$EXISTING_MANIFEST"
EXISTING_COUNT="$(wc -l < "$EXISTING_MANIFEST")"
echo "   $EXISTING_COUNT file(s) on disk"
echo ""

regenerate "pass1" "$TMP_DIR/pass1.manifest"
regenerate "pass2" "$TMP_DIR/pass2.manifest"

PASS1_COUNT="$(wc -l < "$TMP_DIR/pass1.manifest")"
PASS2_COUNT="$(wc -l < "$TMP_DIR/pass2.manifest")"

if ! cmp -s "$TMP_DIR/pass1.manifest" "$TMP_DIR/pass2.manifest"; then
    echo "❌ FAIL: two consecutive clean regenerations from the same grammars"
    echo "   produced different output ($PASS1_COUNT vs $PASS2_COUNT file(s))."
    echo "   Regeneration is not reproducible; compare the two passes below."
    report_difference "pass1-vs-pass2" "$TMP_DIR/pass1.manifest" "$TMP_DIR/pass2.manifest"
    exit 1
fi

echo "✅ PASS: two consecutive clean regenerations reproduced the same $PASS2_COUNT file(s)"
echo "   with identical paths and identical SHA-256 hashes."

if cmp -s "$EXISTING_MANIFEST" "$TMP_DIR/pass1.manifest"; then
    echo "   The generated tree that was on disk already matched the grammars."
    exit 0
fi

echo ""
echo "ℹ️  The generated tree that was on disk was STALE: it differed from what the"
echo "   grammars produce, and this run refreshed it."
report_difference "existing-vs-pass1" "$EXISTING_MANIFEST" "$TMP_DIR/pass1.manifest"

if [ "$STRICT" = "1" ]; then
    echo ""
    echo "❌ FAIL (VERIFY_ANTLR_STRICT=1): the generated tree did not match the grammars"
    echo "   before this run. Regenerate with a build instead of editing generated files."
    exit 1
fi

echo ""
echo "   This is expected after a grammar edit: rebuild and re-run to confirm the"
echo "   tree is now up to date. Set VERIFY_ANTLR_STRICT=1 to treat it as a failure."
exit 0
