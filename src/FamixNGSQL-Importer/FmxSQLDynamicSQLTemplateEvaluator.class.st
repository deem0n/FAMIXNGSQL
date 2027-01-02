"
I evaluate only literal SQL string construction for dependency analysis. I never execute SQL or user routines. Unknown expressions become explicit template placeholders instead of invented values.
"
Class {
	#name : 'FmxSQLDynamicSQLTemplateEvaluator',
	#superclass : 'PSQLASTReflectiveASTVisitor',
	#instVars : [
		'bindings'
	],
	#category : 'FamixNGSQL-Importer-DynamicSQL',
	#package : 'FamixNGSQL-Importer',
	#tag : 'DynamicSQL'
}

{ #category : 'functions' }
FmxSQLDynamicSQLTemplateEvaluator >> argumentCombinations: argumentNodes [
	| combinations |
	combinations := OrderedCollection with: #().
	argumentNodes do: [ :argument |
		| expanded values |
		expanded := OrderedCollection new.
		values := argument acceptVisitor: self.
		combinations do: [ :combination |
			expanded addAll: (values collect: [ :value | combination copyWith: value ]) ].
		combinations := expanded ].
	^ combinations
]

{ #category : 'evaluating' }
FmxSQLDynamicSQLTemplateEvaluator >> concatenate: leftValues with: rightValues [
	| result |
	result := Set new.
	leftValues do: [ :left | result addAll: (rightValues collect: [ :right | left, right ]) ].
	^ result
]

{ #category : 'functions' }
FmxSQLDynamicSQLTemplateEvaluator >> evaluateFunction: aNode arguments: argumentNodes [
	| name values |
	name := self functionNameOf: aNode.
	name = 'format' ifTrue: [ ^ self formatNode: aNode arguments: argumentNodes ].
	(#('quote_ident' 'quote_literal') includes: name) ifFalse: [ ^ self unknownFor: aNode ].
	argumentNodes size = 1 ifFalse: [ ^ self unknownFor: aNode ].
	values := argumentNodes first acceptVisitor: self.
	^ values collect: [ :value | value quotedWith: (name = 'quote_ident' ifTrue: [ $" ] ifFalse: [ $' ]) ] as: Set
]

{ #category : 'functions' }
FmxSQLDynamicSQLTemplateEvaluator >> format: formatValue arguments: arguments node: aNode [
	"Support %s, %I, %L, positional references and %%; unsupported widths stay unknown."
	| text result index nextArgument |
	text := formatValue text.
	result := FmxSQLDynamicSQLValue text: '' sourceNode: aNode.
	index := 1.
	nextArgument := 1.
	[ index <= text size ] whileTrue: [
		(text at: index) = $%
			ifFalse: [
				| last |
				last := (text indexOf: $% startingAt: index ifAbsent: [ text size + 1 ]) - 1.
				result := result, (formatValue copyFrom: index to: last).
				index := last + 1 ]
			ifTrue: [
				| start position digits conversion argument |
				start := index.
				index := index + 1.
				index > text size ifTrue: [ ^ FmxSQLDynamicSQLValue unknownFor: aNode ].
				(text at: index) = $%
					ifTrue: [ result := result, (formatValue copyFrom: start to: start). index := index + 1 ]
					ifFalse: [
						digits := index.
						[ index <= text size and: [ (text at: index) isDigit ] ] whileTrue: [ index := index + 1 ].
						position := nextArgument.
						index > digits ifTrue: [
							(index <= text size and: [ (text at: index) = $$ ]) ifFalse: [ ^ FmxSQLDynamicSQLValue unknownFor: aNode ].
							position := (text copyFrom: digits to: index - 1) asInteger.
							index := index + 1 ].
						(index <= text size and: [ position between: 1 and: arguments size ]) ifFalse: [ ^ FmxSQLDynamicSQLValue unknownFor: aNode ].
						conversion := text at: index.
						('sIL' includes: conversion) ifFalse: [ ^ FmxSQLDynamicSQLValue unknownFor: aNode ].
						argument := arguments at: position.
						conversion = $I ifTrue: [ argument := argument quotedWith: $" ].
						conversion = $L ifTrue: [ argument := argument quotedWith: $' ].
						result := result, argument.
						nextArgument := position + 1.
						index := index + 1 ] ] ].
	^ result
]

{ #category : 'functions' }
FmxSQLDynamicSQLTemplateEvaluator >> formatNode: aNode arguments: argumentNodes [
	| result combinations |
	argumentNodes ifEmpty: [ ^ self unknownFor: aNode ].
	result := Set new.
	combinations := self argumentCombinations: argumentNodes allButFirst.
	(argumentNodes first acceptVisitor: self) do: [ :formatValue |
		formatValue isResolved
			ifTrue: [ result addAll: (combinations collect: [ :arguments | self format: formatValue arguments: arguments node: aNode ]) ]
			ifFalse: [ result add: (FmxSQLDynamicSQLValue unknownFor: aNode) ] ].
	^ result
]

{ #category : 'functions' }
FmxSQLDynamicSQLTemplateEvaluator >> functionNameOf: aNode [
	| identifier |
	identifier := aNode functionIdentifier.
	identifier isIdentifier ifTrue: [ ^ self normalizedIdentifier: identifier ].
	identifier isAttributeAccess ifTrue: [
		(identifier accessed isIdentifier and: [ (self normalizedIdentifier: identifier accessed) = 'pg_catalog' ])
			ifTrue: [ ^ self normalizedIdentifier: identifier attributeIdentifier ] ].
	^ nil
]

{ #category : 'functions' }
FmxSQLDynamicSQLTemplateEvaluator >> normalizedIdentifier: aNode [
	| identifier source |
	identifier := aNode identifier.
	(identifier size >= 2 and: [ identifier first = $" and: [ identifier last = $" ] ])
		ifTrue: [ ^ (identifier copyFrom: 2 to: identifier size - 1) copyReplaceAll: '""' with: '"' ].
	source := aNode sourceCode.
	(source isNotNil and: [ aNode startPosition isNotNil and: [ (source at: aNode startPosition) = $" ] ])
		ifTrue: [ ^ identifier ].
	^ identifier asLowercase
]

{ #category : 'evaluating' }
FmxSQLDynamicSQLTemplateEvaluator >> templatesFor: anASTNode bindings: aDictionary [
	bindings := aDictionary.
	^ anASTNode acceptVisitor: self
]

{ #category : 'evaluating' }
FmxSQLDynamicSQLTemplateEvaluator >> unknownFor: aNode [
	^ Set with: (FmxSQLDynamicSQLValue unknownFor: aNode)
]

{ #category : 'literals' }
FmxSQLDynamicSQLTemplateEvaluator >> valueForLiteral: aNode [
	| content source raw prefix interior decoded mapped index value |
	content := aNode content.
	value := FmxSQLDynamicSQLValue text: content sourceNode: aNode.
	source := aNode sourceCode.
	(source isNil or: [ aNode startPosition isNil or: [ aNode endPosition isNil ] ]) ifTrue: [ ^ value ].
	raw := source copyFrom: aNode startPosition to: aNode endPosition.
	raw first = $$
		ifTrue: [ prefix := raw indexOf: $$ startingAt: 2. prefix = 0 ifTrue: [ ^ value ]. interior := raw copyFrom: prefix + 1 to: raw size - prefix ]
		ifFalse: [ prefix := raw indexOf: $'. prefix = 0 ifTrue: [ ^ value ]. interior := raw copyFrom: prefix + 1 to: raw size - 1 ].
	decoded := WriteStream on: String new.
	mapped := OrderedCollection new.
	index := 1.
	[ index <= interior size ] whileTrue: [
		| position character escapedQuote |
		position := aNode startPosition + prefix + index - 1.
		character := interior at: index.
		escapedQuote := raw first ~= $$ and: [ character = $' and: [ index < interior size and: [ (interior at: index + 1) = $' ] ] ].
		decoded nextPut: character.
		mapped add: { aNode. position. position + (escapedQuote ifTrue: [ 1 ] ifFalse: [ 0 ]). escapedQuote not }.
		index := index + (escapedQuote ifTrue: [ 2 ] ifFalse: [ 1 ]) ].
	decoded contents = content ifTrue: [ value origins: mapped ].
	^ value
]

{ #category : 'evaluating' }
FmxSQLDynamicSQLTemplateEvaluator >> valuesFor: anASTNode bindings: aDictionary [
	"Known representative SQL strings; identifiers use canonical double quoting."
	^ (self templatesFor: anASTNode bindings: aDictionary) select: #isResolved thenCollect: #text
]

{ #category : 'visiting' }
FmxSQLDynamicSQLTemplateEvaluator >> visitPSQLASTAggregateFunctionCall: aNode [
	(aNode isDistinct or: [ aNode isAll or: [ aNode hasOrderByClause ] ]) ifTrue: [ ^ self unknownFor: aNode ].
	^ self evaluateFunction: aNode arguments: aNode expressions
]

{ #category : 'visiting' }
FmxSQLDynamicSQLTemplateEvaluator >> visitPSQLASTAttributeAccess: aNode [
	aNode attributeIdentifier ifNil: [ ^ aNode accessed acceptVisitor: self ].
	^ self unknownFor: aNode
]

{ #category : 'visiting' }
FmxSQLDynamicSQLTemplateEvaluator >> visitPSQLASTBinaryOperator: aNode [
	aNode operator = '::' ifTrue: [
		(aNode right isIdentifier and: [ #('text' 'varchar' 'character varying' 'name') includes: aNode right identifier asLowercase ])
			ifTrue: [ ^ aNode left acceptVisitor: self ].
		^ self unknownFor: aNode ].
	aNode operator = '||' ifFalse: [ ^ self unknownFor: aNode ].
	^ self concatenate: (aNode left acceptVisitor: self) with: (aNode right acceptVisitor: self)
]

{ #category : 'visiting' }
FmxSQLDynamicSQLTemplateEvaluator >> visitPSQLASTCastExpression: aNode [
	(#('text' 'varchar' 'character varying' 'name') includes: aNode typeToCastToIdentifier identifier asLowercase)
		ifFalse: [ ^ self unknownFor: aNode ].
	^ aNode expressionToCast acceptVisitor: self
]

{ #category : 'visiting' }
FmxSQLDynamicSQLTemplateEvaluator >> visitPSQLASTFunctionCall: aNode [
	aNode argumentsDictionary ifNotNil: [ :dictionary | dictionary ifNotEmpty: [ ^ self unknownFor: aNode ] ].
	^ self evaluateFunction: aNode arguments: aNode argumentsList
]

{ #category : 'visiting' }
FmxSQLDynamicSQLTemplateEvaluator >> visitPSQLASTIdentifier: aNode [
	| values |
	values := bindings at: (self normalizedIdentifier: aNode) ifAbsent: [ ^ self unknownFor: aNode ].
	values ifEmpty: [ ^ self unknownFor: aNode ].
	^ values collect: [ :value |
		value ifNil: [ FmxSQLDynamicSQLValue unknownFor: aNode ] ifNotNil: [
			value isString
				ifTrue: [ FmxSQLDynamicSQLValue text: value sourceNode: aNode ]
				ifFalse: [ value ] ] ] as: Set
]

{ #category : 'visiting' }
FmxSQLDynamicSQLTemplateEvaluator >> visitPSQLASTNode: aNode [
	^ self unknownFor: aNode
]

{ #category : 'visiting' }
FmxSQLDynamicSQLTemplateEvaluator >> visitPSQLASTNumericConstant: aNode [
	^ Set with: (FmxSQLDynamicSQLValue text: aNode content asString sourceNode: aNode)
]

{ #category : 'visiting' }
FmxSQLDynamicSQLTemplateEvaluator >> visitPSQLASTParenthesedExpression: aNode [
	^ aNode expression acceptVisitor: self
]

{ #category : 'visiting' }
FmxSQLDynamicSQLTemplateEvaluator >> visitPSQLASTStringConstant: aNode [
	^ Set with: (self valueForLiteral: aNode)
]
