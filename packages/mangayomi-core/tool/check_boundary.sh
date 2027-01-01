#!/bin/sh
# Boundary guard for the core package.
#
# The core package must not reach back into the app. It fails when:
#   - a lib/ or test/ file imports or exports package:mangayomi/ (the app),
#   - a relative directive escapes the root it lives in (lib/ or test/),
#   - pubspec.yaml depends on the app package, or on a path outside the
#     package other than the allowed shared paths.
#
# Exit 0 with a short success line, exit 1 with one line per offender.

set -eu

PKG_ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
LIB="$PKG_ROOT/lib"
TEST="$PKG_ROOT/test"
PUBSPEC="$PKG_ROOT/pubspec.yaml"

if [ ! -d "$LIB" ] || [ ! -d "$TEST" ] || [ ! -f "$PUBSPEC" ]; then
  echo "boundary: cannot find $PKG_ROOT/lib, $PKG_ROOT/test or pubspec.yaml" >&2
  exit 1
fi

# The only path dependencies this package may hold.
ALLOWED_PATHS="../mangayomi_sync ../m_extension_server ../../packages/volume_controller ../../rust_builder"

offenders=$(
  find "$LIB" "$TEST" -type f -name '*.dart' -print | sort |
    awk -v pkg="$PKG_ROOT" -v lib="$LIB" -v test="$TEST" '
    function norm(p,   n, parts, i, out) {
      n = split(p, parts, "/")
      out = ""
      for (i = 1; i <= n; i++) {
        if (parts[i] == "" || parts[i] == ".") continue
        if (parts[i] == "..") { sub(/\/[^\/]*$/, "", out); continue }
        out = out "/" parts[i]
      }
      return out == "" ? "/" : out
    }
    function rel(p) {
      if (index(p, pkg "/") == 1) return substr(p, length(pkg) + 2)
      return p
    }
    {
      file = $0
      if (file == "") next
      # Which source root this file belongs to, and its directory.
      root = ""
      if (index(file, lib "/") == 1) root = lib
      else if (index(file, test "/") == 1) root = test
      else next
      dir = file
      sub(/\/[^\/]*$/, "", dir)
      lineno = 0
      while ((getline line < file) > 0) {
        lineno++
        if (line !~ /^[ \t]*(import|export)[ \t]/) continue
        uri = ""
        if (match(line, /[\047"][^\047"]+[\047"]/))
          uri = substr(line, RSTART + 1, RLENGTH - 2)
        else if (match(line, /<[^>]+>/))
          uri = substr(line, RSTART + 1, RLENGTH - 2)
        if (uri == "") continue
        if (uri ~ /^package:mangayomi\//) {
          printf "%s:%d: imports the app package: %s\n", rel(file), lineno, uri
          continue
        }
        # Non relative targets (package:, dart:, absolute) are not our business.
        if (uri ~ /^[A-Za-z][A-Za-z0-9+._-]*:/) continue
        if (uri ~ /^\//) continue
        resolved = norm(dir "/" uri)
        if (index(resolved, root "/") != 1)
          printf "%s:%d: relative import escapes %s: %s\n", rel(file), lineno, rel(root), uri
      }
      close(file)
    }
  '
)

pubspec_offenders=$(
  awk -v pkg="$PKG_ROOT" -v allowed="$ALLOWED_PATHS" '
    function norm(p,   n, parts, i, out) {
      n = split(p, parts, "/")
      out = ""
      for (i = 1; i <= n; i++) {
        if (parts[i] == "" || parts[i] == ".") continue
        if (parts[i] == "..") { sub(/\/[^\/]*$/, "", out); continue }
        out = out "/" parts[i]
      }
      return out == "" ? "/" : out
    }
    BEGIN {
      nall = split(allowed, allow, " ")
      for (i = 1; i <= nall; i++) allow_abs[i] = norm(pkg "/" allow[i])
      section = ""
      dep = ""
      in_git = 0
    }
    /^[^ \t#]/ {
      section = $0
      sub(/:.*/, "", section)
      dep = ""
      in_git = 0
      next
    }
    section !~ /^(dependencies|dev_dependencies|dependency_overrides)$/ { next }
    # A dependency key: exactly two leading spaces.
    /^  [A-Za-z0-9_]+:/ {
      dep = $0
      sub(/^  /, "", dep)
      sub(/:.*/, "", dep)
      in_git = 0
      if (dep == "mangayomi")
        printf "pubspec.yaml: declares a dependency on the app package (%s)\n", section
      next
    }
    /^[ \t]+git:/ { in_git = 1; next }
    /^[ \t]+path:/ {
      if (in_git) next
      v = $0
      sub(/^[ \t]+path:[ \t]*/, "", v)
      sub(/[ \t]*(#.*)?$/, "", v)
      gsub(/"/, "", v)
      if (v == "") next
      abs = norm(pkg "/" v)
      ok = 0
      for (i = 1; i <= nall; i++) if (abs == allow_abs[i]) ok = 1
      if (!ok)
        printf "pubspec.yaml: path dependency %s points outside the package\n", v
    }
  ' "$PUBSPEC"
)

all_offenders=$(printf '%s\n%s\n' "$offenders" "$pubspec_offenders" | sed '/^$/d')

if [ -n "$all_offenders" ]; then
  count=$(printf '%s\n' "$all_offenders" | wc -l | tr -d ' ')
  printf '%s\n' "$all_offenders"
  echo "boundary: FAIL, $count offender(s)" >&2
  exit 1
fi

echo "boundary: OK, core does not reach back into the app"
exit 0
