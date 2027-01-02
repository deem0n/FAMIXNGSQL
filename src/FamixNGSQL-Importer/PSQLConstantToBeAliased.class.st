"
I model an alias to a constant to be created in a SELECT clause.
"
Class {
	#name : 'PSQLConstantToBeAliased',
	#superclass : 'PSQLAliasToBeCreated',
	#category : 'FamixNGSQL-Importer-Utilities',
	#package : 'FamixNGSQL-Importer',
	#tag : 'Utilities'
}

{ #category : 'aliasing' }
PSQLConstantToBeAliased >> beDefinedUsing: aVisitor [
	| aliasEntity |
	(self aliasShadowsRelationIn: aVisitor) ifTrue: [ ^ self ].
	aliasEntity := aVisitor createFmxSQLAliasNamed: self alias.
	aVisitor defineAliasInCurrentScope: self alias for: aliasEntity
]
