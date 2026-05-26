// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;
// KiloTally — USDC-weighted voting polls
contract KiloTally {
    address public owner;
    struct Poll {
        string question;
        uint256 deadline;
        bool active;
        uint256 optionCount;
    }
    Poll[] public polls;
    mapping(uint256 => string[])   public pollOptions;
    mapping(uint256 => uint256[])  public pollVotes;
    mapping(uint256 => mapping(address => bool)) public hasVoted;
    uint256 public minVote = 0.001 ether;
    event PollCreated(uint256 indexed id, string question, uint256 deadline);
    event Voted(uint256 indexed pollId, address voter, uint256 optionId, uint256 weight);
    event PollClosed(uint256 indexed id);
    constructor() { owner = msg.sender; }
    modifier onlyOwner() { require(msg.sender == owner, "Not owner"); _; }
    function createPoll(string calldata question, string[] calldata options, uint256 duration) external onlyOwner returns (uint256) {
        require(options.length >= 2 && options.length <= 8, "2-8 options");
        uint256 id = polls.length;
        polls.push(Poll(question, block.timestamp + duration, true, options.length));
        for (uint256 i = 0; i < options.length; i++) {
            pollOptions[id].push(options[i]);
            pollVotes[id].push(0);
        }
        emit PollCreated(id, question, block.timestamp + duration);
        return id;
    }
    function vote(uint256 pollId, uint256 optionId) external payable {
        Poll storage p = polls[pollId];
        require(p.active && block.timestamp < p.deadline, "Poll closed");
        require(!hasVoted[pollId][msg.sender], "Already voted");
        require(msg.value >= minVote, "Min vote amount");
        require(optionId < p.optionCount, "Invalid option");
        hasVoted[pollId][msg.sender] = true;
        pollVotes[pollId][optionId] += msg.value;
        emit Voted(pollId, msg.sender, optionId, msg.value);
    }
    function getResults(uint256 pollId) external view returns (string[] memory opts, uint256[] memory weights) {
        return (pollOptions[pollId], pollVotes[pollId]);
    }
    function closePoll(uint256 pollId) external onlyOwner { polls[pollId].active = false; emit PollClosed(pollId); }
    function pollCount() external view returns (uint256) { return polls.length; }
    function collect() external onlyOwner { payable(owner).transfer(address(this).balance); }
}