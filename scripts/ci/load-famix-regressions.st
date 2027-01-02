"Load regression classes from the same immutable Famix commit as the baseline.
 The prebuilt image contains their Java/Smalltalk test model dependencies."
| repository loader |
repository := MCGitHubRepository location:
    'github://deem0n/Famix:d9a93c6b5caf47e893ab192c857ee9be01f66201/src'.
loader := MCVersionLoader new.
#('Famix-Visualizations' 'Famix-Visualizations-Tests' 'Moose-Core-Tests' 'Moose-Query-Test') do: [ :packageName |
    loader addVersion: (repository packageNamed: packageName) ].
loader load.
#(MiMetaBrowserRegressionTest MiModelReportRegressionTest MiLayerApplicabilityTest
  MiApplicationTest MiButterflyMapModelTest MiButterflyMapBrowserTest
  MooseGroupNameCloudTest MQNavigationContainmentTest FamixNamespaceGroupHierarchyTest MooseGroupTest) do: [ :name |
    Smalltalk at: name ifAbsent: [ self error: 'Missing required regression class: ', name ] ].
