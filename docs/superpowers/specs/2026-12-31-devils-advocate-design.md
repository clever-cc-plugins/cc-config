# Design: devil's advocate pass for software designs (issue #23)

## Intent

Planning workflows check a design against itself. This pass asks what the people using the result will run into weeks later, while a change is still cheap.

## Goals, non-goals, anti-goals

- Goal: find gaps such as "a rebuild silently replaces a version others already have".
- Non-goals: code review, security review, running at every step, running on small changes unless someone asks for it directly.
- Anti-goal: clever objections that only create work.

## Behaviour

- New skill `devils-advocate` in cc-config, callable directly (for example on a design document). No dependency on superpowers.
- Names the people affected, looks back from a failure after three months, states each objection as strongly as its smartest holder would.
- Keeps at most five. Each ends in "change the design", "ask the owner" or "deliberately left open". Never invents an answer. Fewer, or none, is a valid result.
- Viewpoints: the list in issue #23. Before design approval all of them; before final review only the questions about use.
- A fresh agent does the pass; without subagents it runs in the current session.
- `bootstrapping-config` and `auditing-config` offer a `CLAUDE.md` rule naming both moments and excluding small changes. No hook until the rule proves unreliable.

## Approaches

- Skill in cc-config (chosen): the two skills that offer the rule are already here. Widens the plugin beyond pure configuration.
- Separate plugin that cc-config points to: keeps cc-config narrow, costs another repo and install.

## Acceptance

On the cc-visuals stage 3 PDF design as it was before the owner's question, the pass finds the gap with earlier versions. The owner judges how many objections are worth acting on.

## Left to the builder

Wording of the skill and the rule, README and manifest text.
