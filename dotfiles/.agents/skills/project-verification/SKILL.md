---
name: project-verification
description: Create or update a project-specific verification skill that proves changes work through the real user workflow.
---

# Project verification

Use this skill when a project does not have a reliable, project-specific way to verify changes.

## Contract

Do not claim completion from a successful build alone. First inspect the repository's existing
commands, test fixtures, development server, and user-facing entry points. Then create or update a
local skill at the project's established skills location. Prefer the project's existing naming
and configuration conventions.

The generated skill must document:

- how to start the project without changing the user's machine;
- the shortest realistic user journey for the feature;
- commands and inputs used during verification;
- expected outputs and failure symptoms;
- what evidence to retain, such as test output, screenshots, or a saved artifact;
- cleanup steps for temporary servers, files, and processes.

## Workflow

1. Read the project instructions and package/task configuration.
2. Identify the smallest end-to-end workflow that exercises the requested behavior.
3. Ask focused questions only when the expected behavior cannot be inferred safely.
4. Write the project-specific skill before implementing a substantial feature when no usable
   verification path exists.
5. Run the workflow after implementation and record concrete evidence.
6. Report any unverified surface explicitly; never replace missing evidence with confidence.

Keep generated instructions short and executable. Never put credentials, tokens, or personal data
in the generated skill.
