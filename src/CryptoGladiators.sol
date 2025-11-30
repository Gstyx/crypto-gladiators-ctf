// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

contract CryptoGladiators is ReentrancyGuard {
    // --- STORAGE LAYOUT ---
    
    // Slot 0: owner (20 bytes) + paused (1 byte). Sobram 11 bytes.
    address public owner;
    bool public paused;
    address public treasury;
    uint256 public entryFee;
    uint256 public bossHp;
    bytes32 private _bossSecretWeakness;

    mapping(address => uint256) public lastAttackTime;

    event Attack(address indexed player, bool success, uint256 prize);
    event Deposit(address indexed sender, uint256 amount);

    constructor(bytes32 _secret) payable {
        owner = msg.sender;
        treasury = msg.sender;
        entryFee = 1 ether;
        bossHp = 1_000_000; 
        _bossSecretWeakness = _secret;
    }

    receive() external payable {
        emit Deposit(msg.sender, msg.value);
    }

    function attackBoss(bytes32 _guess) external payable nonReentrant {
        require(!paused, "Game paused");
        require(msg.value >= entryFee, "Insufficient fee");
        require(msg.sender != owner, "Admin cannot play");

        // Mecânica de Cooldown simples
        require(block.timestamp >= lastAttackTime[msg.sender] + 1 minutes, "Wait cooldown");
        lastAttackTime[msg.sender] = block.timestamp;

        if (_guess == _bossSecretWeakness) {
            // CRITICAL HIT!
            uint256 prize = address(this).balance;
            bossHp = 0;
            
            // Zera o segredo para evitar replay imediato 
            _bossSecretWeakness = bytes32(0);
            
            // Paga o vencedor
            (bool sent, ) = msg.sender.call{value: prize}("");
            require(sent, "Failed to send prize");
            
            emit Attack(msg.sender, true, prize);
        } else {
            // MISS!
            // O jogador perde o ETH enviado. 
            // O dinheiro fica no contrato aumentando o prêmio do próximo.
            emit Attack(msg.sender, false, 0);
        }
    }
}