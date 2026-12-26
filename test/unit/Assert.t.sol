// SPDX-License-Identifier: MIT

pragma solidity 0.8.39;

import { Test } from "forge-std/Test.sol";
import { Assert } from "src/utils/Assert.sol";

/// forge-config: default.allow_internal_expect_revert = true
contract AssertTest is Test {
    // =========================================================================
    // Tests - Address
    // =========================================================================

    function test_Address_NotZero_PassesWhenNonZero() public pure {
        Assert.notZero(address(1));
    }

    function test_RevertWhen_Address_NotZero_Zero() public {
        vm.expectRevert(Assert.Assert__ZeroAddress.selector);
        Assert.notZero(address(0));
    }

    function test_Address_Ne_PassesWhenNotEqual() public pure {
        Assert.ne(address(1), address(2));
    }

    function test_RevertWhen_Address_Ne_Equal() public {
        address a = address(1);
        vm.expectRevert(Assert.Assert__NeFailed.selector);
        Assert.ne(a, a);
    }

    // =========================================================================
    // Tests - Uint256
    // =========================================================================

    function test_Uint_NotZero_PassesWhenNonZero() public pure {
        Assert.notZero(uint256(1));
    }

    function test_RevertWhen_Uint_NotZero_Zero() public {
        vm.expectRevert(Assert.Assert__Zero.selector);
        Assert.notZero(uint256(0));
    }

    function test_Uint_Eq_PassesWhenEqual() public pure {
        uint256 a = 42;
        Assert.eq(a, a);
    }

    function test_RevertWhen_Uint_Eq_NotEqual() public {
        vm.expectRevert(Assert.Assert__EqFailed.selector);
        Assert.eq(uint256(1), uint256(2));
    }

    function test_Uint_Gt_PassesWhenGreaterThan() public pure {
        Assert.gt(uint256(2), uint256(1));
    }

    function test_RevertWhen_Uint_Gt_Less() public {
        vm.expectRevert(Assert.Assert__GtFailed.selector);
        Assert.gt(uint256(1), uint256(2));
    }

    function test_RevertWhen_Uint_Gt_Equal() public {
        vm.expectRevert(Assert.Assert__GtFailed.selector);
        Assert.gt(uint256(1), uint256(1));
    }
}
