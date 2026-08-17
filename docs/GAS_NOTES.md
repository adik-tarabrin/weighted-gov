# Gas notes

The contract uses fixed-size fields for vote tallies and a single receipt per voter.

## Storage layout

- `votingWeight` stores one slot per address.
- `_proposals` stores tallies, block bounds, and flags in the same struct.
- `_receipts` stores weight, support, and a voted flag per proposal and address.

## Vote path

- One `vote` call writes a receipt and updates one tally.
- The quorum event is emitted only once per proposal.
- Support values are validated before any storage write.

## Read path

- `getProposal` returns the full struct in one call.
- `getProposals` is capped at 50 items to keep RPC responses bounded.
- `totalVotes` sums three tallies without writing state.

## Operational notes

- Setting voting weights is an admin action and emits an event for indexing.
- Finalization checks quorum and tallies after the voting period ends.
- Batch reads are for dashboards and should not be used as an on-chain loop.
