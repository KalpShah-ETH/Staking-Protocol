// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract RewardToken is ERC20, Ownable {
    uint256 public constant MAX_SUPPLY = 10_000_000 * 1e18;

    error MaxSupplyExceeded();
    error ZeroAddr();

    constructor() ERC20("Reward Token", "RWD") Ownable(msg.sender) {
        _mint(msg.sender, 1_000_000 * 1e18);
    }

    // mint rewards for staking protocol
    function mint(address to, uint256 amnt) external onlyOwner {
        if (totalSupply() + amnt > MAX_SUPPLY) revert MaxSupplyExceeded();
        if (to == address(0)) revert ZeroAddr();
        _mint(to, amnt);
    }

    function burn(uint256 amount) external {
        _burn(msg.sender, amount);
    }
}
