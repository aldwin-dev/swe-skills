---
name: fret-formalize
description: "Turn vague or informal requirements into precise FRETish requirements, checked and formalized with the NASA FRET command line. Interviews the user for the details FRET needs (component, mode scope, trigger condition, timing, response) before writing anything. Use whenever the user wants to formalize, tighten, disambiguate or 'FRET-ify' a requirement, write requirements in FRETish, get temporal logic (LTL/MTL) for a requirement, or hands over shall-statements for control, embedded, flight or other safety-critical software and wants them made correct and testable, even if they do not name FRET."
---

# FRET requirement formalization

Take requirements written in ordinary English, find out what the author really
means, and produce FRETish sentences that the FRET parser accepts and whose
formal meaning the author has confirmed.

The value of this skill is the interview. A vague requirement can be turned into
several different valid FRETish sentences that mean very different things, and
FRET will accept all of them. The parser only proves a sentence is well formed.
Only the author can say which meaning is right, so ask instead of guessing, and
show what each choice means in plain words.

## The tool

Run the bundled script, one sentence per call:

```
scripts/fretish.sh '<FRETish sentence>'
scripts/fretish.sh -l ft-inf '<FRETish sentence>'    # one logic only
```

- Exit 0: accepted. It prints three formulas: `ft-fin` (future time, finite
  trace), `ft-inf` (future time, infinite trace) and `pt` (past time).
- Exit 1: `REJECTED:` followed by the parser's message. Fix the sentence and run
  again.
- Exit 2: `SETUP ERROR:`. FRET or Node 16-20 was not found. Tell the user what
  the message says; `FRET_HOME` and `FRET_NODE` override the default locations.
  Do not continue by formalizing from memory, because the point is that FRET
  itself checked the result.

Quote the sentence in single quotes. Each call takes one to two seconds, so
checking candidates freely is cheap. The script works whether or not the FRET
desktop app is open.

## A FRETish sentence

```
[scope] [condition] component shall [timing] satisfy response
```

Component, `shall` and response are mandatory. Example with every field:

```
In pressurization mode, whenever tank_pressure > max_pressure the ValveController shall within 5 ticks satisfy vent_valve_open
```

Read `references/fretish.md` before drafting. It lists the allowed phrases for
each field, the operators, the reserved words, and the meaning traps that the
interview questions below come from.

## Workflow

### 1. Collect the input

Take the requirements from the user's message or the file they point to. Number
them if they have no IDs. Keep the original wording; it becomes the rationale.

Split a requirement that makes more than one demand ("open the vent and raise an
alarm" with different deadlines) into one FRETish sentence per demand. Tell the
user you split it.

### 2. Find what is missing

For each requirement, work out which of these the text already settles, and
which it leaves open:

| Field | What must be known |
|---|---|
| Component | Which single component owns this behaviour. An identifier. |
| Response | A boolean expression over named signals that is true when the requirement is met. "Opens quickly" is not one; `vent_valve_open` is. |
| Scope | Does it apply always, or only in, before or after a named mode? Should the behaviour be forbidden outside that mode (`only in`)? |
| Condition | What triggers it. Then: once at the moment the condition becomes true (`upon`/`when`), or at every step it stays true (`whenever`)? |
| Timing | Immediately, next step, within N, for N, always, never, until X, before X, eventually. |
| Variables | Each name, its meaning, type (boolean, integer, real) and unit; thresholds as numbers or named constants. |
| Time step | How long one step is, because FRET counts steps and ignores units. |

Things already answered earlier in the conversation or by other requirements in
the set (the step length, a signal's name) count as known. Do not ask twice.

### 3. Interview

Ask about what is open, and only that. Use the AskUserQuestion tool when it is
available: up to four questions per call, each with two to four concrete options
written in the user's own domain terms, with the option you think most likely
first. Without that tool, ask in plain text and wait.

Good questions offer the candidate meanings rather than FRET vocabulary. The
user should not need to know what "holding condition" means:

> When tank pressure goes over the limit, should the vent be commanded open
> - once, at the moment pressure crosses the limit, or
> - on every control cycle for as long as pressure stays over the limit?

Questions worth asking almost every time, because the vague text rarely settles
them and the formal meanings differ:

- **Trigger once or continuously** (`upon` versus `whenever`).
- **Deadline**: how many control cycles, and what one cycle is in real time. If
  the user gives milliseconds, convert to steps with them and record the step
  length. A deadline shorter than one step cannot be expressed; say so.
- **What "open" or "safe" means as a signal**: the command output, or the
  measured position feedback? They are different requirements.
- **Mode exit**: if the mode ends before the deadline, is the obligation
  dropped? In FRET it is. If the user needs the response regardless, the scope
  should not be the mode.
- **Hold time**: must the response stay true (`for N`, `until X`, `always`) or
  merely become true once (`within N`)?
- **Sensor validity**: what should happen when the sensor reading is invalid or
  stale? This often yields an extra requirement.

Interview in rounds for a large set: settle shared facts first (component names,
step length, mode names, signal glossary), then go requirement by requirement.
Stop asking once the remaining choices do not change the formula.

If the user says to use your judgement, pick the conservative reading, and list
each assumption in the output so they can overrule it.

### 4. Draft and check

Write the FRETish sentence and run the script. On `REJECTED`, repair and rerun.
Common causes: `should`/`must` instead of `shall`, a reserved single-letter
variable name such as `T` or `S`, prose in the response instead of a boolean
expression, a missing `satisfy`.

Never leave the timing out. With no timing phrase FRET assumes `eventually`,
which is almost never what a control requirement means and is satisfied by a
response that arrives arbitrarily late.

### 5. Confirm the meaning

Acceptance by the parser is not the finish line. Read the `ft-inf` formula back
to the user as one plain sentence about time steps, and state at least one
behaviour it permits and one it forbids. For example:

> At every step where tank pressure is above the limit, the vent command must be
> on at that step or one of the next 5.
> Allowed: the vent command turns off again after one step.
> Forbidden: pressure over the limit for 6 steps with the vent never commanded.

The "allowed" line is where misunderstandings surface. If the user objects
("no, it must stay open"), go back to step 3 for that field. Repeat until they
agree. When several requirements are done at once, present them together and
ask for confirmation once.

### 6. Deliver

Report in this form, one block per requirement:

```
### <ID>
Original:  <the user's wording>
FRETish:   <accepted sentence>
Meaning:   <the plain reading from step 5>
Formal (ft-inf): <formula>
Formal (pt):     <formula>
Assumptions: <anything you chose rather than were told; omit if none>
```

Follow the blocks with a variable glossary table (name, meaning, type, unit,
input/output/internal/mode) and the step length. FRET needs the same
information when the requirements are later exported for analysis.

Include `ft-fin` only if the user asks for finite-trace semantics. Long formulas
(scoped requirements produce them) may be put in a code block or a file rather
than inline.

If the user wants a file, write the same content as Markdown. If they want to
load the result into the FRET app, also write a CSV with the columns
`reqid,fretish,rationale`, quoting every field; the app's import dialog asks
which column is the ID and which is the requirement text.

## Limits to be honest about

- FRET reasons in discrete steps. Continuous dynamics, rates expressed in real
  time, and anything faster than one step are outside it.
- The response must be a boolean expression. Requirements about quality, such as
  "smoothly" or "accurately", need a measurable signal and threshold first.
- This skill checks each sentence on its own. Whether a set of requirements
  conflicts is a separate analysis (FRET's realizability check), which needs
  extra solvers installed.
