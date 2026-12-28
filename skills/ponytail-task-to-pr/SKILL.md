---
name: ponytail-task-to-pr
description: >
  Turns a task into a GitLab merge request (MR), then reviews and fixes it until nothing is
  left: worktree, branch, code, tests, MR, and up to 10 review rounds, each
  with a fresh ponytail-review agent that posts inline comments, which get
  fixed, answered and resolved. Pushes and posts on GitLab, so run it only
  when the user calls /ponytail-task-to-pr by name, never on your own.
  Accepts a ticket URL or ID, plain text, or the task discussed in the chat,
  or an MR link to continue an open MR.
disable-model-invocation: true
---

# Task to MR

Take one task from request to a clean, reviewed MR. Leave the MR open for
the user to merge.

Needs git, a GitLab repo, the `glab` CLI signed in (`glab auth status`), and
the `ponytail-review` skill, which ships with ponytail. Run `glab` inside the
repo: it takes the GitLab host, also a self-managed one, from the git remote.
The `glab mr note` subcommands are marked experimental. If one fails, check its
`--help`, or use `glab api` with GitLab's merge request discussions API.

## 1. Get the task

- Argument is a link to an open MR: continue that MR, open no new one. The
  task is what is still open on it. `<n>` below is the number at the end of
  the link. Read it with `glab mr view <n> --comments`.
  Step 2: work on the MR's branch, in the worktree that already has it
  (`git worktree list`), else in a new worktree; create no branch. Skip
  step 3. Step 4: fill the decisions list from findings already rejected on
  the MR, start the round counter one past the highest
  `ponytail-review (round N)` there, do 4b and 4c first, then go on with 4a.
- Argument is a URL or ticket ID: read the ticket. GitLab issue:
  `glab issue view <n> --comments`. Any other system (BrainJar, Notion, Linear,
  Jira, ...): use the connector or MCP tool for it. No tool for that system:
  ask the user to paste the ticket text. Never guess ticket content.
- Argument is plain text, or there is no argument: the task is that text plus
  what was discussed in the conversation.
- Restate the task in one or two sentences and give the plan in plain words.
  Say that the plan includes pushing the branch, opening the MR, publishing
  reviews, and replying to and resolving comments on GitLab. Wait for the
  user's go, then carry out the approved workflow. Ask before expanding its
  scope.

## 2. Worktree and branch

- Reuse the current checkout if it is a linked worktree. Compare the absolute
  paths from `git rev-parse --path-format=absolute --git-dir --git-common-dir`.
  Different paths identify a linked worktree.
- Otherwise create a worktree from the up-to-date default branch: with your
  host's worktree tool if it has one, else `git worktree add`. If your host
  can link a worktree or MR to the chat (Codex desktop: `create_attachment`),
  do it.
- Always create a feature branch. Follow the repo's branch naming if it has
  one, else `feat/<ticket-id>-<short-slug>` or `fix/<short-slug>`.

## 3. Implement and open the MR

- Implement the task. Run the tests and linters the repo has. Gate on exit
  code.
- Commit, push, and open the MR with
  `glab mr create --title "<title>" --description-file "<file>" --push --yes`.
  Follow the repo's MR template (`.gitlab/merge_request_templates/`). Include
  what changed, why, how it was tested, and a link to the ticket if there is
  one.

## 4. Review loop

Keep a round counter, starting at 1, and a list of **decisions**: findings
you rejected, each with the reason.

### 4a. Review (fresh agent)

Each round, start a NEW agent that has not seen this conversation, so it
reviews with fresh eyes, and wait for its answer:

- Claude Code: the Agent tool, general-purpose, not a fork.
- Codex: `spawn_agent` with `fork_turns="none"`.
- Another host with sub agents: its sub agent tool, without the conversation.
- No sub agents: a new headless run of your agent CLI with the prompt below
  (for example `claude -p` or `codex exec`). If that is not possible either,
  review it yourself from the diff only, and say in the report that the
  review was not independent.

Its prompt:

