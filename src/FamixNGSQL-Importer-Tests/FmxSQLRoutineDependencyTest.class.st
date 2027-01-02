"
I verify static and inferred routine dependencies, conservative literal propagation, and anchors into the original procedure body.
"
Class {
	#name : 'FmxSQLRoutineDependencyTest',
	#superclass : 'TestCase',
	#instVars : [
		'model',
		'routine',
		'orders',
		'archive',
		'helper',
		'view'
	],
	#category : 'FamixNGSQL-Importer-Tests',
	#package : 'FamixNGSQL-Importer-Tests'
}

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> assertAllAnchorsWithinBody [
 (model allWithType: FmxSQLEntitySourceAnchor) do: [ :anchor |
  self assert: anchor entity identicalTo: routine.
  self assert: anchor start >= 1.
  self assert: anchor end <= routine source size.
  self denyEmpty: anchor sourceText ]
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> dynamicTableNames [
 ^ ((model allWithType: FmxSQLTableReference) select: #isDynamic thenCollect: [ :reference | reference table name ]) asSet
]

{ #category : 'running' }
FmxSQLRoutineDependencyTest >> setUp [
 | namespace |
 super setUp.
 model := FmxSQLModel new.
 namespace := FmxSQLNamespace new name: 'app'; mooseModel: model; yourself.
 routine := FmxSQLStoredProcedure new name: 'caller'; parentNamespace: namespace; mooseModel: model; yourself.
 orders := FmxSQLTable new name: 'orders'; parentNamespace: namespace; mooseModel: model; yourself.
 archive := FmxSQLTable new name: 'archive'; parentNamespace: namespace; mooseModel: model; yourself.
 view := FmxSQLView new name: 'visible_orders'; parentNamespace: namespace; mooseModel: model; yourself.
 helper := FmxSQLStoredProcedure new name: 'helper'; parentNamespace: namespace; mooseModel: model; yourself.
 { orders. archive. view } do: [ :table |
  FmxSQLColumn new name: 'id'; columnsContainer: table; mooseModel: model ].
 #('format' 'quote_ident' 'quote_literal') do: [ :name |
  FmxSQLStoredProcedure new name: name; mooseModel: model ].
 view source: 'SELECT 1'.
 (model allWithSubTypesOf:FmxSQLStoredProcedure) do:[:each | each source: '']
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> testAliasesDoNotLeaveStaleLiteralTargets [
 self visitBody: 'DECLARE table_name text := ''orders''; alternate ALIAS FOR table_name; BEGIN alternate := external_name; EXECUTE format(''SELECT id FROM app.%I'', table_name); END;'.
 self assertEmpty: self dynamicTableNames
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> testAuthorizationDoesNotInventDependencies [

	| visitor |
	visitor := self visitBody: 'BEGIN SET SESSION AUTHORIZATION ''orders''; PERFORM id FROM app.archive; END;'.
	self assert: ((routine queryOutgoing: FmxSQLTableReference) opposites includes: archive).
	self deny: ((routine queryOutgoing: FmxSQLTableReference) opposites includes: orders).
	self assertAllAnchorsWithinBody
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> testCallInvalidatesPossibleOutputArgument [
 self visitBody: 'DECLARE table_name text := ''orders''; BEGIN CALL app.helper(table_name); EXECUTE format(''SELECT id FROM app.%I'', table_name); END;'.
 self assertEmpty: self dynamicTableNames
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> testCallKeepsRoutineDependency [
 self visitBody: 'BEGIN CALL app.helper(); END;'.
 self assert: ((routine queryOutgoing: FmxSQLStoredProcedureCall) opposites includes: helper).
 self assertAllAnchorsWithinBody
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> testConcatenatedIdentifierFromDeclaration [
 self visitBody: 'DECLARE table_name text := ''orders''; BEGIN EXECUTE ''SELECT id FROM app.'' || table_name; END;'.
 self assert: self dynamicTableNames equals: (Set with: 'orders').
 self assertAllAnchorsWithinBody
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> testConditionalTargetsRemainPossible [
 self visitBody: 'DECLARE table_name text; BEGIN IF runtime_flag THEN table_name := ''orders''; ELSE table_name := ''archive''; END IF; EXECUTE format(''SELECT id FROM app.%I'', table_name); END;'.
 self assert: self dynamicTableNames equals: (Set with: 'orders' with: 'archive').
 ((model allWithType: FmxSQLTableReference) select: #isDynamic) do: [ :reference |
  self assert: reference isPotential ]
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> testConfigurationKeepsFollowingDependencyAndUncertainty [

	| visitor |
	visitor := self visitBody: 'BEGIN SET LOCAL search_path TO app, public; PERFORM id FROM app.orders; END;'.
	self assert: ((routine queryOutgoing: FmxSQLTableReference) opposites includes: orders).
	self assert: visitor errorReport warnings size equals: 1.
	self assertAllAnchorsWithinBody
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> testCoverageReferencesSurviveMSERoundTrip [

	| restored before after |
	self visitBody:
		'DECLARE n integer; BEGIN GET DIAGNOSTICS n = ROW_COUNT; PERFORM sum(id) FILTER (WHERE app.helper(id)) result FROM app.orders; FOR r IN EXECUTE ''SELECT id FROM app.visible_orders'' LOOP NULL; END LOOP; END;'.
	before := (model allWithSubTypesOf: FmxSQLReference)
		          select: [ :reference | reference sourceAnchor isNotNil ]
		          thenCollect: [ :reference |
				          {
					          reference class name.
					          reference sourceAnchor sourceText.
					          reference isPotential.
					          reference isDynamic } ].
	restored := FmxSQLModel importFromMSEStream: (String streamContents: [ :stream | model exportToMSEStream: stream ]) readStream.
	after := (restored allWithSubTypesOf: FmxSQLReference)
		         select: [ :reference | reference sourceAnchor isNotNil ]
		         thenCollect: [ :reference |
				         {
					         reference class name.
					         reference sourceAnchor sourceText.
					         reference isPotential.
					         reference isDynamic } ].
	self denyEmpty: before.
	self assertCollection: after hasSameElements: before
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> testDeleteUsingViewDependency [
 self visitBody: 'BEGIN DELETE FROM app.orders USING app.visible_orders WHERE orders.id = visible_orders.id; END;'.
 self assert: ((routine queryOutgoing: FmxSQLTableReference) opposites includes: orders).
 self assert: ((routine queryOutgoing: FmxSQLViewReference) opposites includes: view)
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> testDiagnosticsDoNotAbortFollowingSQL [

	self visitBody: 'DECLARE n integer; BEGIN GET DIAGNOSTICS n = ROW_COUNT; PERFORM id FROM app.orders; END;'.
	self assert: ((routine queryOutgoing: FmxSQLTableReference) opposites includes: orders).
	self assertAllAnchorsWithinBody
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> testDiagnosticsInvalidateLiteralTarget [

	self visitBody:
		'DECLARE target text := ''orders''; BEGIN GET STACKED DIAGNOSTICS target = TABLE_NAME; EXECUTE ''SELECT id FROM app.'' || target; END;'.
	self assertEmpty: self dynamicTableNames
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> testDiagnosticsWritesAreWidenedBeforeLoopAnalysis [

	| visitor ast writes |
	visitor := FmxSQLSymbolResolutionVisitor model: model function: routine.
	ast := PostgreSQLParser parseStoredProcedureBody:
		       'BEGIN GET DIAGNOSTICS first_name = ROW_COUNT; SELECT id, id FROM app.orders INTO first_name, second_name; END;'.
	writes := Dictionary new.
	visitor literalWritesIn: ast excluding: Set new do: [ :name :value | writes at: name put: value ].
	self assert: writes size equals: 2.
	self assert: (writes at: 'first_name') isNil.
	self assert: (writes at: 'second_name') isNil
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> testDynamicMetadataAndSourceMapSurviveMSE [
 | restored reference |
 self visitBody: 'DECLARE table_name text := ''orders''; BEGIN EXECUTE format(''SELECT id FROM app.%I'', table_name); END;'.
 restored := FmxSQLModel importFromMSEStream: (String streamContents: [:stream | model exportToMSEStream:stream]) readStream.
 reference := ((restored allWithType: FmxSQLTableReference) select: #isDynamic) first.
 self assert: reference table name equals: 'orders'.
 self deny: reference isPotential.
 self deny: reference sourceAnchorIsExact.
 self assert: reference sourceAnchor sourceText equals: '''orders'''.
 self assert: reference analysisSource equals: 'dynamic-literal'
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> testDynamicQueryLoopKeepsDependencies [

	self visitBody:
		'DECLARE r record; BEGIN FOR r IN EXECUTE ''SELECT id FROM app.orders'' LOOP PERFORM id FROM app.visible_orders; END LOOP; END;'.
	self assert: self dynamicTableNames equals: (Set with: 'orders').
	self assert: ((routine queryOutgoing: FmxSQLViewReference) opposites includes: view).
	self assertAllAnchorsWithinBody
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> testDynamicRoutineCallHasBodyAnchor [
 self visitBody: 'BEGIN EXECUTE ''SELECT app.helper() FROM app.orders''; END;'.
 self assert: ((model allWithType: FmxSQLStoredProcedureCall) anySatisfy: [ :call |
  call isDynamic and: [ call candidates includes: helper ] ]).
 self assertAllAnchorsWithinBody
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> testEmptyBranchDoesNotAbortFollowingSQL [

	self visitBody: 'BEGIN IF true THEN ELSE END IF; PERFORM id FROM app.orders; END;'.
	self assert: ((routine queryOutgoing: FmxSQLTableReference) opposites includes: orders).
	self assertAllAnchorsWithinBody
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> testExecuteIntoMultipleTargetsInvalidatesLiterals [

	self visitBody:
		'DECLARE first_name text := ''orders''; second_name text := ''archive''; BEGIN EXECUTE ''SELECT id, id FROM app.visible_orders'' INTO first_name, second_name; EXECUTE format(''SELECT id FROM app.%I'', first_name); EXECUTE format(''SELECT id FROM app.%I'', second_name); END;'.
	self assertEmpty: self dynamicTableNames.
	self assert: ((routine queryOutgoing: FmxSQLViewReference) opposites includes: view).
	self assertAllAnchorsWithinBody
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> testExecuteUsingKeepsLiteralTarget [
 self visitBody: 'BEGIN EXECUTE ''SELECT id FROM app.orders WHERE id = $1'' USING 1; END;'.
 self assert: self dynamicTableNames equals: (Set with: 'orders')
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> testFormatIdentifierFromAssignment [
 self visitBody: 'DECLARE table_name text; BEGIN table_name := ''orders''; EXECUTE format(''SELECT id FROM app.%I'', table_name); END;'.
 self assert: self dynamicTableNames equals: (Set with: 'orders').
 self assert: ((model allWithType: FmxSQLTableReference) select: #isDynamic) first sourceAnchor sourceText equals: '''orders'''.
 self assertAllAnchorsWithinBody
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> testLiteralDynamicQuery [
 self visitBody: 'BEGIN EXECUTE ''SELECT id FROM app.orders''; END;'.
 self assert: self dynamicTableNames equals: (Set with: 'orders').
 self assertAllAnchorsWithinBody
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> testLiteralProjectionsDoNotProduceVisitorWarnings [

	| visitor |
	visitor := self visitBody: 'BEGIN PERFORM ''literal'', NULL, 1 FROM app.orders; END;'.
	self assertEmpty: visitor errorReport warnings.
	self assert: ((routine queryOutgoing: FmxSQLTableReference) opposites includes: orders).
	self assertAllAnchorsWithinBody
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> testMappedIdentifierCertaintyIsSeparateFromAnchorPrecision [
 | reference |
 self visitBody: 'DECLARE table_name text := ''orders''; BEGIN EXECUTE format(''SELECT id FROM app.%I'', table_name); END;'.
 reference := ((model allWithType: FmxSQLTableReference) select: #isDynamic) first.
 self deny: reference isPotential.
 self deny: reference sourceAnchorIsExact.
 self assert: reference sourceAnchor sourceText equals: '''orders'''
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> testPerformKeepsTableAndRoutineDependencies [
 self visitBody: 'BEGIN PERFORM app.helper() FROM app.orders; END;'.
 self assert: ((routine queryOutgoing: FmxSQLTableReference) opposites includes: orders).
 self assert: ((routine queryOutgoing: FmxSQLStoredProcedureCall) opposites includes: helper).
 self assertAllAnchorsWithinBody
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> testQualifiedRowTypeCreatesRelationReference [

	self visitBody: 'DECLARE rec app.orders%ROWTYPE; BEGIN NULL; END;'.
	self assert: ((routine queryOutgoing: FmxSQLTableReference) opposites includes: orders).
	self assertAllAnchorsWithinBody
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> testReassignmentKillsPreviousLiteral [
 self visitBody: 'DECLARE table_name text := ''orders''; BEGIN table_name := ''archive''; EXECUTE format(''SELECT id FROM app.%I'', table_name); END;'.
 self assert: self dynamicTableNames equals: (Set with: 'archive')
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> testReturnQueryExecute [
 self visitBody: 'BEGIN RETURN QUERY EXECUTE ''SELECT id FROM app.orders''; END;'.
 self assert: self dynamicTableNames equals: (Set with: 'orders')
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> testReturnValuesKeepsRoutineCall [

	self visitBody: 'BEGIN RETURN QUERY VALUES (app.helper()); END;'.
	self assert: ((routine queryOutgoing: FmxSQLStoredProcedureCall) opposites includes: helper).
	self assertAllAnchorsWithinBody
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> testReturningIntoInvalidatesLiteralAndKeepsWrite [

	self visitBody:
		'DECLARE table_name text := ''orders''; BEGIN UPDATE app.archive SET id = 1 RETURNING id INTO table_name; EXECUTE format(''SELECT id FROM app.%I'', table_name); END;'.
	self assertEmpty: self dynamicTableNames.
	self assert: ((routine queryOutgoing: FmxSQLTableReference) opposites includes: archive).
	self assertAllAnchorsWithinBody
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> testRuntimeValuePreservesFixedTable [
 self visitBody: 'BEGIN EXECUTE format(''SELECT id FROM app.orders WHERE id = %L'', external_value); END;'.
 self assert: self dynamicTableNames equals: (Set with: 'orders')
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> testSelectIntoMultipleTargetsInvalidatesLiterals [

	self visitBody:
		'DECLARE first_name text := ''orders''; second_name text := ''archive''; BEGIN SELECT id, id INTO first_name, second_name FROM app.orders; EXECUTE format(''SELECT id FROM app.%I'', first_name); EXECUTE format(''SELECT id FROM app.%I'', second_name); END;'.
	self assertEmpty: self dynamicTableNames.
	self assertAllAnchorsWithinBody
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> testTrailingIntoInvalidatesLiteral [

	self visitBody:
		'DECLARE table_name text := ''orders''; BEGIN SELECT id FROM app.archive INTO table_name; EXECUTE format(''SELECT id FROM app.%I'', table_name); END'.
	self assertEmpty: self dynamicTableNames.
	self assert: ((routine queryOutgoing: FmxSQLTableReference) opposites includes: archive).
	self assertAllAnchorsWithinBody
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> testUnknownIdentifierDoesNotHideFixedView [
 self visitBody: 'BEGIN EXECUTE format(''SELECT v.id FROM %I t JOIN app.visible_orders v ON true'', external_name); END;'.
 self assertEmpty: self dynamicTableNames.
 self assert: ((model allWithType: FmxSQLViewReference) anySatisfy: [ :reference |
  reference isDynamic and: [ reference view == view ] ])
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> testUnknownReassignmentDoesNotKeepStaleTarget [
 self visitBody: 'DECLARE table_name text := ''orders''; BEGIN table_name := external_name; EXECUTE format(''SELECT id FROM app.%I'', table_name); END;'.
 self assertEmpty: self dynamicTableNames
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> testWindowAndFilterKeepCallsAndAnchors [

	self visitBody: 'BEGIN PERFORM sum(id) FILTER (WHERE app.helper(id)) OVER (PARTITION BY id ORDER BY id) FROM app.orders; END;'.
	self assert: ((routine queryOutgoing: FmxSQLStoredProcedureCall) opposites includes: helper).
	self assert: ((routine queryOutgoing: FmxSQLTableReference) opposites includes: orders).
	self assertAllAnchorsWithinBody
]

{ #category : 'tests' }
FmxSQLRoutineDependencyTest >> visitBody: source [
 | visitor |
 routine source: source.
 visitor := FmxSQLSymbolResolutionVisitor model: model function: routine.
 visitor errorReport catchWarningsDuring: [
  (PostgreSQLParser parseStoredProcedureBody: source) acceptVisitor: visitor ].
 ^ visitor
]
