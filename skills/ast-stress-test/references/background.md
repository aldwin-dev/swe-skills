# Background: why this approach

Findings from 2026-12-28. Recheck maintenance status before relying on it.

## Decision

Use the AST method with a small CMA-ES search around the existing Trick simulation. Do not
depend on AdaStress or the Stanford toolbox.

Trick already runs the controller and plant together, and treating a run as one trial avoids
a Julia bridge that would have to pause and advance Trick at every step. Reconsider
reinforcement learning only if CMA-ES stalls.

## AST packages

| | AdaStress.jl (NASA) | AdaptiveStressTestingToolbox (Stanford) |
|---|---|---|
| Last commit | April 2024 | August 2021 |
| Runs on | Julia 1.10 | effectively Python 3.6 |
| License | NASA Open Source Agreement 1.3 | MIT |
| Verdict | Fine for experiments, not for safety evidence | Do not use; README says pip install has dependency conflicts |

- [AdaStress.jl](https://github.com/NASA-SW-VnV/AdaStress.jl): nearly all commits are by one
  person, and dependencies have no version limits. If trying it, use the v0.2.0 tag and
  keep the generated `Manifest.toml`.
- [AdaptiveStressTestingToolbox](https://github.com/sisl/AdaptiveStressTestingToolbox)
- [Original AST paper](https://doi.org/10.1613/jair.1.12190) (not read for these notes)

## Related tools

- **[FRET](https://github.com/NASA-SW-VnV/fret)**: states what the system shall do. Its
  requirements can define the failure limits. See the `fret-formalize` skill.
- **[IKOS](https://github.com/NASA-SW-VnV/ikos)**: static analyzer for C/C++ bugs. Possible
  fit for the controller code, and a candidate for its own skill here.
- **[CoCoSim](https://github.com/NASA-SW-VnV/CoCoSim)**: analyzes Simulink models. Only
  relevant if part of the controller is in Simulink.
