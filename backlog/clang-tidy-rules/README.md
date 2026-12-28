---
title: Create clang-tidy rules for my repos
status: open
priority: normal
updated: 2026-12-28
where: /Users/kent/src/clang-tidy-rules
next: Ask the user which repos the rules are for and for the first pattern, with its rationale and scope.
---

## Goal

Write project-specific clang-tidy rules for the user's C++ repos, each with a recorded
rationale, and save them in the `clang-tidy-rules` repo. The rules add to a company-wide
`.clang-tidy`; they do not replace it.

## Where things stand

- The rules repo exists at `/Users/kent/src/clang-tidy-rules` and is pushed to
  https://github.com/aldwin-dev/clang-tidy-rules (private). It holds a scaffold only:
  - `.clang-tidy`: every check off (`-*`), with `InheritParentConfig: true`.
  - `RULES.md`: a log with one entry for each rule (pattern, rationale, check,
    exceptions, status) and Accepted, Proposed and Rejected sections, all empty.
  - `tests/`: empty. It is for small C++ files that show each rule firing and not firing.
- No rule is written. The user has not yet named the target repos or the rules.
- Nothing is tested. `clang-tidy` is not installed on this machine. It comes with
  `brew install llvm` (binary at `$(brew --prefix llvm)/bin/clang-tidy`, not on `PATH`).
  The user was asked twice about installing it and did not answer, so ask again before
  installing.
- `gh` is installed and logged in as `aldwin-dev`.

## Decisions

Made by the user:

- The rules live in their own repo, separate from the projects they apply to.
- Process for each rule: the user states the pattern; the agent asks for the rationale
  and challenges it if it is weak; the two refine the rule together. The user asked for
  this explicitly.
- The user already knows which repos and which rules. Do not guess either; ask.

Suggested by the agent, not confirmed by the user:

- The scaffold layout above, and the convention that a rule goes into `.clang-tidy` only
  after its rationale is agreed, with rejected rules kept in `RULES.md` with the reason.
- Asking for three things per rule: pattern, rationale and scope.

## Open questions

- Which repos are the rules for, and what compiler and build system does each use?
  `clang-tidy` needs a `compile_commands.json` for each.
- What is the first pattern, with its rationale and scope?
- Install LLVM with Homebrew so rules can be tested? If yes, log it in
  `~/src/dev-setup/INSTALLS.md`, and ask whether it belongs in the `Brewfile` (the user
  kept `gh` out because it is used on this machine only).
- Is each project a separate repo or part of a monorepo? Config inheritance follows the
  directory tree, so separate repos need the company config delivered another way (a
  submodule, a sync script or a generated file).
- How do the rules get from this repo into each project?
- Do the user's controller classes share a base class or a namespace, or only the
  `*Controller` name? Asked on 2026-12-28 and not answered.

## Steps

- [ ] Get the list of target repos and the first pattern from the user.
- [ ] For each pattern: record it in `RULES.md` as proposed, examine the rationale with
      the user, then mark it accepted or rejected.
- [ ] For each accepted rule: use a built-in check with options where one fits; otherwise
      write a custom check under `checks/`.
- [ ] Install `clang-tidy` (after the user agrees) and add a test file under `tests/` for
      each rule.
- [ ] Decide how the rules reach each project, and set that up.

## Notes from the discussion

These were examples the user raised in questions. They are not agreed rules.

- A rule that applies only to classes named `*Controller`. This needs a custom check
  with `cxxRecordDecl(isDefinition(), matchesName("Controller$"))`, because built-in
  checks cannot filter by class name. Matching on a shared base class
  (`isDerivedFrom`) is more robust if one exists. A `.clang-tidy` in the controllers'
  directory is an alternative that also works for built-in checks.
- A rule that flags a class by its number of member variables ("less than 10" was the
  user's example). This needs a custom check that counts `RD->fields()` in the callback;
  static and inherited members are not counted, and template instantiations need
  filtering out.
- Custom checks are built as a shared library against the same LLVM version as the
  `clang-tidy` binary and loaded with `-load=`. The config file cannot load plugins.
