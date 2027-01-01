"
Catalog metadata copied to persistent routine properties, with source-body and source-anchor stability.
"
Class {
	#name : 'FmxSQLRoutineMetadataTest',
	#superclass : 'TestCase',
	#category : 'FamixNGSQL-Importer-Tests',
	#package : 'FamixNGSQL-Importer-Tests'
}

{ #category : 'helpers' }
FmxSQLRoutineMetadataTest >> assertMetadataFrom: metadataRoutine copiedTo: routine [

	self assert: routine sqlDefinition equals: metadataRoutine sqlDefinition.
	self assert: routine routineKind equals: metadataRoutine routineKind.
	self assert: routine returnsSet equals: metadataRoutine returnsSet.
	self assert: routine securityDefiner equals: metadataRoutine securityDefiner.
	self assert: routine volatility equals: metadataRoutine volatility.
	self assert: routine parallelSafety equals: metadataRoutine parallelSafety.
	self assert: routine configurationSettings asArray equals: metadataRoutine configurationSettings.
	self deny: routine configurationSettings identicalTo: metadataRoutine configurationSettings
]

{ #category : 'helpers' }
FmxSQLRoutineMetadataTest >> importRoutine: routine trigger: isTrigger [

	| model builder metadata namespace type language |
	model := FmxSQLModel new.
	metadata := PgDatabase new.
	namespace := SqlNamespace oid: 1 name: 'app' owner: metadata.
	type := SqlDatatype oid: 2 name: 'integer' owner: metadata.
	language := SqlLanguage oid: 3 name: 'sql' owner: metadata.
	routine
		oid: 4;
		owner: metadata;
		namespace: namespace;
		returnType: type;
		language: language;
		stub: false.
	metadata
		addObject: namespace;
		addObject: type;
		addObject: language;
		addObject: routine.
	builder := FmxSQLModelBuilder new.
	builder instVarNamed: 'metadata' put: metadata.
	builder instVarNamed: 'pgToFamixEntities' put: Dictionary new.
	builder
		createNamespacesIn: model;
		createTypesIn: model.
	isTrigger
		ifTrue: [ builder createTriggerStoredProceduresIn: model ]
		ifFalse: [ builder createStoredProceduresIn: model ].
	^ model entities detect: #isStoredProcedure
]

{ #category : 'helpers' }
FmxSQLRoutineMetadataTest >> routineMetadata: aRoutineClass [

	^ aRoutineClass new
		  name: 'example';
		  code: 'SELECT 42';
		  sqlDefinition:
			  'CREATE OR REPLACE FUNCTION app.example() RETURNS SETOF integer LANGUAGE sql STABLE PARALLEL RESTRICTED SECURITY DEFINER AS $$SELECT 42$$';
		  routineKind: 'f';
		  returnsSet: true;
		  securityDefiner: true;
		  volatility: 's';
		  parallelSafety: 'r';
		  configurationSettings: #( 'search_path=pg_catalog, public' 'application_name=x=y' );
		  yourself
]

{ #category : 'tests' }
FmxSQLRoutineMetadataTest >> testDynamicReferenceMetadataSurvivesMSERoundTrip [

	| model reference restored |
	model := FmxSQLModel new.
	reference := FmxSQLTableReference new
		             mooseModel: model;
		             yourself.
	self deny: reference isDynamic.
	self deny: reference isPotential.
	reference
		isDynamic: true;
		isPotential: true;
		analysisSource: 'dynamic-template'.
	restored := FmxSQLModel importFromMSEStream: (String streamContents: [ :stream | model exportToMSEStream: stream ]) readStream.
	reference := (restored allWithType: FmxSQLTableReference) anyOne.
	self assert: reference isDynamic.
	self assert: reference isPotential.
	self assert: reference analysisSource equals: 'dynamic-template'
]

{ #category : 'tests' }
FmxSQLRoutineMetadataTest >> testFunctionImporterPreservesDefinitionAndBody [

	| metadataRoutine routine |
	metadataRoutine := self routineMetadata: SqlFunction.
	routine := self importRoutine: metadataRoutine trigger: false.
	self assertMetadataFrom: metadataRoutine copiedTo: routine.
	self assert: routine source equals: metadataRoutine code.
	self assert: routine postgresOid equals: 4.
	self assert: routine languageName equals: 'sql'
]

{ #category : 'tests' }
FmxSQLRoutineMetadataTest >> testMetadataAndBodyAnchorsSurviveMSERoundTrip [

	| model metadataRoutine routine anchor restored |
	model := FmxSQLModel new.
	metadataRoutine := self routineMetadata: SqlFunction.
	routine := FmxSQLStoredProcedure new
		           name: 'example';
		           source: metadataRoutine code;
		           mooseModel: model;
		           yourself.
	FmxSQLModelBuilder new copyRoutineMetadataFrom: metadataRoutine into: routine.
	anchor := FmxSQLEntitySourceAnchor new
		          entity: routine;
		          start: 8;
		          end: 9;
		          mooseModel: model;
		          yourself.
	self assert: anchor sourceText equals: '42'.
	restored := FmxSQLModel importFromMSEStream: (String streamContents: [ :stream | model exportToMSEStream: stream ]) readStream.
	routine := (restored allWithType: FmxSQLStoredProcedure) anyOne.
	self assertMetadataFrom: metadataRoutine copiedTo: routine.
	self assert: routine source equals: 'SELECT 42'.
	self assert: (restored allWithType: FmxSQLEntitySourceAnchor) anyOne sourceText equals: '42'
]

{ #category : 'tests' }
FmxSQLRoutineMetadataTest >> testProcedureKindAndAggregateDefinitionArePreserved [

	| metadataRoutine routine |
	metadataRoutine := self routineMetadata: SqlFunction.
	metadataRoutine
		routineKind: 'p';
		returnsSet: false;
		sqlDefinition: 'CREATE OR REPLACE PROCEDURE app.example() LANGUAGE sql AS $$SELECT 42$$'.
	routine := self importRoutine: metadataRoutine trigger: false.
	self assertMetadataFrom: metadataRoutine copiedTo: routine.
	metadataRoutine := self routineMetadata: SqlAggregateFunction.
	metadataRoutine
		routineKind: 'a';
		sqlDefinition: nil;
		parallelSafety: nil;
		configurationSettings: #(  ).
	routine := self importRoutine: metadataRoutine trigger: false.
	self assert: routine routineKind equals: 'a'.
	self assert: routine sqlDefinition isNil.
	self assert: routine parallelSafety isNil.
	self assertEmpty: routine configurationSettings
]

{ #category : 'tests' }
FmxSQLRoutineMetadataTest >> testTriggerImporterPreservesDefinitionAndBody [

	| metadataRoutine routine |
	metadataRoutine := self routineMetadata: SqlTriggerFunction.
	metadataRoutine
		code: 'BEGIN RETURN NEW; END';
		sqlDefinition: 'CREATE OR REPLACE FUNCTION app.example() RETURNS trigger LANGUAGE plpgsql AS $$BEGIN RETURN NEW; END$$';
		returnsSet: false.
	routine := self importRoutine: metadataRoutine trigger: true.
	self assert: routine class equals: FmxSQLTriggerStoredProcedure.
	self assertMetadataFrom: metadataRoutine copiedTo: routine.
	self assert: routine source equals: 'BEGIN RETURN NEW; END'
]
