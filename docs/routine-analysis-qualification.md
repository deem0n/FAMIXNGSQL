# Routine-analysis qualification

Qualification recorded on 2027-01-01 for [FAMIXNGSQL #34](https://github.com/deem0n/FAMIXNGSQL/pull/34), integration revision `71421268856de88b0e75772e16e5b34a6c45f3e8`. This candidate builds on #32 and targets `release/v3-qualification`; these results do not constitute a v3.0.0 release.

The candidate builds table, view and routine dependencies from SQL and PL/pgSQL bodies using the existing PetitParser grammar and AST. It adds conservative analysis of generated SQL and keeps source locations in the original body. Qualification combines automated regression tests, a separate parser comparison and a fresh model of all application schemas in the private `mi` database. This report publishes aggregate measurements only.

## Revisions and related changes

| Component | Qualified revision | Review |
| --- | --- | --- |
| FAMIXNGSQL integration | `71421268856de88b0e75772e16e5b34a6c45f3e8` | [FAMIXNGSQL #34](https://github.com/deem0n/FAMIXNGSQL/pull/34) |
| PostgreSQLParser combined SQL/PLpgSQL integration | `b3f3fb291b1d06b60049fb8330086c6cb43c4900` | [SQL changes #1](https://github.com/deem0n/PostgreSQLParser/pull/1), [PL/pgSQL changes #2](https://github.com/deem0n/PostgreSQLParser/pull/2) |
| PgMetadata routine definitions | `eac90f222315317ffb12ab6173c91c27a7b123ce` | [PgMetadata #2](https://github.com/deem0n/PgMetadata/pull/2) |
| Famix, based on Moose 13 stable/v1.2.1 | `d9a93c6b5caf47e893ab192c857ee9be01f66201` | Stable integration of the Name Cloud and containment fixes |
| Fame | `c5aae4e879f61f178ac0aaf53d003daee856b11c` | Immutable dependency pin |

The parser PRs are separate review units; the FAMIXNGSQL baseline loads their combined integration revision. A passing FAMIXNGSQL build does not imply that every related PR has an independent CI workflow or is merged.

## Automated qualification

The [clean GitHub Actions push run](https://github.com/deem0n/FAMIXNGSQL/actions/runs/53179292444) passed at the FAMIXNGSQL revision above. All jobs used disposable PostgreSQL 15 databases.

| Environment | Passed | Failures | Errors |
| --- | ---: | ---: | ---: |
| Fresh Pharo64-13 | 207 | 0 | 0 |
| Fresh Pharo64-14 | 207 | 0 | 0 |
| Prebuilt Moose64-13 | 368 | 0 | 0 |

The Moose job includes the SQL integration and selected existing Moose/Famix UI regressions. Its bootstrap refreshes stale prebuilt Famix/Fame baseline registrations, so the pinned Fame exporter receives its `ContainersHashTable` dependency. It also uses the bounded HTTP-header limit required for current GitHub archive responses. These changes affect the disposable CI image.

Separately, the local full integration suite passed **230/230** tests, and **68** focused source-position, metadata and flow regressions passed in the running Pharo 14 image. After the model was installed, all seven reporting tests and six source-adapter tests also passed in that live image. The reporting regression verifies that Moose cache refreshes preserve diagnostics. These suites overlap and have different selections; their counts must not be added to estimate unique coverage. CI validates the declared matrix and test selections, not every Moose tool or every PostgreSQL release.

## Parser comparison

A comparable private corpus run, with a two-second budget per body, measured the same **1,948 SQL/PLpgSQL routine bodies** before and after the grammar improvements:

| Measurement | Result |
| --- | ---: |
| Previously parsed bodies | 1,402 |
| Parsed bodies after improvements | 1,598 |
| Newly accepted bodies | 196 |
| Previously accepted bodies that regressed | 0 |
| Views accepted in that parser measurement | 82 / 85 |

This measurement was taken before the last small parser corrections. It is retained as comparative evidence, not relabeled as a final-revision benchmark. Parser acceptance means an AST was produced within that measurement's budget; it does not establish that the model visitor completed, that all names resolved or that every dependency was found.

## Fresh application-model results

The installed live model contains **112,428 entities**. The pre-MSE analysis report counted **112,429**; the round trip removes one redundant, unattached source-language entity. Reference, anchor and routine counts are unchanged. The report records **4,813 errors** and **4,227 warnings**. Diagnostics are events and can occur several times in one body; these totals are not counts of failed routines. Catalog extraction was read-only. Routine bodies and generated SQL were not executed for this analysis.

### Routine analysis

The application routine population is **2,461**, including trigger routines and routines whose implementation language is unsupported by the body visitor.

| Status | Count | Meaning |
| --- | ---: | --- |
| `visited` | 137 | Visitor completed without recorded diagnostics |
| `partial` | 1,461 | Visitor completed with diagnostics; retained links require uncertainty-aware interpretation |
| `failed` | 349 | Parsing or visiting raised an error; catalog information and any previously built partial information remain |
| `timedOut` | 1 | Per-entity analysis budget expired |
| `catalogOnly` | 2 | Catalog representation retained without body analysis, for an aggregate or stub |
| `unsupportedLanguage` | 511 | Implementation language is outside the SQL/PLpgSQL visitor scope |
| **Total** | **2,461** | |

A `visited` status is completion of the current implementation, not proof of semantic completeness. A `partial` status can arise from warnings such as unresolved overloads, as well as errors recorded while processing individual constructs. Neither status should be interpreted as PostgreSQL execution validation.

### View analysis

| Status | Count |
| --- | ---: |
| `visited` | 44 |
| `partial` | 37 |
| `failed` | 4 |
| **Total** | **85** |

These are final visitor results and therefore differ from the earlier 82/85 parser-acceptance measurement.

### Dependencies and source locations

| Measurement | Count |
| --- | ---: |
| `FmxSQLReference` instances, including subtypes | 31,543 |
| References marked `isDynamic` | 323 |
| References marked `isPotential` | 14,523 |
| Entity source anchors checked | 38,426 |
| References with source anchors | 27,443 |
| Reference anchors marked coarse (`sourceAnchorIsExact = false`) | 49 |

Dynamic and potential references are overlapping classifications, not disjoint totals. Potential targets include unresolved name/overload alternatives and conservative dynamic inference. A link does not prove an execution path is taken.

All **38,426** inspected entity source anchors had valid bounds and nonempty source text. All **323 dynamic references** have anchors. The **4,100 unanchored references** are catalog-level `FmxSQLColumnReference` links outside procedures; they do not denote body occurrences. Full navigation coverage across every reference kind is therefore not claimed. Bounds checks alone do not prove every highlighted substring is semantically exact. Focused tests additionally assert expected original substrings, repeated identifiers, Unicode before tokens, MSE round trips and Moose UI coordinate rebasing.

Anchor positions are **one-based, inclusive Pharo string indices into the original routine body**. Dynamic references map back to contributing body literals or assignments. When an exact token cannot be isolated, the enclosing contributing expression is used and `sourceAnchorIsExact` is false. Source precision and target certainty are independent: an exact token can refer to several possible targets.

Full catalog `CREATE OR REPLACE` text is stored separately as `sqlDefinition`; it does not replace the body used by anchors. Routine kind, set-returning/security flags, volatility, parallel safety and configuration settings are retained independently. Aggregates safely have no `pg_get_functiondef` definition. Model properties and source anchors persist through MSE; analysis diagnostics are retained in the separate JSON companion report rather than being reconstructed from MSE.

## Outstanding limits and release interpretation

- The final model still contains 349 failed routines, one timed-out routine and four failed views. A green regression suite does not erase these analysis gaps.
- Unsupported grammar and incomplete visitor/name-resolution handling can omit dependencies. Catalog/system objects outside the selected model, search paths, overloads and runtime-computed identifiers can remain unresolved.
- Dynamic SQL analysis follows supported literal construction and conservative variable-flow alternatives. Runtime database values, arbitrary function execution and unknown identifiers are not evaluated. Unknown placeholders are not created as real database objects.
- Coarse source mappings intentionally highlight a contributing expression rather than claiming a precise token. Missing links or missing anchors must not be treated as evidence that a dependency does not exist.
- The public report does not include private SQL, schema/routine names, detailed diagnostics, database exports or model artifacts. The aggregate audit and CI results qualify this candidate; they do not constitute a v3.0.0 release. The updated model has been installed and opened in the running Pharo 14 image; the preceding model is retained as `mi (before routine analysis)`.

For the model API and navigation examples, see the [README](../README.md#routine-dependencies-and-generated-sql) and [dynamic-SQL template documentation](dynamic-sql-templates.md). Release decisions remain part of the [v3 qualification plan](v3-release-plan.md).
