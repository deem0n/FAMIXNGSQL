Class {
	#name : 'FmxSQLSymbolResolutionVisitor',
	#superclass : 'PSQLASTVisitor',
	#traits : 'SRSolverUserVisitor',
	#classTraits : 'SRSolverUserVisitor classTrait',
	#instVars : [
		'model',
		'function',
		'report',
		'solver',
		'errorReport',
		'view',
		'commonTableScopes',
		'literalBindings',
		'potentialContext',
		'dynamicValue',
		'dynamicFallbackNode',
		'dynamicPotential',
		'dynamicAnchorIsExact',
		'hasUntrackedAliases'
	],
	#category : 'FamixNGSQL-Importer-Visitor',
	#package : 'FamixNGSQL-Importer',
	#tag : 'Visitor'
}

{ #category : 'instance creation' }
FmxSQLSymbolResolutionVisitor class >> model: aMooseModel function: aFunction [
	^ self new
		model: aMooseModel;
		function: aFunction;
		yourself
]

{ #category : 'instance creation' }
FmxSQLSymbolResolutionVisitor class >> model: aMooseModel function: aFmxSQLStoredProcedure errorReport: aPSQParsingReport [
	^ (self model: aMooseModel function: aFmxSQLStoredProcedure)
		errorReport: aPSQParsingReport;
		yourself
]

{ #category : 'instance creation' }
FmxSQLSymbolResolutionVisitor class >> model: aMooseModel view: aFmxSQLView [
	^ self new
		model: aMooseModel;
		view: aFmxSQLView;
		yourself
]

{ #category : 'instance creation' }
FmxSQLSymbolResolutionVisitor class >> model: aMooseModel view: aFmxSQLView errorReport: aPSQParsingReport [
	^ (self model: aMooseModel view: aFmxSQLView)
		errorReport: aPSQParsingReport;
		yourself
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> analyseDynamicExpression: expression [
 | templates |
 templates := self templatesFor: expression.
 templates do: [ :template |
  | visitor |
  visitor := self class model: self model function: self function errorReport: self errorReport.
  visitor dynamicValue: template sourceNode: expression
   potential: (potentialContext or: [ templates size > 1 or: [ template isResolved not ] ]).
  [
   (PostgreSQLParser parseSQLFunctionBody: template text) acceptVisitor: visitor
  ] on: PSQLParseError do: [ :error |
   self errorReport addWarning: (Warning new messageText:
    'Dynamic SQL template could not be parsed at source position ', expression startPosition asString, ': ', error messageText) ].
  template isResolved ifFalse: [
   self errorReport addWarning: (Warning new messageText:
    'Dynamic SQL contains unresolved runtime placeholders at source position ', expression startPosition asString) ] ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> analysePSQLASTDeleteQuery: aNode [
	| scopeManager fromScope table |
	scopeManager := self solver createScopeManager.
	^ self useCurrentEntity: (self createQueryContainedByCurrentEntity: FmxSQLDeleteQuery from: aNode) during: [
		[
			self visit: aNode withClause.
			self useCurrentEntity: (self createClause: FmxSQLFromClause from: aNode tableName) during: [
				table := self referenceRelationFrom: aNode tableName.
				table ifNotNil: [ self defineRelationAlias: aNode alias for: table ].
				fromScope := self solver topScope ].
			scopeManager pushScope: fromScope.
			self visit: aNode usingList thenDo: [ :scope | scopeManager pushScope: scope ].
			self visit: aNode whereClause.
			self visit: aNode returningClause
		] ensure: [ scopeManager clear ] ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> analysePSQLASTInsertQuery: aNode [
	| scopeManager table targetScope |
	scopeManager := self solver createScopeManager.
	^ self useCurrentEntity: (self createQueryContainedByCurrentEntity: FmxSQLInsertQuery from: aNode) during: [
		[
			self visit: aNode withClause.
			self useCurrentEntity: (self createClause: FmxSQLIntoClause from: aNode tableName) during: [
				table := self referenceRelationFrom: aNode tableName.
				table ifNotNil: [ self defineRelationAlias: aNode alias for: table ].
				self visitAll: aNode columns.
				targetScope := self solver topScope ].
			scopeManager pushScope: targetScope.
			self visit: aNode valuesClause.
			self visit: aNode onConflictClause.
			self visit: aNode returningClause
		] ensure: [ scopeManager clear ] ]
]

{ #category : 'visiting-private' }
FmxSQLSymbolResolutionVisitor >> analysePSQLASTSelectQuery: aPSQLASTSelectQuery [
	| selectQuery scopeManager selectClauseScope |
	scopeManager := self solver createScopeManager.
	selectQuery := self createQueryContainedByCurrentEntity: FmxSQLSelectQuery from: aPSQLASTSelectQuery.
	"first we look at the from clause to resolve references"
	self
		useCurrentEntity: selectQuery
		during: [ self visit: aPSQLASTSelectQuery withClause. self
				visit: aPSQLASTSelectQuery fromClause
				thenDo: [ :fromScope |
					"I have to precise that the from clause scope is not the current entity anymore"
					scopeManager pushScope: fromScope ].

			self visit: aPSQLASTSelectQuery allOrDistinctClause.
			self
				useCurrentEntity:
					((self createEntity: FmxSQLSelectClause)
						sqlQuery: selectQuery;
						yourself)
				during: [ |aliasesToBeDefined|
					aliasesToBeDefined := OrderedCollection new.
					selectClauseScope := self solver topScope.
					self visitAll: aPSQLASTSelectQuery columnsAndAliasesSelected thenDoForEach: [ :toBeAliasedOrOtherObject |
						(toBeAliasedOrOtherObject isKindOf: PSQLAliasToBeCreated)
							ifTrue: [ aliasesToBeDefined add: toBeAliasedOrOtherObject ]
							ifFalse: [
								(self isProjectionVisitResult: toBeAliasedOrOtherObject) "If this is true, it just mean the visit needed to return nothing."
									ifFalse: [ Warning signal: ('{1} was encountered in #visitPSQLASTSelectQuery:, in the SELECT treatment' format: { toBeAliasedOrOtherObject className } ) ] ] ].
					aliasesToBeDefined do: [ :toBeAliasedOrOtherObject | toBeAliasedOrOtherObject beDefinedUsing: self ].
					scopeManager pushScope: selectClauseScope ].
			self visit: aPSQLASTSelectQuery whereClause.
			self visit: aPSQLASTSelectQuery groupByClause.
			self visit: aPSQLASTSelectQuery havingClause.
			self visit: aPSQLASTSelectQuery windowClause.
			self visit: aPSQLASTSelectQuery unionIntersectExceptClause.
			self visit: aPSQLASTSelectQuery orderByClause.
			self visit: aPSQLASTSelectQuery limitClause.
			self visit: aPSQLASTSelectQuery offsetClause.
			self visit: aPSQLASTSelectQuery fetchClause.
			self visit: aPSQLASTSelectQuery forClause.
			scopeManager clear ].
	"Here we return the select clause scope to be used if it is in a using clause"
	^ selectClauseScope
]

{ #category : 'visiting-private' }
FmxSQLSymbolResolutionVisitor >> analysePSQLASTUpdateQuery: aNode [
	| scopeManager table targetScope |
	scopeManager := self solver createScopeManager.
	^ self useCurrentEntity: (self createQueryContainedByCurrentEntity: FmxSQLUpdateQuery from: aNode) during: [
		[
			self visit: aNode withClause.
			self visit: aNode fromClause thenDo: [ :scope | scopeManager pushScope: scope ].
			self useCurrentEntity: (self createClause: FmxSQLFromClause from: aNode tableName) during: [
				table := self referenceRelationFrom: aNode tableName.
				table ifNotNil: [ self defineRelationAlias: aNode alias for: table ].
				targetScope := self solver topScope ].
			table ifNotNil: [ self currentEntity table: table ].
			scopeManager pushScope: targetScope.
			self useCurrentEntity: (self createClause: FmxSQLSetClause from: aNode setClause)
				during: [ self visit: aNode setClause ].
			self visit: aNode whereClause.
			self visit: aNode returningClause
		] ensure: [ scopeManager clear ] ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> bindIdentifier: identifier toExpression: expression [
 | values |
 values := expression ifNil: [ Set with: nil ] ifNotNil: [ self templatesFor: expression ].
 self literalBindings at: (self visit: identifier) put: values
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> commonTableColumnNamesFor: query [
	| names aliases projections |
	aliases := query alias columnAliases ifNil: [ #() ].
	aliases ifEmpty: [ ^ #() ].
	names := (aliases collect: [ :node | self visit: node ]) asOrderedCollection.
	projections := query isSelectQuery
		ifTrue: [ query columnsAndAliasesSelected ]
		ifFalse: [ query returningClause ifNil: [ #() ] ifNotNil: [ :clause | clause returnedList ] ].
	aliases size + 1 to: projections size do: [ :index |
		(self projectedColumnNameFrom: (projections at: index)) ifNotNil: [ :name | names add: name ] ].
	^ names
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> createClause: aClauseClass from: aNode [
 | query |
 query := (self solver detect: [:scope | scope entity isKindOf: FmxSQLCRUDQuery]) entity.
 ^ (self createEntity:aClauseClass from:aNode) sqlQuery:query; yourself
]

{ #category : 'entity creation' }
FmxSQLSymbolResolutionVisitor >> createEntity: anEntityClass [ 
	^ anEntityClass new
		mooseModel: self model;
		yourself
]

{ #category : 'entity creation' }
FmxSQLSymbolResolutionVisitor >> createEntity: anEntityClass from: aPSQLASTNode [
	| anchor |
	anchor := self createSourceAnchorFrom: aPSQLASTNode.
	^ (self createEntity: anEntityClass)
		sourceAnchor: anchor;
		yourself
]

{ #category : 'entity creation' }
FmxSQLSymbolResolutionVisitor >> createFmxSQLAliasNamed: anAlias [
	^ (self createEntity: FmxSQLColumnAlias)
		parentBehaviouralEntity: self currentEntity;
		name: anAlias;
		yourself.
]

{ #category : 'entity creation' }
FmxSQLSymbolResolutionVisitor >> createFmxSQLAliasNamed: aString forCurrentEntity: aFmxSQLEntity nodeForReference: aPSQLASTNode [
	| alias |
	alias := (self createEntity: aFmxSQLEntity aliasClass)
		parentBehaviouralEntity: self currentEntity;
		name: aString;
		yourself.
	self
		useCurrentEntity: alias
		during: [ self createReferenceTo: aFmxSQLEntity from: aPSQLASTNode ].
	^ alias
]

{ #category : 'entity creation' }
FmxSQLSymbolResolutionVisitor >> createFmxSQLColumnAliasNamed: aString forDerivedTable: aFmxSQLDerivedTable nodeForReference: aPSQLASTNode [
	| alias |
	alias := (self createEntity: FmxSQLColumnAlias)
		parentBehaviouralEntity: self currentEntity;
		name: aString;
		yourself.
	self
		useCurrentEntity: alias
		during: [ self createReferenceTo: aFmxSQLDerivedTable from: aPSQLASTNode ].
	^ alias
]

{ #category : 'entity creation' }
FmxSQLSymbolResolutionVisitor >> createQueryContainedByCurrentEntity: aClass from: anASTNode [
	| newQuery currentEntity |
	newQuery := self createEntity: aClass from: anASTNode.
	currentEntity := self currentEntity.
	(currentEntity isKindOf: FmxSQLDerivedTable) ifTrue: [ currentEntity sqlQuery: newQuery. ^ newQuery ]. currentEntity isQueryContainer
		ifTrue:
			[ "If current entity is a query container, we can directly set the entity as contained by it" newQuery container: currentEntity ]
		ifFalse: [ "Otherwise we need to create a reference to a DerivedTable"
			|derivedTable|
			derivedTable := (self createEntity: FmxSQLDerivedTable)
									sqlQuery: newQuery;
									parentQuery: (self solver detect: [ :scope | scope entity isKindOf: FmxSQLCRUDQuery ]) entity;
									yourself.
			self createReferenceTo: derivedTable from: anASTNode
		 ].
	^ newQuery
]

{ #category : 'entity creation' }
FmxSQLSymbolResolutionVisitor >> createReferenceTo: anEntity from: aPSQLASTNode [
	| anchor reference |
	anchor := self createSourceAnchorFrom: aPSQLASTNode.
	reference := (anEntity value createReferenceEntityFrom: self currentEntity)
		sourceAnchor: anchor;
		yourself.
		
	reference isColumnReference
		ifTrue: [ reference isWildCardReference: aPSQLASTNode isWildCard ].
	(reference isKindOf: FmxSQLReference) ifFalse: [ ^ reference ]. reference sourceAnchorIsExact: dynamicAnchorIsExact. reference isDynamic: dynamicValue isNotNil; isPotential: (potentialContext or: [ dynamicPotential ]); analysisSource: (dynamicValue ifNil: [ 'static' ] ifNotNil: [ dynamicValue unresolvedPlaceholders isEmpty ifTrue: [ 'dynamic-literal' ] ifFalse: [ 'dynamic-template' ] ]). ^ reference
]

{ #category : 'entity creation' }
FmxSQLSymbolResolutionVisitor >> createSourceAnchorFrom: aNode [
 | mapping anchor | dynamicAnchorIsExact := true.
 dynamicValue ifNil: [ ^ self createStaticSourceAnchorFrom: aNode ].
 mapping := dynamicValue sourceMappingForStart: aNode startPosition end: aNode endPosition.
 mapping ifNil: [
  dynamicAnchorIsExact := false.
  ^ self createStaticSourceAnchorFrom: dynamicFallbackNode ].
 (mapping at: #isExact) ifFalse: [ dynamicAnchorIsExact := false ].
 anchor := self createEntity: FmxSQLEntitySourceAnchor.
 ^ anchor start: (mapping at: #start); end: (mapping at: #end);
  entity: (self view ifNil: [ self function ]); yourself
]

{ #category : 'entity creation' }
FmxSQLSymbolResolutionVisitor >> createStaticSourceAnchorFrom: aPSQLASTNode [
	^ (self createEntity: FmxSQLEntitySourceAnchor)
		start: aPSQLASTNode startPosition;
		end: aPSQLASTNode endPosition;
		entity:
			(self view
				ifNil: [ self function
						ifNil: [ self
								error: 'A view or a function should be set for symbol resolution.' ] ]);
		yourself
]

{ #category : 'accessing' }
FmxSQLSymbolResolutionVisitor >> currentEntity: anEntity [
	^ self solver pushScope: (SREntityScope currentEntity: anEntity)
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> defineRelationAlias: aliasNode for: table [
	(aliasNode isNil or: [ aliasNode isKindOf: PSQLASTTableAlias ]) ifTrue: [ ^ self ].
	self solver defineAliasInCurrentScope:
		(self createFmxSQLAliasNamed: (self visit: aliasNode) forCurrentEntity: table nodeForReference: aliasNode)
		for: table
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> dynamicValue: aValue sourceNode: aNode potential: aBoolean [
 dynamicValue := aValue.
 dynamicFallbackNode := aNode.
 dynamicPotential := aBoolean
]

{ #category : 'entity creation' }
FmxSQLSymbolResolutionVisitor >> ensureNewOrOldLocalVariableWellSetFor: identifiers [
	|localVariable |
	self assert: (self isNewOrOldIdentifier: identifiers).
	self assert: (identifiers isLast or: [ identifiers next isLast ]).
	localVariable := identifiers identifier = 'new'
		ifTrue: [
			self function localVariables 
				detect: [ :l | l class = FmxSQLNewLocalVariable ]
				ifNone: [ 
					(self createEntity: FmxSQLNewLocalVariable)
						name: 'new';
						parentBehaviouralEntity: self function;
						yourself ] ]
		ifFalse: [
			self function localVariables 
				detect: [ :l | l class = FmxSQLOldLocalVariable ]
				ifNone: [ 
					(self createEntity: FmxSQLOldLocalVariable)
						name: 'old';
						parentBehaviouralEntity: self function;
						yourself ] ].
	
	identifiers isLast
		ifTrue: [ ^ self ].
	
	localVariable columns
		detect: [ :c | c name = identifiers next identifier ]
		ifNone: [
			(self createEntity: FmxSQLColumn)
				name: identifiers next identifier;
				columnsContainer: localVariable ]
]

{ #category : 'accessing' }
FmxSQLSymbolResolutionVisitor >> errorReport [
	errorReport ifNil: [ errorReport := SRParsingReport new ].
	^ errorReport
]

{ #category : 'finding' }
FmxSQLSymbolResolutionVisitor >> findStoredProcedureNamed: anIdentifier [
	"The next conditional branching is needed because of PostgreSQL treatement of identifiers.
	 If you define an identifier between "", it is case-sensitive, else it is not."
	anIdentifier indexOfFirstUppercaseCharacter > 0
		ifTrue: [ ^ (self model allWithType: FmxSQLStoredProcedure) detect: [ :aFunction | aFunction name = anIdentifier ] ]
		ifFalse: [ ^ (self model allWithType: FmxSQLStoredProcedure) detect: [ :aFunction | aFunction name asLowercase = anIdentifier ] ]
]

{ #category : 'finding' }
FmxSQLSymbolResolutionVisitor >> findTableNamed: anIdentifier [ 
	(anIdentifier isKindOf: FmxSQLTable) ifTrue: [ ^ anIdentifier ].
	^ (self model allWithType: FmxSQLTable) detect: [ :table | table name = anIdentifier ]  .
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> findTableOrViewNamed: identifier [
	| candidates |
	candidates := self tableOrViewCandidatesNamed: identifier.
	candidates size = 1 ifTrue: [ ^ candidates first ].
	candidates ifNotEmpty: [ self warnAmbiguousRelation: identifier candidates: candidates ].
	^ NotFound signalFor: identifier in: candidates
]

{ #category : 'finding' }
FmxSQLSymbolResolutionVisitor >> findTypeNamed: aName [
	^ [ self findTableOrViewNamed: aName ]
		on: NotFound
		do: [ (self model allWithType: FmxSQLType)
				detect: [ :aType | aType name = aName ]
				ifNone: [ (self createEntity: FmxSQLType) name: aName ] ]
]

{ #category : 'finding' }
FmxSQLSymbolResolutionVisitor >> findViewNamed: anIdentifier [
	(anIdentifier isKindOf: FmxSQLView) ifTrue: [ ^ anIdentifier ].
	^ (self model allWithType: FmxSQLView) detect: [ :table | table name = anIdentifier ]
]

{ #category : 'accessing' }
FmxSQLSymbolResolutionVisitor >> function [
	^ function
]

{ #category : 'accessing' }
FmxSQLSymbolResolutionVisitor >> function: anObject [
	function := anObject.
	self currentEntity: function
]

{ #category : 'initialization' }
FmxSQLSymbolResolutionVisitor >> initialiseSolver [
	solver := SRReferencesSolver new
]

{ #category : 'initialization' }
FmxSQLSymbolResolutionVisitor >> initialize [
 super initialize.
 potentialContext := false.
 dynamicPotential := false
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> invalidateLiteralTarget: aNode [

	aNode ifNil: [ ^ self ].
	aNode writeTargets do: [ :target |
		(self literalTargetName: target) ifNotNil: [ :name | self literalBindings at: name put: (Set with: nil) ] ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> isDynamicPlaceholder: aName [
 ^ dynamicValue isNotNil and: [ aName isString and: [
  dynamicValue unresolvedPlaceholders includes: aName ] ]
]

{ #category : 'testing' }
FmxSQLSymbolResolutionVisitor >> isDynamicPlaceholderNode: aNode [
 ^ aNode isNotNil and: [ aNode isIdentifier and: [ self isDynamicPlaceholder: (self visit: aNode) ] ]
]

{ #category : 'testing' }
FmxSQLSymbolResolutionVisitor >> isImplicitVariable: anIdentifier [
	^ #('found' 'others') includes: anIdentifier
]

{ #category : 'testing' }
FmxSQLSymbolResolutionVisitor >> isNewOrOldIdentifier: aPSQIdentifierWithNode [
	^ #('new' 'old') includes: aPSQIdentifierWithNode identifier
]

{ #category : 'visiting-private' }
FmxSQLSymbolResolutionVisitor >> isProjectionVisitResult: anObject [
	"A projection visitor can return a literal, a scope, or no value after recording its dependencies."

	^ anObject isNil or: [
			  anObject == self or: [
					  (anObject isKindOf: FmxSQLEntity) or: [
						  (anObject isKindOf: PSQLASTConstant) or: [ (anObject isKindOf: PSQLASTNull) or: [ anObject isKindOf: SREntityScope ] ] ] ] ]
]

{ #category : 'convenient linking' }
FmxSQLSymbolResolutionVisitor >> linkReferencedEntities: aSRIdentifierWithNode [
	^ self linkReferencedEntities: aSRIdentifierWithNode withQualifiedReference: (self createEntity: FmxSQLNullQualifiedReference)
]

{ #category : 'convenient linking' }
FmxSQLSymbolResolutionVisitor >> linkReferencedEntities: aSRIdentifierWithNode withQualifiedReference: aQualifiedReference [
	|reference|
	reference := aQualifiedReference.
	aSRIdentifierWithNode entity
		ifNotNil: [ 
			reference := reference addReference: (self createReferenceTo: aSRIdentifierWithNode entity from: aSRIdentifierWithNode node) ].
	aSRIdentifierWithNode isLast
		ifFalse: [ self linkReferencedEntities: aSRIdentifierWithNode next withQualifiedReference: reference ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> linkRoutineNamed: routineName inNamespace: namespaceName from: aNode [
 | candidates call |
 candidates := (self model allWithSubTypesOf: FmxSQLStoredProcedure) select: [ :routine |
  routine name = routineName and: [ namespaceName isNil or: [
   routine parentNamespace isNotNil and: [ routine parentNamespace name = namespaceName ] ] ] ].
 candidates ifEmpty: [
  self errorReport addError: (Error new messageText: 'Unresolved routine call: ', routineName).
  ^ self ].
 call := self createReferenceTo: candidates first from: aNode.
 call candidates: candidates asArray.
 candidates size > 1 ifTrue: [ call isPotential: true.
  self errorReport addWarning: (Warning new messageText:
   'Unresolved overload or search_path for ', routineName, ': ', candidates size asString, ' candidates') ].
 ^ call
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> literalBindings [
 ^ literalBindings ifNil: [ literalBindings := Dictionary new ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> literalTargetName: aNode [
	aNode ifNil: [ ^ nil ].
	aNode isIdentifier ifTrue: [ ^ self visit: aNode ].
	aNode isAttributeAccess ifTrue: [ ^ self literalTargetName: aNode accessed ].
	aNode isSubscript ifTrue: [ ^ self literalTargetName: aNode target ].
	^ nil
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> literalWritesIn: aNode excluding: excludedNames do: aBlock [
	| nestedExclusions |
	aNode ifNil: [ ^ self ].
	aNode isAssignment ifTrue: [
		(self literalTargetName: aNode target) ifNotNil: [ :name |
			(excludedNames includes: name) ifFalse: [ aBlock value: name value: aNode toAssign ] ].
		^ self ].
	(aNode isBlock or: [ aNode isExceptionHandler ]) ifTrue: [
		nestedExclusions := excludedNames copy.
		(aNode declarations ifNil: [ #() ]) do: [ :declaration |
			nestedExclusions add: (self literalTargetName: declaration identifier) ].
		aNode statements do: [ :statement | self literalWritesIn: statement excluding: nestedExclusions do: aBlock ].
		aNode isExceptionHandler ifTrue: [ aNode exceptionCases do: [ :handler | self literalWritesIn: handler excluding: nestedExclusions do: aBlock ] ].
		^ self ].
	aNode isForLoop ifTrue: [
		nestedExclusions := excludedNames copy add: (self literalTargetName: aNode target); yourself.
		aNode statements do: [ :statement | self literalWritesIn: statement excluding: nestedExclusions do: aBlock ].
		^ self ].
	(self runtimeWriteTargetsOf: aNode) do: [:target | (self literalTargetName: target) ifNotNil: [:name | (excludedNames includes: name) ifFalse: [aBlock value: name value: nil]]].
aNode childrenDo: [ :child | self literalWritesIn: child excluding: excludedNames do: aBlock ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> mergeLiteralBindings: alternatives [
 | keys merged |
 keys := Set new.
 alternatives do: [ :bindings | keys addAll: bindings keys ].
 merged := Dictionary new.
 keys do: [ :key |
  | values |
  values := Set new.
  alternatives do: [ :bindings |
   values addAll: (bindings at: key ifAbsent: [ Set with: nil ]) ].
  merged at: key put: values ].
 literalBindings := merged
]

{ #category : 'accessing' }
FmxSQLSymbolResolutionVisitor >> model [
	^ model
]

{ #category : 'accessing' }
FmxSQLSymbolResolutionVisitor >> model: anObject [
	model := anObject.
	self initialiseSolver.
	self
		pushEntitiesAsScope: (model allWithType: FmxSQLNamespace) , (model allWithType: FmxSQLTable) , (model allWithType: FmxSQLView)
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> projectedColumnNameFrom: node [
	(node isKindOf: PSQLASTAliasDefinition) ifTrue: [ ^ self visit: node alias ].
	node isAttributeAccess ifTrue: [
		^ self visit: (node attributeIdentifier ifNil: [ node accessed ]) ].
	(node isFunctionCall or: [ node isAggregateFunctionCall ]) ifTrue: [
		^ self visit: (node functionIdentifier isAttributeAccess
			ifTrue: [ node functionIdentifier attributeIdentifier ]
			ifFalse: [ node functionIdentifier ]) ].
	^ nil
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> referenceRelationFrom: aNode [
	| identifier candidates query |
	identifier := self visit: aNode.
	(identifier isNil or: [ self isDynamicPlaceholder: identifier ]) ifTrue: [ ^ nil ].
	candidates := self tableOrViewCandidatesNamed: identifier.
	candidates ifEmpty: [
		self errorReport addError: (Error new messageText: 'Unresolved relation: ' , identifier asString).
		^ nil ].
	candidates size = 1 ifTrue: [
		identifier isString ifTrue: [ self createReferenceTo: candidates first from: aNode ].
		^ candidates first ].
	self warnAmbiguousRelation: identifier candidates: candidates.
	query := (self solver detect: [ :scope | scope entity isKindOf: FmxSQLCRUDQuery ]) entity.
	self useCurrentEntity: query during: [
		candidates do: [ :candidate |
			(self createReferenceTo: candidate from: aNode) isPotential: true ] ].
	^ nil
]

{ #category : 'resolution' }
FmxSQLSymbolResolutionVisitor >> resolveAndLink: identifiers [ 
	self resolve: identifiers.
	self flag: #TODO. "Needs refactoring to remove duplication with #resolveAndLinkSilently:"
	identifiers isLast
		ifFalse: [ self linkReferencedEntities: identifiers. ^ self ].
	
	identifiers entity
		ifNotNil: [ 
			self createReferenceTo: identifiers entity from: identifiers node ].
]

{ #category : 'resolution' }
FmxSQLSymbolResolutionVisitor >> resolveAndLinkSilently: identifiers [ 
	self resolveSilently: identifiers.
	self flag: #TODO. "Needs refactoring to remove duplication with #resolveAndLink:"
	identifiers isLast
		ifFalse: [ self linkReferencedEntities: identifiers. ^ self ].
	
	identifiers entity
		ifNotNil: [ 
			self createReferenceTo: identifiers entity from: identifiers node ].
]

{ #category : 'resolution' }
FmxSQLSymbolResolutionVisitor >> resolveSilently: identifiers [
	self errorReport
		catch: SRReferencesInconsistencies , SRReferencesNotFound
		during: [ self resolve: identifiers ]
]

{ #category : 'visiting-private' }
FmxSQLSymbolResolutionVisitor >> runtimeWriteTargetsOf: aNode [
	"Targets written by SQL execution rather than a statically known expression."

	aNode isIntoClause ifTrue: [ ^ aNode newTable writeTargets ].
	(aNode isArrayLoop or: [ aNode isQueryResultsLoop ]) ifTrue: [ ^ aNode target writeTargets ].
	aNode isCursorFetch ifTrue: [ ^ aNode targets ].
	(aNode isKindOf: PSQLPlpgSQLASTExecuteStatement) ifTrue: [
		^ aNode intoVariable ifNil: [ #(  ) ] ifNotNil: [ :target | target writeTargets ] ].
	(aNode isKindOf: PSQLPlpgSQLASTDiagnostics) ifTrue: [ ^ aNode assignments collect: #key ].
	(aNode isKindOf: PSQLPlpgSQLASTResultInto) ifTrue: [ ^ aNode targets ].
	^ #(  )
]

{ #category : 'testing' }
FmxSQLSymbolResolutionVisitor >> shouldRejectIdentifiers: aPSQIdentifierWithNode [
	^ #('true' 'false' 'array') includes: aPSQIdentifierWithNode identifier
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> tableOrViewCandidatesNamed: identifier [
	(identifier isNil or: [ self isDynamicPlaceholder: identifier ]) ifTrue: [ ^ #() ].
	identifier isString ifFalse: [ ^ { identifier } ].
	commonTableScopes ifNotNil: [
		commonTableScopes reverseDo: [ :scope |
			scope at: identifier ifPresent: [ :table | ^ { table } ] ] ].
	^ ((self model allWithType: FmxSQLTable) , (self model allWithType: FmxSQLView))
		select: [ :table | table name = identifier ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> templatesFor: expression [
 ^ FmxSQLDynamicSQLTemplateEvaluator new templatesFor: expression bindings: (hasUntrackedAliases = true ifTrue: [Dictionary new] ifFalse: [self literalBindings])
]

{ #category : 'visiting-private' }
FmxSQLSymbolResolutionVisitor >> useCurrentEntity: anEntity during: aBlock [
 | previousScopes entityScope |
 previousScopes := self solver scopes copy.
 entityScope := self currentEntity: anEntity.
 [ aBlock value ] on: Error do: [ :error | self solver scopes: previousScopes. error pass ].
 self assert: self solver topScope = entityScope.
 self popScope.
 ^ anEntity
]

{ #category : 'accessing' }
FmxSQLSymbolResolutionVisitor >> view [
	^ view
]

{ #category : 'accessing' }
FmxSQLSymbolResolutionVisitor >> view: anObject [
	view := anObject.
	self currentEntity: anObject
]

{ #category : 'visiting - convenience' }
FmxSQLSymbolResolutionVisitor >> visit: aNode [ 
	^ self visit: aNode thenDo: [:res | res ]
]

{ #category : 'visiting - convenience' }
FmxSQLSymbolResolutionVisitor >> visit: nilOrNode thenDo: aBlockClosure [
	^ nilOrNode ifNotNil: [ ^ aBlockClosure value: (nilOrNode acceptVisitor: self) ]
]

{ #category : 'visiting - convenience' }
FmxSQLSymbolResolutionVisitor >> visitAll: aCollection [
	^ self visitAll: aCollection thenDoForEach: [ :e |  ]
]

{ #category : 'visiting - convenience' }
FmxSQLSymbolResolutionVisitor >> visitAll: aCollection thenDoForEach: aBlockClosure [
	aCollection ifNotNil: [ aCollection do: [ :aNode | self visit: aNode thenDo: aBlockClosure ] ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitConditional: aNode [
 | before outcomes previousPotential |
 before := self literalBindings copy.
 outcomes := OrderedCollection new.
 previousPotential := potentialContext.
 potentialContext := true.
 [
  aNode conditionToStatements do: [ :branch |
   literalBindings := before copy.
   self visit: branch.
   outcomes add: literalBindings copy ].
  literalBindings := before copy.
  self visitAll: aNode elseStatements.
  outcomes add: literalBindings copy.
  self mergeLiteralBindings: outcomes
 ] ensure: [ potentialContext := previousPotential ]
]

{ #category : 'visiting - convenience' }
FmxSQLSymbolResolutionVisitor >> visitExpression: anExpressionNode [
	self flag: #TODO. "Temporary. Quite sure to put that in the top of the context stack"
	^ self visit: anExpressionNode thenDo: [ :res | res ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitLoopDuring: aBlock [
	| before previousPotential after |
	before := self literalBindings copy.
	previousPotential := potentialContext.
	potentialContext := true.
	[ aBlock value.
		after := self literalBindings copy.
		self mergeLiteralBindings: { before. after }
	] ensure: [ potentialContext := previousPotential ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQASTNull: aPSQLASTNull [ 
	^ aPSQLASTNull 
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTAggregateFunctionCall: aNode [
 self linkRoutineNamed: (self visit: aNode functionIdentifier) inNamespace: nil from: aNode.
 self visitAll: aNode expressions.
 self visit: aNode orderByClause
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTAliasDefinition: aPSQLASTAliasDefinition [
	|references referencesDiff visitResult referencesGroup alias|
	references := OrderedCollection new.
	self currentEntity isSelectClause
		ifTrue: [ references := (model allWithSubTypesOf: FmxSQLReference) select: [ :r | r from = self currentEntity ] ].
	visitResult := self visit: aPSQLASTAliasDefinition definition.
	alias := self visit: aPSQLASTAliasDefinition alias.
	
	visitResult "The definition is just a constant..."
		ifNil: [ ^ PSQLConstantToBeAliased alias: alias ].
		
	visitResult class = SREntityScope "The definition is a derived table..."
		ifTrue: [ |query derivedTable|
			query := visitResult entity sqlQuery.
			derivedTable := (self createEntity: FmxSQLDerivedTable)
									sqlQuery: query;
									parentQuery: (self solver peekScopeAtIndex: 3) entity;
									yourself.
			^ PSQLDerivedTableToBeAliasedByColumn alias: alias entity: derivedTable astNode: aPSQLASTAliasDefinition definition ].
	
	referencesDiff := ((model allWithSubTypesOf: FmxSQLReference) select: [ :r | r from = self currentEntity ]) \ references.
	referencesGroup := (self createEntity: FmxSQLReferencesGroup)
									sourceAnchor: (self createSourceAnchorFrom: aPSQLASTAliasDefinition definition);
									references: referencesDiff;
									yourself.
	^ PSQLEntityToBeAliased alias: alias entity: referencesGroup astNode: aPSQLASTAliasDefinition definition
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTAllClause: aPSQLASTAllClause [
	aPSQLASTAllClause childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTAlternativeSelectIntoQuery: aNode [
	^ self visitPSQLASTSelectIntoQuery: aNode
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTArgument: aPSQLASTArgument [
	self flag: #TODO.	"Maybe we can do more with the parameter name in the linking"
	^ self visit: aPSQLASTArgument parameterValue
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTArrayConstructor: aPSQLASTArrayConstructor [
	aPSQLASTArrayConstructor childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTAttributeAccess: aPSQLASTAttributeAccess [
	| identifiers |
	((self isDynamicPlaceholderNode: aPSQLASTAttributeAccess attributeIdentifier) or: [ self isDynamicPlaceholderNode: aPSQLASTAttributeAccess accessed ]) ifTrue: [ ^ nil ]. identifiers := nil.
	self
		visit: aPSQLASTAttributeAccess attributeIdentifier
		thenDo: [ :identifier | identifiers := SRIdentifierWithNode identifier: identifier node: aPSQLASTAttributeAccess attributeIdentifier next: identifiers ].
	self
		visit: aPSQLASTAttributeAccess accessed
		thenDo: [ :identifier | identifiers := SRIdentifierWithNode identifier: identifier node: aPSQLASTAttributeAccess accessed next: identifiers ].

	"We check that the identifier should be ignored (for example true or false)"
	(self shouldRejectIdentifiers: identifiers)
		ifTrue: [ ^ nil ]. self flag: #TODO. "Nil should never be returned..."
	
	((self isNewOrOldIdentifier: identifiers) and: [ self function isTriggerStoredProcedure ])
		ifTrue: [ self ensureNewOrOldLocalVariableWellSetFor: identifiers ].
	
	[ self resolveAndLink: identifiers ]
		on: SRReferencesInconsistencies , SRReferencesNotFound
		do: [ :anError | 
			"new and old are implicit declared variables in stored procedures"
			(self isImplicitVariable: identifiers identifier)
				ifTrue: [ 
					(self createEntity: FmxSQLLocalVariable)
						name: identifiers identifier;
						parentBehaviouralEntity: self function.
					self resolveAndLinkSilently: identifiers ]
				ifFalse: [ self errorReport addError: anError ] ].
	
	^ identifiers targetEntity
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTBinaryOperator: aPSQLASTBinaryOperator [
	aPSQLASTBinaryOperator childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTCaseExpression: aPSQLASTCaseExpression [
	aPSQLASTCaseExpression childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTCaseToExpression: aPSQLASTCaseToExpression [
	aPSQLASTCaseToExpression childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTCastExpression: aPSQLASTCastExpression [ 
	aPSQLASTCastExpression childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTColumnDefinition: aPSQLASTColumnDefinition [
	self flag: #TODO.	"ask for column definition representation in model"
	self visit: aPSQLASTColumnDefinition columnName.
	self visit: aPSQLASTColumnDefinition type
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTCompositeValue: aPSQLASTCompositeValue [
	aPSQLASTCompositeValue childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTConditionToExpression: aPSQLASTConditionToExpression [
	aPSQLASTConditionToExpression childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTConditionalExpression: aPSQLASTConditionalExpression [
	aPSQLASTConditionalExpression conditionsToExpressions
		do: [ :aConditionToExpresion | 
			self visitExpression: aConditionToExpresion condition.
			self visitExpression: aConditionToExpresion expression ].
	self visitExpression: aPSQLASTConditionalExpression elseExpression
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTConfigurationStatement: aNode [
	"Configuration values are not SQL expressions. Session context is not inferred."

	| name |
	name := aNode sourceCode copyFrom: aNode setting startPosition to: aNode setting endPosition.
	name asLowercase = 'search_path' ifTrue: [
		Warning signal: 'SET search_path is recorded but its session-dependent resolution context is not inferred' ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTConflictAction: aPSQLASTConflictAction [
	aPSQLASTConflictAction childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTCursorParameter: aPSQLASTCursorParameter [
	| parameter |
	parameter := self createEntity: FmxSQLCursorParameter from: aPSQLASTCursorParameter.
	parameter
		name: (self visit: aPSQLASTCursorParameter parameterName);
		type: (self findTypeNamed: (self visit: aPSQLASTCursorParameter type));
		parentBehaviouralEntity: self currentEntity.
	^ parameter
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTDefaultValue: aPSQLASTDefaultValue [
	aPSQLASTDefaultValue childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTDefaultValues: aPSQLASTDefaultValues [
	aPSQLASTDefaultValues childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTDeleteQuery: aPSQLASTDeleteQuery [
 ^ self withCommonTableScopeDuring: [ self analysePSQLASTDeleteQuery: aPSQLASTDeleteQuery ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTDistinctClause: aNode [
 aNode childrenDo: [ :child | self visit: child ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTExceptClause: aNode [
 self useCurrentEntity: (self createClause: FmxSQLExceptClause from: aNode)
  during: [ aNode childrenDo: [ :child | self visit: child ] ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTExceptionCase: aPSQLASTExceptionCase [
	self visit: aPSQLASTExceptionCase exception.
	self visitAll: aPSQLASTExceptionCase statements
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTExceptionHandler: aNode [
	| previousPotential |
	previousPotential := potentialContext.
	potentialContext := true.
	[
		self withLiteralDeclarations: aNode declarations during: [
			| prefixes normalExit handlerEntry outcomes |
			prefixes := OrderedCollection with: self literalBindings copy.
			aNode statements do: [ :statement |
				self visit: statement.
				prefixes add: self literalBindings copy ].
			normalExit := self literalBindings copy.
			self mergeLiteralBindings: prefixes.
			self widenLiteralBindingsFor: aNode statements.
			handlerEntry := self literalBindings copy.
			outcomes := OrderedCollection with: normalExit.
			aNode exceptionCases do: [ :handler |
				literalBindings := handlerEntry copy.
				self visit: handler.
				outcomes add: self literalBindings copy ].
			self mergeLiteralBindings: outcomes ]
	] ensure: [ potentialContext := previousPotential ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTExpressionDecoration: aNode [

	aNode childrenDo: [ :child | self visit: child ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTExtractFunctionCall: aPSQLASTExtractFunctionCall [
	^ self visit: aPSQLASTExtractFunctionCall parameter
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTFetchClause: aNode [
 self useCurrentEntity: (self createClause: FmxSQLLimitClause from: aNode)
  during: [ aNode childrenDo: [ :child | self visit: child ] ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTForClause: aPSQLASTForClause [
	aPSQLASTForClause childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTFromClause: aPSQLASTFromClause [
	| fromScope |
	self
		useCurrentEntity: (self createClause: FmxSQLFromClause from: aPSQLASTFromClause)
		during: [ self visitAll: aPSQLASTFromClause items.
			fromScope := self solver topScope ].
	^ fromScope
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTFromClauseItemType1: aNode [
	| table alias |
	table := self referenceRelationFrom: aNode tableName.
	table ifNil: [ ^ self ].
	aNode alias ifNotNil: [
		alias := self createFmxSQLAliasNamed: (self visit: aNode alias) forCurrentEntity: table nodeForReference: aNode tableName.
		self solver defineAliasInCurrentScope: alias for: table ].
	(aNode columnAliases ifNil: [ #() ]) ifNotEmpty: [
		alias ifNil: [
			alias := self createFmxSQLAliasNamed: table name forCurrentEntity: table nodeForReference: aNode tableName.
			self solver defineAliasInCurrentScope: alias for: table ].
		self visitAll: aNode columnAliases thenDoForEach: [ :columnName |
			(self createEntity: FmxSQLColumnAlias) name: columnName; columnsContainerAlias: alias ] ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTFromClauseItemType2: aNode [
 | alias query derivedTable fmxAlias parent |
 alias := self visit:aNode alias.
 parent := (self solver detect:[:scope | scope entity isKindOf:FmxSQLCRUDQuery]) entity.
 query := (self visit:aNode valuesOrSelect) entity sqlQuery.
 derivedTable := query derivedTableDefining ifNil:[
  (self createEntity:FmxSQLDerivedTable) sqlQuery:query; parentQuery:parent; yourself].
 fmxAlias := self createFmxSQLAliasNamed:alias forCurrentEntity:derivedTable nodeForReference:aNode valuesOrSelect.
 self visitAll:aNode columnAliases thenDoForEach:[:name |
  (self createEntity:FmxSQLColumnAlias) name:name; columnsContainerAlias:fmxAlias]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTFromClauseItemType3: aPSQLASTFromClauseItemType3 [
	aPSQLASTFromClauseItemType3 childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTFromClauseItemType4: aPSQLASTFromClauseItemType4 [
	aPSQLASTFromClauseItemType4 childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTFromClauseItemType5: aPSQLASTFromClauseItemType5 [
	aPSQLASTFromClauseItemType5 childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTFromClauseItemType6: aPSQLASTFromClauseItemType6 [
	self visit: aPSQLASTFromClauseItemType6 leftFromItem.
	self visit: aPSQLASTFromClauseItemType6 rightFromItem.
	self visit: aPSQLASTFromClauseItemType6 joinCondition.
	self visit: aPSQLASTFromClauseItemType6 usingList.
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTFromClauseItemType7: aPSQLASTFromClauseItemType7 [
	aPSQLASTFromClauseItemType7 childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTFunctionCall: aNode [
 | identifier namespaceName routineName |
 identifier := aNode functionIdentifier.
 identifier isAttributeAccess
  ifTrue: [
   namespaceName := self visit: identifier accessed.
   routineName := self visit: identifier attributeIdentifier ]
  ifFalse: [ routineName := self visit: identifier ].
 self linkRoutineNamed: routineName inNamespace: namespaceName from: aNode.
 self visitAll: aNode argumentsList.
 self visitAll: aNode argumentsDictionary values
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTGroupByClause: aPSQLASTGroupByClause [
	self
		useCurrentEntity: (self createClause: FmxSQLGroupByClause from: aPSQLASTGroupByClause)
		during: [ self visitAll: aPSQLASTGroupByClause expressions ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTHavingClause: aNode [
 self useCurrentEntity: (self createClause: FmxSQLHavingClause from: aNode)
  during: [ aNode childrenDo: [ :child | self visit: child ] ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTIdentifier: aPSQLASTIdentifier [
	| identifier |
	identifier := aPSQLASTIdentifier identifier.
	^ (identifier first = $" and: identifier last = $")
		ifTrue: [ identifier withoutQuoting ]
		ifFalse: [ identifier asLowercase ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTInsertQuery: aPSQLASTInsertQuery [
 ^ self withCommonTableScopeDuring: [ self analysePSQLASTInsertQuery: aPSQLASTInsertQuery ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTIntersectClause: aNode [
 self useCurrentEntity: (self createClause: FmxSQLIntersectClause from: aNode)
  during: [ aNode childrenDo: [ :child | self visit: child ] ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTIntoClause: aNode [

	aNode newTable writeTargets do: [ :target | self invalidateLiteralTarget: target ].
	^ self visit: aNode newTable
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTLimitClause: aPSQLASTLimitClause [
	self
		useCurrentEntity: (self createClause: FmxSQLLimitClause from: aPSQLASTLimitClause)
		during: [ self visit: aPSQLASTLimitClause limit ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTNumericConstant: aPSQLASTNumericConstant [
	(aPSQLASTNumericConstant content asNumber )
	"Do nothing, we ignore the content of the constant, just check that it is a number"
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTOffsetClause: aNode [
 self useCurrentEntity: (self createClause: FmxSQLLimitClause from: aNode)
  during: [ aNode childrenDo: [ :child | self visit: child ] ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTOnConflictClause: aNode [
 self useCurrentEntity: (self createClause: FmxSQLOnConflictClause from: aNode)
  during: [ aNode childrenDo: [ :child | self visit: child ] ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTOrderByClause: aPSQLASTOrderByClause [
	self
		useCurrentEntity: (self createClause: FmxSQLOrderByClause from: aPSQLASTOrderByClause)
		during: [ self visitAll: aPSQLASTOrderByClause items ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTOrderByClauseItem: aPSQLASTOrderByClauseItem [
	aPSQLASTOrderByClauseItem childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTParenthesedExpression: aPSQLASTParenthesedExpression [
	^ self visit: aPSQLASTParenthesedExpression expression
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTPostfixOperator: aPSQLASTPostfixOperator [
	aPSQLASTPostfixOperator childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTPrefixOperator: aPSQLASTPrefixOperator [
	aPSQLASTPrefixOperator childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTReturningClause: aNode [
 self useCurrentEntity: (self createClause: FmxSQLReturningClause from: aNode)
  during: [ aNode childrenDo: [ :child | self visit: child ] ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTSelectIntoQuery: aPSQLASTSelectIntoQuery [
	|toReturn recordLocalVariable |
	toReturn := self visitPSQLASTSelectQuery: aPSQLASTSelectIntoQuery.
	recordLocalVariable := self visit: aPSQLASTSelectIntoQuery intoClause.
	recordLocalVariable class = FmxSQLRecordLocalVariable
		ifFalse: [ ^ toReturn ].
	recordLocalVariable
		queryBoundTo: toReturn entity sqlQuery.
	^ toReturn
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTSelectQuery: aPSQLASTSelectQuery [
 ^ self withCommonTableScopeDuring: [ self analysePSQLASTSelectQuery: aPSQLASTSelectQuery ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTSelectWhereClause: aPSQLASTSelectWhereClause [
	| whereClause |
	whereClause := self createEntity: FmxSQLWhereClause from: aPSQLASTSelectWhereClause.
	whereClause sqlQuery: self currentEntity.
	self
		useCurrentEntity: whereClause
		during: [ self visit: aPSQLASTSelectWhereClause condition ].
	^ whereClause
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTSetClause: aPSQLASTSetClause [
	aPSQLASTSetClause childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTSetClauseItemType1: aPSQLASTSetClauseItemType1 [
	aPSQLASTSetClauseItemType1 childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTSetClauseItemType2: aPSQLASTSetClauseItemType2 [
	aPSQLASTSetClauseItemType2 childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTSetClauseItemType3: aPSQLASTSetClauseItemType3 [
	aPSQLASTSetClauseItemType3 childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTStringConstant: aPSQLASTStringConstant [
	"Ignoring constants for now".
	^ aPSQLASTStringConstant 
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTStringToTypeConversionCommand: aNode [
 self visit:aNode stringConstant
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTSubscript: aPSQLASTSubscript [
	self visit: aPSQLASTSubscript target.
	self visit: aPSQLASTSubscript subscriptExpression
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTTableAlias: aPSQLASTTableAlias [
	aPSQLASTTableAlias childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTTargetList: aNode [

	self visitAll: aNode targets
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTUnionClause: aPSQLASTUnionClause [
	self
		useCurrentEntity: (self createClause: FmxSQLUnionClause from: aPSQLASTUnionClause)
		during: [ self visit: aPSQLASTUnionClause selectQuery ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTUpdateDeleteWhereClause: aPSQLASTUpdateDeleteWhereClause [
	| whereClause |
	whereClause := self createClause: FmxSQLWhereClause from: aPSQLASTUpdateDeleteWhereClause.
	self
		useCurrentEntity: whereClause
		during: [ self visit: aPSQLASTUpdateDeleteWhereClause condition.
			self visit: aPSQLASTUpdateDeleteWhereClause currentOfCursor ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTUpdateQuery: aPSQLASTUpdateQuery [
 ^ self withCommonTableScopeDuring: [ self analysePSQLASTUpdateQuery: aPSQLASTUpdateQuery ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTUsingClause: aPSQLASTUsingClause [
	| usingScope |
	self
		useCurrentEntity: (self createClause: FmxSQLUsingClause from: aPSQLASTUsingClause)
		during: [ usingScope := self solver topScope.
			self visitAll: aPSQLASTUsingClause list ].
	^ usingScope
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTValuesClause: aPSQLASTValuesClause [
	self
		useCurrentEntity: (self createClause: FmxSQLValuesClause from: aPSQLASTValuesClause)
		during: [ self visit: aPSQLASTValuesClause values ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTValuesCommand: aPSQLASTValuesCommand [
	self visitAll: aPSQLASTValuesCommand values.
	^ PSQLASTValuesNullObject new
		mooseModel: model;
		yourself
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTWhenExpression: aPSQLASTWhenExpression [ 
	^ self visit: aPSQLASTWhenExpression expression
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTWildCard: aPSQLASTWildCard [
	"Here we will create a reference on each accessible entities at the current scope"

	(self solver peekScopeAtIndex: 2) reachableEntities
		do: [ :aReachableEntity | self createReferenceTo: aReachableEntity from: aPSQLASTWildCard ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLASTWithClause: aNode [
	| scope tables |
	scope := commonTableScopes last.
	tables := aNode queries collect: [ :query | | table |
		table := (self createEntity: FmxSQLDerivedTable)
			name: (self visit: query alias identifier);
			parentQuery: self currentEntity;
			yourself.
		(self commonTableColumnNamesFor: query) do: [ :name |
			(self createEntity: FmxSQLColumn) name: name; columnsContainer: table ].
		table ].
	aNode isRecursive ifTrue: [ tables do: [ :table | scope at: table name put: table ] ].
	aNode queries with: tables do: [ :query :table |
		self useCurrentEntity: table during: [ self visit: query ].
		scope at: table name put: table ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTAliasDeclaration: aPSQLPlpgSQLASTAliasDeclaration [
	aPSQLPlpgSQLASTAliasDeclaration childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTArrayLoop: aNode [
	self visit: aNode arrayExpression.
	self widenLiteralBindingsFor: aNode statements.
	self visitLoopDuring: [
		self invalidateLiteralTarget: aNode target.
		self visitAll: aNode statements ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTAssignment: aPSQLPlpgSQLASTAssignment [
	self visit: aPSQLPlpgSQLASTAssignment toAssign.
 aPSQLPlpgSQLASTAssignment target isIdentifier ifTrue: [
  self bindIdentifier: aPSQLPlpgSQLASTAssignment target toExpression: aPSQLPlpgSQLASTAssignment toAssign ].
	self flag: #TODO.	"aPSQLPlpgSQLASTAssignment target can be an expression of any kind. The problem is when the expression is only an Identifier because it is not yet referenced."
	self
		visit: aPSQLPlpgSQLASTAssignment target
		thenDo: [ :res | 
			res isString
				ifTrue: [ self resolveAndLinkSilently: (SRIdentifierWithNode identifier: res node: aPSQLPlpgSQLASTAssignment target) ] ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTBlock: aNode [
	self withLiteralDeclarations: aNode declarations during: [ self visitAll: aNode statements ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTBlockLabel: aPSQLPlpgSQLASTBlockLabel [
	aPSQLPlpgSQLASTBlockLabel childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTCall: aNode [
 self visit: aNode functionCall.
 aNode functionCall argumentsList do: [:argument | self invalidateLiteralTarget: argument].
 aNode functionCall argumentsDictionary valuesDo: [:argument | self invalidateLiteralTarget: argument]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTCasesToStatements: aPSQLPlpgSQLASTCasesToStatements [
	aPSQLPlpgSQLASTCasesToStatements childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTClassicDeclaration: aPSQLPlpgSQLASTClassicDeclaration [
	| variableClass variable type |
	type := self visit: aPSQLPlpgSQLASTClassicDeclaration type.
	variableClass := type name = 'record'
							ifTrue: [ FmxSQLRecordLocalVariable ]
							ifFalse: [ FmxSQLLocalVariable ].
	variable := self createEntity: variableClass from: aPSQLPlpgSQLASTClassicDeclaration identifier.
	variable type: type.
	variable parentBehaviouralEntity: self function.
	self visit: aPSQLPlpgSQLASTClassicDeclaration defaultExpression.
	self
		visit: aPSQLPlpgSQLASTClassicDeclaration identifier
		thenDo: [ :name | variable name: name ].
	self bindIdentifier: aPSQLPlpgSQLASTClassicDeclaration identifier toExpression: aPSQLPlpgSQLASTClassicDeclaration defaultExpression. ^ variable
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTConditionToStatements: aPSQLPlpgSQLASTConditionToStatements [
	aPSQLPlpgSQLASTConditionToStatements childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTContinue: aPSQLPlpgSQLASTContinue [
	aPSQLPlpgSQLASTContinue childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTCopyTypeDeclaration: aPSQLPlpgSQLASTCopyTypeDeclaration [
	| variable |
	variable := self createEntity: FmxSQLLocalVariable from: aPSQLPlpgSQLASTCopyTypeDeclaration identifier.
	variable parentBehaviouralEntity: self function.
	self visit: aPSQLPlpgSQLASTCopyTypeDeclaration accessToCopyType thenDo: [ :accessed | variable type: accessed type ].
	self visit: aPSQLPlpgSQLASTCopyTypeDeclaration identifier thenDo: [ :name | variable name: name ].
	^ variable
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTCursorClose: aPSQLPlpgSQLASTCursorClose [
	aPSQLPlpgSQLASTCursorClose childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTCursorDeclaration: aPSQLPlpgSQLASTCursorDeclaration [
	| localVariable cursor |
	localVariable := self createEntity: FmxSQLLocalVariable from: aPSQLPlpgSQLASTCursorDeclaration identifier.
	self
		visit: aPSQLPlpgSQLASTCursorDeclaration identifier
		thenDo: [ :variableName | localVariable name: variableName ].
	localVariable type: (self findTypeNamed: 'refcursor').
	localVariable parentBehaviouralEntity: self currentEntity.
	cursor := self createEntity: FmxSQLCursor from: aPSQLPlpgSQLASTCursorDeclaration.
	cursor parentBehaviouralEntity: self currentEntity.
	self createReferenceTo: cursor from: aPSQLPlpgSQLASTCursorDeclaration.
	self
		useCurrentEntity: cursor
		during: [ self
				visitAll: aPSQLPlpgSQLASTCursorDeclaration arguments.
			self visit: aPSQLPlpgSQLASTCursorDeclaration selectQuery ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTCursorDelete: aPSQLPlpgSQLASTCursorDelete [
	aPSQLPlpgSQLASTCursorDelete childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTCursorFetch: aNode [
	self visit: aNode cursorIdentifier.
	self visitAll: aNode targets.
	aNode targets do: [ :target | self invalidateLiteralTarget: target ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTCursorFetchDirection: aPSQLPlpgSQLASTCursorFetchDirection [
	aPSQLPlpgSQLASTCursorFetchDirection childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTCursorMove: aPSQLPlpgSQLASTCursorMove [
	aPSQLPlpgSQLASTCursorMove childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTCursorMoveDirection: aPSQLPlpgSQLASTCursorMoveDirection [
	aPSQLPlpgSQLASTCursorMoveDirection childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTCursorOpen: aPSQLPlpgSQLASTCursorOpen [
	self visit: aPSQLPlpgSQLASTCursorOpen cursorIdentifier.
	self visitAll: aPSQLPlpgSQLASTCursorOpen arguments
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTCursorOpenForQuery: aPSQLPlpgSQLASTCursorOpenForQuery [
	| cursor |
	self
		visit: aPSQLPlpgSQLASTCursorOpenForQuery cursorIdentifier
		thenDo: [ :cursVar | 
			self
				resolveAndLinkSilently:
					(SRIdentifierWithNode
						identifier: cursVar
						node: aPSQLPlpgSQLASTCursorOpenForQuery cursorIdentifier) ].
	cursor := self createEntity: FmxSQLCursor from: aPSQLPlpgSQLASTCursorOpenForQuery.
	self createReferenceTo: cursor from: aPSQLPlpgSQLASTCursorOpenForQuery.
	self
		useCurrentEntity: cursor
		during: [ self visit: aPSQLPlpgSQLASTCursorOpenForQuery selectQuery ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTCursorStatement: aPSQLPlpgSQLASTCursorStatement [
	aPSQLPlpgSQLASTCursorStatement childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTDiagnostics: aNode [

	aNode assignments do: [ :assignment |
			self invalidateLiteralTarget: assignment key.
			self visit: assignment key ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTForLoop: aNode [
	| variable scope name previous |
	name := self literalTargetName: aNode target.
	previous := self literalBindings at: name ifAbsent: [ nil ].
	self visit: aNode fromExpression.
	self visit: aNode toExpression.
	variable := PSQLASTIgnoredLocalVariableNullObject new name: name; yourself.
	self solver pushEntityAsScope: variable.
	scope := self solver topScope.
	[
		self invalidateLiteralTarget: aNode target.
		self widenLiteralBindingsFor: aNode statements.
		self visitLoopDuring: [
			self invalidateLiteralTarget: aNode target.
			self visitAll: aNode statements ]
	] ensure: [
		self solver removeScope: scope.
		previous ifNil: [ literalBindings removeKey: name ifAbsent: [ ] ] ifNotNil: [ literalBindings at: name put: previous ] ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTIf: aNode [
 self visitConditional: aNode
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTLoop: aNode [
	self widenLiteralBindingsFor: aNode statements.
	self visitLoopDuring: [ self visitAll: aNode statements ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTPerform: aNode [
 self visit: aNode query
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTPositionalParameter: aPSQLPlpgSQLASTPositionalParameter [
	aPSQLPlpgSQLASTPositionalParameter childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTQueryResultsLoop: aNode [
	self visit: aNode query.
	self widenLiteralBindingsFor: aNode statements.
	self visitLoopDuring: [
		self invalidateLiteralTarget: aNode target.
		self visitAll: aNode statements ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTRaiseStatement: aPSQLPlpgSQLASTRaiseStatement [
	aPSQLPlpgSQLASTRaiseStatement childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTRecordDeclaration: aPSQLPlpgSQLASTRecordDeclaration [
	aPSQLPlpgSQLASTRecordDeclaration childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTResultInto: aNode [

	self visit: aNode query.
	aNode targets do: [ :target |
			self invalidateLiteralTarget: target.
			self visit: target ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTReturnStatement: aNode [
 self visit: aNode expression.
 self visit: aNode query.
 self visit: aNode queryExecute.
 self visitAll: aNode usingExpressions.
 aNode queryExecute ifNotNil: [ :expression | self analyseDynamicExpression: expression ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTRowTypeDeclaration: aNode [

	| variable |
	variable := self createEntity: FmxSQLLocalVariable from: aNode identifier.
	variable
		name: (self visit: aNode identifier);
		parentBehaviouralEntity: self function;
		type: (self referenceRelationFrom: aNode tableIdentifier).
	^ variable
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTSearchedCase: aNode [
 self visit: aNode searchedExpression.
 self visitConditional: aNode
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTSimpleCase: aNode [
 self visitConditional: aNode
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTType: aPSQLPlpgSQLASTType [
	self flag: #TODO.	"consider size and dimensions"
	^ self visit: aPSQLPlpgSQLASTType identifier thenDo: [ :typeName | self findTypeNamed: typeName ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTWhileLoop: aNode [
	self widenLiteralBindingsFor: aNode statements.
	self visitLoopDuring: [
		self visit: aNode condition.
		self visitAll: aNode statements ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLCursorUpdate: aPSQLPlpgSQLCursorUpdate [
	aPSQLPlpgSQLCursorUpdate childrenDo: [:aChild | aChild acceptVisitor: self]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQPlpgSQLASTExit: aPSQLPlpgSQLASTExit [
	^ self visit: aPSQLPlpgSQLASTExit booleanExpression thenDo: [ :res |  ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> warnAmbiguousRelation: identifier candidates: candidates [
	self errorReport addWarning: (Warning new messageText:
		'Ambiguous relation without a known search_path: ' , identifier , ' (' , candidates size asString , ' candidates)')
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> widenLiteralBindingsFor: statements [
	"Retain entry and literal write alternatives; nil accounts for later iterations and unsupported values."
	statements do: [ :statement |
		self literalWritesIn: statement excluding: Set new do: [ :name :expression |
			| values |
			values := (self literalBindings at: name ifAbsent: [ Set with: nil ]) copy.
			expression ifNotNil: [ values addAll: (self templatesFor: expression) ].
			values add: nil.
			literalBindings at: name put: values ] ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> withCommonTableScopeDuring: aBlock [
 commonTableScopes ifNil: [ commonTableScopes := OrderedCollection new ].
 commonTableScopes addLast: Dictionary new.
 ^ aBlock ensure: [ commonTableScopes removeLast ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> withLiteralDeclarations: declarations during: aBlock [
 | previous |
 ((declarations ifNil: [#()]) anySatisfy: #isAliasDeclaration) ifFalse: [ ^ self withTrackedLiteralDeclarations: declarations during: aBlock ].
 previous := hasUntrackedAliases.
 hasUntrackedAliases := true.
 self errorReport addWarning: (Warning new messageText: 'Variable aliases prevent reliable literal propagation in this block; fixed SQL fragments are still analysed').
 [ self withTrackedLiteralDeclarations: declarations during: aBlock ] ensure: [
 hasUntrackedAliases := previous.
 literalBindings keysDo: [:key | literalBindings at:key put:(Set with:nil)] ]
]

{ #category : 'visiting-private' }
FmxSQLSymbolResolutionVisitor >> withTrackedLiteralDeclarations: declarations during: aBlock [
	| before names |
	before := self literalBindings copy.
	names := (declarations ifNil: [ #() ]) collect: [ :declaration | self literalTargetName: declaration identifier ].
	[
		declarations ifNotNil: [ declarations do: [ :declaration |
			self invalidateLiteralTarget: declaration identifier.
			self visit: declaration ] ].
		aBlock value
	] ensure: [
		names do: [ :name |
			before at: name
				ifPresent: [ :values | literalBindings at: name put: values ]
				ifAbsent: [ literalBindings removeKey: name ifAbsent: [ ] ] ] ]
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTCursorOpenForExecute: aNode [
 self visit: aNode executeStatement.
 self visitAll: aNode usingExpressions.
 self analyseDynamicExpression: aNode executeStatement
]

{ #category : 'visiting' }
FmxSQLSymbolResolutionVisitor >> visitPSQLPlpgSQLASTExecuteStatement: aNode [
	self visit: aNode commandExpression.
	self visitAll: aNode usingExpressions.
	[ self analyseDynamicExpression: aNode commandExpression ] ensure: [ self invalidateLiteralTarget: aNode intoVariable ]
]
