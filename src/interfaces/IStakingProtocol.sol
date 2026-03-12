// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IStakingProtocol {
    event Staked(address indexed user, uint256 amount);
    event Withdrawn(address indexed user, uint256 amount);
    event RewardsClaimed(address indexed user, uint256 amount);
    event RewardPoolFunded(uint256 amount);
    event RewardRateUpdated(uint256 newRate);

    error ZeroAmount();
    error InsufficientStake();
    error InsufficientRewardPool();
    error ZeroAddress();

    function stake(uint256 amount) external;

    function withdraw(uint256 amount) external;

    function claimRewards() external;

    function fundRewards(uint256 amount) external;

    function updateRewardRate(uint256 newRate) external;

    function pendingRewards(address user) external view returns (uint256);

    function getUserStake(address user) external view returns (uint256);
}
