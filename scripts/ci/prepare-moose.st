"Discard only registrations in this disposable CI image, never user checkouts."
Iceberg enableMetacelloIntegration: false.
IceRepository registry copy do: [ :repository |
    IceRepository unregisterRepository: repository ifAbsent: [ ] ].
(FileLocator workingDirectory / 'scripts' / 'prepare-moose13-stable.st') fileIn.
