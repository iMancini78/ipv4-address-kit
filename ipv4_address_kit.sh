#!/usr/bin/env bash
# ipv4_address_kit.sh - IPv4 address validation helpers.
#
# Source this file to use the functions below. It defines no side effects
# beyond setting a couple of read-only constants.
#
# Design note: we validate by parsing rather than by a single regular
# expression. A single regex for a "valid" dotted quad either rejects
# legitimate forms (leading zeros in some readings) or accepts out-of-range
# octets like 999.1.1.1. We split on dots, check each field is a run of
# digits, and range-check the integer value. That is easy to reason about
# and easy to test.
#
# Interpretation we commit to (stated in README):
#   * Exactly four fields, separated by single dots.
#   * Each field is one to three ASCII digits, no sign, no whitespace.
#   * Leading zeros are rejected ("01" is not accepted). This is the
#     strict reading; it avoids ambiguity about octal-looking input.
#   * Each field's numeric value must be 0..255.
#   * No surrounding whitespace is tolerated.

# Maximum number of fields in a dotted quad.
readonly IPV4_KIT_FIELD_COUNT=4

# Highest value an octet may hold.
readonly IPV4_KIT_MAX_OCTET=255

# _ipv4_kit_is_octet FIELD
#
# Returns 0 if FIELD is a canonical decimal octet (1-3 digits, no leading
# zero unless the field is exactly "0", value <= 255). Returns 1 otherwise.
#
# We keep this internal so callers only ever see the boolean validator.
_ipv4_kit_is_octet() {
  local field=$1

  # Empty field: catches "1..2.3" and trailing dots.
  if [[ -z $field ]]; then
    return 1
  fi

  # Reject anything that is not purely digits. This also rejects signs,
  # spaces, and embedded dots (which cannot occur after splitting, but the
  # guard is cheap and keeps the function honest on its own).
  if [[ ! $field =~ ^[0-9]+$ ]]; then
    return 1
  fi

  # Reject leading zeros on multi-digit fields. "0" itself is fine.
  if [[ ${#field} -gt 1 && ${field:0:1} == "0" ]]; then
    return 1
  fi

  # More than three digits cannot be a valid octet.
  if [[ ${#field} -gt 3 ]]; then
    return 1
  fi

  # Range check. Strip leading zeros for the arithmetic comparison so that
  # bash does not treat the value as octal.
  local value=$((10#${field}))
  if (( value > IPV4_KIT_MAX_OCTET )); then
    return 1
  fi

  return 0
}

# ipv4_kit_is_valid ADDRESS
#
# Returns 0 if ADDRESS is a well-formed IPv4 address under the rules above,
# 1 otherwise. Never prints anything.
#
# We deliberately do not accept hostnames, CIDR suffixes, ports, or
# bracketed forms. This is a validator for a bare dotted-quad string.
ipv4_kit_is_valid() {
  local address=$1

  # Reject empty input early; splitting it would produce one empty field
  # and we would reject that anyway, but this is clearer.
  if [[ -z $address ]]; then
    return 1
  fi

  # Reject any whitespace anywhere. Bash's IFS splitting below would
  # otherwise silently trim it.
  if [[ $address =~ [[:space:]] ]]; then
    return 1
  fi

  # Split on dots. IFS=. with read -ra keeps empty fields, so "1..2.3"
  # yields four fields with an empty one, which _ipv4_kit_is_octet rejects.
  local -a fields
  IFS='.' read -ra fields <<< "$address"

  if (( ${#fields[@]} != IPV4_KIT_FIELD_COUNT )); then
    return 1
  fi

  local field
  for field in "${fields[@]}"; do
    if ! _ipv4_kit_is_octet "$field"; then
      return 1
    fi
  done

  return 0
}
