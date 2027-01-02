"
I am a stored procedure. That is to say, a function that is defined inside the database.

## Relations
======================

### Parents
| Relation | Origin | Opposite | Type | Comment |
|---|
| `parentNamespace` | `FmxSQLTNamedEntity` | `namespaceEntities` | `FmxSQLNamespace` | |

### Children
| Relation | Origin | Opposite | Type | Comment |
|---|
| `aliases` | `FmxSQLTWithAlias` | `parentBehaviouralEntity` | `FmxSQLAlias` | |
| `cursors` | `FmxSQLTWithCursor` | `parentBehaviouralEntity` | `FmxSQLCursor` | |
| `localVariables` | `FamixTWithLocalVariables` | `parentBehaviouralEntity` | `FamixTLocalVariable` | Variables locally defined by this behaviour.|
| `parameters` | `FamixTWithParameters` | `parentBehaviouralEntity` | `FamixTParameter` | List of formal parameters declared by this behaviour.|
| `queries` | `FmxSQLTQueryContainer` | `container` | `FmxSQLCRUDQuery` | |

### Outgoing dependencies
| Relation | Origin | Opposite | Type | Comment |
|---|
| `accesses` | `FamixTWithAccesses` | `accessor` | `FamixTAccess` | Accesses to variables made by this behaviour.|
| `outgoingColumnReferences` | `FmxSQLTWithColumnReference` | `source` | `FmxSQLColumnReference` | |
| `outgoingCursorReferences` | `FmxSQLTWithCursorReference` | `source` | `FmxSQLCursorReference` | |
| `outgoingInvocations` | `FamixTWithInvocations` | `sender` | `FamixTInvocation` | Outgoing invocations sent by this behaviour.|
| `outgoingReferences` | `FamixTWithReferences` | `referencer` | `FamixTReference` | References from this entity to other entities.|
| `outgoingTableReferences` | `FmxSQLTWithTableReference` | `source` | `FmxSQLTableReference` | |
| `outgoingViewReferences` | `FmxSQLTWithViewReference` | `source` | `FmxSQLViewReference` | |

### Incoming dependencies
| Relation | Origin | Opposite | Type | Comment |
|---|
| `incomingInvocations` | `FamixTInvocable` | `candidates` | `FamixTInvocation` | Incoming invocations from other behaviours computed by the candidate operator.|

### Other
| Relation | Origin | Opposite | Type | Comment |
|---|
| `anchorsOnIntervalsOfCode` | `FmxSQLTWithEntitySourceAnchor` | `entity` | `FmxSQLEntitySourceAnchor` | |
| `checkConstraintsCalling` | `FmxSQLStoredProcedure` | `storedProceduresCalled` | `FmxSQLCheckConstraint` | |
| `element` | `FamixTSourceAnchor` | `sourceAnchor` | `FamixTSourceEntity` | Enable the accessibility to the famix entity that this class is a source pointer for|
| `exclusionConstraintsCalling` | `FmxSQLStoredProcedure` | `storedProceduresCalled` | `FmxSQLExclusionConstraint` | |
| `outgoingNamespaceReference` | `FmxSQLTWithNamespaceReference` | `source` | `FmxSQLNamespaceReference` | |
| `returnType` | `FmxSQLStoredProcedure` | `storedProceduresReturning` | `FmxSQLAbstractType` | |


## Properties
======================

| Name | Type | Default value | Comment |
|---|
| `configurationSettings` | `String` | #() | PostgreSQL routine-local settings as name=value strings.|
| `languageName` | `String` | nil | |
| `parallelSafety` | `String` | nil | |
| `postgresOid` | `Number` | nil | |
| `returnsSet` | `Boolean` | nil | |
| `routineKind` | `String` | nil | |
| `securityDefiner` | `Boolean` | nil | |
| `source` | `String` | nil | Actual source code of the source entity|
| `sqlDefinition` | `String` | nil | |
| `volatility` | `String` | nil | |

