// SPDX-License-Identifier: MIT

pragma solidity 0.8.39;

/// @title Assert
///
/// @notice Checks that revert with a named error when they fail.
library Assert {
    // =========================================================================
    // Errors
    // =========================================================================

    /// @notice Thrown when a value is zero.
    error Assert__Zero();

    /// @notice Thrown when an address is the zero address.
    error Assert__ZeroAddress();

    /// @notice Thrown when two values should be equal but are not.
    error Assert__EqFailed();

    /// @notice Thrown when two values should differ but are equal.
    error Assert__NeFailed();

    /// @notice Thrown when a value is not greater than the other.
    error Assert__GtFailed();

    // =========================================================================
    // Functions - Address
    // =========================================================================

    /// @notice Reverts if `x` is the zero address.
    ///
    /// @param x The address to test.
    function notZero(address x) internal pure {
        if (x == address(0)) revert Assert__ZeroAddress();
    }

    /// @notice Reverts if `x` is equal to `y`.
    ///
    /// @param x The first address.
    /// @param y The second address.
    function ne(address x, address y) internal pure {
        if (x == y) revert Assert__NeFailed();
    }

    // =========================================================================
    // Functions - Uint256
    // =========================================================================

    /// @notice Reverts if `x` is equal to zero.
    ///
    /// @param x The uint256 to test.
    function notZero(uint256 x) internal pure {
        if (x == 0) revert Assert__Zero();
    }

    /// @notice Reverts if `x` is not equal to `y`.
    ///
    /// @param x The first uint256 to test.
    /// @param y The second uint256 to test.
    function eq(uint256 x, uint256 y) internal pure {
        if (x != y) revert Assert__EqFailed();
    }

    /// @notice Reverts if `x` is not greater than `y`.
    ///
    /// @param x The first uint256 to test.
    /// @param y The second uint256 to test.
    function gt(uint256 x, uint256 y) internal pure {
        if (x <= y) revert Assert__GtFailed();
    }
}
