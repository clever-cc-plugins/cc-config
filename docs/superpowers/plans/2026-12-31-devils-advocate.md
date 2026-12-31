# Devil's Advocate Pass Implementation Plan

**Goal:** A `devils-advocate` skill in cc-config, and a `CLAUDE.md` rule offered by the two existing skills.

**Spec:** `docs/superpowers/specs/2026-12-31-devils-advocate-design.md`

## Global Constraints

- At most five objections; each ends in "change the design", "ask the owner" or "deliberately left open".
- No dependency on superpowers, no hook.
- No manual version bump (the release workflow does it).

## Review Focus

- A small change handed to the pass: it says it is not worth it and stops, unless the pass was asked for directly.
- A sound design: fewer than three or no objections, none invented.
- No subagent tool: runs inline.
- No document named, nothing in context: asks which design.
- A project that already has the rule: the audit does not add it twice.

## Tasks

- [x] 1. Baseline: fresh agents review the cc-visuals stage 3 design (commit b6a2524) without the skill. Record whether they find the earlier-versions gap.
- [x] 2. Write `plugins/cc-config/skills/devils-advocate/SKILL.md`.
- [x] 3. Same input with the skill, several fresh agents. Pass: the gap is found. Also a small-change case.
- [x] 4. Offer the rule in `bootstrapping-config` (Step 3) and `auditing-config` (analysis of CLAUDE.md), worded identically.
- [x] 5. README, plugin.json description, Key Config Files table. Commit, push, PR.
