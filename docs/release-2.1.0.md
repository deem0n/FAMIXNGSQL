# FAMIXNGSQL 2.1.0 release qualification

Release target: **Pharo 14 / Moose 13 stable**, with Pharo 13 compatibility retained. On 2027-01-02 the release target changed from the previous v3 candidate to 2.1.0. The v1.0.0 and v2.0.0 tags remain unchanged. This is not a claim that all remaining v3 research and regeneration work is complete.

## Integrated PRs

| PR | Change |
| --- | --- |
| #25 | Source-anchor bounds and source availability |
| #26 | Qualified SQL names across schemas, owners and overloads |
| #27 | Standard Moose Source Text browser |
| #28 | SQL relation co-usage |
| #29 | Conservative SQL dead-code preset |
| #30 | PostgreSQL-aware duplication cleaning |
| #31 | Roassal 3 SQL graphs and retirement of unsupported LegacyUI |
| #34 | Routine dependencies, dynamic SQL, original source positions and routine metadata |
| #32 | Combined release integration and clean-image qualification |

The original PR histories are preserved with merge commits. Four branch tips differed only by older integration merges; their histories were joined while retaining the newer, qualified CI bootstrap. The SQL source tree was unchanged by those history-only merges.

## Runtime and dependency scope

The primary UI target is the official [Moose 13 stable / Pharo 14 archive](https://github.com/moosetechnology/Moose/releases/download/v13.x.x/Moose13-stable-Pharo64-14.zip), SHA-256 `ee7724c4a37c5828a1561177e63593ee9ea1410eaba4bc89322c7010eb4f68ad`.

Famix stays on stable v1.2.1 plus the qualified Name Cloud and scalar containment fixes, revision `d9a93c6b5caf47e893ab192c857ee9be01f66201`. MooseIDE uses stable v2.0.8 plus the four qualified generic-tool fixes, revision `7503d630fd3ba360caea64dc96a8f0e15b644bb8`. The latter replaces the older development-based CI overlay; it preserves the stable package APIs used in the running Pharo 14 image. Fame, PgMetadata, parser and PetitParser pins are listed in the README.

`scripts/prepare-moose13-stable.st` is shared by the documented installation and CI. CI separately clears stale Iceberg registrations only inside its disposable images. The public preparation script does not unregister unrelated repositories. No scenario tests run against the application `mi` database.

## Validation

The release CI matrix runs PostgreSQL 15 scenarios, SQL importer/generator tests and the applicable standard-tool regressions on:

- Fresh Pharo 13.
- Fresh Pharo 14.
- Moose 13 stable / Pharo 13.
- Moose 13 stable / Pharo 14, using the SHA-256-verified archive above.

The existing workflow is used; no extra workflow or Travis service is required. Release publication requires green checks on the final integration commit. The release notes link the completed run.

Before release integration, the exact routine-analysis code passed 230 local tests; clean CI passed 207 tests on each plain Pharo version and 368 on Moose 13. See the [routine qualification report](routine-analysis-qualification.md) for exact revisions and historical evidence. Release matrix counts may differ because the stable MooseIDE packages retain their own existing tests.

The running Pharo 14 image already contains the rebuilt `mi` model: 112,428 entities, 31,543 references and 38,426 valid nonempty source anchors. This task changes release packaging and stable-image CI; it does not rerun or relabel the 2027-01-01 read-only database import. The previous model is preserved separately in that image.

## Upgrade requirements and remaining limits

The requested 2.1.0 version contains migration-sensitive changes. View and derived-table defining queries use `sqlQuery`; qualified Moose names change lookup identifiers; the unvalidated `LegacyUI` group is removed. Clients and saved models may require migration or reimport. These changes are explicitly documented rather than represented as universally backward compatible.

The measured private corpus still includes 349 failed routine analyses, one timeout, four failed views and many partial results. Runtime identifiers, unsupported syntax and unresolved overloads/search paths remain limitations. This release does not certify every Moose tool, OO metrics on SQL, HTML report export, arbitrary SQL clone semantics or other PostgreSQL versions. Issue #8 was rechecked in an isolated Pharo 14 image: all 420 importer definitions and the generated model snapshot were unchanged after generation. The existing regression now asserts both complete snapshots, rather than checking only one extension method. Destructive `generateWithCleaning` still intentionally requires reloading extensions, as documented.

Dependency fixes remain pinned to exact reviewed commits in the forks. This release does not imply that every upstream PR is merged or that all transitive dependencies are immutable.
