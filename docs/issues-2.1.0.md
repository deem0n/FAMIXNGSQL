# Issue audit for 2.1.0

Audited on 2027-01-02 against the release integration, stable dependency pins and
four-environment CI. Closure concerns the concrete defects below, not universal
SQL grammar or Moose-plugin coverage. The release target changed from the old
v3 plan to Pharo 14 / Moose 13 stable version 2.1.0.

| Issue | Resolution and regression evidence |
| --- | --- |
| #8 | Normal regeneration preserves the complete importer and generated-model package snapshots. The isolated audit retained all 420 importer definitions; `FmxSQLNamingRegenerationTest` now checks the whole importer snapshot. Destructive cleaning is a separate workflow requiring extension reload. |
| #11 | Schema/owner/overload-aware names, lookup, rename/reparent, quoting and MSE checks in `FmxSQLMooseNameTest`. |
| #12 | Valid/missing/invalid source bounds and round trips in `FmxSQLSourceAnchorProtocolTest`. |
| #13 | Stable Famix scalar/shared containment fix; `MQNavigationContainmentTest` and the SQL view-query navigation acceptance test. |
| #14 | Original source and fragment offsets through the SQL adapter; `FmxSQLSourceTextAdapterTest` and `FmxSQLRoutineSourcePositionAdapterTest`, plus the recorded live source-browser check. |
| #15 | Explicit SQL relation extractor, shared/repeated targets and unsupported input in `FmxSQLCoUsageTest`. |
| #16 | Conservative protection of external/uncertain routines, trigger/constraint bindings and the standard browser preset in `FmxSQLDeadCodeTest`. Results remain candidates, not permission to drop routines. |
| #17 | PostgreSQL comments, quoting, multiline mapping, standard detector and cleaner selection in `FmxSQLReplicationCleanerTest`. This is lexical duplication analysis, not semantic equivalence. |
| #18 | Stable MooseIDE rejects inputs without an applicable layer strategy; `MiLayerApplicabilityTest`. It does not invent SQL layer semantics. |
| #19 | Stable MooseIDE generic/non-OO reports avoid invalid package metrics; `MiModelReportRegressionTest`. Full HTML export remains outside this fix. |
| #20 | Dedicated Meta Browser notebook preserves Spec properties; `MiMetaBrowserRegressionTest`. |
| #21 | Stable Famix tokenization and Roassal name-cloud rendering; `MooseGroupNameCloudTest`. |
| #22 | Schema/table, foreign-key and candidate-call Roassal 3 graphs; `FmxSQLRoassalViewsTest`. Unsupported LegacyUI is retired. |
| #23 | Provider direction uses outgoing dependencies; `MiApplicationTest>>testDefaultDependencyQueryDirections` and existing Butterfly suites. |
| #24 | Four-image PostgreSQL 15 CI, stable dependency pins, shared installation preparation, release notes and migration requirements; see [release qualification](release-2.1.0.md). |
| #33 | Supported routine/dynamic-SQL dependencies and original body positions, metadata and MSE/adapter regressions; see the detailed [routine analysis qualification](routine-analysis-qualification.md). |

The generic dependency fixes are present in the exact Famix/MooseIDE integration
pins shipped by this release. Closing the FAMIXNGSQL tracking issues does not
claim that every separate upstream or fork PR has merged into its default branch.

Remaining source-analysis work is tracked separately: the recorded application
corpus has 349 failed routines, one timed-out routine and four failed views,
as well as many partially analyzed routines. Unsupported languages, runtime
identifiers, incomplete grammar/visitors and name resolution remain explicit
limitations. The historical model audit is not silently rerun by these closures.
