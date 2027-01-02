"
An inclusive range in the original JavaScript routine body, independent of parser wrapper coordinates.
"
Class {
	#name : 'FmxSQLJavaScriptSourceRange',
	#superclass : 'Object',
	#instVars : [
		'startPosition',
		'endPosition'
	],
	#category : 'FamixNGSQL-Importer-PLV8',
	#package : 'FamixNGSQL-Importer',
	#tag : 'PLV8'
}

{ #category : 'accessing' }
FmxSQLJavaScriptSourceRange >> endPosition [

	^ endPosition
]

{ #category : 'accessing' }
FmxSQLJavaScriptSourceRange >> endPosition: anInteger [

	endPosition := anInteger
]

{ #category : 'accessing' }
FmxSQLJavaScriptSourceRange >> startPosition [

	^ startPosition
]

{ #category : 'accessing' }
FmxSQLJavaScriptSourceRange >> startPosition: anInteger [

	startPosition := anInteger
]
