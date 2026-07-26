# weighted-gov

Weighted governance for on-chain proposals. Voting power is assigned per address, votes are recorded by support value, and finalization requires a quorum.

## Quick start

Compile the contract with the bundled helper:

```sh
./scripts/compile.sh WeightedGovernance.sol build
```

The helper writes `WeightedGovernance.bin` and `WeightedGovernance.abi` into `build/`.

## Script reference

| Input | Default | Purpose |
| --- | --- | --- |
| `$1` | `WeightedGovernance.sol` | Solidity source file to compile |
| `$2` | `build` | Output directory for ABI and bytecode |
| `SOLC_BIN` | `solc` | Compiler binary name or path |

| Exit code | Meaning |
| --- | --- |
| `0` | Compilation succeeded |
| `1` | Compiler returned an error |
| `127` | `solc` was not found |

## Sample run

```sh
$ ./scripts/compile.sh WeightedGovernance.sol build
artifacts written to build
```

```text
build/
  WeightedGovernance.abi
  WeightedGovernance.bin
```

## Contract surface

| Call | Purpose |
| --- | --- |
| `propose(description)` | Create a proposal and return its id |
| `vote(id, support)` | Cast a weighted vote: `0` against, `1` for, `2` abstain |
| `finalize(id)` | Close voting after the period and check quorum |
| `getProposal(id)` | Read proposal state and tallies |
| `getProposals(from, to)` | Read up to 50 proposals in one call |

Admin calls set `votingWeight`, `quorumWeight`, and `votingPeriod`. Finalization passes when for votes exceed against votes and total participation meets quorum.

## Checks

```sh
solc --bin --abi WeightedGovernance.sol
bash -n scripts/compile.sh
```

No test runner is bundled. Compilation and shell syntax checks are the validation gate.
