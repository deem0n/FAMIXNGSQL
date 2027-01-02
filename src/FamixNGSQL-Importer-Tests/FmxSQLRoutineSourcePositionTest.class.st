"
Exact body-relative source positions for parsed SQL routines. These fixtures deliberately include repeated qualified identifiers and non-ASCII prefix text.
"
Class {
	#name : 'FmxSQLRoutineSourcePositionTest',
	#superclass : 'TestCase',
	#instVars : [
		'model',
		'routine'
	],
	#category : 'FamixNGSQL-Importer-Tests',
	#package : 'FamixNGSQL-Importer-Tests'
}

{ #category : 'helpers' }
FmxSQLRoutineSourcePositionTest >> assertBodyAnchor: anAnchor text: expectedText start: expectedStart [

	self assert: anAnchor entity identicalTo: routine.
	self assert: anAnchor hasSourceText.
	self assert: anAnchor knowsStart.
	self assert: anAnchor knowsEnd.
	self assert: anAnchor start equals: expectedStart.
	self assert: anAnchor end equals: expectedStart + expectedText size - 1.
	self assert: anAnchor sourceText equals: expectedText.
	self assert: (routine source copyFrom: anAnchor start to: anAnchor end) equals: expectedText
]

{ #category : 'helpers' }
FmxSQLRoutineSourcePositionTest >> callsInSourceOrder [

	^ (model allWithType: FmxSQLStoredProcedureCall) entities sorted: [ :left :right |
		  left sourceAnchor start < right sourceAnchor start ]
]

{ #category : 'helpers' }
FmxSQLRoutineSourcePositionTest >> quotedTableReferencesInSourceOrder [

	^ ((model allWithType: FmxSQLTableReference) entities select: [ :reference | reference sourceAnchor sourceText = '"Accounts"' ])
		  sorted: [ :left :right | left sourceAnchor start < right sourceAnchor start ]
]

{ #category : 'running' }
FmxSQLRoutineSourcePositionTest >> setUp [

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
	FmxSQLStoredProcedure new
		name: 'helper';
		parentNamespace: namespace;
		mooseModel: model.
	body := '-- Привет λ
SELECT app.helper(a.id), app.helper(b.id) FROM app."Accounts" AS a JOIN app."Accounts" AS b ON a.id = b.id'.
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
FmxSQLRoutineSourcePositionTest >> testBodyPositionsSurviveMSERoundTripWithCompleteDefinition [

	| definition |
	definition := routine sqlDefinition.
	model := FmxSQLModel importFromMSEStream: (String streamContents: [ :stream | model exportToMSEStream: stream ]) readStream.
	routine := (model allWithType: FmxSQLStoredProcedure) detect: [ :each | each name = 'example' ].
	self assert: routine sqlDefinition equals: definition.
	self assert: (routine source beginsWith: '-- Привет λ').
	self deny: routine source equals: routine sqlDefinition.
	self testQuotedRepeatedTablePositionsCountCharacters.
	self testQualifiedRepeatedCallsHaveSeparateBodyIntervals
]

{ #category : 'tests' }
FmxSQLRoutineSourcePositionTest >> testQualifiedRepeatedCallsHaveSeparateBodyIntervals [

	| calls |
	calls := self callsInSourceOrder.
	self assert: calls size equals: 2.
	self assertBodyAnchor: calls first sourceAnchor text: 'app.helper(a.id)' start: 20.
	self assertBodyAnchor: calls second sourceAnchor text: 'app.helper(b.id) ' start: 38.
	self assert: calls first candidates anyOne identicalTo: calls second candidates anyOne
]

{ #category : 'tests' }
FmxSQLRoutineSourcePositionTest >> testQuotedRepeatedTablePositionsCountCharacters [

	| references |
	references := self quotedTableReferencesInSourceOrder.
	self assert: references size equals: 2.
	self assertBodyAnchor: references first sourceAnchor text: '"Accounts"' start: 64.
	self assertBodyAnchor: references second sourceAnchor text: '"Accounts"' start: 89.
	self assert: references first table identicalTo: references second table
]
