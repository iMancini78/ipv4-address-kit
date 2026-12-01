#!/usr/bin/env bash
# Tests for ipv4_address_kit.sh
#
# Run with: bash test_ipv4_address_kit.sh
#
# The test script sources the library and calls its exported function. It
# prints TAP-like output and exits non-zero if any assertion fails.

set -euo pipefail

# Resolve the directory of this script so the source path works no matter
# where the test is invoked from.
script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=ipv4_address_kit.sh
source "${script_dir}/ipv4_address_kit.sh"

failures=0
tests=0

# assert_eq DESCRIPTION EXPECTED ACTUAL
#
# Compares two strings and records a pass or fail. We use strings rather
# than exit codes so the output is readable and the failure message shows
# both sides.
assert_eq() {
  local description=$1
  local expected=$2
  local actual=$3

  tests=$((tests + 1))
  if [[ $expected == "$actual" ]]; then
    printf 'ok %d - %s\n' "$tests" "$description"
  else
    printf 'not ok %d - %s\n' "$tests" "$description"
    printf '  expected: %s\n' "$expected"
    printf '  actual:   %s\n' "$actual"
    failures=$((failures + 1))
  fi
}

# check ADDRESS EXPECTED
#
# EXPECTED is "valid" or "invalid". Runs the validator and maps its exit
# code to a word so assert_eq has something to compare.
check() {
  local address=$1
  local expected=$2
  local result
  if ipv4_kit_is_valid "$address"; then
    result=valid
  else
    result=invalid
  fi
  assert_eq "ipv4_kit_is_valid '$address' -> $expected" "$expected" "$result"
}

# --- happy path ---------------------------------------------------------
check "0.0.0.0" valid
check "127.0.0.1" valid
check "255.255.255.255" valid
check "192.168.1.1" valid
check "1.2.3.4" valid
check "10.0.0.1" valid

# --- boundary octets ----------------------------------------------------
check "0.0.0.0" valid
check "255.0.0.0" valid
check "0.255.0.0" valid
check "0.0.255.0" valid
check "0.0.0.255" valid

# --- out of range -------------------------------------------------------
check "256.0.0.1" invalid
check "1.256.0.1" invalid
check "1.1.256.1" invalid
check "1.1.1.256" invalid
check "999.999.999.999" invalid

# --- wrong field count --------------------------------------------------
check "1.2.3" invalid
check "1.2.3.4.5" invalid
check "1.2.3." invalid
check ".1.2.3" invalid
check "1..2.3" invalid
check "..." invalid
check "." invalid

# --- leading zeros (our strict interpretation) --------------------------
check "01.2.3.4" invalid
check "1.02.3.4" invalid
check "1.2.03.4" invalid
check "1.2.3.04" invalid
check "0.0.0.0" valid
check "0.0.0.00" invalid

# --- junk ---------------------------------------------------------------
check "" invalid
check " " invalid
check "1.2.3.4 " invalid
check " 1.2.3.4" invalid
check "1.2.3.4\t" invalid
check "1.2.3.4\n" invalid
check "1.2.3.-4" invalid
check "1.2.3.+4" invalid
check "1.2.3.4a" invalid
check "a.2.3.4" invalid
check "1.2.3.4/24" invalid
check "1.2.3.4:80" invalid
check "[1.2.3.4]" invalid
check "1,2,3,4" invalid
check "1.2.3.1234" invalid
check "1234.2.3.4" invalid

# --- internal helper ----------------------------------------------------
# The octet helper is not exported, but it is part of this file and worth
# a direct check so a regression points at the right place.
assert_eq "_ipv4_kit_is_octet '0'" "0" "$(_ipv4_kit_is_octet '0' && echo 0 || echo 1)"
assert_eq "_ipv4_kit_is_octet '255'" "0" "$(_ipv4_kit_is_octet '255' && echo 0 || echo 1)"
assert_eq "_ipv4_kit_is_octet '256'" "1" "$(_ipv4_kit_is_octet '256' && echo 0 || echo 1)"
assert_eq "_ipv4_kit_is_octet '00'" "1" "$(_ipv4_kit_is_octet '00' && echo 0 || echo 1)"

printf '\n1..%d\n' "$tests"
if (( failures > 0 )); then
  printf '%d test(s) failed\n' "$failures"
  exit 1
fi
printf 'all tests passed\n'
