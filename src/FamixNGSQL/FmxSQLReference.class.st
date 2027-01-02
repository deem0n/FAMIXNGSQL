"
I am an abstract object that represent a reference made to another entity in the source code a behavioural entity.

## Relations
======================

### Parents
| Relation | Origin | Opposite | Type | Comment |
|---|
| `belongsToGroup` | `FmxSQLReference` | `references` | `FmxSQLReferencesGroup` | |
| `storedProcedureContainer` | `FmxSQLReference` | `arguments` | `FmxSQLStoredProcedureCall` | |

### Other
| Relation | Origin | Opposite | Type | Comment |
|---|
| `sourceAnchor` | `FamixTSourceEntity` | `element` | `FamixTSourceAnchor` | SourceAnchor entity linking to the original source code for this entity|


## Properties
======================

| Name | Type | Default value | Comment |
|---|
| `analysisSource` | `String` | nil | Analysis origin, such as static, dynamic-literal or dynamic-template.|
| `isDynamic` | `Boolean` | false | The reference originates in dynamic SQL.|
| `isPotential` | `Boolean` | false | The reference is a conservative candidate rather than a certain target.|
| `sourceAnchorIsExact` | `Boolean` | true | The source anchor identifies the precise original token range; false denotes a containing expression or contributing literal.|

"
Class {
	#name : 'FmxSQLReference',
	#superclass : 'FmxSQLAssociation',
	#traits : 'FamixTSourceEntity + FmxSQLTArgument + TEntityMetaLevelDependency',
	#classTraits : 'FamixTSourceEntity classTrait + FmxSQLTArgument classTrait + TEntityMetaLevelDependency classTrait',
	#instVars : [
		'#analysisSource => FMProperty',
		'#belongsToGroup => FMOne type: #FmxSQLReferencesGroup opposite: #references',
		'#isDynamic => FMProperty defaultValue: false',
		'#isPotential => FMProperty defaultValue: false',
		'#sourceAnchorIsExact => FMProperty defaultValue: true',
		'#storedProcedureContainer => FMOne type: #FmxSQLStoredProcedureCall opposite: #arguments'
	],
	#category : 'FamixNGSQL-Entities',
	#package : 'FamixNGSQL',
	#tag : 'Entities'
}

{ #category : 'meta' }
FmxSQLReference class >> annotation [

	<ignoreForCoverage>
	<FMClass: #Reference super: #FmxSQLAssociation>
	<package: #FamixNGSQL>
	<generated>
]

{ #category : 'accessing' }
FmxSQLReference >> analysisSource [

	<FMProperty: #analysisSource type: #String>
	<ignoreForCoverage>
	<generated>
	<FMComment: 'Analysis origin, such as static, dynamic-literal or dynamic-template.'>
	^ analysisSource
]

{ #category : 'accessing' }
FmxSQLReference >> analysisSource: anObject [
	<ignoreForCoverage>
	<generated>
	analysisSource := anObject
]

{ #category : 'accessing' }
FmxSQLReference >> belongsToGroup [
	"Relation named: #belongsToGroup type: #FmxSQLReferencesGroup opposite: #references"

	<ignoreForCoverage>
	<generated>
	<container>
	^ belongsToGroup
]

{ #category : 'accessing' }
FmxSQLReference >> belongsToGroup: anObject [

	<ignoreForCoverage>
	<generated>
	belongsToGroup := anObject
]

{ #category : 'accessing' }
FmxSQLReference >> isDynamic [

	<FMProperty: #isDynamic type: #Boolean defaultValue: false>
	<ignoreForCoverage>
	<generated>
	<FMComment: 'The reference originates in dynamic SQL.'>
	^ isDynamic ifNil: [ isDynamic := false ]
]

{ #category : 'accessing' }
FmxSQLReference >> isDynamic: anObject [
	<ignoreForCoverage>
	<generated>
	isDynamic := anObject
]

{ #category : 'accessing' }
FmxSQLReference >> isPotential [

	<FMProperty: #isPotential type: #Boolean defaultValue: false>
	<ignoreForCoverage>
	<generated>
	<FMComment: 'The reference is a conservative candidate rather than a certain target.'>
	^ isPotential ifNil: [ isPotential := false ]
]

{ #category : 'accessing' }
FmxSQLReference >> isPotential: anObject [
	<ignoreForCoverage>
	<generated>
	isPotential := anObject
]

{ #category : 'accessing' }
FmxSQLReference >> sourceAnchorIsExact [

	<FMProperty: #sourceAnchorIsExact type: #Boolean defaultValue: true>
	<ignoreForCoverage>
	<generated>
	<FMComment: 'The source anchor identifies the precise original token range; false denotes a containing expression or contributing literal.'>
	^ sourceAnchorIsExact ifNil: [ sourceAnchorIsExact := true ]
]

{ #category : 'accessing' }
FmxSQLReference >> sourceAnchorIsExact: anObject [
	<ignoreForCoverage>
	<generated>
	sourceAnchorIsExact := anObject
]

{ #category : 'accessing' }
FmxSQLReference >> storedProcedureContainer [
	"Relation named: #storedProcedureContainer type: #FmxSQLStoredProcedureCall opposite: #arguments"

	<ignoreForCoverage>
	<generated>
	<container>
	^ storedProcedureContainer
]

{ #category : 'accessing' }
FmxSQLReference >> storedProcedureContainer: anObject [

	<ignoreForCoverage>
	<generated>
	storedProcedureContainer := anObject
]
