# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a Noir zero-knowledge proof circuit project for a card game called "Mentiroso" (Spanish for "Liar"). The game uses ZK proofs to verify card hands while keeping the actual cards hidden from opponents. Players commit to their hands via Poseidon hashes and later submit proofs to verify they meet certain conditions without revealing their cards.

## Technology Stack

- **Noir**: Zero-knowledge proof circuit language
- **Nargo**: Noir's package manager and build tool

## Common Commands

```bash
# Compile the circuit
nargo compile

# Run tests
nargo test

# Execute the circuit
nargo execute

# Check for errors without compiling
nargo check

# Format code
nargo fmt
```

## Game Architecture

The game follows this flow:

1. **Game Creation & Joining**
   - `create_game()` - Creates a new game and emits an event with the game ID
   - `join_game(game_id)` - Creates a game round and randomly selects a condition

2. **Hand Commitment Phase**
   - Players receive 3 cards (represented as `[value, suit, value, suit, value, suit]` where each is u8)
   - Cards are hashed using Poseidon hash: `poseidon::bn254::hash_2([a, b])` then hash the result with c
   - `submit_hand_commitment(game_id, hash)` - Both players submit their hand commitment

3. **Condition Resolution**
   - `resolve_condition(game_id, player_selection)` - Both players resolve the condition
   - `resolve_challenge(game_id, player_selection)` - Handle challenges

4. **Proof Submission**
   - `submit_proof(game_id, proof)` - Both players submit ZK proofs
   - When both proofs are submitted, the contract validates them and calculates points/life
   - A new round is created and the process repeats until someone loses

## Card Representation

- Cards are represented as an array: `[value, suit, value, suit, value, suit]`
- Values: A=1, 2-10, J=11, Q=12, K=13
- Each value and suit is a u8

## Public Fields

The circuit's public inputs include:
- `game_id`
- `hand_commitment`
- `condition_id`
- `comparator`
- `value`
- `suit` (0 if condition doesn't need it)

## Condition Types

The game supports various condition types that players must prove they meet:

**Sum-based conditions:**
- Cards sum more than X (10, 15, 20)
- Cards sum less than X (10, 15, 20)

**Exact count conditions (X can be 0,1,2,3):**
- Exactly X cards of a specific suit
- Exactly X even cards
- Exactly X odd cards
- Exactly X cards of a specific value
- Exactly X cards with the same value
- Exactly X cards less/greater than a specific value

**Uniqueness conditions:**
- X distinct cards (no repeated values)
- Cards from exactly 1/2/3 different suits

**Min/Max conditions:**
- Highest card is greater/less/equal to X
- Lowest card is greater/less/equal to X

**At-least conditions:**
- At least X cards of a specific suit

## Hash Generation

Hand commitments use Poseidon hashing:
```
use std::hash::poseidon;
result = poseidon::bn254::hash_2([a, b]);
result = poseidon::bn254::hash_2([result, c]);
```
