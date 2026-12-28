# SKY130 SRAM macro: SPICE run farm

This repository runs the transistor-level ngspice checks of a 32x32 6T SRAM macro on the open SKY130 process. It holds only the inputs of the simulations and the workflow that runs them. The design repository is separate.

**Status: work in progress.** The macro has not been fabricated. A finished run here is not a pass: the raw results are judged later by the checkers of the design repository, against limits fixed before the runs.

## How it works
- `payload/<lot>.tar.zst`: the decks, extracted netlists, reduced SKY130 model files, run scripts and the pinned ngspice 47 build of one lot, stored with their original absolute paths. Every file is checked against its sha256 before the first simulation.
- `run/request.json`: the cases to run and how they are split into jobs. A push that changes this file starts the workflow.
- `run_shard.sh`: runs inside a container pinned by digest. It stops if the C, C++, math or OpenMP library differs from the reference machine.
- Results: one archive per case, stored as assets of the release named by `tag` in the request.

Before a lot moves here, some cases already solved on the reference machine are solved again and compared.

## Third-party parts
- SKY130 device models: SkyWater / Google open PDK, Apache License 2.0.
- ngspice 47: modified BSD licence, with the KLU solver under LGPL; source at https://ngspice.sourceforge.io.
