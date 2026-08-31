# Deployment checklist

1. Compile the contract with `solc` 0.8.20 or newer.
2. Confirm the compiler output contains `WeightedGovernance.bin` and `WeightedGovernance.abi`.
3. Choose an admin address that can manage voting weights and quorum.
4. Pick a quorum weight that matches the expected voter set.
5. Pick a voting period in blocks. The contract accepts 1 to 1,000,000 blocks.
6. Deploy with the admin, quorum weight, and voting period constructor arguments.
7. Record the deployed address and constructor arguments in the deployment log.
8. Assign voting weights before the first proposal.
9. Verify that `ProposalCreated` and `VoteCast` events are indexed by the explorer.
10. Test `propose`, `vote`, and `finalize` on a staging network.
11. Check that `finalize` reverts while voting is open.
12. Check that a zero-weight account cannot vote.
13. Check that a second vote from the same account reverts.
14. Confirm that abstain votes count toward quorum but not toward passage.
15. Review the admin transfer process before handing over control.

## Post-deployment

- Watch `QuorumReached` to see when participation crosses the threshold.
- Watch `ProposalFinalized` for the final tallies and outcome.
- Keep the admin key separate from voter keys.
- Publish the contract address, ABI, and source together.
