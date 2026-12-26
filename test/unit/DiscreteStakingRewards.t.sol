// SPDX-License-Identifier: MIT

pragma solidity 0.8.39;

import { Ownable } from "@openzeppelin/contracts/access/Ownable.sol";
import { ReentrancyGuard } from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import { stdError } from "forge-std/Test.sol";

import { DiscreteStakingRewards } from "src/discrete-staking-rewards/DiscreteStakingRewards.sol";
import { Assert } from "src/utils/Assert.sol";

import { Base } from "test/Base.t.sol";
import { MockFeeToken } from "test/mocks/MockFeeToken.sol";
import { MockReentrantToken } from "test/mocks/MockReentrantToken.sol";

interface TestEvents {
    event Stake(address indexed user, uint256 amount);
    event Unstake(address indexed user, uint256 amount);
    event ClaimRewards(address indexed user, uint256 amount);
    event DepositRewards(uint256 amount);
}

contract DiscreteStakingRewardsTest is Base, TestEvents {
    // =========================================================================
    // State
    // =========================================================================

    DiscreteStakingRewards staking;
    address stakingAddr;

    // =========================================================================
    // Setup
    // =========================================================================

    function setUp() public {
        _initBase();

        staking = new DiscreteStakingRewards(owner, stakingTokenAddr, rewardTokenAddr);
        stakingAddr = address(staking);

        _dealTokens(stakingAddr);
    }

    // =========================================================================
    // Test - Constructor
    // =========================================================================

    function test_Constructor_InitializesCorrectly() public view {
        assertEq(staking.owner(), owner);
        assertEq(staking.stakingToken(), stakingTokenAddr);
        assertEq(staking.rewardToken(), rewardTokenAddr);
        assertEq(staking.index(), 0);
        assertEq(staking.totalSupply(), 0);
        assertEq(staking.rewardBalance(), 0);
    }

    function test_RevertWhen_Constructor_OwnerIsZeroAddress() public {
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableInvalidOwner.selector, address(0)));
        new DiscreteStakingRewards(address(0), stakingTokenAddr, rewardTokenAddr);
    }

    function test_RevertWhen_Constructor_StakingTokenIsZeroAddress() public {
        vm.expectRevert(Assert.Assert__ZeroAddress.selector);
        new DiscreteStakingRewards(owner, address(0), rewardTokenAddr);
    }

    function test_RevertWhen_Constructor_RewardTokenIsZeroAddress() public {
        vm.expectRevert(Assert.Assert__ZeroAddress.selector);
        new DiscreteStakingRewards(owner, stakingTokenAddr, address(0));
    }

    function test_RevertWhen_Constructor_TokensAreSame() public {
        vm.expectRevert(Assert.Assert__NeFailed.selector);
        new DiscreteStakingRewards(owner, stakingTokenAddr, stakingTokenAddr);
    }

    // =========================================================================
    // Test - Stake
    // =========================================================================

    function test_Stake_UpdatesBalanceAndTotalSupply() public {
        uint256 amount = 100 * SCALE;

        vm.expectEmit(true, false, false, true, stakingAddr);
        emit Stake(alice, amount);

        vm.prank(alice);
        staking.stake(amount);

        assertEq(staking.balanceOf(alice), amount);
        assertEq(staking.totalSupply(), amount);
        assertEq(stakingToken.balanceOf(stakingAddr), amount);
    }

    function test_RevertWhen_Stake_AmountIsZero() public {
        vm.prank(alice);
        vm.expectRevert(Assert.Assert__Zero.selector);
        staking.stake(0);
    }

    function testFuzz_Stake(uint256 amount, uint256 actorSeed) public {
        amount = bound(amount, 1, MINT_AMOUNT);
        address actor = _actor(actorSeed);

        vm.prank(actor);
        staking.stake(amount);

        assertEq(staking.balanceOf(actor), amount);
        assertEq(staking.totalSupply(), amount);
        assertEq(stakingToken.balanceOf(stakingAddr), amount);
    }

    // =========================================================================
    // Test - Unstake
    // =========================================================================

    function test_Unstake_UpdatesBalanceAndTotalSupply() public {
        uint256 stakeAmount = 100 * SCALE;
        uint256 unstakeAmount = 75 * SCALE;
        uint256 delta = stakeAmount - unstakeAmount;

        vm.prank(alice);
        staking.stake(stakeAmount);

        vm.expectEmit(true, false, false, true, stakingAddr);
        emit Unstake(alice, unstakeAmount);

        vm.prank(alice);
        staking.unstake(unstakeAmount);

        assertEq(staking.balanceOf(alice), delta);
        assertEq(staking.totalSupply(), delta);
        assertEq(stakingToken.balanceOf(stakingAddr), delta);
        assertEq(stakingToken.balanceOf(alice), MINT_AMOUNT - delta);
    }

    function test_RevertWhen_Unstake_AmountIsZero() public {
        vm.prank(alice);
        vm.expectRevert(Assert.Assert__Zero.selector);
        staking.unstake(0);
    }

    /// @dev Bob's stake keeps the total supply above the amount, so only the
    /// check on Alice's own balance can stop her.
    function test_RevertWhen_Unstake_AmountExceedsBalance() public {
        uint256 amount = 100 * SCALE;

        vm.prank(alice);
        staking.stake(amount);

        vm.prank(bob);
        staking.stake(amount);

        vm.prank(alice);
        vm.expectRevert(stdError.arithmeticError);
        staking.unstake(amount + 1);
    }

    function testFuzz_Unstake(uint256 stakeAmount, uint256 unstakeAmount, uint256 actorSeed) public {
        stakeAmount = bound(stakeAmount, 1, MINT_AMOUNT);
        unstakeAmount = bound(unstakeAmount, 1, stakeAmount);

        address actor = _actor(actorSeed);
        uint256 delta = stakeAmount - unstakeAmount;

        vm.prank(actor);
        staking.stake(stakeAmount);

        vm.prank(actor);
        staking.unstake(unstakeAmount);

        assertEq(staking.balanceOf(actor), delta);
        assertEq(staking.totalSupply(), delta);
    }

    // =========================================================================
    // Test - Deposit Rewards
    // =========================================================================

    function test_DepositRewards_UpdatesIndex() public {
        uint256 stakeAmount = 100 * SCALE;
        uint256 rewardAmount = 700 * SCALE;

        vm.prank(alice);
        staking.stake(stakeAmount);

        vm.expectEmit(false, false, false, true, stakingAddr);
        emit DepositRewards(rewardAmount);

        vm.prank(owner);
        staking.depositRewards(rewardAmount);

        uint256 expectedIndex = (rewardAmount * SCALE) / stakeAmount;
        assertEq(staking.index(), expectedIndex);
        assertEq(rewardToken.balanceOf(stakingAddr), rewardAmount);
        assertEq(staking.rewardBalance(), rewardAmount);
    }

    function test_RevertWhen_DepositRewards_AmountIsZero() public {
        vm.prank(owner);
        vm.expectRevert(Assert.Assert__Zero.selector);
        staking.depositRewards(0);
    }

    function test_RevertWhen_DepositRewards_CallerIsNotOwner() public {
        vm.prank(alice);
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, alice));
        staking.depositRewards(100 * SCALE);
    }

    function test_RevertWhen_DepositRewards_TotalSupplyIsZero() public {
        uint256 amount = 700 * SCALE;

        vm.prank(owner);
        vm.expectRevert(Assert.Assert__Zero.selector);
        staking.depositRewards(amount);
    }

    /// @dev With 10e18 staked, a deposit of 9 base units rounds the index
    /// increment to zero, so it would be locked and credited to no one. The
    /// smallest accepted deposit is 10.
    function test_RevertWhen_DepositRewards_TooSmallToRaiseIndex() public {
        vm.prank(alice);
        staking.stake(10 * SCALE);

        vm.prank(owner);
        vm.expectRevert(Assert.Assert__Zero.selector);
        staking.depositRewards(9);

        vm.prank(owner);
        staking.depositRewards(10);
        assertEq(staking.index(), 1);
    }

    function testFuzz_DepositRewards(uint256 stakeAmount, uint256 rewardAmount, uint256 actorSeed) public {
        stakeAmount = bound(stakeAmount, 1, MINT_AMOUNT);
        // The smallest deposit that raises the index.
        rewardAmount = bound(rewardAmount, stakeAmount / SCALE + 1, MINT_AMOUNT);

        address actor = _actor(actorSeed);

        vm.prank(actor);
        staking.stake(stakeAmount);

        vm.prank(owner);
        staking.depositRewards(rewardAmount);

        uint256 expectedIndex = (rewardAmount * SCALE) / stakeAmount;
        assertEq(staking.index(), expectedIndex);
    }

    // =========================================================================
    // Test - Reward Accrual and Claim
    // =========================================================================

    function test_PendingRewards_AccruesCorrectly() public {
        uint256 stakeAlice = 100 * SCALE;
        uint256 stakeBob = 200 * SCALE;
        uint256 deposit = 600 * SCALE;

        vm.prank(alice);
        staking.stake(stakeAlice);

        vm.prank(owner);
        staking.depositRewards(deposit / 2);

        uint256 expectedAlice1 = (deposit / 2 * stakeAlice) / stakeAlice;
        assertEq(staking.pendingRewards(alice), expectedAlice1);

        vm.prank(bob);
        staking.stake(stakeBob);

        vm.prank(owner);
        staking.depositRewards(deposit / 2);

        uint256 totalStaked = stakeAlice + stakeBob;
        uint256 secondDepositShareAlice = (deposit / 2 * stakeAlice) / totalStaked;
        uint256 secondDepositShareBob = (deposit / 2 * stakeBob) / totalStaked;

        assertEq(staking.pendingRewards(alice), expectedAlice1 + secondDepositShareAlice);
        assertEq(staking.pendingRewards(bob), secondDepositShareBob);
    }

    /// @dev Every update settles the account again, and none may lose what an
    /// earlier one stored.
    function test_PendingRewards_KeptAcrossUpdates() public {
        vm.prank(alice);
        staking.stake(100 * SCALE);

        vm.prank(owner);
        staking.depositRewards(700 * SCALE);

        uint256 pending = staking.pendingRewards(alice);
        assertGt(pending, 0);

        vm.startPrank(alice);
        staking.stake(SCALE);
        assertEq(staking.pendingRewards(alice), pending);

        staking.stake(SCALE);
        assertEq(staking.pendingRewards(alice), pending);

        staking.unstake(SCALE);
        assertEq(staking.pendingRewards(alice), pending);
        vm.stopPrank();
    }

    function test_ClaimRewards_TransfersAndResetsPending() public {
        uint256 stakeAmount = 100 * SCALE;
        uint256 rewardAmount = 700 * SCALE;

        vm.prank(alice);
        staking.stake(stakeAmount);

        vm.prank(owner);
        staking.depositRewards(rewardAmount);

        uint256 pending = staking.pendingRewards(alice);
        assertEq(pending, rewardAmount);

        vm.expectEmit(true, false, false, true, stakingAddr);
        emit ClaimRewards(alice, pending);

        vm.prank(alice);
        staking.claimRewards();

        assertEq(rewardToken.balanceOf(alice), pending);
        assertEq(staking.pendingRewards(alice), 0);
        assertEq(staking.userIndex(alice), staking.index());
    }

    /// @dev Rewards already earned stay claimable once the last staker leaves.
    function test_ClaimRewards_AfterFullUnstake() public {
        vm.prank(alice);
        staking.stake(100 * SCALE);

        vm.prank(owner);
        staking.depositRewards(700 * SCALE);

        uint256 pending = staking.pendingRewards(alice);
        assertGt(pending, 0);

        vm.startPrank(alice);
        staking.unstake(100 * SCALE);
        staking.claimRewards();
        vm.stopPrank();

        assertEq(staking.totalSupply(), 0);
        assertEq(rewardToken.balanceOf(alice), pending);
    }

    function test_ClaimRewards_NoopIfZero() public {
        vm.recordLogs();

        vm.prank(alice);
        staking.claimRewards();

        // No transfer and no event.
        assertEq(vm.getRecordedLogs().length, 0);
    }

    function testFuzz_PendingRewards(uint256 stake1, uint256 stake2, uint256 rewardAmount) public {
        stake1 = bound(stake1, 1, 500 * SCALE);
        stake2 = bound(stake2, 1, 500 * SCALE);
        // The smallest deposit that raises the index.
        rewardAmount = bound(rewardAmount, (stake1 + stake2) / SCALE + 1, MINT_AMOUNT);

        vm.prank(alice);
        staking.stake(stake1);

        vm.prank(bob);
        staking.stake(stake2);

        vm.prank(owner);
        staking.depositRewards(rewardAmount);

        uint256 totalStaked = stake1 + stake2;
        uint256 pending1 = (rewardAmount * stake1) / totalStaked;
        uint256 pending2 = (rewardAmount * stake2) / totalStaked;

        assertApproxEqAbs(staking.pendingRewards(alice), pending1, 1000);
        assertApproxEqAbs(staking.pendingRewards(bob), pending2, 1000);
    }

    // =========================================================================
    // Test - Fee on Transfer
    // =========================================================================

    function test_RevertWhen_Stake_TokenTakesFee() public {
        MockFeeToken feeToken = new MockFeeToken(owner, 1000);
        feeToken.mint(alice, MINT_AMOUNT);

        DiscreteStakingRewards c = new DiscreteStakingRewards(owner, address(feeToken), rewardTokenAddr);

        vm.prank(alice);
        feeToken.approve(address(c), MINT_AMOUNT);

        vm.expectRevert(Assert.Assert__EqFailed.selector);
        vm.prank(alice);
        c.stake(100 * SCALE);
    }

    function test_RevertWhen_DepositRewards_TokenTakesFee() public {
        uint256 rewardAmount = 100 * SCALE;

        MockFeeToken feeToken = new MockFeeToken(owner, 1000);
        feeToken.mint(owner, MINT_AMOUNT);

        DiscreteStakingRewards c = new DiscreteStakingRewards(owner, stakingTokenAddr, address(feeToken));

        vm.prank(alice);
        stakingToken.approve(address(c), MINT_AMOUNT);

        vm.prank(alice);
        c.stake(MINT_AMOUNT / 2);

        vm.prank(owner);
        feeToken.approve(address(c), rewardAmount);

        vm.expectRevert(Assert.Assert__EqFailed.selector);
        vm.prank(owner);
        c.depositRewards(rewardAmount);
    }

    // =========================================================================
    // Test - Reentrancy
    // =========================================================================

    function test_RevertWhen_Stake_Reentered() public {
        (DiscreteStakingRewards c, MockReentrantToken stake,) = _deployReentrant();
        stake.arm(address(c), abi.encodeWithSignature("claimRewards()"));

        vm.prank(alice);
        vm.expectRevert(ReentrancyGuard.ReentrancyGuardReentrantCall.selector);
        c.stake(SCALE);
    }

    function test_RevertWhen_Unstake_Reentered() public {
        (DiscreteStakingRewards c, MockReentrantToken stake,) = _deployReentrant();
        stake.arm(address(c), abi.encodeWithSignature("claimRewards()"));

        vm.prank(alice);
        vm.expectRevert(ReentrancyGuard.ReentrancyGuardReentrantCall.selector);
        c.unstake(SCALE);
    }

    function test_RevertWhen_ClaimRewards_Reentered() public {
        (DiscreteStakingRewards c,, MockReentrantToken reward) = _deployReentrant();
        reward.arm(address(c), abi.encodeWithSignature("claimRewards()"));

        vm.prank(alice);
        vm.expectRevert(ReentrancyGuard.ReentrancyGuardReentrantCall.selector);
        c.claimRewards();
    }

    function test_RevertWhen_DepositRewards_Reentered() public {
        (DiscreteStakingRewards c,, MockReentrantToken reward) = _deployReentrant();
        reward.arm(address(c), abi.encodeWithSignature("claimRewards()"));

        vm.prank(owner);
        vm.expectRevert(ReentrancyGuard.ReentrancyGuardReentrantCall.selector);
        c.depositRewards(700 * SCALE);
    }

    /// @dev Deploys the contract over two tokens that can call back into it, with
    /// Alice staked and owed rewards. The tokens start unarmed.
    function _deployReentrant()
        private
        returns (DiscreteStakingRewards c, MockReentrantToken stake, MockReentrantToken reward)
    {
        stake = new MockReentrantToken();
        reward = new MockReentrantToken();
        c = new DiscreteStakingRewards(owner, address(stake), address(reward));

        stake.mint(alice, MINT_AMOUNT);
        reward.mint(owner, MINT_AMOUNT);

        vm.startPrank(alice);
        stake.approve(address(c), MINT_AMOUNT);
        c.stake(100 * SCALE);
        vm.stopPrank();

        vm.startPrank(owner);
        reward.approve(address(c), MINT_AMOUNT);
        c.depositRewards(700 * SCALE);
        vm.stopPrank();
    }

    // =========================================================================
    // Test - Views
    // =========================================================================

    function test_Index() public {
        uint256 stakeAmount = 100 * SCALE;
        uint256 rewardAmount = 700 * SCALE;

        vm.prank(alice);
        staking.stake(stakeAmount);

        vm.prank(owner);
        staking.depositRewards(rewardAmount);

        uint256 expectedIndex = (rewardAmount * SCALE) / stakeAmount;
        assertEq(staking.index(), expectedIndex);
    }

    function test_Index_ZeroSupply() public view {
        assertEq(staking.index(), 0);
    }
}
