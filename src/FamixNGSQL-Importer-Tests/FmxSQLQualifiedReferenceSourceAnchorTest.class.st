"
Qualified references retain valid original-source spans even when dynamic SQL combines literals in a different source order.
"
Class {
	#name : 'FmxSQLQualifiedReferenceSourceAnchorTest',
	#superclass : 'FmxSQLRoutineDependencyTest',
	#category : 'FamixNGSQL-Importer-Tests-DynamicSQL',
	#package : 'FamixNGSQL-Importer-Tests',
	#tag : 'DynamicSQL'
}

{ #category : 'tests' }
FmxSQLQualifiedReferenceSourceAnchorTest >> testDifferentSourceOwnersAreRejected [
	| group child otherRoutine |
	self visitBody: 'BEGIN PERFORM id FROM app.orders; END;'.
	group := (model allWithType: FmxSQLQualifiedReference) detect: [ :each | each references size > 1 ].
	child := group references anyOne.
	otherRoutine := FmxSQLStoredProcedure new name: 'other'; source: routine source; mooseModel: model; yourself.
	child sourceAnchor entity: otherRoutine.
	self should: [ group computeSourceAnchor ] raise: Error whoseDescriptionIncludes: 'different source entities' description: 'Cannot combine offsets belonging to different source texts'.
	self deny: group sourceAnchorIsExact
]

{ #category : 'tests' }
FmxSQLQualifiedReferenceSourceAnchorTest >> testDiscontiguousStaticMembersHaveCoarseSpan [
	| group child |
	self visitBody: 'BEGIN PERFORM id FROM app.orders; END;'.
	group := (model allWithType: FmxSQLQualifiedReference) detect: [ :each | each references size > 1 ].
	child := group references anyOne.
	child sourceAnchor start: 1; end: 5.
	group computeSourceAnchor.
	self deny: group isDynamic.
	self deny: group sourceAnchorIsExact.
	self assert: group sourceAnchor start equals: 1.
	self denyEmpty: group sourceAnchor sourceText
]

{ #category : 'tests' }
FmxSQLQualifiedReferenceSourceAnchorTest >> testDynamicAssignedIdentifierProducesContainingAnchor [
	| groups |
	self visitBody: 'DECLARE table_name text := ''orders''; BEGIN EXECUTE format(''SELECT id FROM app.%I'', table_name); END;'.
	FmxSQLModelBuilder new createSourceAnchorsOfQualifiedNamesFor: model.
	self assertAllAnchorsWithinBody.
	groups := (model allWithType: FmxSQLQualifiedReference) select: #isDynamic.
	self denyEmpty: groups.
	groups do: [ :group |
		self deny: group sourceAnchorIsExact.
		self assert: group sourceAnchor start equals: (group references collect: [ :reference | reference sourceAnchor start ]) min.
		self assert: group sourceAnchor end equals: (group references collect: [ :reference | reference sourceAnchor end ]) max ]
]

{ #category : 'tests' }
FmxSQLQualifiedReferenceSourceAnchorTest >> testGroupPotentialFlagFollowsChildren [
	| group child |
	self visitBody: 'BEGIN PERFORM id FROM app.orders; END;'.
	group := (model allWithType: FmxSQLQualifiedReference) anyOne.
	child := group references anyOne.
	child isPotential: true.
	self assert: group isPotential.
	child isDynamic: true.
	self assert: group isDynamic.
	self deny: group sourceAnchorIsExact
]

{ #category : 'tests' }
FmxSQLQualifiedReferenceSourceAnchorTest >> testInvalidMemberBoundsAreRejected [
	| group child |
	self visitBody: 'BEGIN PERFORM id FROM app.orders; END;'.
	group := (model allWithType: FmxSQLQualifiedReference) anyOne.
	child := group references anyOne.
	child sourceAnchor start: 0.
	self should: [ group computeSourceAnchor ] raise: Error whoseDescriptionIncludes: 'invalid source bounds' description: 'A group must not hide invalid member offsets'.
	self deny: group sourceAnchorIsExact
]

{ #category : 'tests' }
FmxSQLQualifiedReferenceSourceAnchorTest >> testRecomputationRepairsExistingAnchorWithoutLeavingOrphan [
	| group anchor count |
	self visitBody: 'DECLARE table_name text := ''orders''; BEGIN EXECUTE format(''SELECT id FROM app.%I'', table_name); END;'.
	group := (model allWithType: FmxSQLQualifiedReference) detect: #isDynamic.
	anchor := FmxSQLEntitySourceAnchor new entity: routine; start: routine source size; end: 1; mooseModel: model; yourself.
	group sourceAnchor: anchor.
	count := (model allWithType: FmxSQLEntitySourceAnchor) size.
	group computeSourceAnchor.
	self assert: group sourceAnchor identicalTo: anchor.
	self assert: (model allWithType: FmxSQLEntitySourceAnchor) size equals: count.
	self denyEmpty: anchor sourceText.
	self assertAllAnchorsWithinBody
]

{ #category : 'tests' }
FmxSQLQualifiedReferenceSourceAnchorTest >> testStaticQualifiedReferencePreservesExactSpan [
	| groups |
	self visitBody: 'BEGIN PERFORM id FROM app.orders; END;'.
	FmxSQLModelBuilder new createSourceAnchorsOfQualifiedNamesFor: model.
	groups := (model allWithType: FmxSQLQualifiedReference) select: [ :group | group sourceAnchor sourceText = 'app.orders' ].
	self denyEmpty: groups.
	groups do: [ :group | self assert: group sourceAnchorIsExact. self deny: group isDynamic ].
	self assertAllAnchorsWithinBody
]
