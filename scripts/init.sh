#!/usr/bin/env bash
#
# init.sh
# Rebrand this scaffold for a fresh fork.
#
# Reads the current project identity from the root .slnx (or .sln) file
# and the current author name from the sample Unity package.json, prompts
# for replacements, then rewrites every matching text occurrence and
# renames every matching file or folder across the whitelisted paths.
#
# Each identity has two case variants:
#   project → PascalCase (spaces removed)       + kebab-case (spaces → dashes)
#   author  → display    (title case, spaces OK) + kebab-case (spaces → dashes)
#
# Display / PascalCase variants are replaced first so the kebab sweep
# does not collide with tokens that were just written.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$ROOT_DIR"

# --- IDENTIFIER HELPERS ---

titlecase_words() {
    # Uppercase first letter of each whitespace-separated word, lowercase the rest.
    awk '{for(i=1;i<=NF;i++) $i=toupper(substr($i,1,1)) tolower(substr($i,2))} 1'
}

# PascalCase a raw input.
# Multi-word input → TitleCase with spaces removed.
# Single-token input → preserved verbatim so the user can pass PascalCase or
# camelCase ("MyProject", "shiloDev") without flattening to "Myproject".
pascal_case() {
    local raw="$1"
    if [[ "$raw" == *[[:space:]]* ]]; then
        echo "$raw" | titlecase_words | tr -d ' '
    else
        echo "$raw"
    fi
}

# Kebab-case a raw input.
# Multi-word input → lowercase + spaces → dashes.
# Single-token input → lowercase only. We only introduce dashes when the
# user explicitly typed spaces.
kebab_case() {
    local raw="$1"
    if [[ "$raw" == *[[:space:]]* ]]; then
        echo "$raw" | tr '[:upper:]' '[:lower:]' | tr -s ' ' '-'
    else
        echo "$raw" | tr '[:upper:]' '[:lower:]'
    fi
}

detect_sample_package_json() {
    local project_pascal="$1"
    local sample_packages_dir="samples/${project_pascal}UnityDemo/Packages"

    if [[ ! -d "$sample_packages_dir" ]]; then
        return
    fi

    find "$sample_packages_dir" -mindepth 2 -maxdepth 2 -type f -name 'package.json' | sort | head -n 1
}

# --- DETECT CURRENT IDENTITY ---

# Current project name comes from the root .slnx (or .sln) basename. If no
# solution file exists (e.g. after a partial rebrand deleted it) we fall
# back to the template's original value, "Unidote".
PROJECT_FALLBACK="Unidote"

SLN_PATH=$(find . -maxdepth 1 \( -name "*.slnx" -o -name "*.sln" \) | head -n 1)
if [[ -n "$SLN_PATH" ]]; then
    OLD_PROJECT_PASCAL=$(basename "$SLN_PATH")
    OLD_PROJECT_PASCAL="${OLD_PROJECT_PASCAL%.*}"
else
    OLD_PROJECT_PASCAL="$PROJECT_FALLBACK"
fi
OLD_PROJECT_KEBAB=$(kebab_case "$OLD_PROJECT_PASCAL")

# Current author and kebab identifiers come from the current sample Unity
# package.json. That lets reruns keep using the already-rebranded sample
# path and package ID instead of falling back to template placeholders.
AUTHOR_FALLBACK="Shilo"
SAMPLE_PACKAGE_JSON=$(detect_sample_package_json "$OLD_PROJECT_PASCAL")

OLD_AUTHOR_PASCAL=""
OLD_AUTHOR_KEBAB=""
OLD_PACKAGE_NAMESPACE="dev.shilogic"
if [[ -f "$SAMPLE_PACKAGE_JSON" ]]; then
    PACKAGE_NAME=$(grep -m1 -E '"name"[[:space:]]*:[[:space:]]*"' "$SAMPLE_PACKAGE_JSON" \
        | sed -E 's/.*"name"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/')
    # Rebranded forks use com.<author>.<project>. The template itself uses
    # dev.shilogic.<project>, which does not contain the author name.
    if [[ "$PACKAGE_NAME" =~ ^([^.]+)\.([^.]+)\.(.+)$ ]]; then
        OLD_PACKAGE_NAMESPACE="${BASH_REMATCH[1]}.${BASH_REMATCH[2]}"
        OLD_PROJECT_KEBAB="${BASH_REMATCH[3]}"
        if [[ "${BASH_REMATCH[1]}" == "com" ]]; then
            OLD_AUTHOR_KEBAB="${BASH_REMATCH[2]}"
        fi
    fi

    # Object form: "author": { "name": "..." }
    OLD_AUTHOR_PASCAL=$(grep -A2 '"author"' "$SAMPLE_PACKAGE_JSON" \
        | grep -m1 '"name"' \
        | sed -E 's/.*"name"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/')
    # String form: "author": "..."
    if [[ -z "$OLD_AUTHOR_PASCAL" ]]; then
        OLD_AUTHOR_PASCAL=$(grep -m1 -E '"author"[[:space:]]*:[[:space:]]*"' "$SAMPLE_PACKAGE_JSON" \
            | sed -E 's/.*"author"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/')
    fi
