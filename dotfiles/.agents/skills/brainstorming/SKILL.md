---
name: brainstorming
description: Clarify unresolved goals and compare design options for new features, components or behavior before moving to implementation planning.
---

# Collaborative design

Inspect context first. Skip discovery for a fully specified trivial edit or a
standalone one-file task with clear defaults. State any defaults used. For open
decisions read the upstream first-message and conversation guidance. Honor opt-outs
and explicit design requests. Ask one material question at a time. Learn purpose,
constraints, success and non-goals. Look up facts yourself.

Reflect back the goal. Present two or three meaningful approaches in their own
message with tradeoffs and a recommendation. Let the user choose. Follow the
upstream shortcut for one obvious approach. Offer the visual companion only when
a visual decision benefits, and read visual-companion.md after consent.

Size the work with the user. A change shown in full is its own design. Small work
needs a short design. For a project follow The Written Design and use the upstream
builder-check-prompt.md for fresh review, or self-check when unavailable. Include
the approaches, choice and reasons. Resolve material gaps and revisit scope if
it grows. Separate independent projects.

Obtain approval of the actual design before building, scaffolding, installing or
invoking implementation workflows. Approved throwaway spikes stay disposable.
Respect repository commit permissions. After approval proceed to writing-plans.

Follow the relevant gates, templates, script paths and exceptions in
`${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills/superpowers/skills/brainstorming/SKILL.md`.
Resolve its resources from that directory.
