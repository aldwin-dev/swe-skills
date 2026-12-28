# FRETish reference

Condensed from the FRET user manual (`fret-electron/docs/_media/user-interface/`
in the FRET repository). Formulas shown were produced by the FRET CLI.

```
[scope] [condition] component shall [timing] satisfy response
```

## Contents

1. Scope
2. Condition
3. Component
4. Timing
5. Response and expressions
6. Reserved words
7. Meaning traps
8. Pattern cookbook

## 1. Scope (optional)

Where the requirement applies, relative to a mode. Omitted means everywhere.

| Phrase | Meaning |
|---|---|
| `in M mode` / `in M` | While the system is in M. May be many separate intervals. |
| `when not in M mode` | While the system is not in M. |
| `before M mode` | From the start until M is first entered. |
| `after M mode` | From when M first ends, onwards. |
| `only in M mode shall ...` | The response must NOT occur outside M. |
| `only before M` / `only after M` | The response must not occur outside that region. |
| `while BEXP` | Like `in`, for any boolean expression: `while mode = 4`. |

A mode name is an identifier: a letter, then letters, digits or underscores.
`before` and `after` also accept boolean expressions.

`only` inverts the sentence. `only in fill mode shall the PressCtl eventually
satisfy fill_valve_open` formalizes to `G (fill_valve_open -> fill)`: the valve
is never open unless in fill mode. It does not require the valve to open. Use it
for interlocks and inhibits.

## 2. Condition (optional)

| Keyword | Kind | Meaning |
|---|---|---|
| `upon`, `when`, `where`, `if` | regular | Triggers at the step the condition becomes true after being false, and at the start of a scope interval if it is already true. |
| `whenever` | holding | Applies at every step where the condition is true. |

`when p the sw shall immediately satisfy q` gives
`(G ((!p & X p) -> X q)) & (p -> q)`: q is required only on the rising edge of
p. `whenever p ...` gives `G (p -> q)`.

Combine several conditions into one boolean expression with `&` and `|`, and
negate with `!`. The manual also describes joining conditions with `and`/`or`
and writing `BEXP is false`, but the parser rejected a lower-case attempt at
that, so the operator form is the reliable one.

## 3. Component (mandatory)

One identifier naming the component the requirement binds: `ValveController`,
`fuel_pump_99`. May be preceded by `the`.

## 4. Timing (optional in the grammar, always state it)

| Phrase | Meaning |
|---|---|
| `immediately` (also `initially`, `at the first timepoint`, `at the same timepoint`) | At the trigger step itself. |
| `at the next timepoint` | One step after the trigger. |
| `eventually` | At some later step, with no bound. **This is the default when timing is omitted.** |
| `always` | At every step of the scope. |
| `never` | At no step of the scope. |
| `within N UNIT` | At least once in the trigger step or the next N steps. |
| `for N UNIT` | Continuously for the trigger step and the next N steps. |
| `after N UNIT` | Not at the trigger step or the next N steps, then at the step after that (`G[0,N] !q` and `F[0,N+1] q`). |
| `until COND` | Continuously until just before COND holds. |
| `before COND` | At least once strictly before COND holds. |
| `finally` (also `at the last timepoint`) | At the last step of the scope. |

Units accepted: `tick(s)`, `microsecond(s)`, `millisecond(s)`, `second(s)`,
`sec(s)`, `minute(s)`, `hour(s)`. N is a positive integer.

**Units are ignored.** `within 50 milliseconds` and `within 50 ticks` are the
same formula, `F[0,50]`. Every duration is a count of steps. Convert real time
to steps with the user and write the number of steps, preferably with `ticks` so
the sentence does not suggest a meaning it lacks.

## 5. Response and expressions

The response is `satisfy BEXP`. A boolean expression is built from:

- boolean variables and predicates: `vent_open`, `valid(p_sensor)`
- comparisons: `=  !=  <  >  <=  >=`
- arithmetic: `+  -  *  /  mod  ^`
- logic: `!` not, `&` and, `|` or, `xor`, `->` or `=>` implies, `<->` or `<=>`
  equivalent, and `if p then q`
- built-in functions: `absReal absInt maxReal maxInt minReal minInt`

