"
Synthetic tests for literal dynamic SQL inference, unknown alternatives and original-source mappings.
"
Class {
	#name : 'FmxSQLDynamicSQLTemplateEvaluatorTest',
	#superclass : 'TestCase',
	#instVars : [
		'evaluator'
	],
	#category : 'FamixNGSQL-Importer-Tests-DynamicSQL',
	#package : 'FamixNGSQL-Importer-Tests',
	#tag : 'DynamicSQL'
}

{ #category : 'running' }
FmxSQLDynamicSQLTemplateEvaluatorTest >> expression: source [
	| body |
	body := String streamContents: [ :stream | stream nextPutAll: 'BEGIN value := '; nextPutAll: source; nextPutAll: '; END;' ].
	^ (PostgreSQLParser parseStoredProcedureBody: body) statements first toAssign
]

{ #category : 'running' }
FmxSQLDynamicSQLTemplateEvaluatorTest >> setUp [
	super setUp.
	evaluator := FmxSQLDynamicSQLTemplateEvaluator new
]

{ #category : 'tests - source mapping' }
FmxSQLDynamicSQLTemplateEvaluatorTest >> testArithmeticIsNotInterpretedAsConcatenation [
	self assertEmpty: (evaluator valuesFor: (self expression: '1 + 2') bindings: Dictionary new)
]

{ #category : 'tests - source mapping' }
FmxSQLDynamicSQLTemplateEvaluatorTest >> testAssignedLiteralOriginSurvivesIdentifierFormat [
	| literal bindings expression value start mapping |
	literal := self expression: '''tasks'''.
	bindings := Dictionary new at: 'table_name' put: (evaluator templatesFor: literal bindings: Dictionary new); yourself.
	expression := self expression: 'format(''SELECT * FROM %I'', table_name)'.
	value := (evaluator templatesFor: expression bindings: bindings) anyOne.
	start := value text findString: 'tasks'.
	mapping := value sourceMappingForStart: start end: start + 4.
	self assert: (mapping at: #isExact).
	self assert: (mapping at: #node) identicalTo: literal.
	self assert: (literal sourceCode copyFrom: (mapping at: #start) to: (mapping at: #end)) equals: 'tasks'
]

{ #category : 'tests - source mapping' }
FmxSQLDynamicSQLTemplateEvaluatorTest >> testDollarQuotedLiteralMapsToExactOriginalCharacters [
	| expression value start mapping |
	expression := self expression: '$query$SELECT * FROM app.tasks$query$'.
	value := (evaluator templatesFor: expression bindings: Dictionary new) anyOne.
	start := value text findString: 'app.tasks'.
	mapping := value sourceMappingForStart: start end: start + 8.
	self assert: (mapping at: #isExact).
	self assert: (expression sourceCode copyFrom: (mapping at: #start) to: (mapping at: #end)) equals: 'app.tasks'
]

{ #category : 'tests - source mapping' }
FmxSQLDynamicSQLTemplateEvaluatorTest >> testDoubledQuoteBeforeReferencePreservesFollowingOffsets [
	| expression value start mapping |
	expression := self expression: '''SELECT ''''hello'''' FROM app.tasks'''.
	value := (evaluator templatesFor: expression bindings: Dictionary new) anyOne.
	start := value text findString: 'app.tasks'.
	mapping := value sourceMappingForStart: start end: start + 8.
	self assert: (mapping at: #isExact).
	self assert: (expression sourceCode copyFrom: (mapping at: #start) to: (mapping at: #end)) equals: 'app.tasks'
]

{ #category : 'tests' }
FmxSQLDynamicSQLTemplateEvaluatorTest >> testEmptyQuotedValuesHaveSourceOrigins [
	| value |
	value := (evaluator templatesFor: (self expression: 'format(''%I %L'', '''', '''')') bindings: Dictionary new) anyOne.
	self assert: value text equals: '"" '''''.
	self assert: value origins size equals: value text size
]

{ #category : 'tests - source mapping' }
FmxSQLDynamicSQLTemplateEvaluatorTest >> testEscapedLiteralUsesHonestConservativeMapping [
	| expression value start mapping |
	expression := self expression: 'E''SELECT\n* FROM app.tasks'''.
	value := (evaluator templatesFor: expression bindings: Dictionary new) anyOne.
	self assert: (value text includes: Character lf).
	start := value text findString: 'app.tasks'.
	mapping := value sourceMappingForStart: start end: start + 8.
	self deny: (mapping at: #isExact).
	self assert: (mapping at: #node) identicalTo: expression.
	self assert: (mapping at: #start) equals: expression startPosition.
	self assert: (mapping at: #end) equals: expression endPosition
]

{ #category : 'tests - source mapping' }
FmxSQLDynamicSQLTemplateEvaluatorTest >> testFormatFixedTextRetainsItsLiteralOrigin [
	| expression value start mapping |
	expression := self expression: 'format(''SELECT * FROM %I JOIN app.events ON true'', runtime_name)'.
	value := (evaluator templatesFor: expression bindings: Dictionary new) anyOne.
	start := value text findString: 'app.events'.
	mapping := value sourceMappingForStart: start end: start + 9.
	self assert: (mapping at: #isExact).
	self assert: (expression sourceCode copyFrom: (mapping at: #start) to: (mapping at: #end)) equals: 'app.events'
]

{ #category : 'tests' }
FmxSQLDynamicSQLTemplateEvaluatorTest >> testFormatIdentifierLiteralAndPercent [
	self assert: (evaluator valuesFor: (self expression: 'format(''SELECT * FROM %I.%I WHERE label=%L -- %%'', ''app'', ''tasks'', ''O''''Reilly'')') bindings: Dictionary new) equals: (Set with: 'SELECT * FROM "app"."tasks" WHERE label=''O''''Reilly'' -- %')
]

{ #category : 'tests' }
FmxSQLDynamicSQLTemplateEvaluatorTest >> testKnownAndUnknownBranchAlternatives [
	| bindings values |
	bindings := Dictionary new at: 'table_name' put: (Set with: 'tasks' with: nil); yourself.
	values := evaluator templatesFor: (self expression: 'format(''SELECT * FROM %I'', table_name)') bindings: bindings.
	self assert: values size equals: 2.
	self assert: (values select: #isResolved thenCollect: #text) equals: (Set with: 'SELECT * FROM "tasks"').
	self assert: (values reject: #isResolved) anyOne unresolvedPlaceholders size equals: 1
]

{ #category : 'tests' }
FmxSQLDynamicSQLTemplateEvaluatorTest >> testLiteralAndConcatenation [
	self assert: (evaluator valuesFor: (self expression: '''SELECT * FROM '' || ''app.tasks''') bindings: Dictionary new) equals: (Set with: 'SELECT * FROM app.tasks')
]

{ #category : 'tests - source mapping' }
FmxSQLDynamicSQLTemplateEvaluatorTest >> testLiteralQuotingPreservesBackslashSemantics [
	| value reparsed |
	value := (evaluator templatesFor: (self expression: 'quote_literal($q$a\b$q$)') bindings: Dictionary new) anyOne.
	reparsed := self expression: value text.
	self assert: reparsed content equals: 'a\b'.
	self assert: value origins size equals: value text size
]

{ #category : 'tests - source mapping' }
FmxSQLDynamicSQLTemplateEvaluatorTest >> testLiteralReferenceMapsToExactOriginalCharacters [
	| expression value start mapping |
	expression := self expression: '''SELECT * FROM app.tasks'''.
	value := (evaluator templatesFor: expression bindings: Dictionary new) anyOne.
	start := value text findString: 'app.tasks'.
	mapping := value sourceMappingForStart: start end: start + 8.
	self assert: (mapping at: #isExact).
	self assert: (expression sourceCode copyFrom: (mapping at: #start) to: (mapping at: #end)) equals: 'app.tasks'.
	self assert: (mapping at: #node) identicalTo: expression
]

{ #category : 'tests' }
FmxSQLDynamicSQLTemplateEvaluatorTest >> testMissingFormatArgumentStaysUnknown [
	self assertEmpty: (evaluator valuesFor: (self expression: 'format(''%2$I'', ''tasks'')') bindings: Dictionary new)
]

{ #category : 'tests' }
FmxSQLDynamicSQLTemplateEvaluatorTest >> testPgCatalogFormatIsRecognized [
	self assert: (evaluator valuesFor: (self expression: 'pg_catalog.format(''SELECT * FROM %I'', ''tasks'')') bindings: Dictionary new) equals: (Set with: 'SELECT * FROM "tasks"')
]

{ #category : 'tests' }
FmxSQLDynamicSQLTemplateEvaluatorTest >> testPositionalFormatReusesOneAlternative [
	| bindings values |
	bindings := Dictionary new at: 'table_name' put: (Set with: 'tasks' with: 'events'); yourself.
	values := evaluator valuesFor: (self expression: 'format(''%1$I.%1$I'', table_name)') bindings: bindings.
	self assert: values equals: (Set with: '"tasks"."tasks"' with: '"events"."events"')
]

{ #category : 'tests' }
FmxSQLDynamicSQLTemplateEvaluatorTest >> testQuoteFunctionsEscapeTheirArguments [
	self assert: (evaluator valuesFor: (self expression: 'quote_ident(''a"b'') || quote_literal(''it''''s'')') bindings: Dictionary new) equals: (Set with: '"a""b"''it''''s''')
]

{ #category : 'tests' }
FmxSQLDynamicSQLTemplateEvaluatorTest >> testQuotedLowercaseBuiltinIsRecognized [
	self assert: (evaluator valuesFor: (self expression: '"format"(''%I'', ''orders'')') bindings: Dictionary new) equals: (Set with: '"orders"')
]

{ #category : 'tests' }
FmxSQLDynamicSQLTemplateEvaluatorTest >> testQuotedUppercaseFunctionIsNotAssumedToBeBuiltin [
	self assertEmpty: (evaluator valuesFor: (self expression: '"FORMAT"(''SELECT * FROM app.tasks'')') bindings: Dictionary new)
]

{ #category : 'tests' }
FmxSQLDynamicSQLTemplateEvaluatorTest >> testQuotedVariablesPreserveCaseAndRemoveDelimiters [
	| bindings |
	bindings := Dictionary new
		at: 'table_name' put: (Set with: 'orders');
		at: 'TABLE_NAME' put: (Set with: 'archive');
		yourself.
	self assert: (evaluator valuesFor: (self expression: 'format(''%I'', "table_name")') bindings: bindings) equals: (Set with: '"orders"').
	self assert: (evaluator valuesFor: (self expression: 'format(''%I'', "TABLE_NAME")') bindings: bindings) equals: (Set with: '"archive"')
]

{ #category : 'tests - source mapping' }
FmxSQLDynamicSQLTemplateEvaluatorTest >> testReferenceAcrossTwoLiteralsIsNotReportedAsExact [
	| expression value start mapping |
	expression := self expression: '''SELECT * FROM app.'' || ''tasks'''.
	value := (evaluator templatesFor: expression bindings: Dictionary new) anyOne.
	start := value text findString: 'app.tasks'.
	mapping := value sourceMappingForStart: start end: start + 8.
	self deny: (mapping at: #isExact).
	self assert: (mapping at: #node) identicalTo: expression left
]

{ #category : 'tests - source mapping' }
FmxSQLDynamicSQLTemplateEvaluatorTest >> testSameTextFromDifferentAssignmentsKeepsBothOrigins [
	| first second values |
	first := self expression: '''tasks'''.
	second := self expression: '''tasks'''.
	values := (evaluator templatesFor: first bindings: Dictionary new) union: (evaluator templatesFor: second bindings: Dictionary new).
	self assert: values size equals: 2
]

{ #category : 'tests - source mapping' }
FmxSQLDynamicSQLTemplateEvaluatorTest >> testTextCastPreservesLiteral [
	self assert: (evaluator valuesFor: (self expression: '''tasks''::text') bindings: Dictionary new) equals: (Set with: 'tasks')
]

{ #category : 'tests - source mapping' }
FmxSQLDynamicSQLTemplateEvaluatorTest >> testUnknownFunctionDoesNotContributeItsArgumentAsSQL [
	self assertEmpty: (evaluator valuesFor: (self expression: 'app.transform(''SELECT * FROM app.tasks'')') bindings: Dictionary new)
]

{ #category : 'tests' }
FmxSQLDynamicSQLTemplateEvaluatorTest >> testUnknownIsExcludedFromKnownValues [
	self assertEmpty: (evaluator valuesFor: (self expression: 'runtime_query') bindings: Dictionary new)
]

{ #category : 'tests' }
FmxSQLDynamicSQLTemplateEvaluatorTest >> testUnknownTableDoesNotDiscardFixedJoinedTable [
	| value |
	value := (evaluator templatesFor: (self expression: '''SELECT * FROM '' || table_name || '' JOIN app.events e ON true''') bindings: Dictionary new) anyOne.
	self deny: value isResolved.
	self assert: value unresolvedPlaceholders size equals: 1.
	self assert: (value text endsWith: ' JOIN app.events e ON true')
]

{ #category : 'tests' }
FmxSQLDynamicSQLTemplateEvaluatorTest >> testUnquotedVariableCaseUsesNormalizedBinding [
	| bindings |
	bindings := Dictionary new at: 'table_name' put: (Set with: 'orders'); yourself.
	self assert: (evaluator valuesFor: (self expression: 'format(''%I'', TABLE_NAME)') bindings: bindings) equals: (Set with: '"orders"')
]

{ #category : 'tests' }
FmxSQLDynamicSQLTemplateEvaluatorTest >> testUnsupportedFormatWidthStaysUnknown [
	self assertEmpty: (evaluator valuesFor: (self expression: 'format(''%10I'', ''tasks'')') bindings: Dictionary new)
]

{ #category : 'tests' }
FmxSQLDynamicSQLTemplateEvaluatorTest >> testUppercaseUnquotedBuiltinIsRecognized [
	self assert: (evaluator valuesFor: (self expression: 'PG_CATALOG.FORMAT(''SELECT * FROM %I'', ''tasks'')') bindings: Dictionary new) equals: (Set with: 'SELECT * FROM "tasks"')
]

{ #category : 'tests' }
FmxSQLDynamicSQLTemplateEvaluatorTest >> testUserRoutineNamedFormatIsNotExecutedOrAssumed [
	self assertEmpty: (evaluator valuesFor: (self expression: 'app.format(''SELECT * FROM app.tasks'')') bindings: Dictionary new)
]
