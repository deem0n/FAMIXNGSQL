Extension { #name : 'FmxSQLDerivedTable' }

{ #category : '*FamixNGSQL-Importer' }
FmxSQLDerivedTable >> aliasClass [
	^ FmxSQLColumnsContainerAlias
]

{ #category : '*FamixNGSQL-Importer' }
FmxSQLDerivedTable >> createReferenceEntityFrom: aFmxSQLEntity [
	^ FmxSQLDerivedTableReference new
		derivedTable: self;
		source: aFmxSQLEntity;
		mooseModel: aFmxSQLEntity mooseModel;
		yourself.
]

{ #category : '*FamixNGSQL-Importer' }
FmxSQLDerivedTable >> reachableEntities [
	| projection aliases |
	self columns ifNotEmpty: [ ^ self columns ].
	self sqlQuery ifNil: [ ^ #() ].
	projection := self sqlQuery clauses
		detect: [ :clause | (clause isKindOf: FmxSQLSelectClause) or: [ clause isKindOf: FmxSQLReturningClause ] ]
		ifNone: [ ^ #() ].
	aliases := projection aliases.
	^ aliases , (projection outgoingColumnReferences collect: #to thenSelect: [ :column |
		aliases noneSatisfy: [ :alias | alias name = column name ] ])
]
