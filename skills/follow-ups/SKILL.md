---
name: follow-ups
description: "Create and maintain a backlog of things to follow up on, with enough saved context for a new session to continue the work. Use when the user asks 'tell me what to follow up on', 'what's on my backlog', 'what was I working on' or 'what's next', or says 'save this for later', 'add this to the backlog', 'follow up on this', 'pick up where we left off', 'mark that done' or 'drop that'."
---

# Follow-ups backlog

The backlog lets a new agent, with no memory of earlier conversations, continue the
user's work. Save what that agent would need and could not find out for itself.

## Where it is

One backlog covers all of the user's projects: the `backlog/` folder at the top of the
swe-skills clone that holds this skill. This skill may be reached through a link, so
resolve the real path first:

```
cd -P "<this skill's folder>/../.." && pwd
```

Each item is a folder, `backlog/<short-name>/`, with a `README.md` and any supporting
files, such as notes and scripts. There is no separate index to keep in step.

## Item format

```markdown
---
title: <what this is about>
status: open | blocked | done | dropped
priority: high | normal | low
updated: YYYY-MM-DD
where: <repo or path the work happens in, or "unknown">
next: <the single next action, specific enough to start on>
---

## Goal
<what the user wants, and why>

## Where things stand
<what is done, what is verified, what is not>

## Decisions
<choices made, with the reason, so they are not argued again>

## Open questions
<what only the user can answer>

## Steps
- [ ] <in order>

## Files and links
<supporting files here, and sources>
```

Leave out sections that would be empty.

## What to do

**Tell the user what to follow up on.** Read the header of every
`backlog/*/README.md`. List the open and blocked items, highest priority first and then
oldest update first, one line each: title, status, next action. Recommend one and say
why. Do not start work until the user picks.

**Pick up an item.** Read its whole README, and the supporting files the next step needs.
Check that saved facts still hold before relying on them: paths exist, the code still
looks as described, versions are current. Then do the next step, asking only the open
questions that block it.

**Add an item.** First look for an existing item on the same subject and update that
instead. Write it from the conversation. Do not interview the user for fields you can
fill in; put real gaps under "Open questions". Separate what the user decided from what
an agent merely suggested, and what was tested from what was not. Set `priority: normal`
unless the user says otherwise.

**Update an item.** After working on one, tick finished steps, rewrite "Where things
stand", and set `next` and `updated`. Rewrite old text rather than adding a log; git has
the history.

**Close an item.** Set `status: done` or `dropped`, with one line on the outcome. Keep the
folder. Delete it only if the user asks. Do not mark an item done until its goal is met.

## Saving

Commit only the files under `backlog/` that you changed. Push only when the user asks, and
say so if a change has not been pushed. Never store passwords, keys or tokens.
