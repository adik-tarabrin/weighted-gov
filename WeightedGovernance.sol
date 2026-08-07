// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title WeightedGovernance
/// @notice Stores proposals, weighted votes, and quorum state.
/// @dev Voting power is assigned by the admin. Support values are 0 against, 1 for, 2 abstain.
contract WeightedGovernance {
    struct Proposal {
        address proposer;
        string description;
        uint64 startBlock;
        uint64 endBlock;
        uint256 forVotes;
        uint256 againstVotes;
        uint256 abstainVotes;
        uint64 voterCount;
        bool finalized;
        bool passed;
        bool quorumLogged;
    }

    struct Receipt {
        uint256 weight;
        uint8 support;
        bool voted;
    }

    uint256 public constant MAX_VOTING_WEIGHT = 1e30;
    uint256 public constant MAX_DESCRIPTION_BYTES = 280;
    uint256 public constant MAX_BATCH_SIZE = 50;
    uint64 public constant MIN_VOTING_PERIOD = 1;
    uint64 public constant MAX_VOTING_PERIOD = 1_000_000;

    address public admin;
    uint256 public quorumWeight;
    uint64 public votingPeriod;
    uint256 public proposalCount;

    mapping(address => uint256) public votingWeight;
    mapping(uint256 => Proposal) private _proposals;
    mapping(uint256 => mapping(address => Receipt)) private _receipts;

    event ProposalCreated(
        uint256 indexed proposalId,
        address indexed proposer,
        string description,
        uint64 startBlock,
        uint64 endBlock
    );
    event VoteCast(
        uint256 indexed proposalId,
        address indexed voter,
        uint8 support,
        uint256 weight,
        uint256 forVotes,
        uint256 againstVotes,
        uint256 abstainVotes
    );
    event QuorumReached(uint256 indexed proposalId, uint256 totalVotes, uint256 quorumWeight);
    event ProposalFinalized(
        uint256 indexed proposalId,
        bool passed,
        uint256 forVotes,
        uint256 againstVotes,
        uint256 abstainVotes
    );
    event VotingWeightUpdated(address indexed account, uint256 previousWeight, uint256 newWeight);
    event QuorumWeightUpdated(uint256 previousWeight, uint256 newWeight);
    event VotingPeriodUpdated(uint64 previousPeriod, uint64 newPeriod);
    event AdminChanged(address indexed previousAdmin, address indexed newAdmin);

    error NotAdmin();
    error ZeroAddress();
    error InvalidQuorum();
    error InvalidVotingPeriod();
    error InvalidDescriptionLength();
    error UnknownProposal();
    error VotingClosed();
    error AlreadyVoted();
    error InvalidSupport();
    error NoVotingWeight();
    error VotingWeightTooLarge();
    error VotingStillOpen();
    error AlreadyFinalized();
    error QuorumNotMet(uint256 totalVotes, uint256 required);
    error InvalidBatchRange();
    error BatchTooLarge();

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

    /// @notice Create a proposal and return its identifier.
    /// @param description Human-readable proposal text, up to 280 bytes.
    function propose(string calldata description) external returns (uint256 proposalId) {
        uint256 descriptionLength = bytes(description).length;
        if (descriptionLength == 0 || descriptionLength > MAX_DESCRIPTION_BYTES) {
            revert InvalidDescriptionLength();
        }

        proposalId = proposalCount + 1;
        proposalCount = proposalId;
        uint64 startBlock = uint64(block.number);
        uint64 endBlock = startBlock + votingPeriod;

        Proposal storage proposal = _proposals[proposalId];
        proposal.proposer = msg.sender;
        proposal.description = description;
        proposal.startBlock = startBlock;
        proposal.endBlock = endBlock;

        emit ProposalCreated(proposalId, msg.sender, description, startBlock, endBlock);
    }

    /// @notice Cast a weighted vote on an open proposal.
    /// @param proposalId Proposal identifier.
    /// @param support 0 against, 1 for, 2 abstain.
    function vote(uint256 proposalId, uint8 support) external {
        if (proposalId == 0 || proposalId > proposalCount) revert UnknownProposal();
        if (support > 2) revert InvalidSupport();

        Proposal storage proposal = _proposals[proposalId];
        if (block.number < proposal.startBlock || block.number > proposal.endBlock) {
            revert VotingClosed();
        }

        Receipt storage receipt = _receipts[proposalId][msg.sender];
        if (receipt.voted) revert AlreadyVoted();

        uint256 weight = votingWeight[msg.sender];
        if (weight == 0) revert NoVotingWeight();

        receipt.weight = weight;
        receipt.support = support;
        receipt.voted = true;
        proposal.voterCount += 1;

        if (support == 0) {
            proposal.againstVotes += weight;
        } else if (support == 1) {
            proposal.forVotes += weight;
        } else {
            proposal.abstainVotes += weight;
        }

        uint256 totalVotes = proposal.forVotes + proposal.againstVotes + proposal.abstainVotes;
        if (!proposal.quorumLogged && totalVotes >= quorumWeight) {
            proposal.quorumLogged = true;
            emit QuorumReached(proposalId, totalVotes, quorumWeight);
        }

        emit VoteCast(
            proposalId,
            msg.sender,
            support,
            weight,
            proposal.forVotes,
            proposal.againstVotes,
            proposal.abstainVotes
        );
    }

    /// @notice Finalize a proposal after its voting period has ended.
    /// @return passed True when quorum is met and for votes exceed against votes.
    function finalize(uint256 proposalId) external returns (bool passed) {
        if (proposalId == 0 || proposalId > proposalCount) revert UnknownProposal();
        Proposal storage proposal = _proposals[proposalId];
        if (block.number <= proposal.endBlock) revert VotingStillOpen();
        if (proposal.finalized) revert AlreadyFinalized();

        uint256 totalVotes = proposal.forVotes + proposal.againstVotes + proposal.abstainVotes;
        if (totalVotes < quorumWeight) revert QuorumNotMet(totalVotes, quorumWeight);

        passed = proposal.forVotes > proposal.againstVotes;
        proposal.finalized = true;
        proposal.passed = passed;

        emit ProposalFinalized(
            proposalId,
            passed,
            proposal.forVotes,
            proposal.againstVotes,
            proposal.abstainVotes
        );
    }

    /// @notice Read a proposal by identifier.
    function getProposal(uint256 proposalId) external view returns (Proposal memory) {
        if (proposalId == 0 || proposalId > proposalCount) revert UnknownProposal();
        return _proposals[proposalId];
    }

    /// @notice Read a voter receipt for a proposal.
    function getReceipt(uint256 proposalId, address voter) external view returns (Receipt memory) {
        return _receipts[proposalId][voter];
    }

    /// @notice Read the total weighted participation for a proposal.
    function totalVotes(uint256 proposalId) public view returns (uint256) {
        if (proposalId == 0 || proposalId > proposalCount) return 0;
        Proposal storage proposal = _proposals[proposalId];
        return proposal.forVotes + proposal.againstVotes + proposal.abstainVotes;
    }

    /// @notice Report whether voting is open for a proposal.
    function isActive(uint256 proposalId) external view returns (bool) {
        if (proposalId == 0 || proposalId > proposalCount) return false;
        Proposal storage proposal = _proposals[proposalId];
        return block.number >= proposal.startBlock && block.number <= proposal.endBlock && !proposal.finalized;
    }

    /// @notice Report whether a proposal has reached the current quorum weight.
    function quorumReached(uint256 proposalId) external view returns (bool) {
        return totalVotes(proposalId) >= quorumWeight;
    }

    /// @notice Read a bounded batch of proposals by inclusive id range.
    function getProposals(uint256 fromId, uint256 toId) external view returns (Proposal[] memory items) {
        if (fromId == 0 || fromId > toId || toId > proposalCount) revert InvalidBatchRange();
        uint256 count = toId - fromId + 1;
        if (count > MAX_BATCH_SIZE) revert BatchTooLarge();
        items = new Proposal[](count);
        for (uint256 i = 0; i < count; i += 1) {
            items[i] = _proposals[fromId + i];
        }
    }
}
