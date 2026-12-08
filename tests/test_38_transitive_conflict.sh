#!/bin/sh
# test_38_transitive_conflict.sh — a transitive dep that names a direct dep
#
# Goal: a module the project depends on directly, which another dependency
# also requests at a different version, is resolved once — at the project's
# version — and written to pike.lock once.
#
# Method: the real case that broke pike-language-server's pike.lock (its PR
# #188). The project pins PUnit v1.3.0 and pike_introspect v0.2.0, and
# pike-introspect v0.2.0 itself depends on PUnit v1.0.0. `pmp install` used to
# keep v1.3.0 but append a second PUnit line; `pmp update` used to replace the
# direct v1.3.0 with the transitive v1.0.0 and write both lines.
#
# Needs network access to GitHub, like test_36. A download failure is a
# failure here, not a silent pass.

backup_store
rm -rf "${HOME:-/tmp}/.pike/store"

TESTDIR="$(mktemp -d)"
cd "$TESTDIR"

cat > pike.json << 'JSON'
{
  "dependencies": {
    "pike_introspect": "github.com/TheSmuks/pike-introspect#v0.2.0",
    "PUnit": "github.com/TheSmuks/punit-tests#v1.3.0"
  }
}
JSON

# The lockfile must name PUnit exactly once, at the project's version, and the
# installed symlink must point at that version.
check_punit_once() {
    _step="$1"
    _lines="$(grep -c '^PUnit	' pike.lock 2>/dev/null)"
    assert "$_step: pike.lock has one PUnit line" "1" "$_lines"
    _tag="$(awk -F'	' '$1 == "PUnit" { print $3 }' pike.lock | head -1)"
    assert "$_step: PUnit locked at the direct version" "v1.3.0" "$_tag"
    _link="$(readlink modules/PUnit.pmod)"
    assert_output_contains "$_step: modules/PUnit.pmod is v1.3.0" "punit-tests-v1.3.0" "$_link"
}

printf '\n=== Transitive conflict: install ===\n'
rm -rf modules pike.lock
_out="$("$PMP" install 2>&1)"
assert_output_contains "install downloaded the deps" "stored" "$_out"
check_punit_once "install"

printf '\n=== Transitive conflict: update without a lockfile ===\n'
rm -f pike.lock
"$PMP" update > /dev/null 2>&1
check_punit_once "update"

printf '\n=== Transitive conflict: replay of a lockfile listing PUnit twice ===\n'
# Lockfiles written by the old code carry the duplicate; replaying one must
# not carry it forward.
_dup="$(grep '^PUnit	' pike.lock)"
printf '%s\n' "$_dup" >> pike.lock
"$PMP" install > /dev/null 2>&1
check_punit_once "replay"

printf '\n=== Transitive conflict: transitive request arrives first ===\n'
# parse_deps sorts names, so "Aintrospect" is resolved before "PUnit" and its
# transitive PUnit v1.0.0 request comes before the project's own v1.3.0.
cat > pike.json << 'JSON'
{
  "dependencies": {
    "Aintrospect": "github.com/TheSmuks/pike-introspect#v0.2.0",
    "PUnit": "github.com/TheSmuks/punit-tests#v1.3.0"
  }
}
JSON
rm -rf modules pike.lock
"$PMP" install > /dev/null 2>&1
check_punit_once "transitive-first install"
rm -f pike.lock
"$PMP" update > /dev/null 2>&1
check_punit_once "transitive-first update"

cd /
rm -rf "$TESTDIR"
