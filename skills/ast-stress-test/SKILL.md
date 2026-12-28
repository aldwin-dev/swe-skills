---
name: ast-stress-test
description: "Find the likeliest ways a simulated control system can fail, using Adaptive Stress Testing (AST) with a CMA-ES search around the simulation, especially one built in NASA Trick. Use when the user wants to stress test a controller against a plant model, search for worst-case or likeliest failure scenarios, go beyond Monte Carlo, set up AST or AdaStress, or continue the tank pressurization / cryogenic / propellant management testing work, including 'tell me what to follow up on' for it."
---

# Adaptive stress testing of a simulated control system

AST searches the random inputs of a simulation (sensor noise, valve lag, heat leak)
for the most probable combination that makes the system fail. Monte Carlo answers
"how often does it fail?"; AST answers "what is the likeliest way it fails?".
Failures found per run in AST are not a failure rate.

If the user asks what to follow up on, read [FOLLOWUPS.md](FOLLOWUPS.md) first.
For Trick, read [references/trick.md](references/trick.md). For why this approach was
chosen over AdaStress and other tools, read [references/background.md](references/background.md).

## Method

Treat one simulation run as one trial. Describe the disturbances as a grid `z[i, k]`:
disturbance `i` during time segment `k`, in standard deviations from nominal. Each run
returns one number, the smallest normalized margin to a limit; `<= 0` is a failure.
CMA-ES then minimizes:

- failed: `0.5 * sum(z**2)`, so likelier failures win (assumes independent, normal
  disturbances; change it if they are not)
- not failed: a large constant plus the margin, so runs closer to failure win

This needs no neural network, no Julia and no step-by-step control of the simulator.

## Steps

1. **Pin down the failure.** One failure type per search, with a measurable limit.
   Use the `fret-formalize` skill if the requirement is vague.
2. **Choose disturbances.** Start with 2 or 3. Get each one's standard deviation from
   the user or test data. Never invent one silently: "likeliest" is only as good as
   these numbers.
3. **Check the simulation.** Same input twice must give the same margin. Record the
   time per run.
4. **Write the adapter** described at the top of `scripts/ast_search.py`.
5. **Test the search.** Tighten the limit until failure is easy, and confirm it is found.
6. **Run random, then CMA-ES, with the same number of runs.** If CMA-ES does not beat
   random, fix the margin calculation before going on.
7. **Repeat with several seeds.** Each search tends to settle on one failure.
8. **Replay every failure** and check it against the physics. The search will exploit
   simulator errors. Turn credible failures into regression tests.

```
python3 -m venv .venv && .venv/bin/pip install cma numpy
.venv/bin/python scripts/ast_search.py --selftest
.venv/bin/python scripts/ast_search.py adapter.py --method random --out results
.venv/bin/python scripts/ast_search.py adapter.py --method cma --out results
```

Every run is logged to a `.jsonl` file in the output folder, with its own work folder.

## Rules

- Normalize margins (divide by the allowed range) so psi and kelvin compare.
- A sim crash or NaN is a simulator problem. Report it; do not count it as a system failure.
- Run a separate search for each on/off fault, such as a valve stuck open. They give
  the search no gradual signal, so do not put them in `z`.
- Start with a short critical phase: pressurization, engine start, tank switching.
- Finding no failure is not proof of safety. This does not replace direct tests of known
  faults, Monte Carlo, hardware-in-the-loop, cryogenic tests or independent overpressure
  protection.
