"
PLV8 API, conservative dataflow, and original-source reference regressions.
"
Class {
	#name : 'FmxSQLPLV8AnalyzerTest',
	#superclass : 'FmxSQLRoutineDependencyTest',
	#category : 'FamixNGSQL-Importer-Tests',
	#package : 'FamixNGSQL-Importer-Tests'
}

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> analyseJavaScript: body [

	| report |
	routine
		source: body;
		languageName: 'plv8'.
	helper languageName: 'plv8'.
	report := FmxSQLSymbolResolutionVisitor new errorReport.
	^ (FmxSQLPLV8Analyzer model: model routine: routine errorReport: report) analyse
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8AmbiguousLookup [

	| other |
	other := FmxSQLStoredProcedure new
		         name: 'helper';
		         parentNamespace: helper parentNamespace;
		         languageName: 'plv8';
		         source: '';
		         mooseModel: model;
		         yourself.
	self analyseJavaScript: 'plv8.find_function("app.helper")();'.
	self assert: (model allWithType: FmxSQLStoredProcedureCall) first candidates size equals: 2.
	self assert: (model allWithType: FmxSQLStoredProcedureCall) first isPotential
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8ArrowFunction [

	self analyseJavaScript: 'const callback=()=>plv8.execute("SELECT id FROM app.orders");'.
	self assert: self dynamicTableNames equals: (Set with: 'orders').
	self assert: (model allWithType: FmxSQLTableReference) first isPotential
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8Branches [

	self analyseJavaScript: 'let t; if (flag) {t="orders"} else {t="archive"} plv8.execute("SELECT id FROM app."+t);'.
	self assert: self dynamicTableNames equals: (Set with: 'orders' with: 'archive').
	(model allWithType: FmxSQLTableReference) do: [ :reference | self assert: reference isPotential ]
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8BuilderDispatchAndMetadata [

	| pg builder |
	pg := SqlFunction new
		      language: (SqlLanguage new
				       name: 'plv8';
				       yourself);
		      yourself.
	routine
		source: 'return plv8.execute("SELECT id FROM app.orders");';
		languageName: 'plv8';
		sqlDefinition:
			'CREATE FUNCTION app.caller() RETURNS void LANGUAGE plv8 AS $$return plv8.execute("SELECT id FROM app.orders");$$';
		routineKind: 'f'.
	builder := FmxSQLModelBuilder new.
	builder analyseRoutine: routine metadata: pg in: model.
	self assert: (routine cacheAt: #analysisStatus ifAbsent: [ nil ]) equals: #visited.
	self assert: self dynamicTableNames equals: (Set with: 'orders').
	self assert: (routine sqlDefinition beginsWith: 'CREATE FUNCTION')
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8CatchParameterShadowsAPI [

	self analyseJavaScript: 'try { throw 1; } catch(plv8) {plv8.execute("SELECT id FROM app.orders")}'.
	self assertEmpty: self dynamicTableNames
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8CommentsAndUnrelatedStrings [

	self analyseJavaScript: (String streamContents: [ :stream |
			 stream << '// plv8.execute("SELECT id FROM app.orders");' << String lf << 'const s="SELECT id FROM app.archive";' ]).
	self assertEmpty: self dynamicTableNames
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8DestructuredAPIBinding [

	self analyseJavaScript: 'const {plv8}=input; plv8.execute("SELECT id FROM app.orders");'.
	self assertEmpty: self dynamicTableNames
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8DestructuringDoesNotAbort [

	| analyzer |
	analyzer := self analyseJavaScript: 'const {value: local}=input; plv8.execute("SELECT id FROM app.orders");'.
	self assert: self dynamicTableNames equals: (Set with: 'orders').
	self denyEmpty: analyzer errorReport warnings
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8DirectSQL [

	self analyseJavaScript: 'plv8.execute("SELECT app.helper() FROM app.orders");'.
	self assert: self dynamicTableNames equals: (Set with: 'orders').
	self assert: ((routine queryOutgoing: FmxSQLStoredProcedureCall) opposites includes: helper).
	self assertAllAnchorsWithinBody.
	self assert: (model allWithType: FmxSQLTableReference) first sourceAnchor sourceText equals: 'orders'.
	self assert: (model allWithType: FmxSQLTableReference) first sourceAnchorIsExact
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8EscapesAndUnicode [

	self analyseJavaScript: 'const emoji="😀"; plv8.execute("SELECT id\nFROM app.or\u0064ers");'.
	self assert: self dynamicTableNames equals: (Set with: 'orders').
	self assert: (model allWithType: FmxSQLTableReference) first sourceAnchor sourceText equals: 'or\u0064ers'.
	self deny: (model allWithType: FmxSQLTableReference) first sourceAnchorIsExact.
	self assertAllAnchorsWithinBody
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8FunctionParameterShadowsAPI [

	FmxSQLParameter new
		name: 'plv8';
		parentBehaviouralEntity: routine;
		mooseModel: model.
	self analyseJavaScript: 'plv8.execute("SELECT id FROM app.orders");'.
	self assertEmpty: self dynamicTableNames
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8InlinePreparedPlanIsAnalysedOnce [

	self analyseJavaScript: 'plv8.prepare("SELECT id FROM app.orders").execute();'.
	self assert: (model allWithType: FmxSQLTableReference) size equals: 1.
	self assert: self dynamicTableNames equals: (Set with: 'orders')
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8LexicalAPIBeforeDeclaration [

	self analyseJavaScript: '{ plv8.execute("SELECT id FROM app.orders"); let plv8; }'.
	self assertEmpty: self dynamicTableNames
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8LiteralFlowAndTemplate [

	self analyseJavaScript: 'const t = "orders"; const sql = `SELECT id FROM app.${t}`; plv8.execute(sql);'.
	self assert: self dynamicTableNames equals: (Set with: 'orders').
	self assert: (model allWithType: FmxSQLTableReference) first sourceAnchor sourceText equals: 'orders'
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8LookupCall [

	self analyseJavaScript: 'const f=plv8.find_function("app.helper"); return f();'.
	self assert: (model allWithType: FmxSQLStoredProcedureCall) size equals: 1.
	self assert: (model allWithType: FmxSQLStoredProcedureCall) first candidates asArray equals: { helper }.
	self assert: (model allWithType: FmxSQLStoredProcedureCall) first sourceAnchor sourceText equals: 'f()'
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8LookupIsNotCall [

	self analyseJavaScript: 'const f=plv8.find_function("app.helper");'.
	self assertEmpty: (model allWithType: FmxSQLStoredProcedureCall)
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8LoopInvalidatesStaleLiteral [

	| analyzer |
	analyzer := self analyseJavaScript: 'let t="orders"; while(flag) { t=runtime_name; } plv8.execute("SELECT id FROM app."+t);'.
	self assertEmpty: self dynamicTableNames.
	self denyEmpty: analyzer errorReport warnings
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8MSE [

	| restored reference |
	self analyseJavaScript: 'const t="orders"; plv8.execute(`SELECT id FROM app.${t}`);'.
	restored := FmxSQLModel importFromMSEStream: (String streamContents: [ :stream | model exportToMSEStream: stream ]) readStream.
	reference := (restored allWithType: FmxSQLTableReference) first.
	self assert: reference table name equals: 'orders'.
	self assert: reference sourceAnchor sourceText equals: 'orders'.
	self assert: reference sourceAnchorIsExact.
	self assert: reference isDynamic.
	self deny: reference isPotential
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8NestedFunctionIsPotential [

	self analyseJavaScript: 'function callback(){ plv8.execute("SELECT id FROM app.orders"); }'.
	self assert: self dynamicTableNames equals: (Set with: 'orders').
	self assert: (model allWithType: FmxSQLTableReference) first isPotential
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8NestedParameterShadowsAPI [

	self analyseJavaScript: 'function callback(plv8){ plv8.execute("SELECT id FROM app.orders"); }'.
	self assertEmpty: self dynamicTableNames
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8NonPLV8LookupIsRejected [

	self analyseJavaScript: 'plv8.find_function("format")();'.
	self assertEmpty: (model allWithType: FmxSQLStoredProcedureCall)
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8ParseFailureIsVisible [

	| pg builder |
	pg := SqlFunction new
		      language: (SqlLanguage new
				       name: 'plv8';
				       yourself);
		      yourself.
	routine
		source: 'const = ;';
		languageName: 'plv8'.
	builder := FmxSQLModelBuilder new.
	builder analyseRoutine: routine metadata: pg in: model.
	self assert: (routine cacheAt: #analysisStatus ifAbsent: [ nil ]) equals: #failed.
	self denyEmpty: (routine cacheAt: #analysisDiagnostics ifAbsent: [ #(  ) ])
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8PreparedPlan [

	self analyseJavaScript:
		'const p = plv8.prepare("SELECT id FROM app.orders WHERE id=$1", ["int"]); p.execute([1]); p.cursor([2]); p.free();'.
	self assert: self dynamicTableNames equals: (Set with: 'orders').
	self assert: (model allWithType: FmxSQLTableReference) size equals: 1
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8PropertyReplacesAPI [

	self analyseJavaScript: 'plv8.execute=localFunction; plv8.execute("SELECT id FROM app.orders");'.
	self assertEmpty: self dynamicTableNames
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8QuoteIdent [

	self analyseJavaScript: 'const t="orders"; plv8.execute("SELECT id FROM app."+plv8.quote_ident(t));'.
	self assert: self dynamicTableNames equals: (Set with: 'orders').
	self assertAllAnchorsWithinBody
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8QuotedFunctionLookup [

	self analyseJavaScript: 'const f=plv8.find_function(''"app"."helper"()''); f();'.
	self assert: (model allWithType: FmxSQLStoredProcedureCall) first candidates asArray equals: { helper }
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8Reassignment [

	self analyseJavaScript: 'let t="orders"; t="archive"; plv8.execute("SELECT id FROM app."+t);'.
	self assert: self dynamicTableNames equals: (Set with: 'archive')
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8RepeatedIdentifiers [

	| references |
	self analyseJavaScript: 'plv8.execute("SELECT id FROM app.orders"); plv8.execute("SELECT id FROM app.orders");'.
	references := (model allWithType: FmxSQLTableReference) asArray sorted: [ :a :b | a sourceAnchor start < b sourceAnchor start ].
	self assert: references size equals: 2.
	self assert: references first sourceAnchor end < references last sourceAnchor start.
	references do: [ :reference | self assert: reference sourceAnchor sourceText equals: 'orders' ]
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8RuntimeJavaScriptDiagnostic [

	| analyzer |
	analyzer := self analyseJavaScript: 'eval(code); plv8.run_script(code);'.
	self denyEmpty: analyzer errorReport warnings.
	self assertEmpty: (model allWithType: FmxSQLStoredProcedureCall)
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8ShadowedAPI [

	self analyseJavaScript: 'plv8.execute("SELECT id FROM app.orders"); var plv8;'.
	self assertEmpty: self dynamicTableNames
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8Shadowing [

	self analyseJavaScript:
		'const t="orders"; {let t="archive"; plv8.execute("SELECT id FROM app."+t)} plv8.execute("SELECT id FROM app."+t);'.
	self assert: self dynamicTableNames equals: (Set with: 'orders' with: 'archive')
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8ShortCircuitIsPotential [

	self analyseJavaScript: 'flag && plv8.execute("SELECT id FROM app.orders");'.
	self assert: self dynamicTableNames equals: (Set with: 'orders').
	self assert: (model allWithType: FmxSQLTableReference) first isPotential
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8SignatureSelectsOverload [

	| type other |
	type := FmxSQLType new
		        name: 'int4';
		        mooseModel: model;
		        yourself.
	other := FmxSQLStoredProcedure new
		         name: 'helper';
		         parentNamespace: helper parentNamespace;
		         languageName: 'plv8';
		         source: '';
		         mooseModel: model;
		         yourself.
	FmxSQLParameter new
		name: 'value';
		mode: 'i';
		type: type;
		parentBehaviouralEntity: other;
		mooseModel: model.
	self analyseJavaScript: 'plv8.find_function("app.helper(integer)")(1);'.
	self assert: (model allWithType: FmxSQLStoredProcedureCall) first candidates asArray equals: { other }.
	self deny: (model allWithType: FmxSQLStoredProcedureCall) first isPotential
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8TriggerAndProcedureBodies [

	| pg builder |
	pg := SqlFunction new
		      language: (SqlLanguage new
				       name: 'plv8';
				       yourself);
		      yourself.
	routine := FmxSQLTriggerStoredProcedure new
		           name: 'trigger_body';
		           parentNamespace: helper parentNamespace;
		           source: 'plv8.execute("SELECT id FROM app.orders"); return NEW;';
		           languageName: 'plv8';
		           mooseModel: model;
		           yourself.
	builder := FmxSQLModelBuilder new.
	builder analyseRoutine: routine metadata: pg in: model.
	self assert: (routine cacheAt: #analysisStatus ifAbsent: [ nil ]) equals: #visited.
	self assert: self dynamicTableNames equals: (Set with: 'orders').
	self assertAllAnchorsWithinBody.
	routine
		routineKind: 'p';
		source: 'plv8.execute("SELECT id FROM app.archive");'.
	builder analyseRoutine: routine metadata: pg in: model.
	self assert: self dynamicTableNames equals: (Set with: 'orders' with: 'archive')
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8UnicodeEscapeDecoder [

	| range value |
	range := FmxSQLJavaScriptSourceRange new
		         startPosition: 1;
		         endPosition: 24;
		         yourself.
	value := FmxSQLJavaScriptStringDecoder new decode: '\uD83D\uDE00\u{1F600}\x41\n' startingAt: 1 sourceNode: range.
	self assert: value text equals: '😀😀A' , String lf.
	self assert: value origins first second equals: 1.
	self assert: value origins first third equals: 12.
	self deny: value origins first fourth
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8UnknownIdentifierKeepsKnownView [

	self analyseJavaScript: 'plv8.execute(`SELECT v.id FROM ${table_name} t JOIN app.visible_orders v ON true`);'.
	self assertEmpty: self dynamicTableNames.
	self assert: (model allWithType: FmxSQLViewReference) first view identicalTo: view
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8UnknownLookupOverwrite [

	self analyseJavaScript: 'let f=plv8.find_function("app.helper"); f=unknown; f();'.
	self assertEmpty: (model allWithType: FmxSQLStoredProcedureCall)
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8UnknownOverwrite [

	self analyseJavaScript: 'let t="orders"; t=runtime_value; plv8.execute("SELECT id FROM app."+t);'.
	self assertEmpty: self dynamicTableNames
]

{ #category : 'tests' }
FmxSQLPLV8AnalyzerTest >> testPLV8UnreachableStatement [

	self analyseJavaScript: 'return 1; plv8.execute("SELECT id FROM app.orders");'.
	self assertEmpty: self dynamicTableNames
]
