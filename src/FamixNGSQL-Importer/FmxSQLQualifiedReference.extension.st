Extension { #name : #FmxSQLQualifiedReference }

{ #category : #'*FamixNGSQL-Importer' }
FmxSQLQualifiedReference >> addReference: aFmxSQLReference [
	aFmxSQLReference qualifiedReference: self.
	^ self
]

{ #category : #'*FamixNGSQL-Importer' }
FmxSQLQualifiedReference >> computeSourceAnchor [
	| anchors owner anchor |
	self references ifEmpty: [ ^ self ].
	anchors := self references collect: #sourceAnchor.
	(anchors anySatisfy: #isNil) ifTrue: [ self error: 'A qualified reference member has no source anchor' ].
	owner := anchors anyOne entity.
	(anchors allSatisfy: [ :each | each entity == owner ])
		ifFalse: [ self error: 'A qualified reference cannot span different source entities' ].
	(anchors allSatisfy: #hasSourceText)
		ifFalse: [ self error: 'A qualified reference member has invalid source bounds' ].
	anchor := self sourceAnchor ifNil: [ FmxSQLEntitySourceAnchor new
		mooseModel: self references anyOne mooseModel;
		yourself ].
	anchor
		entity: owner;
		start: (anchors collect: #start) min;
		end: (anchors collect: #end) max.
	self sourceAnchor: anchor
]

{ #category : #'*FamixNGSQL-Importer' }
FmxSQLQualifiedReference >> isDynamic [
	^ self references anySatisfy: #isDynamic
]

{ #category : #'*FamixNGSQL-Importer' }
FmxSQLQualifiedReference >> isPotential [
	^ self references anySatisfy: #isPotential
]

{ #category : #'*FamixNGSQL-Importer' }
FmxSQLQualifiedReference >> sourceAnchorIsExact [
	| anchors owner source previous |
	(self isDynamic or: [ self references isEmpty ]) ifTrue: [ ^ false ].
	(self references allSatisfy: #sourceAnchorIsExact) ifFalse: [ ^ false ].
	anchors := (self references collect: #sourceAnchor) asArray.
	(anchors anySatisfy: #isNil) ifTrue: [ ^ false ].
	(anchors allSatisfy: #hasSourceText) ifFalse: [ ^ false ].
	owner := anchors first entity.
	(anchors allSatisfy: [ :anchor | anchor entity == owner ]) ifFalse: [ ^ false ].
	anchors sort: [ :left :right | left start < right start ].
	source := owner source.
	previous := anchors first.
	anchors allButFirst do: [ :anchor |
		(previous end >= anchor start or: [
			(source copyFrom: previous end + 1 to: anchor start - 1) trimBoth ~= '.' ]) ifTrue: [ ^ false ].
		previous := anchor ].
	^ true
]
