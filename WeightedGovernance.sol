// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title WeightedGovernance
/// @notice Admin and quorum configuration for weighted proposal voting.
contract WeightedGovernance {
    uint256 public constant MAX_VOTING_WEIGHT = 1e30;
    uint64 public constant MIN_VOTING_PERIOD = 1;
    uint64 public constant MAX_VOTING_PERIOD = 1_000_000;

    address public admin;
    uint256 public quorumWeight;
    uint64 public votingPeriod;

    mapping(address => uint256) public votingWeight;

    event VotingWeightUpdated(address indexed account, uint256 previousWeight, uint256 newWeight);
    event QuorumWeightUpdated(uint256 previousWeight, uint256 newWeight);
    event VotingPeriodUpdated(uint64 previousPeriod, uint64 newPeriod);
    event AdminChanged(address indexed previousAdmin, address indexed newAdmin);

    error NotAdmin();
    error ZeroAddress();
    error InvalidQuorum();
    error InvalidVotingPeriod();
    error VotingWeightTooLarge();

    modifier onlyAdmin() {
        if (msg.sender != admin) revert NotAdmin();
        _;
    }

    constructor(address admin_, uint256 quorumWeight_, uint64 votingPeriod_) {
        if (admin_ == address(0)) revert ZeroAddress();
        if (quorumWeight_ == 0 || quorumWeight_ > MAX_VOTING_WEIGHT) revert InvalidQuorum();
        if (votingPeriod_ < MIN_VOTING_PERIOD || votingPeriod_ > MAX_VOTING_PERIOD) {
            revert InvalidVotingPeriod();
        }
        admin = admin_;
        quorumWeight = quorumWeight_;
        votingPeriod = votingPeriod_;
        emit AdminChanged(address(0), admin_);
        emit QuorumWeightUpdated(0, quorumWeight_);
        emit VotingPeriodUpdated(0, votingPeriod_);
    }

    /// @notice Assign or replace the voting weight for an account.
    function setVotingWeight(address account, uint256 newWeight) external onlyAdmin {
        if (account == address(0)) revert ZeroAddress();
        if (newWeight > MAX_VOTING_WEIGHT) revert VotingWeightTooLarge();
        uint256 previousWeight = votingWeight[account];
        votingWeight[account] = newWeight;
        emit VotingWeightUpdated(account, previousWeight, newWeight);
    }

    /// @notice Set the participation threshold required before finalization.
    function setQuorumWeight(uint256 newQuorumWeight) external onlyAdmin {
        if (newQuorumWeight == 0 || newQuorumWeight > MAX_VOTING_WEIGHT) revert InvalidQuorum();
        uint256 previousWeight = quorumWeight;
        quorumWeight = newQuorumWeight;
        emit QuorumWeightUpdated(previousWeight, newQuorumWeight);
    }

    /// @notice Set the number of blocks a proposal remains open for voting.
    function setVotingPeriod(uint64 newVotingPeriod) external onlyAdmin {
        if (newVotingPeriod < MIN_VOTING_PERIOD || newVotingPeriod > MAX_VOTING_PERIOD) {
            revert InvalidVotingPeriod();
        }
        uint64 previousPeriod = votingPeriod;
        votingPeriod = newVotingPeriod;
        emit VotingPeriodUpdated(previousPeriod, newVotingPeriod);
    }

    /// @notice Transfer the admin role to a new address.
    function transferAdmin(address newAdmin) external onlyAdmin {
        if (newAdmin == address(0)) revert ZeroAddress();
        address previousAdmin = admin;
        admin = newAdmin;
        emit AdminChanged(previousAdmin, newAdmin);
    }
}
