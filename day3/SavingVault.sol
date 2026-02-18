// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;


interface IERC20 {
    function transfer(address to, uint256 amount) external returns (bool);

    function transferFrom(
        address from,
        address to,
        uint256 amount
    ) external returns (bool);

    function balanceOf(address account) external view returns (uint256);

    function allowance(address owner, address spender)
        external
        view
        returns (uint256);
}


contract SavingsVault {


    // Tracks ETH saved by each user
    mapping(address => uint256) private ethBalances;

    // Tracks ERC20 saved by user => token => amount
    mapping(address => mapping(address => uint256)) private tokenBalances;

    
    event EthDeposited(address indexed user, uint256 amount);
    event EthWithdrawn(address indexed user, uint256 amount);

    event TokenDeposited(address indexed user, address indexed token, uint256 amount);
    event TokenWithdrawn(address indexed user, address indexed token, uint256 amount);



    // Deposit ETH into contract
    function depositEth() external payable {
        require(msg.value > 0, "Zero deposit");

        ethBalances[msg.sender] += msg.value;

        emit EthDeposited(msg.sender, msg.value);
    }

    // Check ETH balance
    function getEthBalance(address user) external view returns (uint256) {
        return ethBalances[user];
    }

    // Withdraw ETH
    function withdrawEth(uint256 amount) external {
        require(amount > 0, "Zero amount");
        require(ethBalances[msg.sender] >= amount, "Insufficient balance");

        ethBalances[msg.sender] -= amount;

        (bool success, ) = msg.sender.call{value: amount}("");
        require(success, "ETH transfer failed");

        emit EthWithdrawn(msg.sender, amount);
    }


    // Deposit ERC20 token
    function depositToken(address token, uint256 amount) external {
        require(amount > 0, "Zero deposit");

        IERC20 erc20 = IERC20(token);

        // Check allowance first
        uint256 allowed = erc20.allowance(msg.sender, address(this));
        require(allowed >= amount, "Insufficient allowance");

        bool success = erc20.transferFrom(msg.sender, address(this), amount);
        require(success, "Transfer failed");

        tokenBalances[msg.sender][token] += amount;

        emit TokenDeposited(msg.sender, token, amount);
    }

    // Check ERC20 balance
    function getTokenBalance(address user, address token)
        external
        view
        returns (uint256)
    {
        return tokenBalances[user][token];
    }

    // Withdraw ERC20 token
    function withdrawToken(address token, uint256 amount) external {
        require(amount > 0, "Zero amount");
        require(
            tokenBalances[msg.sender][token] >= amount,
            "Insufficient balance"
        );

        tokenBalances[msg.sender][token] -= amount;

        bool success = IERC20(token).transfer(msg.sender, amount);
        require(success, "Transfer failed");

        emit TokenWithdrawn(msg.sender, token, amount);
    }

                            
    //Receive ETH

    receive() external payable {
        ethBalances[msg.sender] += msg.value;
        emit EthDeposited(msg.sender, msg.value);
    }
}