fi
if [[ -z "$OLD_AUTHOR_PASCAL" ]]; then
    OLD_AUTHOR_PASCAL="$AUTHOR_FALLBACK"
fi
OLD_AUTHOR_PASCAL=$(pascal_case "$OLD_AUTHOR_PASCAL")
if [[ -z "$OLD_AUTHOR_KEBAB" ]]; then
    OLD_AUTHOR_KEBAB=$(kebab_case "$OLD_AUTHOR_PASCAL")
fi

echo -e "\nRebranding Workspace"
echo "Current Project: $OLD_PROJECT_PASCAL"
echo "Current Author:  $OLD_AUTHOR_PASCAL"
echo "-------------------------------------------"

# --- PROMPT ---

prompt_trimmed() {
    # prompt_trimmed <label> <example>
    local label="$1" example="$2" raw
    read -p "New ${label} (e.g., ${example}): " raw
    # trim leading/trailing whitespace and collapse internal runs
    echo "$raw" | awk '{$1=$1};1'
}

NEW_PROJECT_RAW=$(prompt_trimmed "Project Name" "My Project")
if [[ -z "$NEW_PROJECT_RAW" ]]; then
    echo "Error: Project name cannot be empty." >&2
    exit 1
fi

NEW_AUTHOR_RAW=$(prompt_trimmed "Author Name" "John Doe")
if [[ -z "$NEW_AUTHOR_RAW" ]]; then
    echo "Error: Author name cannot be empty." >&2
    exit 1
fi

# --- DERIVE NEW IDENTIFIERS ---

# Project: PascalCase + kebab-case.
NEW_PROJECT_PASCAL=$(pascal_case "$NEW_PROJECT_RAW")
NEW_PROJECT_KEBAB=$(kebab_case "$NEW_PROJECT_RAW")

# Author: PascalCase + kebab-case.
# The PascalCase variant is used for all uppercase/code-style identifiers,
# while the kebab variant powers package IDs (com.<author>.<project>),
# GitHub slugs, and doc URLs.
NEW_AUTHOR_PASCAL=$(pascal_case "$NEW_AUTHOR_RAW")
NEW_AUTHOR_KEBAB=$(kebab_case "$NEW_AUTHOR_RAW")
NEW_PACKAGE_NAMESPACE="com.$NEW_AUTHOR_KEBAB"

echo -e "\nInitializing Rebrand..."
echo "-------------------------------------------"
printf "Project Pascal : %-20s -> %s\n" "$OLD_PROJECT_PASCAL" "$NEW_PROJECT_PASCAL"
printf "Project kebab  : %-20s -> %s\n" "$OLD_PROJECT_KEBAB"  "$NEW_PROJECT_KEBAB"
printf "Author Pascal  : %-20s -> %s\n" "$OLD_AUTHOR_PASCAL" "$NEW_AUTHOR_PASCAL"
printf "Author kebab   : %-20s -> %s\n" "$OLD_AUTHOR_KEBAB"   "$NEW_AUTHOR_KEBAB"
printf "Package prefix : %-20s -> %s\n" "$OLD_PACKAGE_NAMESPACE" "$NEW_PACKAGE_NAMESPACE"
echo "-------------------------------------------"
echo

# --- TARGETS ---

WHITELIST=("src" "samples" "scripts" ".github" "docs" \
           "README.md" "mkdocs.yml" "Directory.Build.props" "Directory.Packages.props" "research.md" \
           ".gitignore" ".gitattributes")
if [[ -n "$SLN_PATH" ]]; then
    WHITELIST+=("$(basename "$SLN_PATH")")
fi

# Self-exclusion: the init scripts themselves carry literal "Unidote" and
# "Shilo" fallbacks (PROJECT_FALLBACK / AUTHOR_FALLBACK) that must never be
# rewritten — otherwise re-running init after a rebrand would corrupt the
# fallback path. The init.ps1 proxy references "init.sh" by name, so skip
# both.
BLACKLIST=(-not -name 'init.sh' -not -name 'init.ps1')

# Shared `find` exclusions for VCS state, build outputs, and engine-generated
# sample project folders we should never rewrite or rename.
PATH_BLACKLIST=(
    -not -path '*/\.git/*'
    -not -path '*/bin/*'
    -not -path '*/obj/*'
    -not -path '*/.godot/*'
    -not -path '*/.import/*'
    -not -path '*/.mono/*'
    -not -path '*/Library/*'
    -not -path '*/Temp/*'
    -not -path '*/Logs/*'
    -not -path '*/UserSettings/*'
    -not -path '*/Build/*'
)

