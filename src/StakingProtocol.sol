// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "./interfaces/IStakingProtocol.sol";

contract StakingProtocol is IStakingProtocol, ReentrancyGuard, Ownable {
    using SafeERC20 for IERC20;

    IERC20 public immutable stakeToken;
    IERC20 public immutable rewardToken;

    uint256 public rewardRatePerSecond;
    uint256 public totalStaked;
    uint256 public rewardPool;

    struct UserInfo {
        uint256 stakedAmount;
        uint256 lastUpdateTime;
        uint256 pendingRewards;
    }

    mapping(address => UserInfo) public userInfo;

    constructor(
        address _stakeToken,
        address _rewardToken,
        uint256 _rewardRate
    ) Ownable(msg.sender) {
        if (_stakeToken == address(0)) revert ZeroAddress();
        if (_rewardToken == address(0)) revert ZeroAddress();

        stakeToken = IERC20(_stakeToken);
        rewardToken = IERC20(_rewardToken);
        rewardRatePerSecond = _rewardRate;
    }

    function stake(uint256 amount) external nonReentrant {
        if (amount == 0) revert ZeroAmount();

        _updateRewards(msg.sender);

        userInfo[msg.sender].stakedAmount += amount;
        totalStaked += amount;

        stakeToken.safeTransferFrom(msg.sender, address(this), amount);

        emit Staked(msg.sender, amount);
    }

    function withdraw(uint256 amount) external nonReentrant {
        if (amount == 0) revert ZeroAmount();
        if (userInfo[msg.sender].stakedAmount < amount)
            revert InsufficientStake();

        _updateRewards(msg.sender);

        userInfo[msg.sender].stakedAmount -= amount;
        totalStaked -= amount;

        stakeToken.safeTransfer(msg.sender, amount);

        emit Withdrawn(msg.sender, amount);
    }

    function claimRewards() external nonReentrant {
        _updateRewards(msg.sender);

        uint256 pending = userInfo[msg.sender].pendingRewards;
        if (pending == 0) revert ZeroAmount();
        if (rewardPool < pending) revert InsufficientRewardPool();

        userInfo[msg.sender].pendingRewards = 0;
        rewardPool -= pending;

        rewardToken.safeTransfer(msg.sender, pending);

        emit RewardsClaimed(msg.sender, pending);
    }

    function fundRewards(uint256 amount) external onlyOwner {
        if (amount == 0) revert ZeroAmount();

        rewardPool += amount;
        rewardToken.safeTransferFrom(msg.sender, address(this), amount);

        emit RewardPoolFunded(amount);
    }

    function updateRewardRate(uint256 newRate) external onlyOwner {
        rewardRatePerSecond = newRate;
        emit RewardRateUpdated(newRate);
    }

    function pendingRewards(address user) external view returns (uint256) {
        UserInfo memory info = userInfo[user];
        if (info.stakedAmount == 0) return info.pendingRewards;

        uint256 elapsed = block.timestamp - info.lastUpdateTime;
        uint256 newRewards = (elapsed *
            rewardRatePerSecond *
            info.stakedAmount) / 1e18;

        return info.pendingRewards + newRewards;
    }

    function getUserStake(address user) external view returns (uint256) {
        return userInfo[user].stakedAmount;
    }

    function _updateRewards(address user) internal {
        UserInfo storage info = userInfo[user];

        if (info.lastUpdateTime == 0) {
            info.lastUpdateTime = block.timestamp;
            return;
        }

        if (info.stakedAmount > 0) {
            uint256 elapsed = block.timestamp - info.lastUpdateTime;
            uint256 newRewards = (elapsed *
                rewardRatePerSecond *
                info.stakedAmount) / 1e18;
            info.pendingRewards += newRewards;
        }

        info.lastUpdateTime = block.timestamp;
    }
}
