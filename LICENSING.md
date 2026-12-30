# Licensing

Copyright © 2026 Baremon s.r.o.

## Generator source

This Source Code Form is subject to the terms of the Mozilla Public License,
v. 2.0. If a copy of the MPL was not distributed with this file, You can
obtain one at https://mozilla.org/MPL/2.0/.

The maintained generator and related project source and documentation are
licensed under MPL-2.0 ([full text](LICENSE)), subject to the boundaries
below. When distributing the covered source or its executable form, comply
with the MPL, including its source-availability and notice requirements.
Neither distribution of an independent work nor ordinary use of the
generator changes the licence of unrelated material.

## Standalone generated SQL

Baremon grants the permissions of the [PostgreSQL licence](LICENSES/PostgreSQL.txt)
for its own implementation logic only as embodied in generated SQL/DDL. This
separate output grant permits use, copying, modification and redistribution
of that material subject to the original copyright, permission and disclaimers
in the [generated SQL notice](GENERATED_SQL_NOTICE). It does not grant the
PostgreSQL licence anew to the entire generator or to material over which
Baremon has no licensing rights. The output grant does not impose MPL on
user-authored data, mapping specifications or independent code, nor does it
make a claim to rights in those materials.

Retain the complete `GENERATED_SQL_NOTICE` with every copy of generated SQL.
The standalone bundle contains the notice both as a separate exact text and
embedded in the generated SQL, the original PostgreSQL text, canonical MPL
text for the generator, and this licence map. Including the MPL text in the
bundle identifies the generator's licence; it does not apply the MPL to
output covered by the separate PostgreSQL grant. Keep these files together.

## Path-specific map

| Path or material | Licence or treatment |
| --- | --- |
| `sql/**`, `pg_jsontailor.control`, `Makefile` | MPL-2.0 (maintained extension and generator source) |
| `tools/**`, `tests/**`, `bench/**` except `bench/reference/**`, `pilot/**`, `examples/**`, `docs/**` | MPL-2.0 for Baremon's maintained source, tests, examples and documentation, not the separate generated-output grant |
| Project-owned configuration and root documentation, including `.github/**` | MPL-2.0 for Baremon's covered source; public verification keys and metadata are not asserted as copyrightable software |
| `archive/merge_patch/**`, `bench/reference/**` | Preserved historical material; original PostgreSQL licence remains applicable where relevant; no changes to evidence or claims of current product qualification |
| `LICENSE`, `LICENSES/PostgreSQL.txt`, `GENERATED_SQL_NOTICE` | Complete legal texts/notices, preserved and reproduced as such; apply the grants to the designated material |
| Standalone generated SQL/DDL containing Baremon implementation | Separate PostgreSQL grant for that embodied implementation, as described above; retain notices and applicable third-party rights |

Third-party software used to build, test or run the extension remains under
its applicable original terms. No third-party licence, attribution or
copyright is changed by this map. The MPL notice at the root supplies the
source-form notice for the covered files where per-file notices are not
present.

## Redistribution and contributions

Source archives contain the full canonical MPL text, preserved original
PostgreSQL licence, generated SQL notice and licence map. Packagers distributing
generator source or executable form must preserve these applicable artefacts
and satisfy the MPL's requirements. See [Contributing](CONTRIBUTING.md) for
output-grant requirements where future contributions can be embedded in SQL.

The change applies prospectively to this source revision and later revisions
under their stated licences. Historical revisions and copies already granted
under the PostgreSQL licence are not relicensed retroactively and existing
rights remain intact. Historical benchmark evidence and source identities
remain unchanged. No maintenance, warranty, support or SLA is promised by
this licensing arrangement.
