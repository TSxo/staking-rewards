// SPDX-License-Identifier: MIT

pragma solidity 0.8.39;

import { MockToken } from "./MockToken.sol";

/// @dev A mock ERC20 token that takes a fee on every transfer, to be used only
/// for testing.
contract MockFeeToken is MockToken {
    uint256 constant BPS = 10_000;

    address private immutable FEE_RECIPIENT;
    uint256 private immutable FEE_BPS;

    constructor(address feeRecipient, uint256 feeBps) {
        FEE_RECIPIENT = feeRecipient;
        FEE_BPS = feeBps;
    }

    /// @dev Minting is free, so that tests start from round balances.
    function _update(address from, address to, uint256 value) internal override {
        uint256 fee = from == address(0) ? 0 : (value * FEE_BPS) / BPS;

        super._update(from, FEE_RECIPIENT, fee);
        super._update(from, to, value - fee);
    }
}
