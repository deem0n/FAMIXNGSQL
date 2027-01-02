"
Source-text navigation uses parsed body-relative reference intervals, including after an MSE round trip.
"
Class {
	#name : 'FmxSQLRoutineSourcePositionAdapterTest',
	#superclass : 'TestCase',
	#instVars : [
		'model',
		'routine'
	],
	#category : 'FamixNGSQL-MooseIDE-Tests',
	#package : 'FamixNGSQL-MooseIDE-Tests'
}

{ #category : 'helpers' }
FmxSQLRoutineSourcePositionAdapterTest >> quotedTableReference [

	^ (model allWithType: FmxSQLTableReference) detect: [ :reference | reference sourceAnchor sourceText = '"Accounts"' ]
]

{ #category : 'running' }
FmxSQLRoutineSourcePositionAdapterTest >> setUp [

	| namespace table body visitor |
	super setUp.
	model := FmxSQLModel new.
	namespace := FmxSQLNamespace new
		             name: 'app';
		             mooseModel: model;
		             yourself.
	table := FmxSQLTable new
		         name: 'Accounts';
		         parentNamespace: namespace;
		         mooseModel: model;
		         yourself.
	FmxSQLColumn new
		name: 'id';
		columnsContainer: table;
		mooseModel: model.
	body := '-- λ
SELECT a.id FROM app."Accounts" AS a'.
	routine := FmxSQLStoredProcedure new
		           name: 'example';
		           source: body;
		           sqlDefinition:
			           ('CREATE OR REPLACE FUNCTION app.example() RETURNS integer LANGUAGE sql AS $body1$body$' format: { body });
		           parentNamespace: namespace;
		           mooseModel: model;
		           yourself.
	visitor := FmxSQLSymbolResolutionVisitor model: model function: routine.
	(PostgreSQLParser parseSelectQuery: body) acceptVisitor: visitor.
	self assertEmpty: visitor errorReport errors
]

{ #category : 'tests' }
FmxSQLRoutineSourcePositionAdapterTest >> testPLV8ReferenceNavigationAfterMSE [

	| plv8Model plv8Routine namespace table report restored reference adapter interval |
	plv8Model := FmxSQLModel new.
	namespace := FmxSQLNamespace new
		             name: 'app';
		             mooseModel: plv8Model;
		             yourself.
	table := FmxSQLTable new
		         name: 'orders';
		         parentNamespace: namespace;
		         mooseModel: plv8Model;
		         yourself.
	FmxSQLColumn new
		name: 'id';
		columnsContainer: table;
		mooseModel: plv8Model.
	plv8Routine := FmxSQLStoredProcedure new
		               name: 'javascript';
		               parentNamespace: namespace;
		               languageName: 'plv8';
		               source: 'const t="orders"; return plv8.execute(`SELECT id FROM app.${t}`);';
		               mooseModel: plv8Model;
		               yourself.
	report := FmxSQLModelBuilder new errorReport.
	(FmxSQLPLV8Analyzer model: plv8Model routine: plv8Routine errorReport: report) analyse.
	restored := FmxSQLModel importFromMSEStream:
		            (String streamContents: [ :stream | plv8Model exportToMSEStream: stream ]) readStream.
	reference := (restored allWithType: FmxSQLTableReference) first.
	plv8Routine := reference sourceAnchor entity.
	adapter := FmxSQLSourceTextAdapter new
		           initializeDisplayedText: plv8Routine sourceText andEntity: plv8Routine;
		           yourself.
	interval := adapter intervalForEntity: reference.
	self assert: interval equals: (10 to: 15).
	self assert: (adapter displayedText copyFrom: interval first to: interval last) equals: 'orders'
]

{ #category : 'tests' }
FmxSQLRoutineSourcePositionAdapterTest >> testParsedFragmentNavigationSurvivesMSERoundTrip [

	| clause adapter reference interval |
	model := FmxSQLModel importFromMSEStream: (String streamContents: [ :stream | model exportToMSEStream: stream ]) readStream.
	routine := (model allWithType: FmxSQLStoredProcedure) anyOne.
	clause := (model allWithType: FmxSQLFromClause) anyOne.
	reference := self quotedTableReference.
	self assert: clause sourceText equals: 'FROM app."Accounts" AS a'.
	adapter := FmxSQLSourceTextAdapter new
		           initializeDisplayedText: clause sourceText andEntity: clause;
		           yourself.
	interval := adapter intervalForEntity: reference.
	self assert: interval equals: (10 to: 19).
	self assert: (adapter displayedText copyFrom: interval first to: interval last) equals: '"Accounts"'.
	self assert: reference sourceAnchor entity identicalTo: routine
]

{ #category : 'tests' }
FmxSQLRoutineSourcePositionAdapterTest >> testRoutineDisplayUsesBodyCoordinates [

	| adapter reference interval expectedStart |
	reference := self quotedTableReference.
	adapter := MiAbstractSourceTextAnchorAdapter adapterFor: routine.
	self assert: adapter class equals: FmxSQLSourceTextAdapter.
	adapter initializeDisplayedText: routine sourceText andEntity: routine.
	interval := adapter intervalForEntity: reference.
	expectedStart := routine source findString: '"Accounts"'.
	self assert: interval equals: (expectedStart to: expectedStart + 9).
	self assert: (adapter displayedText copyFrom: interval first to: interval last) equals: '"Accounts"'.
	self deny: adapter displayedText equals: routine sqlDefinition
]
