# Pseudonymisation and k-anonymity — results (post-erasure data)

1. A dictionary of 599 leaked emails re-identified 602 rows from plain SHA-256; the same attack without the secret re-identified 0 HMAC rows.
2. 1,079/1,183 rows were unique at postal-code + birth-year + tier; country + birth-decade + tier left 455 rows in groups below 5, so suppressing them retained 728 rows.
3. Release only after removing direct identifiers, suppressing groups below k=5 and reviewing contextual re-identification risk; an HMAC remains pseudonymous personal data, and k-anonymity alone is not proof of anonymity.
