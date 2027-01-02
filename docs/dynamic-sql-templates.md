# Static dynamic-SQL templates

`FmxSQLDynamicSQLTemplateEvaluator` follows literal string construction in the existing PostgreSQLParser AST. It never connects to PostgreSQL, executes SQL, or invokes a routine from the database. The caller supplies bindings collected while walking a routine; this class does not implement control-flow analysis itself.

Supported expressions include string and numeric literals, parentheses, text/name casts, concatenation (`||`), `format` with `%s`, `%I`, `%L`, `%%` and positional arguments such as `%2$I`, plus `quote_ident` and `quote_literal`. Calls must be unqualified built-ins or explicitly in `pg_catalog`. User-schema functions and unsupported expressions remain unknown. Format widths/flags, arbitrary functions, general casts, and runtime database values are not evaluated.

Identifiers produced by `%I` and `quote_ident` are always double quoted and escaped. These are representative SQL templates with equivalent identifier meaning, not a promise of byte-for-byte equality with PostgreSQL's runtime formatting. Literal quoting escapes embedded quotes and backslashes. Repeated positional format arguments reuse the same selected alternative.

## API

```smalltalk
| expression evaluator bindings templates |
expression := (PostgreSQLParser parseStoredProcedureBody:
    'BEGIN q := format(''SELECT * FROM %I JOIN app.events e ON true'', table_name); END;')
        statements first toAssign.
evaluator := FmxSQLDynamicSQLTemplateEvaluator new.
bindings := Dictionary new
    at: 'table_name' put: (Set with: 'tasks' with: nil);
    yourself.
templates := evaluator templatesFor: expression bindings: bindings.
```

Bindings map an identifier to a set of strings, `FmxSQLDynamicSQLValue` objects, and/or `nil`. A `nil` member means an unknown branch alternative, not SQL NULL. Use value objects when assigning inferred results to another variable: they preserve the original literal's source location through later concatenation and formatting. An empty or absent binding is unknown.

`templatesFor:bindings:` returns a set of `FmxSQLDynamicSQLValue` objects:

- `text` contains representative SQL, with distinct `__fmx_dynamic_unknown_...__` identifiers for unknown expressions.
- `unresolvedPlaceholders` lists the exact generated placeholder names. Callers must not treat these as real database objects.
- `isResolved` is true only when no unknown values remain.
- `sourceMappingForStart:end:` maps a generated character range back to a dictionary with symbol keys `#node`, `#start`, `#end`, and `#isExact`.
- `sourceNodeForStart:end:` answers the contributing AST node directly.

`valuesFor:bindings:` returns just the strings from fully resolved alternatives. It filters unknown alternatives rather than guessing their runtime values. The template API preserves partially known queries so a caller can still identify a fixed `JOIN app.events` when another table name is unknown.

## Source positions

All offsets are one-based inclusive Pharo string indices. Literal characters and fixed portions of format strings retain their original character positions. Substituted variable values retain the origin of the assignment literal when bindings contain value objects. Equal text from different literals remains separate in the result set so its provenance is not lost.

Inserted quoting, escape decoding that changes character positions, and identifiers assembled across different literals receive a conservative source mapping with `#isExact -> false`. The mapping points to the contributing original expression/literal, never to a generated-query offset misrepresented as an original source position. When a range spans multiple contributing nodes, the convenience mapping uses the first contributing node's range; callers can inspect the per-character `origins` array for richer multi-anchor navigation.

## Verification and limits

Synthetic tests cover known and unknown branch alternatives, qualified built-ins, canonical quoting, positional formatting, empty strings, escaped/dollar-quoted strings, exact literal offsets, assignment provenance, and conservative cross-literal mappings. They contain no private database source or data.

Sets of alternatives are a static approximation, not execution-path proof. The caller must retain uncertainty when merging branches and must discard bindings invalidated by unsupported assignments. Broader grammar, name resolution, and overload/search-path decisions belong to the parser and model importer. A fully resolved template can still contain SQL unsupported by the parser.
