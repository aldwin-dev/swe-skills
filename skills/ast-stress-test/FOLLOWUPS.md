# Follow-ups: stress testing the tank control system

Last updated 2026-12-28. When the user asks what to follow up on, summarize the status,
recommend the first unchecked item, and ask only for what that item needs. Update this file
as items are finished or decisions change.

## Context

The system controls tank pressurization, bulk cryogenic liquid temperature and propellant
management. A controller and plant model simulation exists in NASA Trick. The chosen
approach is in [SKILL.md](SKILL.md), the reasons in
[references/background.md](references/background.md).

**Status:** the search script passes its self-test on a toy problem. Nothing has been
connected to the real simulation yet.

## Unknown, ask the user

- Path to the Trick sim, and its input and output variable names
- Time per run, and how many can run in parallel
- Whether the plant model already includes sensor and valve faults
- Pressure, temperature and NPSH limits, and the standard deviation of each disturbance
- Controller language (decides whether IKOS or CoCoSim applies)

## Next steps, in order

- [ ] Inspect the sim, and fill in the unknowns above
- [ ] Confirm that the same input gives the same result twice
- [ ] Write the first failure limit precisely. Suggested: ullage overpressure during
      pressurization. Use `fret-formalize`.
- [ ] Add the disturbance model and margin monitor to the sim (see
      [references/trick.md](references/trick.md)), with 2 or 3 disturbances
- [ ] Write the adapter and find an easy failure with a tightened limit
- [ ] Compare random and CMA-ES with the same number of runs
- [ ] Replay and review failures against the physics; turn credible ones into regression tests
- [ ] Extend to ullage pressure collapse, low NPSH, bulk temperature limits and running out
      of pressurant, one search each
- [ ] Run separate searches for on/off faults such as stuck valves and sensor dropout

## Later

- [ ] Run IKOS on the controller if it is C/C++, and consider an IKOS skill for this repo
