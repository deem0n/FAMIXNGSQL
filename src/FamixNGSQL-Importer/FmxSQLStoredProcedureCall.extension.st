Extension { #name : #FmxSQLStoredProcedureCall }

{ #category : #'*FamixNGSQL-Importer' }
FmxSQLStoredProcedureCall >> reference [
	"Legacy singular target. Inspect candidates or allTargets for unresolved/ambiguous calls."
	^ self candidates size = 1
		ifTrue: [ self candidates anyOne ]
		ifFalse: [ nil ]
]
