"
I represent one statically inferred SQL string. Each generated character retains its contributing source node and original range; unresolved runtime values remain explicit placeholders.
"
Class {
	#name : 'FmxSQLDynamicSQLValue',
	#superclass : 'Object',
	#instVars : [
		'text',
		'unresolvedPlaceholders',
		'origins',
		'fallbackOrigin'
	],
	#category : 'FamixNGSQL-Importer-DynamicSQL',
	#package : 'FamixNGSQL-Importer',
	#tag : 'DynamicSQL'
}

{ #category : 'instance creation' }
FmxSQLDynamicSQLValue class >> text: aString origins: aCollection unresolved: placeholders [
	^ self new
		text: aString;
		origins: aCollection;
		unresolvedPlaceholders: placeholders;
		yourself
]

{ #category : 'instance creation' }
FmxSQLDynamicSQLValue class >> text: aString sourceNode: aNode [
	| origin |
	origin := { aNode. aNode startPosition. aNode endPosition. false }.
	^ (self text: aString origins: (Array new: aString size withAll: origin) unresolved: Set new)
		fallbackOrigin: origin;
		yourself
]

{ #category : 'instance creation' }
FmxSQLDynamicSQLValue class >> unknownFor: aNode [
	| placeholder value |
	placeholder := String streamContents: [ :stream |
		stream nextPutAll: '__fmx_dynamic_unknown_'; print: (aNode startPosition ifNil: [ 0 ]); nextPutAll: '__' ].
	value := self text: placeholder sourceNode: aNode.
	value unresolvedPlaceholders add: placeholder.
	^ value
]

{ #category : 'accessing' }
FmxSQLDynamicSQLValue >> , anotherValue [
	^ (self class text: text, anotherValue text
		origins: origins, anotherValue origins
		unresolved: (unresolvedPlaceholders union: anotherValue unresolvedPlaceholders))
		fallbackOrigin: (self fallbackOrigin ifNil: [ anotherValue fallbackOrigin ]);
		yourself
]

{ #category : 'comparing' }
FmxSQLDynamicSQLValue >> = other [
	self class = other class ifFalse: [ ^ false ].
	^ text = other text and: [ origins = other origins and: [ unresolvedPlaceholders = other unresolvedPlaceholders ] ]
]

{ #category : 'accessing' }
FmxSQLDynamicSQLValue >> copyFrom: firstIndex to: lastIndex [
	^ self class text: (text copyFrom: firstIndex to: lastIndex)
		origins: (origins copyFrom: firstIndex to: lastIndex)
		unresolved: unresolvedPlaceholders
]

{ #category : 'accessing' }
FmxSQLDynamicSQLValue >> fallbackOrigin [
	^ fallbackOrigin ifNil: [ origins ifNotEmpty: [ origins first ] ]
]

{ #category : 'accessing' }
FmxSQLDynamicSQLValue >> fallbackOrigin: anOrigin [
	fallbackOrigin := anOrigin
]

{ #category : 'comparing' }
FmxSQLDynamicSQLValue >> hash [
	^ text hash bitXor: (origins hash bitXor: unresolvedPlaceholders hash)
]

{ #category : 'accessing' }
FmxSQLDynamicSQLValue >> isResolved [
	^ unresolvedPlaceholders isEmpty
]

{ #category : 'accessing' }
FmxSQLDynamicSQLValue >> origins [
	^ origins
]

{ #category : 'accessing' }
FmxSQLDynamicSQLValue >> origins: aCollection [
	origins := aCollection asArray
]

{ #category : 'accessing' }
FmxSQLDynamicSQLValue >> quotedWith: quoteCharacter [
	"Canonical SQL quoting; new delimiters point to the contributing literal."
	| output mapped fallback escapeBackslashes |
	output := WriteStream on: String new.
	mapped := OrderedCollection new.
	fallback := self fallbackOrigin.
	escapeBackslashes := quoteCharacter = $' and: [ text includes: $\ ].
	escapeBackslashes ifTrue: [
		output nextPut: $E.
		mapped add: { fallback first. fallback second. fallback third. false } ].
	output nextPut: quoteCharacter.
	mapped add: { fallback first. fallback second. fallback third. false }.
	text withIndexDo: [ :character :index |
		| origin |
		origin := origins at: index.
		output nextPut: character.
		mapped add: origin.
		(character = quoteCharacter or: [ escapeBackslashes and: [ character = $\ ] ]) ifTrue: [
			output nextPut: character.
			mapped add: { origin first. origin second. origin third. false } ] ].
	output nextPut: quoteCharacter.
	mapped add: { fallback first. fallback second. fallback third. false }.
	^ self class text: output contents origins: mapped unresolved: unresolvedPlaceholders
]

{ #category : 'source mapping' }
FmxSQLDynamicSQLValue >> sourceMappingForStart: firstIndex end: lastIndex [
	| selected firstOrigin sameNode exact start stop |
	(firstIndex < 1 or: [ lastIndex > origins size or: [ firstIndex > lastIndex ] ]) ifTrue: [ ^ nil ].
	selected := origins copyFrom: firstIndex to: lastIndex.
	firstOrigin := selected first.
	sameNode := selected allSatisfy: [ :origin | origin first == firstOrigin first ].
	start := sameNode ifTrue: [ (selected collect: #second) min ] ifFalse: [ firstOrigin first startPosition ].
	stop := sameNode ifTrue: [ (selected collect: #third) max ] ifFalse: [ firstOrigin first endPosition ].
	exact := sameNode and: [ selected allSatisfy: [ :origin | origin fourth ] ].
	exact := exact and: [ stop - start = (lastIndex - firstIndex) ].
	^ Dictionary new
		at: #node put: firstOrigin first;
		at: #start put: start;
		at: #end put: stop;
		at: #isExact put: exact;
		yourself
]

{ #category : 'accessing' }
FmxSQLDynamicSQLValue >> sourceNodeForStart: firstIndex end: lastIndex [
	^ (self sourceMappingForStart: firstIndex end: lastIndex) ifNotNil: [ :mapping | mapping at: #node ]
]

{ #category : 'accessing' }
FmxSQLDynamicSQLValue >> text [
	^ text
]

{ #category : 'accessing' }
FmxSQLDynamicSQLValue >> text: aString [
	text := aString
]

{ #category : 'accessing' }
FmxSQLDynamicSQLValue >> unresolvedPlaceholders [
	^ unresolvedPlaceholders
]

{ #category : 'accessing' }
FmxSQLDynamicSQLValue >> unresolvedPlaceholders: aCollection [
	unresolvedPlaceholders := aCollection asSet
]
