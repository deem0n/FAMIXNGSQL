"
A statically inferred PLV8 prepared plan or function lookup. A lookup is not an invocation.
"
Class {
	#name : 'FmxSQLPLV8Handle',
	#superclass : 'Object',
	#instVars : [
		'kind',
		'values'
	],
	#category : 'FamixNGSQL-Importer-PLV8',
	#package : 'FamixNGSQL-Importer',
	#tag : 'PLV8'
}

{ #category : 'accessing' }
FmxSQLPLV8Handle >> kind [

	^ kind
]

{ #category : 'accessing' }
FmxSQLPLV8Handle >> kind: aSymbol [

	kind := aSymbol
]

{ #category : 'accessing' }
FmxSQLPLV8Handle >> values [

	^ values
]

{ #category : 'accessing' }
FmxSQLPLV8Handle >> values: aCollection [

	values := aCollection
]
