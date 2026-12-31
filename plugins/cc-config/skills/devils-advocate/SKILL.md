---
name: devils-advocate
description: Use when a software design is about to be approved, when a finished feature is about to go into final review, or when the user asks for a devil's advocate pass, a pre-mortem, objections to a design, or "what could annoy people later" on a design, spec or plan. Not for small changes, code review or security review.
---

# Devil's advocate

A design review asks whether the thing can be built as written. This pass asks what the people using the result will run into weeks later. Gaps in the document, inconsistencies, scope and schedule belong to a design review; leave them out.

## 1. What to examine

- **A design before approval:** the design document or the proposal in the conversation. Use all viewpoints below. If there is nothing to examine, ask which design is meant.
- **A finished result before final review:** the feature as built, including how it is called and what it writes. Ask only about use: what happens to people, their files and their data.
- **A small change** (a wording change, or a fix or other change that fits in a message and touches no stored data, output or interface): say that a pass is not worth it, and stop. A direct request for the pass overrides this.

## 2. Who does it

If you can start a subagent, give a fresh one the full path of this SKILL.md (in the base directory named when the skill loaded) and what to examine (its paths, or its text if it exists only in the conversation), and nothing about why the design is the way it is. It has no stake in it. Tell it to do steps 3 and 4 and to start no subagents. If you can't start one, or don't know the path of this file, do them yourself.

Then bring its objections to the owner as they are. Check each against the design and drop only those the design already answers, naming where.

## 3. Look back from the failure

1. **Name the people affected**, by what they do: the person who runs it, the one who receives the output, the one who maintains it, the script that calls it. Never "the user".
2. **It has been in use for three months and somebody is annoyed. What happened?** Write it as something that has happened: who did what, and what they got.
3. **Walk every viewpoint** and, for each, follow one concrete thing the software creates or changes (a file, a record, a setting, a message) through it. Follow it past the moment it is made: where does it go, who else holds it, what does the next run do to it?

| Viewpoint        | Question                                                         |
| ---------------- | ---------------------------------------------------------------- |
| Change           | The input or the content changes later.                          |
| Copies out there | Others already have an older version or depend on it.            |
| Interruption     | Somebody stops halfway, or starts it twice.                      |
| Unattended       | Nobody is there to answer a question (automation, CI).           |
| Update           | A new version meets existing data or settings.                   |
| Way back         | Somebody wants to undo it or get their data out.                 |
| Other purpose    | Somebody uses it for a neighbouring purpose it was not made for. |

A rule in the design that protects only some cases (files from elsewhere, files with comments) is a place to look: ask what happens to the cases it leaves out.

## 4. Keep at most five

Rank by what it costs the person if it happens and how likely it is in ordinary use. Fewer than three, or none, is a valid result: never fill up with weak ones.

State each as strongly as its smartest holder would, in this form:

> **1. <what happened, in one line>**
> Who and how: two or three sentences, with the design's own words where they allow or cause it.
> Next: **change the design** (which change) | **ask the owner** (the question) | **left open on purpose** (why that is acceptable)

Never invent the answer to a question that is the owner's. An objection with no next step is not one.

End with the questions for the owner. Change the design only after the owner has decided.
