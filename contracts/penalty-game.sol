// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

contract TwoPlayerGame {
    // ===================== STATE =====================
    address payable public player1;
    address payable public player2;

    uint256 public betAmount;
    bool public gameActive;
    bool public gameFinished;
    uint256 public roundCount;

    enum RoundResult { None, Player1Win, Player2Win, Draw }

    struct Round {
        uint256 id;
        string player1Move;
        string player2Move;
        RoundResult result;
    }

    Round[] public rounds;

    // ===================== MODIFIERS =====================
    modifier onlyPlayers() {
        require(msg.sender == player1 || msg.sender == player2, "Not a player");
        _;
    }

    modifier gameIsActive() {
        require(gameActive && !gameFinished, "Game not active");
        _;
    }

    // ===================== CONSTRUCTOR =====================
    constructor(address payable _player2) payable {
        player1 = payable(msg.sender); // whoever deploys is player1
        player2 = _player2;
        gameActive = false;
        gameFinished = false;
    }

    // ===================== GAME FLOW =====================
    function startGame() external payable onlyPlayers {
        require(!gameActive, "Game already started");
        require(!gameFinished, "Game already finished");
        require(msg.value > 0, "Must send a bet");

        if (msg.sender == player1) {
            betAmount = msg.value;
        } else if (msg.sender == player2) {
            require(msg.value == betAmount, "Bet must match player1");
        }

        // Start only if both have deposited the same bet
        if (address(this).balance == betAmount * 2) {
            gameActive = true;
        }
    }

    function playRound(string memory move1, string memory move2)
        external
        onlyPlayers
        gameIsActive
    {
        roundCount++;
        RoundResult result = _determineWinner(move1, move2);
        rounds.push(Round(roundCount, move1, move2, result));
    }

    function _determineWinner(string memory move1, string memory move2)
        private
        pure
        returns (RoundResult)
    {
        // Example: Rock-Paper-Scissors logic
        if (
            keccak256(bytes(move1)) == keccak256(bytes(move2))
        ) return RoundResult.Draw;

        if (
            (keccak256(bytes(move1)) == keccak256(bytes("rock")) &&
                keccak256(bytes(move2)) == keccak256(bytes("scissors"))) ||
            (keccak256(bytes(move1)) == keccak256(bytes("paper")) &&
                keccak256(bytes(move2)) == keccak256(bytes("rock"))) ||
            (keccak256(bytes(move1)) == keccak256(bytes("scissors")) &&
                keccak256(bytes(move2)) == keccak256(bytes("paper")))
        ) return RoundResult.Player1Win;

        return RoundResult.Player2Win;
    }

    // ===================== GAME END =====================
    function finishGame(uint256 player1Wins, uint256 player2Wins)
        external
        onlyPlayers
        gameIsActive
    {
        require(!gameFinished, "Already finished");

        gameFinished = true;
        gameActive = false;

        if (player1Wins > player2Wins) {
            player1.transfer(address(this).balance);
        } else if (player2Wins > player1Wins) {
            player2.transfer(address(this).balance);
        } else {
            // Draw → split the pot
            uint256 half = address(this).balance / 2;
            player1.transfer(half);
            player2.transfer(half);
        }
    }

    // ===================== VIEW HELPERS =====================
    function getAllRounds() external view returns (Round[] memory) {
        return rounds;
    }

    function getContractBalance() external view returns (uint256) {
        return address(this).balance;
    }
}
