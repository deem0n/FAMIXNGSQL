"
Decodes JavaScript literal text without executing it and maps every resulting character to its original source range.
"
Class {
	#name : 'FmxSQLJavaScriptStringDecoder',
	#superclass : 'Object',
	#category : 'FamixNGSQL-Importer-PLV8',
	#package : 'FamixNGSQL-Importer',
	#tag : 'PLV8'
}

{ #category : 'decoding' }
FmxSQLJavaScriptStringDecoder >> combineSurrogatesIn: aValue [

	| output origins index first second origin lastOrigin |
	output := WriteStream on: String new.
	origins := OrderedCollection new.
	index := 1.
	[ index <= aValue text size ] whileTrue: [
			first := (aValue text at: index) codePoint.
			origin := aValue origins at: index.
			(first between: 16rD800 and: 16rDBFF)
				ifTrue: [
						index = aValue text size ifTrue: [ self error: 'Unpaired JavaScript surrogate' ].
						second := (aValue text at: index + 1) codePoint.
						(second between: 16rDC00 and: 16rDFFF) ifFalse: [ self error: 'Unpaired JavaScript surrogate' ].
						lastOrigin := aValue origins at: index + 1.
						output nextPut: (Character value: 16r10000 + (first - 16rD800 * 1024) + second - 16rDC00).
						origins add: {
								origin first.
								origin second.
								lastOrigin third.
								false }.
						index := index + 2 ]
				ifFalse: [
						output nextPut: (aValue text at: index).
						origins add: origin.
						index := index + 1 ] ].
	^ FmxSQLDynamicSQLValue text: output contents origins: origins unresolved: #(  )
]

{ #category : 'decoding' }
FmxSQLJavaScriptStringDecoder >> decode: raw startingAt: firstPosition sourceNode: aRange [

	| output origins index start character code count escaped continuation |
	output := WriteStream on: String new.
	origins := OrderedCollection new.
	index := 1.
	[ index <= raw size ] whileTrue: [
			start := index.
			character := raw at: index.
			index := index + 1.
			continuation := false. escaped := character = $\.
			escaped ifTrue: [
					index > raw size ifTrue: [ self error: 'Incomplete JavaScript escape' ].
					character := raw at: index.
					index := index + 1.
					(#( $x $u ) includes: character)
						ifTrue: [
								count := character = $x
									         ifTrue: [ 2 ]
									         ifFalse: [ 4 ].
								(character = $u and: [ index <= raw size and: [ (raw at: index) = ${ ] ])
									ifTrue: [
											index := index + 1.
											count := (raw indexOf: $} startingAt: index) - index.
											count <= 0 ifTrue: [ self error: 'Invalid Unicode escape' ].
											code := self hexadecimal: (raw copyFrom: index to: index + count - 1).
											index := index + count + 1 ]
									ifFalse: [
											code := self hexadecimal: (raw copyFrom: index to: index + count - 1).
											index := index + count ].
								character := Character value: code ]
						ifFalse: [
								continuation := character = Character cr or: [ character = Character lf ]. character := self escapedCharacter: character.
								(character = Character cr and: [ index <= raw size and: [ (raw at: index) = Character lf ] ]) ifTrue: [
									index := index + 1 ] ] ].
			(continuation and: [ character = Character cr or: [ character = Character lf ] ]) ifFalse: [
					output nextPut: character.
					origins add: {
							aRange.
							(firstPosition + start - 1).
							(firstPosition + index - 2).
							escaped not } ] ].
	^ self combineSurrogatesIn: (FmxSQLDynamicSQLValue text: output contents origins: origins unresolved: #(  ))
]

{ #category : 'decoding' }
FmxSQLJavaScriptStringDecoder >> escapedCharacter: character [

	character = $n ifTrue: [ ^ Character lf ].
	character = $r ifTrue: [ ^ Character cr ].
	character = $t ifTrue: [ ^ Character tab ].
	character = $b ifTrue: [ ^ Character value: 8 ].
	character = $f ifTrue: [ ^ Character value: 12 ].
	character = $v ifTrue: [ ^ Character value: 11 ].
	character = $0 ifTrue: [ ^ Character value: 0 ].
	character isDigit ifTrue: [ self error: 'Legacy octal JavaScript escapes are not inferred' ].
	^ character
]

{ #category : 'decoding' }
FmxSQLJavaScriptStringDecoder >> hexadecimal: digits [

	^ digits inject: 0 into: [ :value :digit |
			  | n |
			  n := digit digitValue.
			  (n < 0 or: [ n > 15 ]) ifTrue: [ self error: 'Invalid hexadecimal escape' ].
			  value * 16 + n ]
]
