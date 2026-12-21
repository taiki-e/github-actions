#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0 OR MIT
# shellcheck disable=SC2013
set -CeEuo pipefail
IFS=$'\n\t'
trap -- 's=$?; printf >&2 "%s\n" "${0##*/}:${LINENO}: \`${BASH_COMMAND}\` exit with ${s}"; exit ${s}' ERR

bail() {
  if [[ -n "${GITHUB_ACTIONS:-}" ]]; then
    printf '::error::%s\n' "$*"
  else
    printf >&2 'error: %s\n' "$*"
  fi
  exit 1
}

npx() { command npx --min-release-age=14 --ignore-scripts=true --allow-git=none --allow-remote=none --engine-strict=true --strict-peer-deps=true "$@"; }

case "$1" in
  clean)
    CDPATH='' cd -P -- "$(dirname -- "$0")"/..
    dictionary=.github/.cspell/organization-dictionary.txt
    grep_args=()
    while IFS= read -r word; do
      case "${word}" in
        '' | '#'* | '//'*) continue ;;
      esac
      trace=$(npx -y cspell trace "${word}" </dev/null)
      if grep -Eq "^${word} \\* [^ ]+\*" < <(grep -Fv -e "${dictionary}" <<<"${trace}"); then
        grep_args+=(-e "^${word}$")
      fi
    done <<<"$(<"${dictionary}")"
    if [[ ${#grep_args[@]} -gt 0 ]]; then
      printf 'info: %s\n' "removing needless words from ${dictionary}"
      res=$(grep -Ev "${grep_args[@]}" "${dictionary}")
      printf '%s\n' "${res}" >|"${dictionary}"
    fi
    ;;
  trace)
    for dictionary in .github/.cspell/*; do
      if [[ -f "${dictionary}" ]]; then
        for word in $(grep -Ev '^//' "${dictionary}" || true); do
          [[ -n "${word}" ]] || continue
          npx -y cspell trace "${word}" | grep -E "^${word} \\*" | { grep -Fv "${dictionary}" || true; }
        done
      fi
    done
    ;;
  *) bail "unrecognized subcommand '$1'" ;;
esac