EXISTING_TARGETS=()
for item in "${WHITELIST[@]}"; do
    [[ -e "$item" ]] && EXISTING_TARGETS+=("$item")
done

if [[ ${#EXISTING_TARGETS[@]} -eq 0 ]]; then
    echo "Error: No whitelisted targets exist." >&2
    exit 1
fi

# --- REPLACEMENT PAIRS ---
#
# The package namespace goes first because it can contain the author token.
# Then PascalCase / display so the lowercase / kebab sweep does
# not touch tokens that were just replaced. Project and author share the
# same mechanism — only the derivation above differs.

REPLACE_OLD=(
    "${OLD_PACKAGE_NAMESPACE//./\\.}"
    "$OLD_PROJECT_PASCAL"
    "$OLD_AUTHOR_PASCAL"
    "$OLD_PROJECT_KEBAB"
    "$OLD_AUTHOR_KEBAB"
)
REPLACE_NEW=(
    "$NEW_PACKAGE_NAMESPACE"
    "$NEW_PROJECT_PASCAL"
    "$NEW_AUTHOR_PASCAL"
    "$NEW_PROJECT_KEBAB"
    "$NEW_AUTHOR_KEBAB"
)

# Combined regex used to detect files worth rewriting (cheap precheck)
JOINED_OLD=$(IFS='|'; echo "${REPLACE_OLD[*]}")

# Two-phase sed with unique placeholder markers. Single-pass sed would
# chain-replace when a NEW value contains another OLD token (e.g. if the
# new project name contained "shilo" the author-kebab sweep would corrupt
# it). Marker round-trip isolates each substitution.
SED_TO_MARKER=()
SED_FROM_MARKER=()
for i in "${!REPLACE_OLD[@]}"; do
    marker="__UNIDOTE_REBRAND_${i}__"
    SED_TO_MARKER+=(-e "s|${REPLACE_OLD[$i]}|${marker}|g")
    SED_FROM_MARKER+=(-e "s|${marker}|${REPLACE_NEW[$i]}|g")
done

# Apply every pair to a single string (file and folder basenames).
rename_string() {
    local name="$1"
    name=$(echo "$name" | sed "${SED_TO_MARKER[@]}")
    name=$(echo "$name" | sed "${SED_FROM_MARKER[@]}")
    echo "$name"
}

CONTENT_CHANGES=0
RENAME_CHANGES=0

# --- 1. REPLACE CONTENT ---

echo "Updating file contents..."
while read -r file; do
    if grep -qE "$JOINED_OLD" "$file"; then
        echo "  [Content] $file"
        tmp_file=$(mktemp)

        sed "${SED_TO_MARKER[@]}" "$file" | sed "${SED_FROM_MARKER[@]}" > "$tmp_file"

        changes=$(diff -U0 "$file" "$tmp_file" | grep -c '^-' || true)
        CONTENT_CHANGES=$((CONTENT_CHANGES + changes))

        # Colour the diff so humans can spot accidental collisions.
        diff -U0 "$file" "$tmp_file" | grep -E '^\-|\+' | grep -vE '^---|^[+]{3}' | \
            sed -e "s/^-/$(printf '\033[1;31m-')/" \
                -e "s/^+/$(printf '\033[1;32m')+/" \
                -e "s/$/$(printf '\033[0m')/" \
                -e "s/^/      /" || true

        cat "$tmp_file" > "$file"
        rm "$tmp_file"
    fi
done < <(find "${EXISTING_TARGETS[@]}" -type f \
    "${PATH_BLACKLIST[@]}" \
    "${BLACKLIST[@]}")

# --- 2. RENAME FILES AND FOLDERS ---

echo -e "\nRenaming files and folders..."
# -depth renames children before parents so paths stay valid mid-sweep.
while read -r item; do
    dirname=$(dirname "$item")
    basename=$(basename "$item")
    new_basename=$(rename_string "$basename")

    if [[ "$basename" != "$new_basename" ]]; then
        RENAME_CHANGES=$((RENAME_CHANGES + 1))
        echo -e "  \033[1;32m[Renamed] $item -> $new_basename\033[0m"
        mv "$item" "$dirname/$new_basename"
    fi
done < <(find "${EXISTING_TARGETS[@]}" -depth \
    "${PATH_BLACKLIST[@]}" \
    "${BLACKLIST[@]}")

echo -e "\nSuccess! Project rebranded as $NEW_PROJECT_PASCAL by $NEW_AUTHOR_PASCAL."
echo "-------------------------------------------"
echo "Lines updated: $CONTENT_CHANGES"
echo "Files renamed: $RENAME_CHANGES"
echo "-------------------------------------------"
echo "Note: You can now safely delete 'init.sh' and 'init.ps1'."
