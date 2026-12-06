# Component note template

File name: `<component-name>.md` (kebab-case; this is what `[[wikilinks]]` point to).

```markdown
---
type: component
source: <repo/path studied>
scope: <whole repo | specific path>
studied: <date>
---

# <Component name>

## Purpose
One or two sentences.

## Public surface
- `<entry point / export / command>`: what it does

## How it works
Short description of the core mechanism. Cite files: `path/to/file`.

## Dependencies

### Use / runtime
- <package or tool> `<version/constraint>`: why it is needed
(or "none")

### Build / development
- <toolchain, compiler, bundler, test runner, runtime version, system packages>
(or "none")

### Unverified
- anything you could not determine

## Connections
- depends on: [[other-component]], [[another]]
- depended on by: [[consumer]]
- independent of: [[unrelated-component]] (checked imports and manifests)

## Maturity
Tests, docs, activity, license, known limitations.

## Reuse notes
What can be lifted out, what is coupled, gotchas.
```