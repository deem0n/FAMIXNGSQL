# Optional Moose 13 integration

Use the [Moose 13 stable / Pharo 14 installation in the README](../README.md#installation)
to prepare the stable image and load the `MooseIDE` group. Pharo 13 remains in
the compatibility matrix. `MooseIDETests` adds regression tests; the plain `Core`
group does not load the UI adapters.

After the image has been prepared, the release-specific load is:

```smalltalk
Metacello new
    baseline: 'FAMIXNGSQL';
    repository: 'github://deem0n/FAMIXNGSQL:v2.1.0/src';
    load: 'MooseIDE'.
```

The Source Text browser automatically selects the SQL adapter. Routine and view
sources display without filesystem anchors. AST highlights are translated from
owner-relative intervals into the displayed fragment; absent, invalid, unrelated
or outside-fragment intervals produce no highlight. Definitions are not modified.

The dependency pin includes the cardinality-aware MooseQuery fix from
`deem0n/Famix` PR #2, required for views with scalar query containment. This is
compatibility fixes included in the 2.1.0 stable-image preparation.

GitHub CI loads these optional tests in the ready-made Moose image. The plain
Pharo job continues to test Core without GUI dependencies.

## SQL CoUsage

Select **SQL relation references** as the inner-box extractor in the standard
CoUsage map settings, or use:

```smalltalk
FmxSQLCoUsageExtractor openOn: (model allWithType: FmxSQLStoredProcedure).
```

Containers are routines, views or tables; inner boxes are referenced database
tables/views. Column references are projected to their owning relation, and
foreign keys contribute referenced relations. Repeated references retain usage
counts. Empty results mean no modeled references, not proof that dynamic SQL has
no dependencies. The helper rejects mixed/unsupported input before opening.

## Dead-code candidates

Use `FmxSQLDeadCodeRule openOn: routines` to open the standard Dead Code browser
with the SQL refuting rule selected, or select that rule explicitly in an existing
browser before computing. SQL routines are externally callable, so this SQL preset
protects all of them until a closed-world candidate set is explicitly supplied.
The generic OO preset alone is not a SQL dead-code analysis.
Trigger/constraint bindings and missing or incomplete analysis remain protected.
For an explicitly bounded analysis, configure its selected `FmxSQLDeadCodeRule`:

```smalltalk
rule closedWorldCandidates: knownClosedWorldRoutines.
rule externalEntryPoints: knownExternalRoots.
```

The remaining results are candidates, not proof that routines can be dropped.
This integration does not execute database DDL or remove definitions. Existing
non-SQL dead-code rules retain their behavior.

## SQL duplication analysis

Choose **PostgreSQL** as the source cleaner in the standard Duplication Browser settings, or open it with the preset:

```smalltalk
FmxSQLReplicationCleaner openOn: (model entities select: [ :entity |
    entity hasSourceAnchor and: [ entity sourceAnchor hasSourceText ] ]).
```

The cleaner preserves SQL literals, quoted identifiers and dollar-quoted bodies; removes line and nested block comments; and keeps original line numbers. Whitespace inside literals stays significant. It assumes PostgreSQL `standard_conforming_strings = on`; explicit `E` strings support escaped quotes. Unterminated lexical input raises an error instead of silently changing its meaning. Dollar-quoted bodies are compared verbatim, without recursively interpreting their language. This is lexical clone detection, not semantic SQL equivalence. Thresholds remain configurable in the standard browser.

## Roassal 3 SQL views

The builders return unopened `RSCanvas` objects. Use any imported SQL model; there is no global `mi` dependency or implicit schema filter. For large databases pass a deliberately selected model, since all matching entities are drawn.

```smalltalk
(FmxSQLRoassalViews schemaTablesIn: model) openWithTitle: 'Schemas and tables'.
(FmxSQLRoassalViews foreignKeysIn: model) openWithTitle: 'Foreign keys'.
(FmxSQLRoassalViews routineCallsIn: model) openWithTitle: 'Routine call candidates'.
```

Schema boxes contain table boxes, like class/method nesting examples. Foreign-key arrows point from the referencing table to the referenced table; composite references collapse to one edge. Call arrows point from the enclosing routine to every candidate routine, including trigger routines. Candidate edges are static-analysis evidence, not proof of runtime calls. Disconnected entities remain visible; endpoints outside the supplied model are omitted. Edges are placed above nodes, and no entities or relationships are changed. Empty models yield empty canvases.

The historical Roassal 2/GT/Telescope sources remain in the repository for migration reference, but the unsupported `LegacyUI` load group is retired in 2.1.0. These Roassal 3 builders use current association APIs and replace the advertised visualization entry points.
