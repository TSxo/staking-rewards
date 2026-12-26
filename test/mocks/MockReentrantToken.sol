// SPDX-License-Identifier: MIT

pragma solidity 0.8.39;

import { Address } from "@openzeppelin/contracts/utils/Address.sol";
import { MockToken } from "./MockToken.sol";

/// @dev A mock ERC20 token that, once armed, makes a call during every
/// transfer. To be used only for testing.
contract MockReentrantToken is MockToken {
    address private _target;
    bytes private _data;

    /// @dev Calls `target` with `data` during every transfer from now on.
    function arm(address target, bytes calldata data) public {
        _target = target;
        _data = data;
    }

    function _update(address from, address to, uint256 value) internal override {
        super._update(from, to, value);
        if (_target != address(0)) Address.functionCall(_target, _data);
    }
}
