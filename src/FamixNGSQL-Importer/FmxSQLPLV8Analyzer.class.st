"
Conservative AST analysis of PLV8. Reuses PetitParser SQL resolution; never executes JavaScript or database code.
"
Class {
	#name : 'FmxSQLPLV8Analyzer',
	#superclass : 'JSProgramNodeVisitor',
	#instVars : [
		'model',
		'routine',
		'errorReport',
		'scopes',
		'functionScope',
		'offset',
		'potentialContext',
		'source'
	],
	#category : 'FamixNGSQL-Importer-PLV8',
	#package : 'FamixNGSQL-Importer',
	#tag : 'PLV8'
}

{ #category : 'instance creation' }
FmxSQLPLV8Analyzer class >> model: aModel routine: aRoutine errorReport: aReport [

	^ self new
		  model: aModel;
		  routine: aRoutine;
		  errorReport: aReport;
		  yourself
]

{ #category : 'analysis' }
FmxSQLPLV8Analyzer >> analyse [

	| wrapper ast |
	source := routine source.
	wrapper := 'function __fmx_plv8__(){'.
	offset := wrapper size.
	ast := JSParser parse: (String streamContents: [ :stream | stream << wrapper << source << String lf << '}' ]).
	scopes := OrderedCollection with: Dictionary new.
	functionScope := scopes first.
	potentialContext := false.
	routine parameters do: [ :parameter | functionScope at: parameter name put: nil ].
	self predeclareVarsIn: ast items first statements.
	self visitStatements: ast items first statements.
]

{ #category : 'analysis' }
FmxSQLPLV8Analyzer >> analyseSQL: values at: aNode [

	values do: [ :value |
			| visitor |
			visitor := FmxSQLSymbolResolutionVisitor model: model function: routine errorReport: errorReport.
			visitor
				dynamicValue: value
				sourceNode: (self rangeOf: aNode)
				potential: (potentialContext or: [ values size > 1 or: [ value isResolved not ] ]).
			[ (PostgreSQLParser parseSQLFunctionBody: value text) acceptVisitor: visitor ]
				on: PSQLParseError
				do: [ :error | self warning: 'Embedded SQL could not be parsed: ' , error messageText at: aNode ].
			value isResolved ifFalse: [ self warning: 'Embedded SQL has unresolved runtime placeholders' at: aNode ] ]
]

{ #category : 'analysis' }
FmxSQLPLV8Analyzer >> apiMethod: expression [

	(expression isKindOf: JSNamedPropertyExpressionNode) ifFalse: [ ^ nil ].
	(expression expression isKindOf: JSNameExpressionNode) ifFalse: [ ^ nil ].
	expression expression name value = 'plv8' ifFalse: [ ^ nil ].
	(scopes anySatisfy: [ :scope | scope includesKey: 'plv8' ]) ifTrue: [ ^ nil ].
	^ expression name value
]

{ #category : 'analysis' }
FmxSQLPLV8Analyzer >> assign: name value: value [

	scopes reverseDo: [ :scope | (scope includesKey: name) ifTrue: [ ^ scope at: name put: value ] ].
	^ functionScope at: name put: value
]

{ #category : 'analysis' }
FmxSQLPLV8Analyzer >> bindingFor: name [

	scopes reverseDo: [ :scope | (scope includesKey: name) ifTrue: [ ^ scope at: name ] ].
	^ nil
]

{ #category : 'analysis' }
FmxSQLPLV8Analyzer >> branch: firstBlock or: secondBlock at: aNode [

	| original firstState secondState oldPotential firstValue secondValue |
	original := self copyScopes.
	oldPotential := potentialContext.
	potentialContext := true.
	[
		firstValue := firstBlock value.
		firstState := self copyScopes.
		scopes := original collect: #copy.
		functionScope := scopes first.
		secondValue := secondBlock value.
		secondState := self copyScopes.
		scopes := original.
		functionScope := scopes first.
		1 to: scopes size do: [ :index |
				((firstState at: index) keys union: (secondState at: index) keys) do: [ :name |
						(scopes at: index) at: name put: (self
								 mergeValue: ((firstState at: index) at: name ifAbsent: [ nil ])
								 with: ((secondState at: index) at: name ifAbsent: [ nil ])
								 at: aNode) ] ] ] ensure: [ potentialContext := oldPotential ].
	^ self mergeValue: firstValue with: secondValue at: aNode
]

{ #category : 'analysis' }
FmxSQLPLV8Analyzer >> concatenate: left with: right at: aNode [

	| values |
	values := OrderedCollection new.
	(self strings: left at: aNode) do: [ :a | (self strings: right at: aNode) do: [ :b | values add: a , b ] ].
	^ values asArray
]

{ #category : 'analysis' }
FmxSQLPLV8Analyzer >> copyScopes [

	^ scopes collect: #copy
]

{ #category : 'analysis' }
FmxSQLPLV8Analyzer >> declarePattern: aNode in: dictionary [

	aNode ifNil: [ ^ self ].
	(aNode isKindOf: JSNameExpressionNode)
		ifTrue: [ dictionary at: aNode name value put: nil ]
		ifFalse: [ aNode sortedChildren do: [ :child | self declarePattern: child in: dictionary ] ]
]

{ #category : 'accessing' }
FmxSQLPLV8Analyzer >> errorReport [

	^ errorReport
]

{ #category : 'accessing' }
FmxSQLPLV8Analyzer >> errorReport: aReport [

	errorReport := aReport
]

{ #category : 'analysis' }
FmxSQLPLV8Analyzer >> functionCandidates: name [

	| signatureStart qualified signature call identifier visitor routineName namespace |
	signatureStart := name indexOf: $(.
	qualified := signatureStart = 0
		             ifTrue: [ name trimBoth ]
		             ifFalse: [ (name first: signatureStart - 1) trimBoth ].
	signature := signatureStart = 0
		             ifTrue: [ nil ]
		             ifFalse: [
				             name last = $) ifFalse: [ ^ #(  ) ].
				             name copyFrom: signatureStart + 1 to: name size - 1 ].
	[
		call := (PostgreSQLParser parseSelectQuery: (String streamContents: [ :stream | stream << 'SELECT ' << qualified << '()' ]))
			        columnsAndAliasesSelected first ]
		on: PSQLParseError
		do: [ :error | ^ #(  ) ].
	call isFunctionCall ifFalse: [ ^ #(  ) ].
	identifier := call functionIdentifier.
	visitor := FmxSQLSymbolResolutionVisitor model: model function: routine.
	identifier isAttributeAccess
		ifTrue: [
				namespace := visitor visit: identifier accessed.
				routineName := visitor visit: identifier attributeIdentifier ]
		ifFalse: [ routineName := visitor visit: identifier ].
	^ (model allWithSubTypesOf: FmxSQLStoredProcedure) select: [ :candidate |
			  candidate languageName = 'plv8' and: [
					  candidate name = routineName and: [
							  (namespace isNil or: [ candidate parentNamespace isNotNil and: [ candidate parentNamespace name = namespace ] ]) and: [
								  signature isNil or: [ self signature: signature matches: candidate ] ] ] ] ]
]

{ #category : 'analysis' }
FmxSQLPLV8Analyzer >> invalidateBindings [

	scopes do: [ :scope | scope keysDo: [ :name | scope at: name put: nil ] ]
]

{ #category : 'analysis' }
FmxSQLPLV8Analyzer >> linkFunction: handle at: aNode [

	| candidates call |
	candidates := OrderedCollection new.
	handle values select: #isResolved thenDo: [ :value | candidates addAll: (self functionCandidates: value text) ].
	candidates := candidates asSet asArray.
	candidates ifEmpty: [ ^ self warning: 'Function call target could not be resolved' at: aNode ].
	call := FmxSQLStoredProcedureCall new
		        mooseModel: model;
		        sender: routine;
		        candidates: candidates;
		        isDynamic: true;
		        isPotential:
			        (potentialContext or: [ candidates size > 1 or: [ handle values anySatisfy: [ :value | value isResolved not ] ] ]);
		        analysisSource: 'plv8-find-function';
		        sourceAnchorIsExact: true;
		        sourceAnchor: (FmxSQLEntitySourceAnchor new
				         mooseModel: model;
				         entity: routine;
				         start: (self rangeOf: aNode) startPosition;
				         end: (self rangeOf: aNode) endPosition;
				         yourself);
		        yourself.
	candidates size > 1 ifTrue: [ self warning: 'Ambiguous function overload or search_path' at: aNode ].
	^ call
]

{ #category : 'analysis' }
FmxSQLPLV8Analyzer >> mergeValue: first with: second at: aNode [

	first = second ifTrue: [ ^ first ].
	((first isKindOf: FmxSQLPLV8Handle) and: [ second isKindOf: FmxSQLPLV8Handle ]) ifTrue: [
			first kind = second kind ifTrue: [
					^ FmxSQLPLV8Handle new
						  kind: first kind;
						  values: (first values , second values) asSet asArray;
						  yourself ] ].
	((first isKindOf: FmxSQLPLV8Handle) or: [ second isKindOf: FmxSQLPLV8Handle ]) ifTrue: [ ^ nil ].
	^ ((self strings: first at: aNode) , (self strings: second at: aNode)) asSet asArray
]

{ #category : 'accessing' }
FmxSQLPLV8Analyzer >> model: aModel [

	model := aModel
]

{ #category : 'analysis' }
FmxSQLPLV8Analyzer >> normalizedTypeName: aString [

	| name aliases |
	name := aString trimBoth.
	aliases := Dictionary newFrom: {
			           ('integer' -> 'int4').
			           ('smallint' -> 'int2').
			           ('bigint' -> 'int8').
			           ('boolean' -> 'bool').
			           ('real' -> 'float4').
			           ('double precision' -> 'float8').
			           ('character varying' -> 'varchar') }.
	^ aliases at: name ifAbsent: [ name ]
]

{ #category : 'analysis' }
FmxSQLPLV8Analyzer >> patternOf: declaration [

	(declaration isKindOf: JSVariablePatternDeclarationNode) ifTrue: [ ^ declaration pattern ].
	^ declaration variable
]

{ #category : 'analysis' }
FmxSQLPLV8Analyzer >> predeclareVarsIn: nodes [

	nodes do: [ :node |
			(node isKindOf: JSFunctionNode) ifFalse: [
					(node isKindOf: JSArrowFunctionNode) ifFalse: [
							(node isKindOf: JSVariableStatementNode) ifTrue: [
								node variables do: [ :variable | self declarePattern: (self patternOf: variable) in: functionScope ] ].
							self predeclareVarsIn: node sortedChildren ] ] ]
]

{ #category : 'analysis' }
FmxSQLPLV8Analyzer >> rangeOf: aNode [

	^ FmxSQLJavaScriptSourceRange new
		  startPosition: (aNode startPosition - offset max: 1);
		  endPosition: (aNode stopPosition - offset min: source size);
		  yourself
]

{ #category : 'analysis' }
FmxSQLPLV8Analyzer >> rootNameOf: expression [

	(expression isKindOf: JSNameExpressionNode) ifTrue: [ ^ expression name value ].
	((expression isKindOf: JSNamedPropertyExpressionNode) or: [ expression isKindOf: JSIndexedPropertyExpressionNode ]) ifTrue: [
		^ self rootNameOf: expression expression ].
	^ nil
]

{ #category : 'accessing' }
FmxSQLPLV8Analyzer >> routine: aRoutine [

	routine := aRoutine
]

{ #category : 'analysis' }
FmxSQLPLV8Analyzer >> signature: signature matches: candidate [

	| types parameters |
	types := signature trimBoth
		         ifEmpty: [ #(  ) ]
		         ifNotEmpty: [ (signature splitOn: ',') collect: [ :type | self normalizedTypeName: type ] ].
	parameters := FmxSQLMooseName inputParametersOf: candidate.
	parameters size = types size ifFalse: [ ^ false ].
	^ (1 to: types size) allSatisfy: [ :index |
			  | type |
			  type := (parameters at: index) type.
			  type isNotNil and: [ (self normalizedTypeName: type name) = (types at: index) ] ]
]

{ #category : 'analysis' }
FmxSQLPLV8Analyzer >> strings: aValue at: aNode [

	(aValue isKindOf: Array) ifTrue: [ ^ aValue ].
	^ self unknownAt: aNode
]

{ #category : 'analysis' }
FmxSQLPLV8Analyzer >> unknownAt: aNode [

	^ { (FmxSQLDynamicSQLValue unknownFor: (self rangeOf: aNode)) }
]

{ #category : 'visiting' }
FmxSQLPLV8Analyzer >> visitArrowFunction: aNode [

	^ self visitNestedFunction: aNode
]

{ #category : 'visiting' }
FmxSQLPLV8Analyzer >> visitAssignmentExpression: aNode [

	| value previous |
	previous := self acceptNode: aNode lhs.
	value := self acceptNode: aNode rhs.
	aNode operator value = '+=' ifTrue: [ value := self concatenate: previous with: value at: aNode ].
	(#( '=' '+=' ) includes: aNode operator value) ifFalse: [ value := nil ].
	(aNode lhs isKindOf: JSNameExpressionNode)
		ifTrue: [ self assign: aNode lhs name value value: value ]
		ifFalse: [
				(self rootNameOf: aNode lhs) = 'plv8' ifTrue: [ functionScope at: 'plv8' put: nil ].
				self invalidateBindings.
				self warning: 'Property assignment invalidates inferred bindings' at: aNode ].
	^ value
]

{ #category : 'visiting' }
FmxSQLPLV8Analyzer >> visitBinaryExpression: aNode [

	| left right |
	left := self acceptNode: aNode leftExpression.
	(#( '&&' '||' '??' ) includes: aNode operator value) ifTrue: [
		^ self branch: [ self acceptNode: aNode rightExpression ] or: [ left ] at: aNode ].
	right := self acceptNode: aNode rightExpression.
	aNode operator value = '+' ifTrue: [ ^ self concatenate: left with: right at: aNode ].
	^ nil
]

{ #category : 'visiting' }
FmxSQLPLV8Analyzer >> visitBlockStatement: aNode [

	scopes add: Dictionary new.
	[ self visitStatements: aNode statements ] ensure: [ scopes removeLast ].
	^ nil
]

{ #category : 'visiting' }
FmxSQLPLV8Analyzer >> visitCallExpression: aNode [

	| api receiver arguments values |
	api := self apiMethod: aNode expression.
	receiver := self acceptNode: aNode expression.
	arguments := aNode arguments collect: [ :argument | self acceptNode: argument ].
	api ifNotNil: [
			values := arguments ifEmpty: [ self unknownAt: aNode ] ifNotEmpty: [ self strings: arguments first at: aNode ].
			(#( 'execute' 'prepare' ) includes: api) ifTrue: [
					self analyseSQL: values at: aNode.
					^ api = 'prepare'
						  ifTrue: [
								  FmxSQLPLV8Handle new
									  kind: #plan;
									  values: values;
									  yourself ]
						  ifFalse: [ nil ] ].
			api = 'find_function' ifTrue: [
					(values anySatisfy: [ :value | value isResolved not ]) ifTrue: [ self warning: 'Unresolved function lookup' at: aNode ].
					^ FmxSQLPLV8Handle new
						  kind: #function;
						  values: values;
						  yourself ].
			(#( 'quote_ident' 'quote_literal' 'quote_nullable' ) includes: api) ifTrue: [
					^ values collect: [ :value |
							  value quotedWith: (api = 'quote_ident'
									   ifTrue: [ $" ]
									   ifFalse: [ $' ]) ] ].
			(#( 'run_script' 'eval' ) includes: api) ifTrue: [
					self warning: 'Runtime-generated JavaScript is not analysed' at: aNode.
					self invalidateBindings ].
			^ nil ].
	(receiver isKindOf: FmxSQLPLV8Handle) ifTrue: [
			receiver kind = #function ifTrue: [ self linkFunction: receiver at: aNode ].
			^ nil ].
	self invalidateBindings.
	self warning: 'JavaScript call effects are not inferred' at: aNode.
	^ nil
]

{ #category : 'visiting' }
FmxSQLPLV8Analyzer >> visitConditionalExpression: aNode [

	self acceptNode: aNode condition.
	^ self branch: [ self acceptNode: aNode trueExpression ] or: [ self acceptNode: aNode falseExpression ] at: aNode
]

{ #category : 'visiting' }
FmxSQLPLV8Analyzer >> visitDoWhileStatement: aNode [

	^ self visitLoop: aNode
]

{ #category : 'visiting' }
FmxSQLPLV8Analyzer >> visitForInStatement: aNode [

	^ self visitLoop: aNode
]

{ #category : 'visiting' }
FmxSQLPLV8Analyzer >> visitForOfStatement: aNode [

	^ self visitLoop: aNode
]

{ #category : 'visiting' }
FmxSQLPLV8Analyzer >> visitForStatement: aNode [

	^ self visitLoop: aNode
]

{ #category : 'visiting' }
FmxSQLPLV8Analyzer >> visitFunction: aNode [

	^ self visitNestedFunction: aNode
]

{ #category : 'visiting' }
FmxSQLPLV8Analyzer >> visitIfStatement: aNode [

	self acceptNode: aNode expression.
	self
		branch: [ self acceptNode: aNode trueStatement ]
		or: [ aNode elseStatement ifNotNil: [ :statement | self acceptNode: statement ] ]
		at: aNode.
	^ nil
]

{ #category : 'visiting' }
FmxSQLPLV8Analyzer >> visitIndexedPropertyExpression: aNode [

	self acceptNodes: aNode sortedChildren.
	^ nil
]

{ #category : 'visiting' }
FmxSQLPLV8Analyzer >> visitLexicalDeclaration: aNode [

	aNode bindings do: [ :binding | self declarePattern: (self patternOf: binding) in: scopes last ].
	self acceptNodes: aNode bindings.
	^ nil
]

{ #category : 'analysis' }
FmxSQLPLV8Analyzer >> visitLoop: aNode [

	| oldPotential |
	self invalidateBindings.
	oldPotential := potentialContext.
	potentialContext := true.
	[ self acceptNodes: aNode sortedChildren ] ensure: [
			potentialContext := oldPotential.
			self invalidateBindings ].
	self warning: 'Loop-carried values are not inferred' at: aNode.
	^ nil
]

{ #category : 'visiting' }
FmxSQLPLV8Analyzer >> visitMethodDefinition: aNode [

	^ self visitNestedFunction: aNode
]

{ #category : 'visiting' }
FmxSQLPLV8Analyzer >> visitNameExpression: aNode [

	^ self bindingFor: aNode name value
]

{ #category : 'visiting' }
FmxSQLPLV8Analyzer >> visitNamedPropertyExpression: aNode [

	| receiver |
	receiver := self acceptNode: aNode expression.
	((receiver isKindOf: FmxSQLPLV8Handle) and: [
		 receiver kind = #plan and: [ #( 'execute' 'cursor' 'free' ) includes: aNode name value ] ]) ifTrue: [ ^ receiver ].
	^ nil
]

{ #category : 'analysis' }
FmxSQLPLV8Analyzer >> visitNestedFunction: aNode [

	| previousScopes previousFunction previousPotential locals |
	previousScopes := scopes.
	previousFunction := functionScope.
	previousPotential := potentialContext.
	locals := Dictionary new.
	scopes do: [ :scope | scope keysDo: [ :name | locals at: name put: nil ] ].
	scopes := OrderedCollection with: locals.
	functionScope := locals.
	potentialContext := true.
	[
		aNode parameters do: [ :parameter | self declarePattern: parameter in: locals ].
		aNode restParameter ifNotNil: [ :parameter | self declarePattern: parameter in: locals ].
		self predeclareVarsIn: aNode statements.
		self visitStatements: aNode statements ] ensure: [
			scopes := previousScopes.
			functionScope := previousFunction.
			potentialContext := previousPotential ].
	self warning: 'Nested function dependencies are potential; closure values are unknown' at: aNode.
	^ nil
]

{ #category : 'visiting' }
FmxSQLPLV8Analyzer >> visitSmaCCParseNode: aNode [

	self acceptNodes: aNode sortedChildren.
	^ nil
]

{ #category : 'analysis' }
FmxSQLPLV8Analyzer >> visitStatements: statements [

	statements do: [ :statement |
			(statement isKindOf: JSLexicalDeclarationNode) ifTrue: [
				statement bindings do: [ :binding | self declarePattern: (self patternOf: binding) in: scopes last ] ].
			(statement isKindOf: JSFunctionNode) ifTrue: [ statement name ifNotNil: [ :name | scopes last at: name value put: nil ] ] ].
	statements do: [ :statement |
			self acceptNode: statement.
			((statement isKindOf: JSReturnStatementNode) or: [ statement isKindOf: JSThrowStatementNode ]) ifTrue: [ ^ nil ] ]
]

{ #category : 'visiting' }
FmxSQLPLV8Analyzer >> visitStringLiteral: aNode [

	| token |
	token := aNode value.
	^ { (FmxSQLJavaScriptStringDecoder new
		   decode: (token value copyFrom: 2 to: token value size - 1)
		   startingAt: token startPosition - offset + 1
		   sourceNode: (self rangeOf: aNode)) }
]

{ #category : 'visiting' }
FmxSQLPLV8Analyzer >> visitSwitchStatement: aNode [

	^ self visitLoop: aNode
]

{ #category : 'visiting' }
FmxSQLPLV8Analyzer >> visitTaggedTemplateLiteral: aNode [

	self warning: 'Tagged template transformation is not inferred' at: aNode.
	self invalidateBindings.
	^ nil
]

{ #category : 'visiting' }
FmxSQLPLV8Analyzer >> visitTemplateLiteral: aNode [

	| result part raw tail value |
	result := { (FmxSQLDynamicSQLValue text: '' sourceNode: (self rangeOf: aNode)) }.
	1 to: aNode parts size do: [ :index |
			part := aNode parts at: index.
			raw := part value.
			tail := index = aNode parts size
				        ifTrue: [ 1 ]
				        ifFalse: [ 2 ].
			value := FmxSQLJavaScriptStringDecoder new
				         decode: (raw copyFrom: 2 to: raw size - tail)
				         startingAt: part startPosition - offset + 1
				         sourceNode: (self rangeOf: aNode).
			result := self concatenate: result with: { value } at: aNode.
			index <= aNode expressions size ifTrue: [
				result := self concatenate: result with: (self acceptNode: (aNode expressions at: index)) at: aNode ] ].
	^ result
]

{ #category : 'visiting' }
FmxSQLPLV8Analyzer >> visitTryStatement: aNode [

	| oldPotential |
	self invalidateBindings.
	oldPotential := potentialContext.
	potentialContext := true.
	[
		self acceptNode: aNode tryBlock.
		self invalidateBindings.
		aNode catchBlock ifNotNil: [ :block |
				scopes add: Dictionary new.
				[
					self declarePattern: aNode exceptionType in: scopes last.
					self acceptNode: block ] ensure: [ scopes removeLast ] ].
		self invalidateBindings.
		aNode finallyBlock ifNotNil: [ :block | self acceptNode: block ] ] ensure: [
			potentialContext := oldPotential.
			self invalidateBindings ].
	self warning: 'Exception control flow is analysed conservatively' at: aNode.
	^ nil
]

{ #category : 'visiting' }
FmxSQLPLV8Analyzer >> visitUnaryExpression: aNode [

	self acceptNodes: aNode sortedChildren.
	self invalidateBindings.
	^ nil
]

{ #category : 'visiting' }
FmxSQLPLV8Analyzer >> visitVariableDeclaration: aNode [

	| value |
	value := aNode value ifNotNil: [ :expression | self acceptNode: expression ].
	(aNode variable isKindOf: JSNameExpressionNode)
		ifTrue: [ self assign: aNode variable name value value: value ]
		ifFalse: [ self warning: 'Destructuring binding is not inferred' at: aNode ].
	^ nil
]

{ #category : 'visiting' }
FmxSQLPLV8Analyzer >> visitVariablePatternDeclaration: aNode [

	self acceptNode: aNode value.
	self declarePattern: aNode pattern in: scopes last.
	self warning: 'Destructuring binding is not inferred' at: aNode.
	^ nil
]

{ #category : 'visiting' }
FmxSQLPLV8Analyzer >> visitWhileStatement: aNode [

	^ self visitLoop: aNode
]

{ #category : 'visiting' }
FmxSQLPLV8Analyzer >> visitWithStatement: aNode [

	scopes add: (Dictionary new
			 at: 'plv8' put: nil;
			 yourself).
	[ self visitLoop: aNode ] ensure: [ scopes removeLast ].
	^ nil
]

{ #category : 'analysis' }
FmxSQLPLV8Analyzer >> warning: aString at: aNode [

	errorReport addWarning: (Warning new messageText: (String streamContents: [ :stream |
				  stream << 'PLV8: ' << aString << ' at body position ' << (self rangeOf: aNode) startPosition asString ]))
]
