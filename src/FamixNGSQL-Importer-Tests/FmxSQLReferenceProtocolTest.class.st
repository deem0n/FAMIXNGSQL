"
Legacy singular SQL reference navigation agrees with current Famix candidate relations and never chooses an arbitrary routine overload.
"
Class {
	#name : 'FmxSQLReferenceProtocolTest',
	#superclass : 'TestCase',
	#category : 'FamixNGSQL-Importer-Tests',
	#package : 'FamixNGSQL-Importer-Tests'
}

{ #category : 'tests' }
FmxSQLReferenceProtocolTest >> testAccessFactoriesExposeTheirActualTarget [

	| model sender |
	model := FmxSQLModel new.
	sender := FmxSQLStoredProcedure new
		          name: 'caller';
		          mooseModel: model;
		          yourself.
	{
		(FmxSQLAlias -> FmxSQLAliasAccess).
		(FmxSQLCursorParameter -> FmxSQLCursorParameterAccess).
		(FmxSQLParameter -> FmxSQLParameterAccess) } do: [ :classes |
			| target reference |
			target := classes key new
				          name: 'value';
				          mooseModel: model;
				          yourself.
			reference := target createReferenceEntityFrom: sender.
			self assert: reference class equals: classes value.
			self assert: reference reference identicalTo: target.
			self assert: reference accessor identicalTo: sender.
			self assert: reference allTargets asArray equals: { target }.
			self assert: (target incomingAccesses includes: reference).
			self assert: (sender accesses includes: reference) ]
]

{ #category : 'tests' }
FmxSQLReferenceProtocolTest >> testAmbiguousCallPreservesEveryCandidateWithoutChoosingOne [

	| first second call |
	first := FmxSQLStoredProcedure new
		         name: 'overloaded';
		         postgresOid: 101;
		         yourself.
	second := FmxSQLStoredProcedure new
		          name: 'overloaded';
		          postgresOid: 102;
		          yourself.
	call := FmxSQLStoredProcedureCall new
		        candidates: {
				        first.
				        second };
		        yourself.
	self assert: call reference isNil.
	self assert: call candidates asSet equals: {
			first.
			second } asSet.
	self assert: call allTargets asSet equals: {
			first.
			second } asSet.
	self assert: (first incomingInvocations includes: call).
	self assert: (second incomingInvocations includes: call)
]

{ #category : 'tests' }
FmxSQLReferenceProtocolTest >> testAmbiguousCallRemainsAmbiguousAfterMSERoundTrip [

	| model sender first second call restored |
	model := FmxSQLModel new.
	sender := FmxSQLStoredProcedure new
		          name: 'caller';
		          mooseModel: model;
		          yourself.
	first := FmxSQLStoredProcedure new
		         name: 'overloaded';
		         postgresOid: 101;
		         mooseModel: model;
		         yourself.
	second := FmxSQLStoredProcedure new
		          name: 'overloaded';
		          postgresOid: 102;
		          mooseModel: model;
		          yourself.
	call := FmxSQLStoredProcedureCall new
		        sender: sender;
		        candidates: {
				        first.
				        second };
		        mooseModel: model;
		        yourself.
	restored := FmxSQLModel importFromMSEStream: (String streamContents: [ :stream | model exportToMSEStream: stream ]) readStream.
	call := (restored allWithType: FmxSQLStoredProcedureCall) anyOne.
	self assert: call reference isNil.
	self assert: (call candidates collect: #postgresOid) asSet equals: #( 101 102 ) asSet.
	self assert: call allTargets size equals: 2.
	call candidates do: [ :target | self assert: (target incomingInvocations includes: call) ]
]

{ #category : 'tests' }
FmxSQLReferenceProtocolTest >> testCallFactoryExposesUniqueCandidate [

	| model sender target call |
	model := FmxSQLModel new.
	sender := FmxSQLStoredProcedure new
		          name: 'caller';
		          mooseModel: model;
		          yourself.
	target := FmxSQLStoredProcedure new
		          name: 'callee';
		          mooseModel: model;
		          yourself.
	call := target createReferenceEntityFrom: sender.
	self assert: call reference identicalTo: target.
	self assert: call candidates asArray equals: { target }.
	self assert: call allTargets asArray equals: { target }.
	self assert: (target incomingInvocations includes: call)
]

{ #category : 'tests' }
FmxSQLReferenceProtocolTest >> testUnresolvedCallHasNoSingularReference [

	| call |
	call := FmxSQLStoredProcedureCall new.
	self assert: call reference isNil.
	self assertEmpty: call candidates.
	self assertEmpty: call allTargets
]
