"
Regression coverage for CTE scope, relation aliases and conservative relation resolution.
"
Class {
	#name : 'FmxSQLStaticScopeDependencyTest',
	#superclass : 'FmxSQLRoutineDependencyTest',
	#category : 'FamixNGSQL-Importer-Tests',
	#package : 'FamixNGSQL-Importer-Tests'
}

{ #category : 'helpers' }
FmxSQLStaticScopeDependencyTest >> addOtherOrders [
	| namespace table |
	namespace := FmxSQLNamespace new name: 'audit'; mooseModel: model; yourself.
	table := FmxSQLTable new name: 'orders'; parentNamespace: namespace; mooseModel: model; yourself.
	FmxSQLColumn new name: 'other_id'; columnsContainer: table; mooseModel: model.
	^ table
]

{ #category : 'tests' }
FmxSQLStaticScopeDependencyTest >> testAliasesInSelectWithoutFrom [
	| visitor |
	visitor := self visitSQL: 'SELECT 1 AS number, ''literal'' AS label, NULL AS missing;'.
	self assertEmpty: visitor errorReport errors.
	self assert: (model allWithType: FmxSQLColumnAlias) size equals: 3
]

{ #category : 'tests' }
FmxSQLStaticScopeDependencyTest >> testAmbiguousColumnsAreNotResolvedFromCandidateTables [
	self addOtherOrders.
	self visitSQL: 'SELECT id FROM orders;'.
	self assertEmpty: (model allWithType: FmxSQLColumnReference)
]

{ #category : 'tests' }
FmxSQLStaticScopeDependencyTest >> testAmbiguousFromTargetIsOnlyPotential [
	| other visitor references |
	other := self addOtherOrders.
	visitor := self visitSQL: 'SELECT 1 FROM orders;'.
	references := model allWithType: FmxSQLTableReference.
	self assert: (references collect: #to) asSet equals: (Set with: orders with: other).
	self assert: (references allSatisfy: #isPotential).
	self assert: (references allSatisfy: [ :reference | reference from isKindOf: FmxSQLSelectQuery ]).
	self assert: visitor errorReport warnings isNotEmpty
]

{ #category : 'tests' }
FmxSQLStaticScopeDependencyTest >> testAmbiguousInsertTargetKeepsDefiniteSource [
	| other visitor targets |
	other := self addOtherOrders.
	visitor := self visitSQL: 'INSERT INTO orders SELECT id FROM app.archive;'.
	targets := (model allWithType: FmxSQLTableReference) select: [ :reference | reference to == orders or: [ reference to == other ] ].
	self assert: targets size equals: 2.
	self assert: (targets allSatisfy: #isPotential).
	self assert: ((model allWithType: FmxSQLTableReference) anySatisfy: [ :reference | reference to == archive and: [ reference isPotential not ] ])
]

{ #category : 'tests' }
FmxSQLStaticScopeDependencyTest >> testAmbiguousUpdateAndDeleteKeepOtherSources [
	| other targets |
	other := self addOtherOrders.
	self visitSQL: 'UPDATE orders SET id = (SELECT id FROM app.archive); DELETE FROM orders WHERE id IN (SELECT id FROM app.archive);'.
	targets := (model allWithType: FmxSQLTableReference) select: [ :reference | reference to == orders or: [ reference to == other ] ].
	self assert: targets size equals: 4.
	self assert: (targets allSatisfy: #isPotential).
	self assert: (model allWithType: FmxSQLUpdateQuery) first table isNil.
	self assert: ((model allWithType: FmxSQLTableReference) anySatisfy: [ :reference | reference to == archive and: [ reference isPotential not ] ])
]

{ #category : 'tests' }
FmxSQLStaticScopeDependencyTest >> testCTEAliasesWithoutFromAreReachable [
	| visitor |
	visitor := self visitSQL: 'WITH chosen AS (SELECT 1 AS id) SELECT id FROM chosen;'.
	self assertEmpty: visitor errorReport errors.
	self assert: (model allWithType: FmxSQLDerivedTable) size equals: 1
]

{ #category : 'tests' }
FmxSQLStaticScopeDependencyTest >> testDataModifyingCTEReturningColumnsAreVisible [
	| visitor |
	visitor := self visitSQL: 'WITH changed AS (DELETE FROM orders RETURNING id) SELECT id FROM changed;'.
	self assertEmpty: visitor errorReport errors
]

{ #category : 'tests' }
FmxSQLStaticScopeDependencyTest >> testDeleteWithCTEDoesNotPushVisitorAsScope [
	| visitor |
	visitor := self visitSQL: 'WITH chosen AS (SELECT id FROM orders) DELETE FROM archive WHERE id IN (SELECT id FROM chosen);'.
	self assertEmpty: visitor errorReport errors.
	self assert: ((routine queryOutgoing: FmxSQLTableReference) opposites asSet) equals: (Set with: orders with: archive)
]

{ #category : 'tests' }
FmxSQLStaticScopeDependencyTest >> testDerivedAliasHelperDoesNotRequireFromScope [
	| visitor query clause derived alias |
	visitor := FmxSQLSymbolResolutionVisitor model: model function: routine.
	query := FmxSQLSelectQuery new mooseModel: model; container: routine; yourself.
	clause := FmxSQLSelectClause new mooseModel: model; sqlQuery: query; yourself.
	derived := FmxSQLDerivedTable new mooseModel: model; parentQuery: query; yourself.
	routine source: 'SELECT 1'.
	alias := PSQLDerivedTableToBeAliasedByColumn alias: 'result' entity: derived astNode: (PostgreSQLParser parseSelectQuery: 'SELECT 1').
	visitor useCurrentEntity: clause during: [ alias beDefinedUsing: visitor ].
	self assert: clause aliases size equals: 1
]

{ #category : 'tests' }
FmxSQLStaticScopeDependencyTest >> testExplicitCTEColumnName [
	| visitor table |
	visitor := self visitSQL: 'WITH chosen(renamed) AS (SELECT id FROM orders) SELECT renamed FROM chosen;'.
	self assertEmpty: visitor errorReport errors.
	table := (model allWithType: FmxSQLDerivedTable) detect: [ :each | each name = 'chosen' ].
	self assert: table columns first name equals: 'renamed'.
	self assert: table columns first references isNotEmpty
]

{ #category : 'tests' }
FmxSQLStaticScopeDependencyTest >> testFunctionAliasWithoutFromKeepsCall [
	| visitor |
	visitor := self visitSQL: 'SELECT app.helper() AS result;'.
	self assertEmpty: visitor errorReport errors.
	self assert: ((routine queryOutgoing: FmxSQLStoredProcedureCall) opposites includes: helper)
]

{ #category : 'tests' }
FmxSQLStaticScopeDependencyTest >> testInsertTargetAliasIsVisibleInReturning [
	| visitor |
	visitor := self visitSQL: 'INSERT INTO orders AS o(id) VALUES (1) RETURNING o.id;'.
	self assertEmpty: visitor errorReport errors.
	self assert: ((model allWithType: FmxSQLColumnReference) anySatisfy: [ :reference | reference to == orders columns first ])
]

{ #category : 'tests' }
FmxSQLStaticScopeDependencyTest >> testPartialCTEColumnAliasListKeepsRemainingName [
	| visitor |
	FmxSQLColumn new name: 'kind'; columnsContainer: orders; mooseModel: model.
	visitor := self visitSQL: 'WITH chosen(renamed) AS (SELECT id, kind FROM orders) SELECT renamed, kind FROM chosen;'.
	self assertEmpty: visitor errorReport errors
]

{ #category : 'tests' }
FmxSQLStaticScopeDependencyTest >> testQualifiedTargetRemainsDefinite [
	| other visitor references |
	other := self addOtherOrders.
	visitor := self visitSQL: 'SELECT id FROM app.orders;'.
	self assertEmpty: visitor errorReport errors.
	references := model allWithType: FmxSQLTableReference.
	self assert: (references allSatisfy: [ :reference | reference to == orders ]).
	self deny: (references anySatisfy: #isPotential)
]

{ #category : 'tests' }
FmxSQLStaticScopeDependencyTest >> testRecursiveCTEColumnAliasIsVisibleWithinBody [
	| visitor |
	visitor := self visitSQL: 'WITH RECURSIVE chosen(n) AS (SELECT id FROM orders UNION ALL SELECT n FROM chosen) SELECT n FROM chosen;'.
	self assertEmpty: visitor errorReport errors
]

{ #category : 'tests' }
FmxSQLStaticScopeDependencyTest >> testUnknownDynamicInsertTargetKeepsFixedSource [
	self visitBody: 'BEGIN EXECUTE format(''INSERT INTO %I SELECT id FROM app.orders'', external_name); END;'.
	self assert: self dynamicTableNames equals: (Set with: 'orders')
]

{ #category : 'tests' }
FmxSQLStaticScopeDependencyTest >> testUnknownDynamicUpdateAndDeleteKeepFixedSources [
	self visitBody: 'BEGIN EXECUTE format(''UPDATE %I SET id = (SELECT id FROM app.orders)'', external_name); EXECUTE format(''DELETE FROM %I WHERE id IN (SELECT id FROM app.visible_orders)'', external_name); END;'.
	self assert: self dynamicTableNames equals: (Set with: 'orders').
	self assert: ((model allWithType: FmxSQLViewReference) anySatisfy: [ :reference | reference isDynamic and: [ reference to == view ] ])
]

{ #category : 'tests' }
FmxSQLStaticScopeDependencyTest >> testUpdateAndDeleteTargetAliases [
	| visitor |
	visitor := self visitSQL: 'UPDATE orders o SET id = app.helper(o.id) WHERE o.id = 1; DELETE FROM orders o WHERE o.id = app.helper(1) RETURNING o.id;'.
	self assertEmpty: visitor errorReport errors.
	self assert: ((routine queryOutgoing: FmxSQLStoredProcedureCall) opposites includes: helper).
	self assert: (model allWithType: FmxSQLColumnReference) size > 2
]

{ #category : 'tests' }
FmxSQLStaticScopeDependencyTest >> testUpdateWithCTEIsVisitedOnlyOnce [
	| visitor |
	visitor := self visitSQL: 'WITH chosen AS (SELECT id FROM orders) UPDATE archive SET id = (SELECT id FROM chosen);'.
	self assertEmpty: visitor errorReport errors.
	self assert: ((model allWithType: FmxSQLDerivedTable) select: [ :table | table name = 'chosen' ]) size equals: 1.
	self assert: ((model allWithType: FmxSQLDerivedTable) detect: [ :table | table name = 'chosen' ]) parentQuery class equals: FmxSQLUpdateQuery
]

{ #category : 'helpers' }
FmxSQLStaticScopeDependencyTest >> visitSQL: sql [
	| visitor |
	routine source: sql.
	visitor := FmxSQLSymbolResolutionVisitor model: model function: routine.
	visitor errorReport catchWarningsDuring: [ (PostgreSQLParser parseSQLFunctionBody: sql) acceptVisitor: visitor ].
	^ visitor
]
