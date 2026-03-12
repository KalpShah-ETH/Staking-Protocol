// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/StakingProtocol.sol";
import "../src/tokens/StakeToken.sol";
import "../src/tokens/RewardToken.sol";

contract StakingProtocolTest is Test {

    StakingProtocol public stakingProtocol;
    StakeToken public stakeToken;
    RewardToken public rewardToken;

    address owner = address(this);
    address user1 = makeAddr("user1");
    address user2 = makeAddr("user2");

    uint256 constant REWARD_RATE = 0.001 ether;
    uint256 constant FUND_AMOUNT = 100_000 * 1e18;
    uint256 constant STAKE_AMOUNT = 1_000 * 1e18;

    function setUp() public {
        // deploy everything
        stakeToken = new StakeToken();
        rewardToken = new RewardToken();

        stakingProtocol = new StakingProtocol(
            address(stakeToken),
            address(rewardToken),
            REWARD_RATE
        );

        // fund reward pool
        rewardToken.approve(address(stakingProtocol), FUND_AMOUNT);
        stakingProtocol.fundRewards(FUND_AMOUNT);

        // give users tokens
        stakeToken.transfer(user1, STAKE_AMOUNT);
        stakeToken.transfer(user2, STAKE_AMOUNT);
    }

    function test_Stake() public {
        vm.startPrank(user1);
        stakeToken.approve(address(stakingProtocol), STAKE_AMOUNT);
        stakingProtocol.stake(STAKE_AMOUNT);
        vm.stopPrank();

        assertEq(stakingProtocol.getUserStake(user1), STAKE_AMOUNT);
        assertEq(stakingProtocol.totalStaked(), STAKE_AMOUNT);
    }

    function test_StakeZeroReverts() public {
        vm.prank(user1);
        vm.expectRevert(IStakingProtocol.ZeroAmount.selector);
        stakingProtocol.stake(0);
    }

    function test_Withdraw() public {
        vm.startPrank(user1);
        stakeToken.approve(address(stakingProtocol), STAKE_AMOUNT);
        stakingProtocol.stake(STAKE_AMOUNT);
        stakingProtocol.withdraw(STAKE_AMOUNT);
        vm.stopPrank();

        assertEq(stakingProtocol.getUserStake(user1), 0);
    }

    function test_WithdrawMoreThanStakedReverts() public {
        vm.startPrank(user1);
        stakeToken.approve(address(stakingProtocol), STAKE_AMOUNT);
        stakingProtocol.stake(STAKE_AMOUNT);

        vm.expectRevert(IStakingProtocol.InsufficientStake.selector);
        stakingProtocol.withdraw(STAKE_AMOUNT + 1);
        vm.stopPrank();
    }

    function test_RewardsAccrue() public {
        vm.startPrank(user1);
        stakeToken.approve(address(stakingProtocol), STAKE_AMOUNT);
        stakingProtocol.stake(STAKE_AMOUNT);
        vm.stopPrank();

        // skip 1 hour
        skip(3600);

        uint256 pending = stakingProtocol.pendingRewards(user1);
        assertGt(pending, 0);
    }

    function test_ClaimRewards() public {
        vm.startPrank(user1);
        stakeToken.approve(address(stakingProtocol), STAKE_AMOUNT);
        stakingProtocol.stake(STAKE_AMOUNT);
        vm.stopPrank();

        skip(3600);

        uint256 balanceBefore = rewardToken.balanceOf(user1);

        vm.prank(user1);
        stakingProtocol.claimRewards();

        uint256 balanceAfter = rewardToken.balanceOf(user1);
        assertGt(balanceAfter, balanceBefore);
    }

    function test_OnlyOwnerCanUpdateRate() public {
        vm.prank(user1);
        vm.expectRevert();
        stakingProtocol.updateRewardRate(999);
    }

    function test_OnlyOwnerCanFundRewards() public {
        vm.prank(user1);
        vm.expectRevert();
        stakingProtocol.fundRewards(1000);
    }

    function test_TwoUsersRewards() public {
        // user1 stakes more than user2
        vm.startPrank(user1);
        stakeToken.approve(address(stakingProtocol), STAKE_AMOUNT);
        stakingProtocol.stake(STAKE_AMOUNT);
        vm.stopPrank();

        vm.startPrank(user2);
        stakeToken.approve(address(stakingProtocol), STAKE_AMOUNT / 2);
        stakingProtocol.stake(STAKE_AMOUNT / 2);
        vm.stopPrank();

        skip(3600);

        // user1 should earn more than user2
        uint256 user1Rewards = stakingProtocol.pendingRewards(user1);
        uint256 user2Rewards = stakingProtocol.pendingRewards(user2);
        assertGt(user1Rewards, user2Rewards);
    }
}