#!/bin/bash
# Copyright (c) 2026 Qualcomm Technologies, Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-3-Clause

set -euo pipefail

args=()

# --suppress
if [ -n "${INPUT_SUPPRESS}" ]; then
    for rule in ${INPUT_SUPPRESS}; do
        args+=("--suppress" "${rule}")
    done
fi

# --rulefile
if [ -n "${INPUT_RULEFILE}" ]; then
    args+=("--rulefile" "${INPUT_RULEFILE}")
fi

# --hide
if [ -n "${INPUT_HIDE}" ]; then
    args+=("--hide" "${INPUT_HIDE}")
fi

# --mode
if [ -n "${INPUT_MODE}" ]; then
    args+=("--mode" "${INPUT_MODE}")
fi

# --release
if [ -n "${INPUT_RELEASE}" ]; then
    args+=("--release" "${INPUT_RELEASE}")
fi

# --fix
if [ "${INPUT_FIX}" = "true" ]; then
    args+=("--fix" "--nobackup")
fi

# --exit-zero
if [ "${INPUT_EXIT_ZERO}" = "true" ]; then
    args+=("--exit-zero")
fi

# --addrules
if [ -n "${INPUT_ADDRULES}" ]; then
    args+=("--addrules" ${INPUT_ADDRULES})
fi

# --customrules
if [ -n "${INPUT_CUSTOMRULES}" ]; then
    args+=("--customrules" ${INPUT_CUSTOMRULES})
fi

# --constantmods
if [ -n "${INPUT_CONSTANTMODS}" ]; then
    args+=("--constantmods" ${INPUT_CONSTANTMODS})
fi

# --extra-layer
if [ -n "${INPUT_EXTRA_LAYER}" ]; then
    args+=("--extra-layer" ${INPUT_EXTRA_LAYER})
fi

# --output
if [ -n "${INPUT_OUTPUT}" ]; then
    args+=("--output" "${INPUT_OUTPUT}")
fi

# --messageformat
if [ -n "${INPUT_MESSAGEFORMAT}" ]; then
    args+=("--messageformat" "${INPUT_MESSAGEFORMAT}")
fi

# Always use relative paths for CI readability
args+=("--relpaths" "--quiet")

# Resolve files: expand directories or diff into matching bitbake files
BITBAKE_EXTENSIONS="bb bbappend bbclass inc conf"
resolved_files=()

if [ "${INPUT_DIFF_ONLY}" = "true" ]; then
    # Lint only files changed in the PR diff
    if [ -z "${GITHUB_BASE_REF:-}" ]; then
        echo "::error::diff_only requires a pull_request event (GITHUB_BASE_REF is not set)"
        exit 1
    fi
    git config --global --add safe.directory /github/workspace
    git fetch origin "${GITHUB_BASE_REF}" --depth=1 2>/dev/null || true
    for ext in ${BITBAKE_EXTENSIONS}; do
        while IFS= read -r f; do
            [ -n "${f}" ] && resolved_files+=("${f}")
        done < <(git diff --name-only --diff-filter=ACMR \
            "origin/${GITHUB_BASE_REF}...HEAD" -- "*.${ext}")
    done
else
    for entry in ${INPUT_FILES}; do
        if [ -d "${entry}" ]; then
            for ext in ${BITBAKE_EXTENSIONS}; do
                while IFS= read -r -d '' f; do
                    resolved_files+=("${f}")
                done < <(find "${entry}" -name "*.${ext}" -print0)
            done
        else
            resolved_files+=("${entry}")
        fi
    done
fi

if [ ${#resolved_files[@]} -eq 0 ]; then
    echo "No bitbake files found in: ${INPUT_FILES}"
    exit 0
fi

echo "::group::oelint-adv configuration"
echo "oelint-adv $(oelint-adv --version 2>&1 || true)"
echo "Files (${#resolved_files[@]}): ${resolved_files[*]}"
echo "Arguments: ${args[*]}"
echo "::endgroup::"

# Run oelint-adv and capture output + exit code
set +e
output=$(oelint-adv "${args[@]}" "${resolved_files[@]}" 2>&1)
exit_code=$?
set -e

# Display output and emit GitHub annotations
if [ -n "${output}" ]; then
    # Display with color for log readability
    oelint-adv "${args[@]}" --color "${resolved_files[@]}" 2>&1 || true
    echo ""

    # Convert oelint-adv output lines to GitHub annotations
    # Only when using default message format (path:line:severity:id:msg)
    if [ -z "${INPUT_MESSAGEFORMAT}" ]; then
        while IFS= read -r line; do
            if [[ "${line}" =~ ^(.+):([0-9]+):(error|warning|info):(.+):(.+)$ ]]; then
                file="${BASH_REMATCH[1]}"
                lineno="${BASH_REMATCH[2]}"
                severity="${BASH_REMATCH[3]}"
                rule_id="${BASH_REMATCH[4]}"
                msg="${BASH_REMATCH[5]}"

                case "${severity}" in
                    error)   gh_level="error" ;;
                    warning) gh_level="warning" ;;
                    info)    gh_level="notice" ;;
                    *)       gh_level="warning" ;;
                esac

                echo "::${gh_level} file=${file},line=${lineno}::${rule_id}: ${msg}"
            fi
        done <<< "${output}"
    fi
fi

exit "${exit_code}"
