# BarbaCraft 0.5.0-alpha13-dev.22.1

## Packaging correction

- The package builder now includes `BarbaCraft.toc` at the `BarbaCraft/` root, all files referenced by it, and the three required resources.
- A mandatory package test checks TOC/Core.lua version consistency, source references, archive structure, and file hashes.
- No addon functionality changes in this corrective release.

## Validation

All 32 Lua suites, the mandatory package-structure test, and Lua 5.1 syntax checks pass offline. The corrective archive contains 32 files: the TOC, 28 Lua files, and three resources. Visual behavior and absence of Lua Taint still require in-game validation.
