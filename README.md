# swe-skills

Claude Code skills for software engineering.

| Skill | What it does |
|---|---|
| [asd-ste100](skills/asd-ste100/SKILL.md) | Rewrites dense or ambiguous English using the rules of Simplified Technical English (ASD-STE100). |
| [ast-stress-test](skills/ast-stress-test/SKILL.md) | Searches a simulation, such as one built in NASA Trick, for the likeliest ways a control system can fail. |
| [fret-formalize](skills/fret-formalize/SKILL.md) | Interviews you about vague requirements, then writes them in FRETish and has NASA's FRET check and formalize them. |
| [ponytail](skills/ponytail/SKILL.md) and six `ponytail-*` skills | Makes Claude write the smallest change that fully solves the task, plus review, audit and task-to-merge-request (GitLab) commands. |

## asd-ste100

### Setup

There is nothing to build. The skill includes a linter that needs Python 3 and no
extra packages. From this clone, link the skill into Claude Code:

```
mkdir -p ~/.claude/skills
[ -e ~/.claude/skills/asd-ste100 ] || ln -s "$PWD/skills/asd-ste100" ~/.claude/skills/asd-ste100
python3 skills/asd-ste100/scripts/ste-lint.py --selftest
```

### Source

This is an unmodified copy of
[danyuchn/asd-ste100-skill](https://github.com/danyuchn/asd-ste100-skill) at commit
`d0840dcf1696a499e86b80a1f49af674b53f419c` (version 0.4.1), by Dustin Yuchen Teng,
under the [MIT license](skills/asd-ste100/LICENSE). It does not update itself; to
update, copy in a newer version from that repository.

## ast-stress-test

### Setup

From this clone, link the skill into Claude Code, then test the search script. It needs
Python 3 with `cma` and `numpy`:

```
mkdir -p ~/.claude/skills
[ -e ~/.claude/skills/ast-stress-test ] || ln -s "$PWD/skills/ast-stress-test" ~/.claude/skills/ast-stress-test
python3 -m venv .venv && .venv/bin/pip install cma numpy
.venv/bin/python skills/ast-stress-test/scripts/ast_search.py --selftest
```

### Use

Ask Claude "tell me what to follow up on". Open work is listed in
[FOLLOWUPS.md](skills/ast-stress-test/FOLLOWUPS.md).

## fret-formalize

### Setup

The skill runs the command line of [NASA FRET](https://github.com/NASA-SW-VnV/fret),
which has to be cloned and built first. The setup script does that:

```
git clone git@github.com:aldwin-dev/swe-skills.git
cd swe-skills
skills/fret-formalize/scripts/setup.sh
```

You need git, curl, a C/C++ compiler, make, and Python 3.10-3.13. On macOS:
`xcode-select --install` and `brew install python@3.12`. The script supports
macOS and Linux; it has only been tested on macOS (Apple silicon).

It does the following, and skips any step already done:

1. Downloads Node 20.19.6 into `~/src/.toolchains` and verifies its checksum.
   FRET needs Node 16-20. Your default Node is not changed.
2. Clones FRET into `~/src/fret` at the commit the skill was written against,
   and builds it. An existing `~/src/fret` is used as is.
3. Formalizes a sample requirement to check that FRET works.
4. Links the skill into `~/.claude/skills`, unless a `fret-formalize` skill is
   already there. The link points into this clone, so keep the clone in place.

If FRET or Node 16-20 is somewhere else, skip the script, link or copy the skill
folder yourself, and set `FRET_HOME` (path to `fret/fret-electron`) and
`FRET_NODE` (the folder holding `node` and `npm`).

### Use

Type `/fret-formalize` followed by your requirements, or ask Claude to formalize
a requirement.

### Opening the FRET desktop app (optional)

The skill does not need the app. To open it:

```
PATH="$(ls -d ~/src/.toolchains/node-v20*/bin | tail -1):$PATH" npm --prefix ~/src/fret/fret-electron start
```

FRET's simulator, realizability checking and test generation need extra solvers
(NuSMV, Kind 2 or JKind, Z3), which the setup script does not install.

## ponytail

### Setup

There is nothing to build. From this clone, link the seven skills into Claude Code:

```
mkdir -p ~/.claude/skills
for d in "$PWD"/skills/ponytail*; do
  [ -e ~/.claude/skills/"$(basename "$d")" ] || ln -s "$d" ~/.claude/skills/
done
```

`ponytail-task-to-pr` works with GitLab, not GitHub. It opens a merge request, and
keeps its original name. It needs GitLab's `glab` CLI, signed in:

```
brew install glab
glab auth login                                 # gitlab.com
glab auth login --hostname gitlab.example.com   # your own GitLab server
```

It pushes branches and posts on GitLab, and runs only when you call it by name.
Its `glab mr note` commands are marked experimental by GitLab; they were written
against glab 1.141.0.

### Skills only, not the plugin

Upstream also ships a Claude Code plugin with hooks that turn ponytail on in every
session, a status band and a usage board. Those are not included here, so the parts
of `/ponytail-help` about the band, the default mode and updating do not apply.
Type `/ponytail` to turn it on; Claude may also pick it up by itself on coding tasks.
For the full plugin, run `/plugin marketplace add DietrichGebert/ponytail` and then
`/plugin install ponytail@ponytail`, and remove these links first.

### Source

The skill files are copies from
[DietrichGebert/ponytail](https://github.com/DietrichGebert/ponytail) at commit
`c01848810e995f356b91dfcf5d1d24fa8c5dda67` (v5.4.0 plus 4 commits), by Dietrich
Gebert, under the [MIT license](skills/ponytail/LICENSE), which covers all seven.

Changed here: `ponytail-task-to-pr` uses GitLab instead of GitHub, and
`ponytail-review` and `ponytail-help` mention merge requests. The other four are
unmodified.