"
Class {
	#name : 'FmxSQLStoredProcedure',
	#superclass : 'FmxSQLNamedEntity',
	#traits : 'FamixTHasImmediateSource + FamixTInvocable + FamixTWithAccesses + FamixTWithInvocations + FamixTWithLocalVariables + FamixTWithParameters + FamixTWithReferences + FmxSQLBehaviouralEntity + FmxSQLTNamedEntity + FmxSQLTQueryContainer + FmxSQLTWithAlias + FmxSQLTWithColumnReference + FmxSQLTWithCursor + FmxSQLTWithCursorReference + FmxSQLTWithNamespaceReference + FmxSQLTWithTableReference + FmxSQLTWithViewReference',
	#classTraits : 'FamixTHasImmediateSource classTrait + FamixTInvocable classTrait + FamixTWithAccesses classTrait + FamixTWithInvocations classTrait + FamixTWithLocalVariables classTrait + FamixTWithParameters classTrait + FamixTWithReferences classTrait + FmxSQLBehaviouralEntity classTrait + FmxSQLTNamedEntity classTrait + FmxSQLTQueryContainer classTrait + FmxSQLTWithAlias classTrait + FmxSQLTWithColumnReference classTrait + FmxSQLTWithCursor classTrait + FmxSQLTWithCursorReference classTrait + FmxSQLTWithNamespaceReference classTrait + FmxSQLTWithTableReference classTrait + FmxSQLTWithViewReference classTrait',
	#instVars : [
		'#checkConstraintsCalling => FMMany type: #FmxSQLCheckConstraint opposite: #storedProceduresCalled',
		'#configurationSettings => FMProperty defaultValue: #()',
		'#exclusionConstraintsCalling => FMMany type: #FmxSQLExclusionConstraint opposite: #storedProceduresCalled',
		'#languageName => FMProperty',
		'#parallelSafety => FMProperty',
		'#postgresOid => FMProperty',
		'#returnType => FMOne type: #FmxSQLAbstractType opposite: #storedProceduresReturning',
		'#returnsSet => FMProperty',
		'#routineKind => FMProperty',
		'#securityDefiner => FMProperty',
		'#sqlDefinition => FMProperty',
		'#volatility => FMProperty'
	],
	#category : 'FamixNGSQL-Entities',
	#package : 'FamixNGSQL',
	#tag : 'Entities'
}

