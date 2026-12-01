# ipv4-address-kit

Validate whether a string is a well-formed IPv4 address in dotted-quad form.

```bash
source ipv4_address_kit.sh

if ipv4_kit_is_valid "192.168.1.1"; then
  echo "valid"
fi

ipv4_kit_is_valid "256.1.1.1" || echo "rejected"
```

The library exports one function: `ipv4_kit_is_valid ADDRESS`. It returns 0
when `ADDRESS` is a valid dotted quad and 1 otherwise. It prints nothing, so
it is safe to use inside `if` and `&&` chains.

## Why this exists

The usual way to check an IPv4 address in shell is a regular expression. A
single regex that accepts `1.2.3.4` tends to also accept `999.1.1.1`, because
range-checking octets in a regex means enumerating 0-255 by hand. This library
splits on dots and range-checks each field, which is shorter, easier to read,
and actually enforces the 0-255 bound. The trade-off is a handful of field
splits per call instead of one regex match; for validation at human rates that
is irrelevant.

## The edge you will hit

Leading zeros are rejected. `01.2.3.4` is not a valid address here, even
though some tools accept it and interpret it as octal. The brief was
ambiguous on this point, so this library picks the strict reading: a field is
one to three digits with no leading zero unless the field is exactly `0`. If
you need to accept `01.2.3.4`, normalise it before calling.

## Rules

An address is valid when:

- it has exactly four fields separated by single dots;
- each field is one to three ASCII digits, with no sign and no whitespace;
- no multi-digit field starts with `0`;
- each field's value is at most 255.

Surrounding whitespace, CIDR suffixes, ports, and bracketed forms are all
rejected. This validator is for a bare dotted-quad string.

## Tests

```bash
bash test_ipv4_address_kit.sh
```
