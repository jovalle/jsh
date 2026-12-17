---
name: improve-codebase-architecture
description: Use when looking for refactoring candidates that hide complexity behind smaller module interfaces or improve testability. Skip repository mapping, routine cleanup and general design reviews.
---

# Module design review

Read the design vocabulary and the exploration section of Matt Pocock's architecture guide
directly from the same checkout. Resolve its supporting files relative to each guide.

```sh
skills="${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills"
engineering="$skills/mattpocock-skills/skills/engineering"
vocabulary="$engineering/codebase-design/SKILL.md"
guide="$engineering/improve-codebase-architecture/SKILL.md"
```

Start with the named subsystem or a frequently changed path. Reuse an existing Graphify
map for orientation and check current callers, tests and recorded decisions. Use
`commit-archaeologist` only when the history affects the recommendation.

For each candidate, show where callers currently carry complexity, which behavior the
proposed interface would own, and one contract test that would survive the refactor.
Discard candidates that merely move complexity. Rank the remaining options by benefit
and migration risk. It is fine to find none.

Return a text review by default. Use the upstream HTML report guidance only for a requested
visual report in a visual-capable session. Keep code, glossaries and decision records unchanged
unless the user asks for edits.
