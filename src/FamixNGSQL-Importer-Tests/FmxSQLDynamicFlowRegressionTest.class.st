"
Regression coverage for conservative dynamic-SQL bindings across scopes, loops, exceptions and SQL output targets.
"
Class {
	#name : 'FmxSQLDynamicFlowRegressionTest',
	#superclass : 'FmxSQLRoutineDependencyTest',
	#category : 'FamixNGSQL-Importer-Tests-DynamicSQL',
	#package : 'FamixNGSQL-Importer-Tests',
	#tag : 'DynamicSQL'
}

{ #category : 'tests - flow' }
FmxSQLDynamicFlowRegressionTest >> testAlternativeSelectIntoInvalidatesPreviousLiteral [
	self visitBody: 'DECLARE table_name text := ''orders''; BEGIN SELECT INTO table_name id FROM app.archive; EXECUTE format(''SELECT id FROM app.%I'', table_name); END;'.
	self assertEmpty: self dynamicTableNames
]

{ #category : 'tests - flow' }
FmxSQLDynamicFlowRegressionTest >> testArrayLoopTargetDoesNotKeepEntryLiteralInsideBody [
	self visitBody: 'DECLARE table_name text := ''orders''; BEGIN FOREACH table_name IN ARRAY external_values LOOP EXECUTE format(''SELECT id FROM app.%I'', table_name); END LOOP; END;'.
	self assertEmpty: self dynamicTableNames
]

{ #category : 'tests - flow' }
FmxSQLDynamicFlowRegressionTest >> testCopyTypeDeclarationShadowsOuterLiteral [
	self visitBody: 'DECLARE table_name text := ''orders''; BEGIN DECLARE table_name orders.id%TYPE; BEGIN EXECUTE format(''SELECT id FROM app.%I'', table_name); END; END;'.
	self assertEmpty: self dynamicTableNames
]

{ #category : 'tests - flow' }
FmxSQLDynamicFlowRegressionTest >> testExceptionHandlerIncludesEarlierStatementStates [
	self visitBody: 'DECLARE table_name text := ''orders''; BEGIN BEGIN table_name := ''archive''; table_name := ''orders''; EXCEPTION WHEN others THEN EXECUTE format(''SELECT id FROM app.%I'', table_name); END; END;'.
	self assert: self dynamicTableNames equals: (Set with: 'orders' with: 'archive')
]

{ #category : 'tests - flow' }
FmxSQLDynamicFlowRegressionTest >> testExceptionHandlersDoNotShareAssignments [
	self visitBody: 'DECLARE table_name text := ''orders''; BEGIN BEGIN NULL; EXCEPTION WHEN unique_violation THEN table_name := ''archive''; WHEN others THEN EXECUTE format(''SELECT id FROM app.%I'', table_name); END; END;'.
	self assert: self dynamicTableNames equals: (Set with: 'orders')
]

{ #category : 'tests - flow' }
FmxSQLDynamicFlowRegressionTest >> testExceptionOutcomesAreAlternatives [
	self visitBody: 'DECLARE table_name text := ''orders''; BEGIN BEGIN table_name := ''archive''; EXCEPTION WHEN others THEN table_name := ''orders''; END; EXECUTE format(''SELECT id FROM app.%I'', table_name); END;'.
	self assert: self dynamicTableNames equals: (Set with: 'orders' with: 'archive').
	((model allWithType: FmxSQLTableReference) select: #isDynamic) do: [ :reference | self assert: reference isPotential ]
]

{ #category : 'tests - flow' }
FmxSQLDynamicFlowRegressionTest >> testExecuteIntoInvalidatesPreviousLiteral [
	self visitBody: 'DECLARE table_name text := ''orders''; BEGIN EXECUTE ''SELECT ''''archive'''''' INTO table_name; EXECUTE format(''SELECT id FROM app.%I'', table_name); END;'.
	self assertEmpty: self dynamicTableNames
]

{ #category : 'tests - flow' }
FmxSQLDynamicFlowRegressionTest >> testFetchIntoInvalidatesPreviousLiteral [
	self visitBody: 'DECLARE table_name text := ''orders''; c refcursor; BEGIN FETCH c INTO table_name; EXECUTE format(''SELECT id FROM app.%I'', table_name); END;'.
	self assertEmpty: self dynamicTableNames
]

{ #category : 'tests - flow' }
FmxSQLDynamicFlowRegressionTest >> testIntegerLoopTargetDoesNotKeepOuterLiteralInsideBody [
	self visitBody: 'DECLARE table_name text := ''orders''; BEGIN FOR table_name IN 1..2 LOOP EXECUTE format(''SELECT id FROM app.%I'', table_name); END LOOP; END;'.
	self assertEmpty: self dynamicTableNames
]

{ #category : 'tests - flow' }
FmxSQLDynamicFlowRegressionTest >> testIntegerLoopTargetShadowsAndRestoresOuterBinding [
	self visitBody: 'DECLARE table_name text := ''orders''; BEGIN FOR table_name IN 1..2 LOOP PERFORM 1; END LOOP; EXECUTE format(''SELECT id FROM app.%I'', table_name); END;'.
	self assert: self dynamicTableNames equals: (Set with: 'orders')
]

{ #category : 'tests - flow' }
FmxSQLDynamicFlowRegressionTest >> testLaterLoopIterationRetainsLiteralAssignmentAlternative [
	self visitBody: 'DECLARE table_name text := ''orders''; BEGIN WHILE runtime_flag LOOP EXECUTE format(''SELECT id FROM app.%I'', table_name); table_name := ''archive''; END LOOP; END;'.
	self assert: self dynamicTableNames equals: (Set with: 'orders' with: 'archive')
]

{ #category : 'tests - flow' }
FmxSQLDynamicFlowRegressionTest >> testNestedBlockDoesNotLeakShadowAssignmentIntoLoopWidening [
	self visitBody: 'DECLARE table_name text := ''orders''; BEGIN WHILE runtime_flag LOOP DECLARE table_name text := ''archive''; BEGIN NULL; END; EXECUTE format(''SELECT id FROM app.%I'', table_name); END LOOP; END;'.
	self assert: self dynamicTableNames equals: (Set with: 'orders')
]

{ #category : 'tests - flow' }
FmxSQLDynamicFlowRegressionTest >> testNestedExceptionDeclarationRestoresOuterLiteral [
	self visitBody: 'DECLARE table_name text := ''orders''; BEGIN DECLARE table_name text := ''archive''; BEGIN NULL; EXCEPTION WHEN others THEN NULL; END; EXECUTE format(''SELECT id FROM app.%I'', table_name); END;'.
	self assert: self dynamicTableNames equals: (Set with: 'orders')
]

{ #category : 'tests - flow' }
FmxSQLDynamicFlowRegressionTest >> testQueryLoopTargetDoesNotKeepEntryLiteralInsideBody [
	self visitBody: 'DECLARE table_name text := ''orders''; BEGIN FOR table_name IN SELECT id FROM app.archive LOOP EXECUTE format(''SELECT id FROM app.%I'', table_name); END LOOP; END;'.
	self assertEmpty: self dynamicTableNames
]

{ #category : 'tests - flow' }
FmxSQLDynamicFlowRegressionTest >> testSelectIntoInvalidatesPreviousLiteral [
	self visitBody: 'DECLARE table_name text := ''orders''; BEGIN SELECT id INTO table_name FROM app.archive; EXECUTE format(''SELECT id FROM app.%I'', table_name); END;'.
	self assertEmpty: self dynamicTableNames
]

{ #category : 'tests - flow' }
FmxSQLDynamicFlowRegressionTest >> testZeroIterationIntegerLoopPreservesEntryAlternative [
	self visitBody: 'DECLARE table_name text := ''orders''; BEGIN FOR i IN 1..0 LOOP table_name := ''archive''; END LOOP; EXECUTE format(''SELECT id FROM app.%I'', table_name); END;'.
	self assert: self dynamicTableNames equals: (Set with: 'orders' with: 'archive').
	((model allWithType: FmxSQLTableReference) select: #isDynamic) do: [ :reference | self assert: reference isPotential ]
]
