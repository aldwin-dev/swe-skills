# Connecting the search to NASA Trick

Checked against the docs in [nasa/trick](https://github.com/nasa/trick) on 2026-12-28
(latest release then: 25.2.0). **The adapter below has not been run against a real sim.**
Names in `<angle brackets>` must come from the user's sim.

## What the sim needs

1. **A disturbance model** holding an array `z[N_DIST][N_SEG]`. Each step it picks the
   current time segment, scales `z` to real units, and applies it to the sensor, valve,
   heat leak or other plant input. All zeros must reproduce the nominal run exactly.
2. **A margin monitor** that tracks the smallest normalized margin during the run and
   writes it to a file in a shutdown job. For an upper pressure limit:
   `(p_max - p) / (p_max - p_nominal)`.

## Adapter

Trick requires a `RUN_<name>` folder directly above the input file. `-OO <path>` sends all
output to the given path.

```python
import subprocess
from pathlib import Path

SIM = Path("<absolute path to SIM_ folder>")
EXE = SIM / "<S_main_....exe>"
NOMINAL = SIM / "<RUN_nominal/input.py>"
N_DIST, N_SEG = 2, 10

def run(z, workdir):
    run_dir = workdir / "RUN_ast"
    run_dir.mkdir()
    margin_file = workdir / "margin.txt"
    lines = [f"exec(open({str(NOMINAL)!r}).read())", "trick.real_time_disable()"]
    lines += [f"<dist.model.z>[{i}][{k}] = {float(z[i, k])!r}"
              for i in range(N_DIST) for k in range(N_SEG)]
    lines.append(f"<dist.model.margin_path> = {str(margin_file)!r}")
    (run_dir / "input.py").write_text("\n".join(lines) + "\n")
    with (workdir / "stdout.txt").open("w") as log:
        subprocess.run([str(EXE), str(run_dir / "input.py"), "-OO", str(workdir / "out")],
                       cwd=SIM, stdout=log, stderr=subprocess.STDOUT, check=True, timeout=600)
    return float(margin_file.read_text())
```

Set the timeout from the measured run time. Confirm that parallel runs do not write to
the same files; Trick also has a `--read-only-sim` flag for this.

## Check before trusting results

- **Repeatability:** run without real-time sync. Do not inject disturbances through the
  variable server, where timing can vary. Fix the seeds of any other random models.
- **Checkpoints:** `trick.load_checkpoint(...)` can start runs just before a critical
  phase. First confirm that a restored run matches an uninterrupted one, including the
  controller's internal state.

## Alternatives inside Trick

Trick's own Monte Carlo can spread runs over worker processes. Its optimization jobs, with
`MonteVarCalculated` variables, can choose the next run's inputs from earlier results. Trick
supplies the hook but no search algorithm. See its Monte Carlo guide and tutorial. The
external Python script is the simpler start; consider this if process launch time dominates.
