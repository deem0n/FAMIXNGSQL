# Changelog

## 2.1.0 — 2027-01-02

Targets **Pharo 14 with Moose 13 stable** and retains Pharo 13 CI. Integrates the
Moose compatibility and routine-analysis PRs previously tracked for v3.0.0.
The existing v1.0.0 and v2.0.0 tags are unchanged.

### Installation and compatibility

- Use `github://deem0n/FAMIXNGSQL:v2.1.0/src` for the Core importer.
- The README provides a standard-tool installation for the official Moose 13
  stable / Pharo 14 image, with the same compatibility preparation used in CI.
- Keep Famix on stable v1.2.1 plus the Name Cloud/containment fixes and MooseIDE
  on stable v2.0.8 plus the Meta Browser, model-report, provider and layer fixes.
- Extend the existing workflow to test the SHA-256-verified Moose 13 stable /
  Pharo 14 image, alongside plain Pharo 13/14 and Moose 13 / Pharo 13.

### Model and tooling

- Qualify SQL names by schema, owner and overload; complete source-anchor bounds
  and source availability for standard Moose tools.
- Add SQL Source Text, co-usage, conservative dead-code and duplication presets,
  plus Roassal 3 schema containment, foreign-key and routine-call graphs.
- Improve the existing PetitParser SQL/PLpgSQL grammar and AST traversal for
  CTEs, arrays, CASE, PERFORM, CALL, clauses, nested blocks and exception paths.
- Infer dependencies from literal dynamic SQL and supported variable bindings,
  including `format()` identifier placeholders. Preserve uncertainty instead of
  inventing runtime targets.
- Retain full CREATE definitions and routine execution metadata separately from
  body text. Store reference positions in the original source and preserve them
  through MSE; distinguish coarse source spans from uncertain targets.
- Preserve diagnostic reports when Moose refreshes model caches.

### Upgrade requirements

This requested minor release includes migration-sensitive API/model changes;
it is not universally backward compatible with 2.0.0.

- Replace SQL-domain `query`/`query:` calls on views and derived tables with
  `sqlQuery`/`sqlQuery:`. No legacy importer translation is installed.
- Rebuild name indexes/bookmarks that depend on old Moose names. Reimport
  databases for the new model; old MSE migration is not guaranteed.
- Replace the unsupported `LegacyUI` group with `MooseIDE` and Roassal 3 views.

### Known limits

Parsing and resolution remain incomplete: the recorded application corpus has
349 failed routines, one timeout, four failed views and many partial results.
A missing link does not prove the absence of a dependency. Other PostgreSQL
versions, universal Moose plugin compatibility and full HTML report export are
not certified. The strengthened regeneration regression verifies complete importer-package
ownership, resolving the historical behavior reported in issue #8 for the
supported generation path.

See the [release qualification](docs/release-2.1.0.md) and
[routine-analysis report](docs/routine-analysis-qualification.md).

## 2.0.0 — 2026-09-17

This is the Pharo 13 / Moose 13 migration of FAMIXNGSQL. It supersedes the
historical Pharo 7 release; the `v1.0.0` tag remains unchanged.

### Breaking changes

- Use `github://deem0n/FAMIXNGSQL:v2.0.0/src` to install the release. Packages use
  Tonel under `src`; historical `/repository` loading instructions do not apply.
- Use `FmxSQLModel` in place of the historical `FmxSQLMooseModel`.
- Generated classes and traits target the current Famix infrastructure. Pharo 7,
  Pharo 10 and older Moose versions are not supported by this release's tests.
- The default group is `Core`. Historical GT/Telescope/connection-manager UI
  packages are isolated in `LegacyUI` and are not validated for this release.
- Regenerated containment and source-anchor relations may differ from older
  MSE exports. Cross-version import of historical MSE files is not guaranteed.

### Model and importer

- Restore namespace ownership, association direction and source-holder/anchor
  relationships on the current metamodel builder.
- Preserve CHECK and exclusion constraint calls to routines and inverse links.
- Integrate updated PgMetadata extraction through upstream P3 code, including
  materialized views, partitioned/foreign tables, routine OIDs/languages,
  parameter order/modes and trigger ownership on tables or views.
- Read catalogs in a read-only, repeatable-read transaction and close the
  metadata connection after extraction.
- Use separate SQL and PL/pgSQL parser entry points. Preserve source when
  syntax, language or name resolution is unsupported.
- Record per-object analysis status, diagnostics and timeouts. Ambiguous calls
  retain candidate routines; runtime-dependent dynamic SQL targets are not guessed.
- Preserve entity identity, inverse relations and source anchors through MSE
  export/import. Export diagnostics separately as JSON.
- Exclude the abstract structural base generator from global regeneration.

### Tests and continuous integration

- Share smalltalkCI configuration between Travis CI and GitHub Actions.
- Test both a plain Pharo 13 image and the ready-made Moose 13 / Pharo 13 image
  against a disposable PostgreSQL 15 service.
- Run importer, metamodel-generator selection and PgMetadata suites. Fixtures
  create unique schemas and clean them up after each scenario.

### Known limits

- SQL/PL/pgSQL parsing and semantic analysis are incomplete. The documented `mi`
  import retained 70,143 unique entities but still reported 520 parser syntax
  failures and additional reference-resolution errors. Consult the analysis
  report rather than treating a completed import as complete source coverage.
- The upstream Moose 13 image is a rolling development build. Other runtime
  combinations and `LegacyUI` remain unvalidated.
- Some transitive dependencies still follow upstream branches; the dependency
  stack is not fully frozen by the FAMIXNGSQL tag alone.
- Package ownership after metamodel regeneration remains tracked in issue #8.

See [README](README.md) for installation and examples, and the
[migration audit](docs/pharo13-migration-audit.md) for detailed evidence.

## 1.0.0 — 2019-09-02

Historical upstream release for Pharo 7:
[release notes](https://github.com/juliendelplanque/FAMIXNGSQL/releases/tag/v1.0.0).
