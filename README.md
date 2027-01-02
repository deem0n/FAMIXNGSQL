# FAMIXNGSQL

[![Tests](https://github.com/deem0n/FAMIXNGSQL/actions/workflows/tests.yml/badge.svg)](https://github.com/deem0n/FAMIXNGSQL/actions/workflows/tests.yml)

FAMIXNGSQL builds a FAMIX model of a PostgreSQL database: schemas, tables, views,
constraints, routines, triggers, source code and references between entities.
**2.1.0** targets **Pharo 14 with Moose 13 stable**, with Pharo 13 retained in
CI. This release includes the SQL navigation, visualization and routine-analysis
work previously tracked as the v3 candidate. Version 3.0.0 is not published.
See the [changelog](CHANGELOG.md), [2.1.0 release plan](docs/release-2.1.0.md)
and [upgrade notes](#upgrading-from-200).

The unreleased `moose13` branch also supports **PLV8 JavaScript routine
analysis**: SQL passed to `plv8.execute`/`prepare`, literal-derived strings,
function calls through `plv8.find_function`, and original-body source anchors.
It uses SmaCC for JavaScript and the existing PetitParser PostgreSQL parser for
embedded SQL. See [PLV8 support and limitations](docs/plv8-analysis.md).
This feature is not included in the published `v2.1.0` tag.

The import has two stages:

1. [PgMetadata](https://github.com/deem0n/PgMetadata) reads PostgreSQL catalogs
   through [P3](https://github.com/deem0n/P3) and builds a metadata model.
2. FAMIXNGSQL creates `FmxSQL*` entities, parses supported SQL/PL/pgSQL source
   with [PostgreSQLParser](https://github.com/deem0n/PostgreSQLParser), and resolves
   references into the model. It records incomplete analysis explicitly.

Catalog extraction and source analysis have different coverage. A successful
import preserves objects and source even when parts of their code cannot be
parsed or resolved. See [the migration audit](docs/pharo13-migration-audit.md)
for the original-model comparison, validation evidence and remaining work.

## Compatibility and dependencies

Version 2.1.0 uses the **Moose 13 stable** metamodel on **Pharo 13 or 14**.
Pharo and Moose versions are separate: running Pharo 14 does not require
switching the model to Moose 14 or Famix development.

Release qualification on **2027-01-02**:

| Environment | Qualification |
| --- | --- |
| Pharo 14 / Moose 13 stable | Primary target: official stable image, plus pinned Famix and MooseIDE compatibility fixes |
| Fresh Pharo 14 | Core/importer/generator tests with the stable Famix metamodel |
| Pharo 13 / Moose 13 stable | Retained compatibility and tool regression jobs |
| PostgreSQL 15 | Disposable CI scenarios; local metadata and model checks used PostgreSQL 15.14 |

The [release plan](docs/release-2.1.0.md) links the final CI evidence. The existing
workflow also tests the exact Moose 13 stable / Pharo 14 image archive, verified
by SHA-256; this combination is distinct from plain Pharo 14 core tests.

Current dependency pins:

| Component | Tested version or revision |
| --- | --- |
| Moose | **13 stable**, official `v13.x.x` image on Pharo 14; stable maintenance source `26b297790c5561c1e86894bcd1a15c53ad8c464e` used in the local image |
| MooseIDE | `7503d630fd3ba360caea64dc96a8f0e15b644bb8`, based on stable v2.0.8 with Meta Browser, report, provider and layer fixes |
| PgMetadata | `eac90f222315317ffb12ab6173c91c27a7b123ce`, complete routine definitions and execution metadata |
| PostgreSQLParser | `b3f3fb291b1d06b60049fb8330086c6cb43c4900`, group `core-no-gui`; SQL and PL/pgSQL dependency parsing |
| SymbolResolver | `c6eb29c46cd36cabb8dff5d19329085ee8fa38c7` |
| P3 | `d45f0d358f41ff809fd85f26046a63630a3a7bef`, synchronized with upstream `svenvc/P3` |
| Famix | `d9a93c6b5caf47e893ab192c857ee9be01f66201`, based on stable `v1.2.1` (`a3bbf5358df319cbd398ff9d80521cf784336426`) with Name Cloud and containment fixes |
| Fame | `c5aae4e879f61f178ac0aaf53d003daee856b11c`, pinned by the Famix integration baseline for both Pharo 13 and 14 |
| PetitParser | `5bdaf9f36793bf355e863c1accfbcc6162a6b034` |

The workflow exercises **Pharo64-13**, **Pharo64-14**, **Moose64-13**, and
**Moose 13 stable on Pharo 14**, each with PostgreSQL 15. The official stable
images are published in the [Moose 13 release](https://github.com/moosetechnology/Moose/releases/tag/v13.x.x).
Pharo 7, Pharo 10, other Moose versions and other PostgreSQL versions are not
certified by this release.
Historical implementations remain available in Git history and the
[original upstream repository](https://github.com/juliendelplanque/FAMIXNGSQL).

PgMetadata alone does not require Moose, but the FAMIXNGSQL importer does.
The baseline specifies commit revisions for PgMetadata, PostgreSQLParser,
SymbolResolver, Famix and PetitParser; the Famix integration baseline also pins
Fame on Pharo 13 and 14. Other upstream dependencies, including P3 and several
Moose support libraries, still reference moving branches, so this is not yet a
fully frozen dependency stack. The P3 row records the historical v2 validation
revision; pinning PgMetadata does not pin P3 transitively.
Deleting this repository's merged development branches does not remove the
pinned dependency commits.

## Installation

For a fresh **Pharo 14** image when only the metamodel/importer is needed:

```smalltalk
Metacello new
    baseline: 'FAMIXNGSQL';
    repository: 'github://deem0n/FAMIXNGSQL:v2.1.0/src';
    load: 'Core'.
```

Keep `/src` in this repository URL. The default group also loads `Core`.

For the standard Moose UI, start with the official
[Moose 13 stable / Pharo 14 image](https://github.com/moosetechnology/Moose/releases/download/v13.x.x/Moose13-stable-Pharo64-14.zip).
Open a Playground and run the following in that fresh image. The preparation
script refreshes the pinned Famix/Fame recipes and loads the tested MooseIDE
compatibility packages. It does not unregister unrelated Iceberg repositories.
The same script is exercised by CI.

```smalltalk
| previousIceberg |
previousIceberg := Iceberg enableMetacelloIntegration.
[
    Iceberg enableMetacelloIntegration: false.
    Smalltalk compiler evaluate: (ZnClient new get:
        'https://raw.githubusercontent.com/deem0n/FAMIXNGSQL/v2.1.0/scripts/prepare-moose13-stable.st').
    Metacello new
        baseline: 'FAMIXNGSQL';
        repository: 'github://deem0n/FAMIXNGSQL:v2.1.0/src';
        onConflictUseIncoming;
        ignoreImage;
        get;
        load: 'MooseIDE'
] ensure: [ Iceberg enableMetacelloIntegration: previousIceberg ].
```

The archive's SHA-256 is
`ee7724c4a37c5828a1561177e63593ee9ea1410eaba4bc89322c7010eb4f68ad`.
Download a fresh image or save a backup before upgrading an existing development
image. `Core` alone does not install MooseIDE. Use `:master/src` only when
intentionally following unreleased development.

| Group | Purpose |
| --- | --- |
| `Core` | Generated SQL metamodel and importer with their dependencies |
| `Tests` | Core, importer tests and PgMetadata scenario-test support |
| `Generator` | Core and the metamodel generator |
| `GeneratorTests` | Generator plus its global-regeneration selection regression test |
| `MooseIDE` | Optional standard Moose tool adapters and Roassal 3 SQL views (requires Moose 13) |
| `MooseIDETests` | Optional tool and visualization regression tests |

The unsupported `LegacyUI` load group is removed in 2.1.0. Historical sources remain archived in `src`; use the [Roassal 3 SQL views](docs/mooseide-integration.md) instead. Core usage does
not require those UI packages or a Genie MCP server. Loading modern Genie in a
historical Pharo 7 image is not part of the installation procedure.

## Connect and build a model

This example models **all application schemas** in the local `mi` database,
using role `bi` on port `5435`:

```smalltalk
| connection builder model |
connection := PgConnection
    hostname: 'localhost'
    port: 5435
    database: 'mi'
    user: 'bi'
    password: nil.

builder := FmxSQLModelBuilder new
    databaseName: 'mi';
    connection: connection;
    analysisTimeout: 5 seconds;
    yourself.

model := builder buildModel.
model inspect.
```

Replace the connection parameters for another server and keep both database
names consistent. `password: nil` works with the existing local authentication
used for validation; provide a password when required. It does not automatically
read `.pgpass`. The role must be able to connect and read the required catalogs.

Metadata extraction uses a **read-only, repeatable-read transaction** and closes
the connection afterwards. Parsing and reference resolution then operate on the
extracted source. The importer does not execute application routine bodies.

Application schemas exclude names beginning with `pg_` and
`information_schema`. Non-system extension and test schemas, such as `pgtap`,
are included. There is currently no schema-allowlist option on the builder.
System types and routines needed for reference resolution can appear as stubs.

`analysisTimeout:` limits source analysis **per routine or view**, not the whole
import or its database connection. Five seconds is the default. A large model
can take time to build; raising this value does not add missing parser support.

## What the model contains

| Area | Entities and relationships |
| --- | --- |
| Schemas | `FmxSQLNamespace namespaceEntities` and inverse `parentNamespace` |
| Tables | Ordinary, partitioned and foreign tables; columns, types and table inheritance |
| Views | Ordinary and materialized views, columns and original source; `isMaterialized` distinguishes the latter |
| Constraints | Primary/foreign keys, unique, not-null, CHECK and exclusion constraints |
| Constraint calls | CHECK/exclusion `storedProceduresCalled` and inverse routine relations, extracted from catalog dependencies |
| Routines | Functions/procedures, PostgreSQL OIDs, language, source, ordered parameters and parameter modes |
| Routine definitions | `sqlDefinition` contains the full catalog CREATE OR REPLACE definition; `routineKind`, `returnsSet`, `securityDefiner`, `volatility`, `parallelSafety` and `configurationSettings` retain execution metadata |
| Triggers | Owning table/view, invoked trigger routine, event/timing metadata and NEW/OLD references where analysis succeeds |
| Source analysis | Queries, clauses, variables, calls and structural references for supported syntax |
| Source anchors | Original source ranges attached to queries, clauses and references |

`FmxSQLStoredProcedure` is the model's historical name for general routines; it
also represents PostgreSQL functions. Trigger routines specialize it. Names
alone do not identify overloads: retain `postgresOid` and parameter information.
All generated class names use **`FmxSQL`**. A workspace variable referring to a
model of `mi` does not introduce a separate class prefix.

The model preserves original routine/view source independently of whether the
visitor could build a complete semantic representation. Unsupported languages
remain represented as catalog entities with source.

### Routine dependencies and generated SQL

The parser remains the existing **PetitParser** implementation. Supported bodies
retain dependencies through nested blocks, PERFORM, CALL, CASE, CTEs, query
clauses and exception paths. SQL constructed from literal strings, concatenation,
`format()` and known literal variable values is analysed without executing it.
Unknown runtime identifiers remain placeholders; they are not invented database
objects. Overwritten bindings and control-flow alternatives are handled
conservatively. See [dynamic SQL templates](docs/dynamic-sql-templates.md).

For a routine selected in an Inspector:

```smalltalk
(self queryOutgoing: FmxSQLTableReference) opposites.
(self queryOutgoing: FmxSQLViewReference) opposites.
(self queryOutgoing: FmxSQLStoredProcedureCall) opposites.
self sqlDefinition. "Full CREATE OR REPLACE header and body"
self sourceText. "Body used by source anchors"
```

References expose `isDynamic`, `isPotential` and `analysisSource`. A possible
target is distinct from a definite static or literal-derived target. Overloaded
calls retain their `candidates`; the legacy singular `reference` answers nil
when a call has zero or multiple candidates.

Every body anchor uses one-based inclusive Pharo string positions. Dynamic SQL
maps generated tokens back to the contributing original literal or assignment.
`sourceAnchorIsExact` is false when the anchor covers a containing expression or
literal instead of an exact token. This source-position precision is independent
of target uncertainty. The metadata and anchors survive MSE round trips;
`analysisReport` remains a separate JSON companion because diagnostic caches do
not form part of the metamodel.

Parsing a body does not guarantee that all references resolve. Runtime-generated
names, unsupported syntax, overload resolution and unknown search paths can
still leave partial results. Check `model analysisReport` before treating absent
links as evidence that a dependency does not exist.

See the [qualification report](docs/routine-analysis-qualification.md) for tested
versions, measured coverage and remaining analysis gaps.

## Explore an imported model

In the same Playground used in [Connect and build a model](#connect-and-build-a-model),
`model` refers to the `FmxSQLModel` returned by `buildModel`. Count selected entity
kinds with:

```smalltalk
Dictionary newFrom: {
    #entities   -> model entities size .
    #namespaces -> (model allWithType: FmxSQLNamespace) size .
    #tables     -> (model allWithType: FmxSQLTable) size .
    #foreignTables -> (model allWithType: FmxSQLForeignTable) size .
    #views      -> (model allWithType: FmxSQLView) size .
    #routines   -> ((model allWithSubTypesOf: FmxSQLStoredProcedure) reject: #isStub) size .
    #triggers   -> (model allWithType: FmxSQLTrigger) size
	}
```

Model counts can include synthetic/system stubs; they need not equal a direct
count of application catalog rows. `allWithType:` selects the exact class,
whereas `allWithSubTypesOf:` includes specialized entities.

The remaining examples in this section run in the model Inspector, where `self`
refers to the inspected model. To run the counting example there, replace `model`
with `self`; do not assign to `self`.

Inspect routines, including trigger routines, with their source and parameters:

```smalltalk
((self allWithSubTypesOf: FmxSQLStoredProcedure) reject: #isStub)
    collect: [ :routine |
        { routine parentNamespace name.
          routine name.
          routine postgresOid.
          routine languageName.
          routine source.
          (routine parameters sorted: [ :a :b | a position < b position ]) } ].
```

Inspect each trigger's owner and invoked routine:

```smalltalk
(self allWithType: FmxSQLTrigger) collect: [ :trigger |
    { trigger parentNamespace name.
      trigger name.
      trigger table name.
      trigger storedProcedure name } ].
```

The `table` relation also accepts a view, including the owner of an
`INSTEAD OF` trigger.

### SQL queries and Moose navigation (2.1.0)

SQL relations use `sqlQuery` so that `query` remains available for Moose's
navigation API:

| Entity | SQL accessor | Meaning |
| --- | --- | --- |
| `FmxSQLView` | `sqlQuery` / `sqlQuery:` | SELECT query defining the view |
| `FmxSQLDerivedTable` | `sqlQuery` / `sqlQuery:` | Query defining the derived table |
| `FmxSQLClause` and subclasses | `sqlQuery` / `sqlQuery:` | Query containing the clause |
| `FmxSQLCursor` | `sqlQuery` | Single query in the cursor's `queries` collection |

For example, in a view's Inspector:

```smalltalk
self sqlQuery. "Parsed SQL definition; can be nil after incomplete analysis"
self query. "MooseQuery navigation object"
self queryLocal: #in with: FmxSQLViewReference.
```

This is a breaking change from v2.0.0: update SQL-domain callers of `query`
and `query:`. There are no compatibility aliases or MSE property translations.
The parser AST API is unchanged. The metamodel generator defines the new names,
including the opposite relations, so regeneration preserves them.

Use a fresh image and rebuild models from PostgreSQL, or explicitly preserve
and restore the old slot values when upgrading a populated image. Older MSE
files that contain a clause's `query` property require migration before import;
new exports use `sqlQuery`. Keep the old image/export until migration is verified.

### Standard Moose Architectural Map (2.1.0)

In a Moose 13 image, execute this in the imported model's Inspector:

```smalltalk
| schemas browser |
schemas := (self allWithType: FmxSQLNamespace) reject: [ :schema |
    (schema name beginsWith: 'pg_') or: [ schema name = 'information_schema' ] ].
browser := MiArchitecturalMapBrowser new.
browser open.
browser followEntity: schemas.
browser beFrozen.
```

This uses the standard browser, model, builder and default containment query.
SQL references implement Moose's dependency-query protocol because they can be
contained in routine arguments and expression groups. The map can therefore
discover association types and follow SQL bodies without custom map adapters.
Double-click a schema to expand or collapse it. Freezing keeps the map on the
selected schemas when another Moose browser changes its selection.

The diagram reflects dependencies present in the imported model; incomplete
source analysis still limits the relationships available to display. The plain
Pharo `Core` installation does not include the Architectural Map UI.

## Understand analysis coverage

In the model Inspector:

```smalltalk
| report |
report := self analysisReport.
{ report at: 'routineCounts'.
  report at: 'viewCounts'.
  report at: 'errorCount'.
  report at: 'warningCount' }.
```

Inspect routines requiring further analysis:

```smalltalk
(self analysisReport at: 'routines') reject: [ :entry |
    (entry at: 'status') = 'visited' ].
```

Each routine entry includes its schema, name, OID, language, status and
individual diagnostics. Views have corresponding entries under `views`.

| Status | Meaning |
| --- | --- |
| `visited` | Parser and visitor finished without a recorded issue; this does not prove all semantics were modeled |
| `partial` | Analysis completed with recorded warnings/errors, including unresolved references or dynamic SQL |
| `failed` | Parsing or visiting failed; the original source remains available |
| `timedOut` | Analysis exceeded the per-entity time limit |
| `unsupportedLanguage` | Routine language has no supported source-analysis path |
| `catalogOnly` | Catalog entity intentionally not analyzed as a routine body, such as an aggregate |
| `untracked` | No analysis status is present, for example on a manually created entity |

Known limitations include incomplete PostgreSQL grammar coverage, CTE/recursive
query handling, composite/record fields, accurate `search_path` resolution and
routine overload selection. Ambiguous calls retain candidate routines instead
of choosing one arbitrarily. Runtime-dependent dynamic SQL targets are not
guessed. Visitor failures are recorded while the import continues.

The measured `mi` run produced **70,143 unique entities** and retained **569
triggers**, **2,461 application routines** and **85 views**. It still had **520
syntax failures** in the Smalltalk parser. These are not PostgreSQL reporting
invalid stored code. There were also other analysis errors and warnings; syntax
failures alone are not the complete coverage report. See the
[migration audit](docs/pharo13-migration-audit.md) for the dated status breakdown.

## Export and reload

Export both the model and its diagnostics from the model Inspector:

```smalltalk
'mi.mse' asFileReference writeStreamDo: [ :stream |
    self exportToMSEStream: stream ].
'mi-analysis.json' asFileReference writeStreamDo: [ :stream |
    stream nextPutAll: (NeoJSONWriter toString: self analysisReport) ].
```

Files are written relative to the image's working directory. Choose new paths
when retaining previous exports. `NeoJSONWriter` is available in the tested
Moose image; the FAMIXNGSQL baseline does not separately declare NeoJSON.

Reload the model in a Playground with the metamodel and importer loaded:

```smalltalk
| restored |
restored := 'mi.mse' asFileReference readStreamDo: [ :stream |
    FmxSQLModel importFromMSEStream: stream ].
restored inspect.
```

Read the separate report:

```smalltalk
'mi-analysis.json' asFileReference readStreamDo: [ :stream |
    NeoJSONReader fromString: stream contents ].
```

MSE preserves modeled source and relations, but the analysis/error caches are
not serialized. Use the companion JSON to inspect the original import's
coverage; do not expect `restored analysisReport` to reconstruct it.

The validation export was checked for unique IDs and missing references and
reloaded with matching entity, routine, trigger and anchor counts. Routine/view
source text matched exactly. Database-derived files under `artifacts/` are
ignored by Git and are **not published in this repository**.

## Tests

Load the importer tests and their PgMetadata fixture support:

```smalltalk
Metacello new
    baseline: 'FAMIXNGSQL';
    repository: 'github://deem0n/FAMIXNGSQL:v2.1.0/src';
    load: 'Tests'.
```

The database scenario performs DDL. Create a **disposable database** in advance
and configure it explicitly; do not use `mi` or another application database:

```smalltalk
PgScenarioTest connectionParameters:
    (PgConnection
        hostname: 'localhost'
        port: 5435
        database: 'pgmetadata_validation_20260917'
        user: 'bi'
        password: nil).
```

The role must be allowed to create schemas, tables, routines and triggers in
that database. Each scenario creates a UUID-named schema and drops it during
teardown. The database itself must already exist.

Run all importer test classes:

```smalltalk
| suite result |
suite := TestSuite named: 'FAMIXNGSQL importer'.
{ FmxSQLSymbolResolutionVisitorTest.
  FmxSQLAnalysisReportingTest.
  FmxSQLDatabaseImportTest }
    do: [ :testClass | suite addTest: testClass suite ].
result := suite run.
result inspect.
```

All **40 importer tests** passed in the validated image. Coverage includes
symbol resolution, overload candidates, a real PostgreSQL schema with triggers
and constraint calls, timeouts, retained source, inverse relations, and MSE
identity/source round trips. Dependency suites previously passed 24 PgMetadata,
95 P3 and 246 PostgreSQLParser tests; see the audit for the validation scope.

## Continuous integration

[GitHub Actions](https://github.com/deem0n/FAMIXNGSQL/actions/workflows/tests.yml)
tests `Pharo64-13` and `Pharo64-14` with [.smalltalk.ston](.smalltalk.ston), and
the ready-made `Moose64-13` and **Moose 13 stable / Pharo 14** images with
[.smalltalk.moose.ston](.smalltalk.moose.ston). All jobs use a disposable
PostgreSQL 15 container. Travis is not required or enabled for this work.

Each job loads `Tests` and `GeneratorTests` from the checked-out source. The
Moose image also loads `MooseIDETests` and selected Famix/MooseIDE regressions.
The suites include routine-definition metadata and source-position/MSE tests;
their current counts are reported by each run. Tests
that need a database always use explicit `FAMIXNGSQL_TEST_*` settings. Missing
settings fail the job instead of falling back to a local/application database.
The container contains no application data and is discarded after the job.

GitHub Actions runs on pushes, pull requests and manual **Run workflow**
requests. JUnit XML reports are uploaded as artifacts for each image. The primary Moose 13 stable / Pharo 14 job uses an explicit image archive with
`.smalltalk.moose.ston`; it is separate from the plain Pharo 14 job.

To run the same suite locally with smalltalkCI and an existing disposable
database, set the connection parameters explicitly:

```sh
export FAMIXNGSQL_TEST_HOST=127.0.0.1
export FAMIXNGSQL_TEST_PORT=55432
export FAMIXNGSQL_TEST_DATABASE=famixngsql_ci
export FAMIXNGSQL_TEST_USER=famixngsql_ci
export FAMIXNGSQL_TEST_PASSWORD=famixngsql_ci
smalltalkci -s Pharo64-14 .smalltalk.ston
# Or include the preinstalled Moose tools and their regression suite:
smalltalkci -s Moose64-13 .smalltalk.moose.ston
```

Substitute your disposable database's settings. `Pharo64-13` also selects the
plain-image installation path. The passwords in the CI configurations are only for
the disposable service created inside each job.

## Metamodel development

Generated entities live in `src/FamixNGSQL`; importer extensions live in
`src/FamixNGSQL-Importer`. Change the generator in
`src/FAMIXNGSQLMetamodelGenerator` when changing the metamodel, then regenerate
and review the generated diff. Keep handwritten importer behavior separate.

Load the generator:

```smalltalk
Metacello new
    baseline: 'FAMIXNGSQL';
    repository: 'github://deem0n/FAMIXNGSQL:v2.1.0/src';
    load: 'Generator'.
```

Construct its definitions without installing regenerated classes:

```smalltalk
FmxSQLMetamodelGenerator new define.
```

`FmxSQLStructuralMetamodelGenerator` is an abstract base, so Moose's global
regeneration selects only the concrete `FmxSQLMetamodelGenerator`. If an older
loaded version reports `SubclassResponsibility` for the base class's `prefix`,
load the updated generator, abandon the failed regeneration, and start it again.
Its already-created generator list still contains the abstract class; resuming
that old operation does not rebuild the list.

The selection regression can be checked without regenerating classes:

```smalltalk
Metacello new
    baseline: 'FAMIXNGSQL';
    repository: 'github://deem0n/FAMIXNGSQL:v2.1.0/src';
    load: 'GeneratorTests'.
FmxSQLMetamodelGeneratorTest suite run inspect.
```

Perform actual regeneration in a disposable development image after releasing
model instances. `FmxSQLMetamodelGenerator new generateWithCleaning` removes and
recreates the generated package; reload the handwritten extensions afterwards.
Live migration of a large model can take minutes. The regeneration regression now compares the entire importer package before
and after `FmxSQLMetamodelGenerator generate`, in addition to the generated
package, covering the ownership problem reported in
[issue #8](https://github.com/deem0n/FAMIXNGSQL/issues/8).

Export generated source to an empty directory and review replacement of the
old generated package. Overlaying an export leaves stale definitions behind.
In particular, `FmxSQLUnknownSourceLanguage` is obsolete: its former
`FamixTUnknownSourceLanguage` trait no longer exists in the tested Moose image.
Do not restore that class merely to silence an old-image load warning.

The generator preserves namespace ownership, source-holder/anchor direction,
CHECK/exclusion routine links and reciprocal associations. MSE regression tests
must continue checking identity and inverse relations, not only whether an
export can be parsed.

## License and origins

Distributed under the [MIT license](LICENSE). This fork builds on
[Julien Delplanque's FAMIXNGSQL](https://github.com/juliendelplanque/FAMIXNGSQL),
with updated metadata extraction, SQL parsing and Moose metamodel integration.

## Upgrading from 2.0.0

Although this release is numbered 2.1.0, it includes API and serialized-model
changes; it is not a drop-in replacement for every 2.0.0 client.

- Use `sqlQuery` / `sqlQuery:` for the defining query of views and derived tables.
  `query` now belongs to the standard Moose querying API. No old-name importer
  translation is installed.
- SQL Moose names include schema/owner/overload information. Rebuild name-based
  indexes and bookmarks; see [naming migration](docs/sql-moose-names.md).
- Reimport databases to create new models. Cross-version migration of 2.0.0 MSE
  files is not guaranteed; keep old exports and their matching image.
- Use the `MooseIDE` group and [Roassal 3 views](docs/mooseide-integration.md)
  instead of the unvalidated legacy UI group.

The [2.1.0 release plan](docs/release-2.1.0.md) maps the merged PRs and qualification.
The [original v3 plan](docs/v3-release-plan.md) remains as historical context;
its broader research goals are not silently claimed complete by this release.
The [issue audit](docs/issues-2.1.0.md) records the resolved defects and remaining
source-analysis work.
