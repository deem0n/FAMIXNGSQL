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
FmxSQLRoutineDependencyTest >> testDeleteUsingViewDependency [
 self visitBody: 'BEGIN DELETE FROM app.orders USING app.visible_orders WHERE orders.id = visible_orders.id; END;'.
 self assert: ((routine queryOutgoing: FmxSQLTableReference) opposites includes: orders).
 self assert: ((routine queryOutgoing: FmxSQLViewReference) opposites includes: view)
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
FmxSQLRoutineDependencyTest >> testDynamicRoutineCallHasBodyAnchor [
 self visitBody: 'BEGIN EXECUTE ''SELECT app.helper() FROM app.orders''; END;'.
 self assert: ((model allWithType: FmxSQLStoredProcedureCall) anySatisfy: [ :call |
  call isDynamic and: [ call candidates includes: helper ] ]).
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
FmxSQLRoutineDependencyTest >> testRuntimeValuePreservesFixedTable [
 self visitBody: 'BEGIN EXECUTE format(''SELECT id FROM app.orders WHERE id = %L'', external_value); END;'.
 self assert: self dynamicTableNames equals: (Set with: 'orders')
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
FmxSQLRoutineDependencyTest >> visitBody: source [
 | visitor |
 routine source: source.
 visitor := FmxSQLSymbolResolutionVisitor model: model function: routine.
 visitor errorReport catchWarningsDuring: [
  (PostgreSQLParser parseStoredProcedureBody: source) acceptVisitor: visitor ].
 ^ visitor
]
