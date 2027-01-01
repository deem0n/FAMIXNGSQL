"
I model an alias to a derived table to be created in a SELECT clause.

It is possible to have alias to derived table in the SELECT clause if the derived table has a single column and a single row.
"
Class {
	#name : 'PSQLDerivedTableToBeAliasedByColumn',
	#superclass : 'PSQLEntityToBeAliased',
	#category : 'FamixNGSQL-Importer-Utilities',
	#package : 'FamixNGSQL-Importer',
	#tag : 'Utilities'
}

{ #category : 'aliasing' }
PSQLDerivedTableToBeAliasedByColumn >> beDefinedUsing: aVisitor [
	aVisitor createFmxSQLColumnAliasNamed: self alias forDerivedTable: self entity nodeForReference: self astNode.
	(self aliasShadowsRelationIn: aVisitor) ifTrue: [ ^ self ].
	aVisitor defineAliasInCurrentScope: self alias for: self entity
]
