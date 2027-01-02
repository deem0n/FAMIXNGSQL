Class {
	#name : 'FmxSQLNamingRegenerationTest',
	#superclass : 'TestCase',
	#category : 'FAMIXNGSQLMetamodelGenerator-Tests',
	#package : 'FAMIXNGSQLMetamodelGenerator-Tests'
}

{ #category : 'tests' }
FmxSQLNamingRegenerationTest >> testNamesSurviveGeneration [

	| modelBefore importerBefore modelAfter importerAfter |
	modelBefore := (MCPackage named: 'FamixNGSQL') snapshot.
	importerBefore := (MCPackage named: 'FamixNGSQL-Importer') snapshot.
	FmxSQLMetamodelGenerator generate.
	modelAfter := (MCPackage named: 'FamixNGSQL') snapshot.
	importerAfter := (MCPackage named: 'FamixNGSQL-Importer') snapshot.
	self assertEmpty: (modelAfter patchRelativeToBase: modelBefore) operations.
	self assertEmpty: (importerAfter patchRelativeToBase: importerBefore) operations.
	self assert: (FmxSQLNamedEntity >> #mooseName) package name equals: 'FamixNGSQL-Importer'.
	self
		assert: (FmxSQLNamespace new
				 name: 'test';
				 yourself) mooseName
		equals: 'Namespace:"test"'
]