{ #category : 'meta' }
FmxSQLStoredProcedure class >> annotation [

	<ignoreForCoverage>
	<FMClass: #StoredProcedure super: #FmxSQLNamedEntity>
	<package: #FamixNGSQL>
	<generated>
]

{ #category : 'adding' }
FmxSQLStoredProcedure >> addCheckConstraintsCalling: anObject [

	<ignoreForCoverage>
	<generated>
	^ self checkConstraintsCalling add: anObject
]

{ #category : 'adding' }
FmxSQLStoredProcedure >> addExclusionConstraintsCalling: anObject [

	<ignoreForCoverage>
	<generated>
	^ self exclusionConstraintsCalling add: anObject
]

{ #category : 'accessing' }
FmxSQLStoredProcedure >> checkConstraintsCalling [
	"Relation named: #checkConstraintsCalling type: #FmxSQLCheckConstraint opposite: #storedProceduresCalled"

	<ignoreForCoverage>
	<generated>
	^ checkConstraintsCalling
]

{ #category : 'accessing' }
FmxSQLStoredProcedure >> checkConstraintsCalling: anObject [

	<ignoreForCoverage>
	<generated>
	checkConstraintsCalling value: anObject
]

{ #category : 'accessing' }
FmxSQLStoredProcedure >> configurationSettings [

	<FMProperty: #configurationSettings type: #String defaultValue: #()>
	<ignoreForCoverage>
	<generated>
	<multivalued>
	<FMComment: 'PostgreSQL routine-local settings as name=value strings.'>
	^ configurationSettings ifNil: [ configurationSettings := #() ]
]

{ #category : 'accessing' }
FmxSQLStoredProcedure >> configurationSettings: anObject [
	<ignoreForCoverage>
	<generated>
	configurationSettings := anObject
]

{ #category : 'accessing' }
FmxSQLStoredProcedure >> exclusionConstraintsCalling [
	"Relation named: #exclusionConstraintsCalling type: #FmxSQLExclusionConstraint opposite: #storedProceduresCalled"

	<ignoreForCoverage>
	<generated>
	^ exclusionConstraintsCalling
]

{ #category : 'accessing' }
FmxSQLStoredProcedure >> exclusionConstraintsCalling: anObject [

	<ignoreForCoverage>
	<generated>
	exclusionConstraintsCalling value: anObject
]

{ #category : 'testing' }
FmxSQLStoredProcedure >> isStoredProcedure [

	<ignoreForCoverage>
	<generated>
	^ true
]

{ #category : 'accessing' }
FmxSQLStoredProcedure >> languageName [

	<FMProperty: #languageName type: #String>
	<ignoreForCoverage>
	<generated>
	^ languageName
]

{ #category : 'accessing' }
FmxSQLStoredProcedure >> languageName: anObject [
	<ignoreForCoverage>
	<generated>
	languageName := anObject
]

{ #category : 'accessing' }
FmxSQLStoredProcedure >> parallelSafety [

	<FMProperty: #parallelSafety type: #String>
	<ignoreForCoverage>
	<generated>
	^ parallelSafety
]

{ #category : 'accessing' }
FmxSQLStoredProcedure >> parallelSafety: anObject [
	<ignoreForCoverage>
	<generated>
	parallelSafety := anObject
]

{ #category : 'accessing' }
FmxSQLStoredProcedure >> postgresOid [

	<FMProperty: #postgresOid type: #Number>
	<ignoreForCoverage>
	<generated>
	^ postgresOid
]

{ #category : 'accessing' }
FmxSQLStoredProcedure >> postgresOid: anObject [
	<ignoreForCoverage>
	<generated>
	postgresOid := anObject
]

{ #category : 'accessing' }
FmxSQLStoredProcedure >> returnType [
	"Relation named: #returnType type: #FmxSQLAbstractType opposite: #storedProceduresReturning"

	<ignoreForCoverage>
	<generated>
	^ returnType
]

{ #category : 'accessing' }
FmxSQLStoredProcedure >> returnType: anObject [

	<ignoreForCoverage>
	<generated>
	returnType := anObject
]

{ #category : 'accessing' }
FmxSQLStoredProcedure >> returnsSet [

	<FMProperty: #returnsSet type: #Boolean>
	<ignoreForCoverage>
	<generated>
	^ returnsSet
]

{ #category : 'accessing' }
FmxSQLStoredProcedure >> returnsSet: anObject [
	<ignoreForCoverage>
	<generated>
	returnsSet := anObject
]

{ #category : 'accessing' }
FmxSQLStoredProcedure >> routineKind [

	<FMProperty: #routineKind type: #String>
	<ignoreForCoverage>
	<generated>
	^ routineKind
]

{ #category : 'accessing' }
FmxSQLStoredProcedure >> routineKind: anObject [
	<ignoreForCoverage>
	<generated>
	routineKind := anObject
]

{ #category : 'accessing' }
FmxSQLStoredProcedure >> securityDefiner [

	<FMProperty: #securityDefiner type: #Boolean>
	<ignoreForCoverage>
	<generated>
	^ securityDefiner
]

{ #category : 'accessing' }
FmxSQLStoredProcedure >> securityDefiner: anObject [
	<ignoreForCoverage>
	<generated>
	securityDefiner := anObject
]

{ #category : 'accessing' }
FmxSQLStoredProcedure >> sqlDefinition [

	<FMProperty: #sqlDefinition type: #String>
	<ignoreForCoverage>
	<generated>
	^ sqlDefinition
]

{ #category : 'accessing' }
FmxSQLStoredProcedure >> sqlDefinition: anObject [
	<ignoreForCoverage>
	<generated>
	sqlDefinition := anObject
]

{ #category : 'accessing' }
FmxSQLStoredProcedure >> volatility [

	<FMProperty: #volatility type: #String>
	<ignoreForCoverage>
	<generated>
	^ volatility
]

{ #category : 'accessing' }
FmxSQLStoredProcedure >> volatility: anObject [
	<ignoreForCoverage>
	<generated>
	volatility := anObject
]
