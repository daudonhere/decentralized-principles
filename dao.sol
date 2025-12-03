// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

contract MinimalDAO {
    struct Proposal {
        address proposer;
        string description;
        bytes callData;
        address target;
        uint256 yes;
        uint256 no;
        uint256 startTime;
        uint256 endTime;
        bool executed;
        mapping(address => bool) voted;
    }

    uint256 public proposalCount;
    mapping(uint256 => Proposal) private proposals;

    uint256 public votingDuration = 3 minutes;
    uint256 public quorum = 1;
    address public admin;

    event ProposalCreated(uint256 id, address proposer);
    event Voted(uint256 id, address voter, bool support);
    event Executed(uint256 id, bool success);

    constructor() {
        admin = msg.sender;
    }

    modifier onlyAdmin() {
        require(msg.sender == admin, "only admin");
        _;
    }

    function createProposal(
        address target,
        bytes calldata callData,
        string calldata description
    ) external returns (uint256) {
        uint256 id = ++proposalCount;
        Proposal storage p = proposals[id];
        p.proposer = msg.sender;
        p.description = description;
        p.target = target;
        p.callData = callData;
        p.startTime = block.timestamp;
        p.endTime = block.timestamp + votingDuration;

        emit ProposalCreated(id, msg.sender);
        return id;
    }

    function vote(uint256 id, bool support) external {
        Proposal storage p = proposals[id];
        require(block.timestamp <= p.endTime, "ended");
        require(!p.voted[msg.sender], "voted");

        p.voted[msg.sender] = true;
        if (support) p.yes++;
        else p.no++;

        emit Voted(id, msg.sender, support);
    }

    function execute(uint256 id) external {
        Proposal storage p = proposals[id];
        require(block.timestamp > p.endTime, "not ended");
        require(!p.executed, "done");

        uint256 total = p.yes + p.no;
        require(total >= quorum, "no quorum");
        require(p.yes > p.no, "rejected");

        p.executed = true;

        (bool ok, ) = p.target.call(p.callData);
        emit Executed(id, ok);
        require(ok, "call failed");
    }

    function setQuorum(uint256 q) external onlyAdmin {
        quorum = q;
    }
}
