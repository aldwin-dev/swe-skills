---
title: Stress test the tank control system with AST on the NASA Trick sim
status: open
priority: normal
updated: 2026-12-28
where: unknown (ask for the path to the Trick sim)
next: Get the path to the Trick sim, then inspect its inputs, outputs and run time
---

## Goal

Find the likeliest ways the user's control system can fail. It controls tank
pressurization, bulk cryogenic liquid temperature and propellant management. A controller
and plant model simulation exists in NASA Trick.

## Where things stand

- The search script `ast_search.py` passes its self-test on a toy problem.
- The Trick adapter in `trick.md` is a template and has not been run.
- Nothing has been connected to the real sim.

## Recommended approach

An agent recommended this; the user has not objected to it or confirmed it. Use the
Adaptive Stress Testing (AST) method with a CMA-ES search around the Trick sim, and not the
AdaStress package. Reasons are in `background.md`.

## Open questions

- Path to the Trick sim, and its input and output variable names
- Time per run, and how many can run in parallel
- Whether the plant model already includes sensor and valve faults
- Pressure, temperature and NPSH limits, and the standard deviation of each disturbance
- Controller language (decides whether IKOS or CoCoSim applies)

## Steps

- [ ] Inspect the sim and answer the questions above
- [ ] Confirm that the same input gives the same result twice
- [ ] Write the first failure limit precisely, using the `fret-formalize` skill.
      Suggested: ullage overpressure during pressurization
- [ ] Add the disturbance model and margin monitor to the sim, with 2 or 3 disturbances
- [ ] Write the adapter, and find an easy failure with a tightened limit
- [ ] Compare random and CMA-ES with the same number of runs
- [ ] Check each failure against the physics; turn credible ones into regression tests
- [ ] Extend to ullage pressure collapse, low NPSH, bulk temperature limits and running out
      of pressurant, one search each
- [ ] Run separate searches for on/off faults such as stuck valves and sensor dropout
- [ ] Optional: run IKOS on the controller if it is C/C++

## Files and links

- [method.md](method.md): how AST works here, step by step, and the rules for trusting it
- [trick.md](trick.md): connecting the search to Trick
- [background.md](background.md): tools compared, and why this approach
- [ast_search.py](ast_search.py): the search script
