#!/bin/sh
# test_39_tag_change.sh — a changed tag in pike.json re-resolves the module
#
# Goal: when pike.json pins a module at a tag other than the one pike.lock
# records, `pmp install` installs the pike.json tag and rewrites pike.lock.
# The pinned tag is the project's declared intent; the lockfile only records
# what the last resolution produced.
#
# Method: the real case from pmp#52. pike-language-server moved
# pike_introspect from v0.2.0 to v1.0.0 in pike.json, and `pmp install` said
# "installing from ./pike.lock (up to date)" and kept v0.2.0. Here PUnit
# (punit-tests, a dependency-free module) goes v1.0.0 -> v1.3.0 and back.
# The lockfile completeness check compared name and source with the version
# stripped, so a tag change never made the lockfile stale.
#
# Needs network access to GitHub, like test_36 and test_38. A download
# failure is a failure here, not a silent pass.

TESTDIR="$(mktemp -d)"
cd "$TESTDIR"

write_manifest() {
    cat > pike.json << JSON
{
  "dependencies": {
    "PUnit": "github.com/TheSmuks/punit-tests#$1"
  }
}
JSON
}

# pike.lock and modules/ must both be at the tag pike.json names.
check_punit_at() {
    _step="$1"
    _tag="$(awk -F'	' '$1 == "PUnit" { print $3 }' pike.lock | head -1)"
    assert "$_step: PUnit locked at $2" "$2" "$_tag"
    _link="$(readlink modules/PUnit.pmod)"
    assert_output_contains "$_step: modules/PUnit.pmod is $2" "punit-tests-$2" "$_link"
}

printf '\n=== Tag change: first install ===\n'
write_manifest v1.0.0
"$PMP" install > /dev/null 2>&1
check_punit_at "first install" "v1.0.0"

printf '\n=== Tag change: upgrade in pike.json ===\n'
write_manifest v1.3.0
_out="$("$PMP" install 2>&1)"
case "$_out" in *"(up to date)"*) _replayed=yes ;; *) _replayed=no ;; esac
assert "upgrade does not replay the old lockfile" "no" "$_replayed"
check_punit_at "upgrade" "v1.3.0"

printf '\n=== Tag change: downgrade in pike.json ===\n'
write_manifest v1.0.0
"$PMP" install > /dev/null 2>&1
check_punit_at "downgrade" "v1.0.0"

printf '\n=== Tag change: unchanged tag still replays the lockfile ===\n'
_out="$("$PMP" install 2>&1)"
assert_output_contains "unchanged tag installs from pike.lock" "(up to date)" "$_out"
check_punit_at "replay" "v1.0.0"

printf '\n=== Tag change: frozen lockfile refuses a changed tag ===\n'
write_manifest v1.3.0
_out="$("$PMP" install --frozen-lockfile 2>&1 || true)"
assert_output_contains "frozen lockfile refuses a changed tag" "frozen lockfile" "$_out"
check_punit_at "frozen" "v1.0.0"

cd /
rm -rf "$TESTDIR"
