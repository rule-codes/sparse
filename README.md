# sparse

Use this package when a symmetric matrix is too large to store densely and most of its entries are zero: the stiffness and mass matrices a finite-element assembly produces, a graph Laplacian.

Class: atom.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/sparse", branch: "main")`
- `.product(name: "Sparse", package: "sparse")`
- `.product(name: "Sparse Test Support", package: "sparse")`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `Sparse` (library)
- `Sparse Test Support` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Sparse

- `Sparse` (enum)
- `Sparse.Elimination` (struct)
- `Sparse.Error` (enum)
- `Sparse.Inertia` (struct)
- `Sparse.Ordering` (struct)
- `Sparse.Pattern` (struct)
- `Sparse.Symmetric` (struct)
- `Sparse.Symmetric.Entry` (struct)
- `Sparse.Symmetric.Factorization` (struct)
