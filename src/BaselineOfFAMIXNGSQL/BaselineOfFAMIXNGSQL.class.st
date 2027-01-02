Class {
	#name : 'BaselineOfFAMIXNGSQL',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfFAMIXNGSQL',
	#package : 'BaselineOfFAMIXNGSQL'
}

{ #category : 'baselines' }
BaselineOfFAMIXNGSQL >> baseline: spec [

	<baseline>
	spec for: #common do: [
			spec
				package: #FAMIXNGSQLMetamodelGenerator with: [ spec requires: #( 'Famix' ) ];
				package: #'FAMIXNGSQLMetamodelGenerator-Tests' with: [ spec requires: #( 'FAMIXNGSQLMetamodelGenerator' ) ];
				package: #'FamixNGSQL-Importer'
				with: [ spec requires: #( 'FamixNGSQL' 'PostgreSQLParser' 'PgMetadata' 'SymbolResolver' 'PetitParser' 'SmaCC_Javascript_Parser' ) ];
				package: #'FamixNGSQL-Importer-Tests' with: [ spec requires: #( 'FamixNGSQL-Importer' 'PgMetadata-Tests' 'PostgreSQLParser-Tests' ) ];
				package: #'FamixNGSQL-MooseIDE' with: [ spec requires: #( 'FamixNGSQL-Importer' ) ];
				package: #'FamixNGSQL-MooseIDE-Tests' with: [ spec requires: #( 'FamixNGSQL-MooseIDE' ) ];
				package: #'FamixNGSQL-GTInspectorExtension' with: [ spec requires: #( 'FamixNGSQL-Importer' ) ];
				package: #FAMIXNGSQLAnalysis with: [ spec requires: #( 'TelescopeCytoscape' ) ];
				package: #FamixNGSQL with: [ spec requires: #( 'Famix' ) ];
				package: #'FAMIXNGSQLAnalysis-ConnectionsManager' with: [ spec requires: #( 'DBConnectionsManager' ) ].
			spec baseline: 'Famix' with: [
					spec
						repository: 'github://deem0n/Famix:d9a93c6b5caf47e893ab192c857ee9be01f66201/src';
						loads: #( 'Core' 'Basic' ) ].
			spec
				baseline: 'SymbolResolver'
				with: [ spec repository: 'github://Larcheveque/SymbolResolver:c6eb29c46cd36cabb8dff5d19329085ee8fa38c7/src' ].
			spec baseline: 'PostgreSQLParser' with: [
					spec
						repository: 'github://deem0n/PostgreSQLParser:9fe3f5cd48c61d6aa6c0e4d07a0254bdf872d5c6/src';
						loads: #( 'core-no-gui' ) ].
			spec baseline: 'PetitParser' with: [
					spec
						loads: #( 'Preprocessor' );
						repository: 'github://moosetechnology/PetitParser:5bdaf9f36793bf355e863c1accfbcc6162a6b034/src' ].
			spec baseline: 'PgMetadata' with: [
					spec
						repository: 'github://deem0n/PgMetadata:eac90f222315317ffb12ab6173c91c27a7b123ce';
						loads: #( 'Core' ) ].
			spec package: 'SmaCC_Javascript_Parser' with: [ spec requires: #('SmaCCRuntime'); repository: 'github://j-brant/SmaCC:f25ae5c14457a74253c0563362a2aa3dda7f4fb3/src' ].
			spec baseline: 'SmaCCRuntime' with: [ spec repository: 'github://j-brant/SmaCC:f25ae5c14457a74253c0563362a2aa3dda7f4fb3/src' ].
			spec project: 'PostgreSQLParser-Tests' copyFrom: 'PostgreSQLParser' with: [spec loads: #('facade-tests')].
 spec project: 'PgMetadata-Tests' copyFrom: 'PgMetadata' with: [ spec loads: #( 'Tests' ) ].
			spec baseline: 'DBConnectionsManager' with: [
					spec
						repository: 'github://juliendelplanque/DBConnectionsManager/repository';
						loads: 'pgmetadata' ].
			spec baseline: 'TelescopeCytoscape' with: [ spec repository: 'github://TelescopeSt/TelescopeCytoscape:v2.x.x/src' ].
			spec
				group: 'default' with: #( 'Core' );
				group: 'Core' with: #( 'FamixNGSQL' 'FamixNGSQL-Importer' );
				group: 'Generator' with: #( 'Core' 'FAMIXNGSQLMetamodelGenerator' );
				group: 'GeneratorTests' with: #( 'Generator' 'FAMIXNGSQLMetamodelGenerator-Tests' );
				group: 'Tests' with: #( 'Core' 'FamixNGSQL-Importer-Tests' );
				group: 'MooseIDE' with: #( 'Core' 'FamixNGSQL-MooseIDE' );
				group: 'MooseIDETests' with: #( 'MooseIDE' 'FamixNGSQL-MooseIDE-Tests' ) ]
]