Parenthesize freely; the manual recommends it to avoid precedence mistakes.

Temporal predicates usable inside expressions (n is an integer literal):

| Predicate | Meaning | Formalized in |
|---|---|---|
| `persisted(n, p)` | p true now and at the previous n steps (n+1 steps total) | past time only |
| `occurred(n, p)` | p true now or at one of the previous n steps | past time only |
| `persists(n, p)` | p true now and at the next n steps | future time only |
| `occurs(n, p)` | p true now or at one of the next n steps | future time only |
| `preBool(init, p)`, `preInt(init, n)`, `preReal(init, x)` | value at the previous step; `init` at the first step | past time only |

A predicate appears unexpanded in the logic that cannot formalize it. For
example `persisted` stays as text in the `ft-*` formulas and is expanded in
`pt`. That is expected, not an error; report the `pt` formula in that case.

## 6. Reserved words

These cannot be variable names: `A E F G H O R S T U V X Y Z init`, plus the
temporal operator and predicate names. A temperature called `T` or a setpoint
called `S` is rejected with `These reserved letter combinations cannot be used`.
Use descriptive names: `tank_temp`, `press_setpoint`.

## 7. Meaning traps

Each of these produces an accepted sentence with a meaning the author often did
not intend. They are the reason for the interview.

1. **Omitted timing means eventually.** `the sw shall satisfy x` is `F x`.
2. **`when` is an edge, not a level.** If the condition stays true and the
   response later lapses, nothing is violated. Use `whenever` for "as long as".
3. **`within N` does not hold the response.** It must be true at one step only.
   For "open within N and stay open" write two requirements, or use `until`.
4. **A mode scope ends the obligation when the mode ends.** In
   `in M mode ... within 5 ticks satisfy q` the formula contains
   `(F[0,5] q) | (F[0,4] <M ends>)`: leaving M before the deadline satisfies it.
5. **Durations count steps and include the current one.** `for 3 ticks` covers 4
   steps (`G[0,3]`); `within 5 ticks` allows 6 (`F[0,5]`); `persisted(3, p)`
   needs 4 consecutive steps. Check the bounds in the formula against the
   number the user gave.
6. **`whenever p ... eventually q` with p true forever** demands q infinitely
   often; `upon p ... eventually q` demands it once.
7. **`when occurred(n, p)` fires on the first occurrence only**, because that is
   when the predicate becomes true. To react throughout, put the predicate in a
   `whenever` condition or in the response as `if occurred(n,p) then r`.
8. **`only` scopes forbid, they do not require.** See section 1.
9. **Command versus feedback.** `vent_cmd` true is not `vent_position_open`
   true. Name the signal the requirement is really about.

## 8. Pattern cookbook

| Intent | FRETish |
|---|---|
| Invariant / safe range | `the ThermCtl shall always satisfy tank_temp <= temp_max` |
| Bounded reaction, level triggered | `whenever tank_pressure > p_max the PressCtl shall within 5 ticks satisfy vent_cmd` |
| Reaction at the moment of an event | `upon overpressure the PressCtl shall at the next timepoint satisfy vent_cmd` |
| Debounced fault (true for 4 steps) | `whenever persisted(3, tank_temp > temp_max) the ThermCtl shall immediately satisfy heater_off` |
| Hold until cleared | `whenever overpressure the PressCtl shall until tank_pressure < p_reset satisfy vent_cmd` |
| Minimum hold time | `upon ignition_cmd the PropCtl shall for 10 ticks satisfy igniter_on` |
| Interlock (never A while B) | `the PropCtl shall never satisfy fuel_valve_open & ox_valve_closed & igniter_on` |
| Action allowed only in a mode | `only in fill mode shall the PropCtl eventually satisfy fill_valve_open` |
| Mode-specific limit | `in standby mode the PropCtl shall always satisfy !main_valve_cmd` |
| Sensor validity guard | `whenever !p_sensor_valid the PressCtl shall immediately satisfy p_fault_flag` |
| Prerequisite before an event | `the PropCtl shall before ignition_cmd satisfy purge_complete` |
| State transition | `the Fsm shall always satisfy (standby & state = st_transition) => next_state = st_standby` |
