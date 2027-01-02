# PLV8 routine analysis

This is unreleased development on `moose13`, following FAMIXNGSQL 2.1.0.
It targets Pharo 13/14 and Moose 13 stable. The published 2.1.0 tag is unchanged.
It implements the PLV8 portion of [issue #35](https://github.com/deem0n/FAMIXNGSQL/issues/35);
the remaining SQL/PLpgSQL coverage work stays open.

## Loading and importing

Use the normal Moose 13 stable preparation described in the README, then load
the development branch in a saved development image:

```smalltalk
Metacello new
    baseline: 'FAMIXNGSQL';
    repository: 'github://deem0n/FAMIXNGSQL:moose13/src';
    onConflictUseIncoming;
    load: 'Core'.
```

The normal `FmxSQLModelBuilder` automatically selects JavaScript analysis for
catalog routines whose `languageName` is `plv8`. No extension installation or
execution of application routines is needed. Functions, procedures and trigger
functions retain their original body, full CREATE definition, OID, parameters,
return type and execution metadata through the existing catalog importer.

JavaScript is parsed by the existing SmaCC `JSParser`, pinned to
`j-brant/SmaCC` commit `f25ae5c14457a74253c0563362a2aa3dda7f4fb3`. Its AST is visited
by `FmxSQLPLV8Analyzer`. Embedded SQL still uses the existing PetitParser
`PostgreSQLParser` and `FmxSQLSymbolResolutionVisitor`; PLV8 does not introduce a
second SQL parser or regular-expression JavaScript scanner.

## Dependencies detected

| Construct | Model behavior |
| --- | --- |
| `plv8.execute("SELECT id FROM app.orders")` | Resolves SQL tables, views, columns and SQL routine calls using the existing resolver. |
| `plv8.prepare(sql, types)` | Analyzes the prepared SQL once. Local plan bindings retain it through `execute`, `cursor` and `free`; those operations do not duplicate SQL references. |
| String literals, `+`, `+=`, template literals | Tracks known text and its originating literal positions. |
| Local declarations and assignments | Propagates literal values, honors block and function bindings, and discards overwritten values. |
| `if` and conditional expressions | Joins alternatives and marks alternative dependencies as potential. |
| `plv8.quote_ident`, `quote_literal`, `quote_nullable` | Preserves supported literal-derived SQL quoting and unknown placeholders. |
| `plv8.find_function("app.helper")` | Retains a lookup handle. The lookup alone does **not** create an invocation. |
| Calling a lookup handle | Creates `FmxSQLStoredProcedureCall` with PLV8 routine candidates and an anchor on the JavaScript call site. |
| Lookup with a signature | Filters supported input type signatures, including common PostgreSQL type aliases. |
| Nested functions and callbacks | Analyzes their bodies as potential dependencies with unknown captured values; does not execute or claim the callback runs. |

SQL value parameters such as `$1` are not treated as table identifiers. An
unknown identifier fragment remains an unresolved placeholder. Fixed relations
elsewhere in the same SQL template can still be linked. Ambiguous overloads or
search paths retain candidate targets rather than choosing one arbitrarily.

## Source positions and persistence

PLV8 bodies are parsed inside a synthetic function so that top-level `return`
is valid. Wrapper offsets are removed before creating any model anchor.
Positions are one-based, inclusive indices in the original Pharo source string.
SmaCC reads that string directly; offsets are not JavaScript UTF-16 offsets.

Decoded literal characters retain their contributing original positions.
Escapes, concatenation and SQL quoting can make a span coarse. The existing
`sourceAnchorIsExact` flag describes the span independently of `isPotential`,
which describes target uncertainty. Literal-derived SQL uses the existing
`dynamic-literal` / `dynamic-template` analysis provenance; direct PLV8 function
handle calls use `plv8-find-function`.

References and their metadata survive MSE export/import. The standard Moose
source adapter highlights the contributing literal or JavaScript call in the
routine body, including after an MSE round trip. As before, per-routine analysis
status and diagnostic caches are runtime reports, not serialized MSE fields.

## Conservative limits

- This is static analysis, not JavaScript execution or full interprocedural
  interpretation. General JavaScript helper-call effects, object properties,
  destructuring values and captured closure values are not inferred.
- Loops and exception control flow invalidate inferred bindings and produce
  diagnostics. Branches preserve supported alternatives. Deferred function
  bodies contribute potential dependencies only.
- Explicitly shadowed or reassigned `plv8` bindings do not resolve to the PLV8
  API. Comments, unrelated strings and ordinary JavaScript helper calls do not
  become database invocations.
- Runtime-generated code (`eval`, `plv8.run_script`) and tagged template
  transformations remain unsupported. No JavaScript, embedded SQL, routine or
  PLV8 startup hook is executed for inference.
- Signature matching does not implement the complete PostgreSQL type coercion
  and `regprocedure` lookup rules. Unresolved names remain diagnostics.
- Embedded SQL retains the existing PostgreSQL parser/resolver limitations.
  Unsupported syntax and runtime SQL fragments remain visible in diagnostics.
- The existing configurable per-routine analysis budget also applies to PLV8.
  Timeout preserves catalog metadata, source and any already-created links.

## Qualification

The 2027-01-02 read-only catalog extraction of `mi` as `bi` on port 5435 found
30 application PLV8 functions, with PLV8 3.2.4. No PLV8 trigger functions were
present; synthetic tests cover trigger and procedure bodies.

With the existing five-second budget, JavaScript parsing accepted 28 bodies
and two timed out. After the corpus-driven destructuring fix, dependency
analysis completed for 28 bodies (all partial, with explicit diagnostics) and
two timed out; no analysis exception remained. These counts do not imply that
all code or all dependencies in those bodies were resolved.

Regression tests cover API recognition, literal/template propagation,
reassignments, branch alternatives, shadowing, loops, nested functions,
function lookup versus invocation, signatures, escaped/non-BMP Unicode,
repeated identifiers, MSE persistence, importer dispatch and Moose source
navigation. Database scenarios use a separate disposable database. Private
routine bodies, MSE models and detailed diagnostics are not committed.

API reference: [PLV8 documentation](https://plv8.github.io/).
