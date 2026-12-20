#!/usr/bin/env bash
# Repo-level static security checks from AGENTS.md.
# Exits non-zero when a rule is violated. Reviews (not failures) are prefixed with REVIEW.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

fail=0
SRC=Sources/BloomCore

check() { # description, pattern, paths...
  local description="$1" pattern="$2"
  shift 2
  local hits
  hits=$(grep -rnE --include='*.swift' --include='*.m' --include='*.h' -- "$pattern" "$@" 2>/dev/null)
  if [ -n "$hits" ]; then
    echo "SECURITY CHECK FAILED: $description"
    echo "$hits"
    fail=1
  fi
}

review() { # description, pattern, paths...
  local description="$1" pattern="$2"
  shift 2
  local hits
  hits=$(grep -rnE --include='*.swift' --include='*.m' --include='*.h' -- "$pattern" "$@" 2>/dev/null)
  if [ -n "$hits" ]; then
    echo "REVIEW: $description"
    echo "$hits"
  fi
}

check "print() in library code"                      '\bprint\('                     "$SRC"
check "NSLog in library code"                        '\bNSLog\('                     "$SRC"
check "arbitrary loads / ATS exceptions"             'NSAllowsArbitraryLoads|NSExceptionDomains' "$SRC" Package.swift
# The recovery key is intentionally stored in iCloud Keychain (E2EE) so the user
# can sign in on another device. This is the only allowed synchronizable item.
icloud_sync_hits=$(grep -rnE --include='*.swift' --include='*.m' --include='*.h' -- \
    'kSecAttrSynchronizable.*(true|kCFBooleanTrue)' "$SRC" 2>/dev/null \
    | grep -v "^$SRC/Bloom/Helpers/ICloudKeychain.swift:")
if [ -n "$icloud_sync_hits" ]; then
    echo "SECURITY CHECK FAILED: iCloud-synced keychain items"
    echo "$icloud_sync_hits"
    fail=1
fi
check "force try / force cast in library code"       'try!|[^a-zA-Z]as!\s'           "$SRC"
check "secrets-looking literals"                     '(api[_-]?key|secret|token|password)[[:space:]]*[:=][[:space:]]*"[^"]+"' "$SRC"
check "public error logging in library code"         'Logger\.bloom\.[a-zA-Z]+\(.*\\\([^)]*\b(error|localizedDescription)\b[^)]*privacy:[[:space:]]*\.public' "$SRC"
check "Task.sleep in tests"                          'Task\.sleep'                   Tests
check "UserDefaults.standard in library code"        'UserDefaults\.standard'        "$SRC"

# Every SecItemAdd call site must set kSecAttrAccessible explicitly.
while IFS= read -r file; do
  if grep -qE 'SecItemAdd' "$file"; then
    if ! grep -qE 'kSecAttrAccessible' "$file"; then
      echo "SECURITY CHECK FAILED: SecItemAdd without kSecAttrAccessible in $file"
      fail=1
    fi
  fi
done < <(find "$SRC" -name '*.swift' -o -name '*.m' -o -name '*.h')

review "keychain writes (confirm accessibility)"     'SecItemAdd' "$SRC"

exit $fail