> Review MR `<url>`. The code is checked out at `<worktree path>`; run every
> command there. This is review round `<N>`. Change no code. The user approved
> posting this review on the MR. Do not approve or merge the MR.
> 1. Apply the `ponytail-review` skill to the MR: load it with your skill
>    tool, or read `<path of ponytail-review/SKILL.md, in the same skills
>    folder as this skill>`.
> 2. These decisions are already made. Do not report them again unless you
>    have a new concrete case: `<decisions list, or "none">`.
> 3. Post each finding as its own inline comment, on the line it is about.
>    Write the body to a temp file and run
>    `glab mr note create <n> --file <path> --line <line> < <body file>`
>    (`--line <first>:<last>` for a range, `--old-line <line>` for a removed
>    line). Every comment body starts with
>    `**ponytail-review (round <N>): <Must fix|Should fix|Nice to have>**`
>    and then has the four parts of the finding.
> 4. The line must be part of the MR diff. Check each line against
>    `glab mr diff <n> --raw`. A finding outside the diff goes on the nearest
>    changed line it belongs to, or into a thread without `--file` and
>    `--line`. Comments are posted one by one: if one fails, fix and repeat
>    only that one.
> 5. No findings: post only this comment:
>    `glab mr note create <n> --resolvable=false -m "ponytail-review (round <N>): no findings."`
> 6. Answer with the number of findings per group and the MR URL.

### 4b. Collect everything open

Collect threads and plain comments from all authors, not only the review
agent's.

```bash
glab mr note list <n> --state unresolved -F json   # open threads
glab mr note list <n> --type general -F json       # comments not on a line
```

Each entry is a discussion: `id` is the discussion ID, and `notes` holds the
comments with `body`, `author.username`, `resolvable`, `resolved` and
`position`.

- Unresolved threads: every one needs an answer.
- Plain comments (`resolvable` is false): every one that asks for something
  and that you have not answered yet.
- A comment is from the review agent only if its body starts with
  `**ponytail-review` or `ponytail-review (round`. Everything else is from a
  human or another tool.

### 4c. Judge, fix, answer, resolve

For each open item decide one of:

- **Real issue:** fix it at any review severity: must fix, should fix and
  nice to have all get fixed.
- **False positive:** the reviewer is wrong. Prove it with a concrete case
  from the code.
- **Intended:** a product or design decision the reviewer did not know
  (from the ticket, the conversation, the repo docs, earlier MRs).

Do not accept a finding just because it was written down, and do not reject
one just because it is extra work. Cannot tell if something was intended:
ask the user this one question, keep working on the rest.

Then, in this order:

1. Run tests, commit, push. Normal commits, no force push, so comments stay
   on their lines.
2. Answer EVERY item on GitLab, in plain English:
   - fixed: `Fixed in <short sha>: <what changed>.`
   - false positive or intended: the reason in one or two sentences.

   Thread reply:
   ```bash
   glab mr note create <n> --reply <discussion id> < <file>
   ```
   Plain comment (cannot be resolved, only answered): write the point and the
   answer to a file and run the line below. Without `--resolvable=false` the
   answer would itself open a new unresolved thread.
   ```bash
   glab mr note create <n> --resolvable=false < <file>
   ```
3. Resolve the thread:
   ```bash
   glab mr note resolve <n> <discussion id>
   ```
   One exception: a thread from a **human** that you rejected (false
   positive or intended) gets the answer but stays OPEN, so the person can
   answer back. Threads you fixed, and all review agent threads, get
   resolved.
4. Add every rejected finding to the decisions list.

### 4d. Again or done

- Done when the review agent of the last round reported no findings AND the
  only unresolved threads are human threads you answered and left open.
- Otherwise: round counter plus 1, back to 4a.
- After round 10 with something still open: stop. Tell the user what is
  left and ask if you should run more rounds.

## 5. Report

MR link, number of rounds, what was fixed, what was rejected and why,
which human threads are still open and waiting for an answer, and that
the MR is open for the user to merge.
