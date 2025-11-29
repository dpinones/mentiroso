use std::hash::pedersen_hash;

// Private inputs - the actual cards
// Represented as [value1, suit1, value2, suit2, value3, suit3]
struct Hand {
    card1_value: u8,
    card1_suit: u8,
    card2_value: u8,
    card2_suit: u8,
    card3_value: u8,
    card3_suit: u8,
}

// Main circuit that validates a player's hand meets the condition
fn main(
    // Private inputs (known only to the player)
    hand: Hand,
    // Public inputs (known to everyone)
    _game_id: pub u32,  // Not used in circuit but needed for contract verification
    hand_commitment: pub Field,
    condition_id: pub u8,
    comparator: pub u8,
    value: pub u8,
    suit: pub u8,
) {
    // 1. Verify that the hand matches the commitment
    verify_hand_commitment(hand, hand_commitment);

    // 2. Validate the hand meets the condition
    let meets_condition = validate_condition(hand, condition_id, comparator, value, suit);
    assert(meets_condition, "Hand does not meet the condition");
}

// Verify that the hand commitment matches the actual cards
fn verify_hand_commitment(hand: Hand, commitment: Field) {
    let card1 = pack_card(hand.card1_value, hand.card1_suit);
    let card2 = pack_card(hand.card2_value, hand.card2_suit);
    let card3 = pack_card(hand.card3_value, hand.card3_suit);

    // Hash using Pedersen (alternative to Poseidon for this Noir version)
    // The commitment scheme ensures cards can't be changed after commitment
    let temp = pedersen_hash([card1, card2]);
    let computed_hash = pedersen_hash([temp, card3]);

    assert(computed_hash == commitment, "Hand commitment does not match");
}

// Pack a card (value, suit) into a single Field element
fn pack_card(value: u8, suit: u8) -> Field {
    (value as Field) * 256 + (suit as Field)
}

// Main validation function that routes to specific condition checks
fn validate_condition(
    hand: Hand,
    condition_id: u8,
    comparator: u8,
    value: u8,
    suit: u8,
) -> bool {
    if condition_id == 1 {
        // Sum more than X
        validate_sum_greater(hand, value)
    } else if condition_id == 2 {
        // Sum less than X
        validate_sum_less(hand, value)
    } else if condition_id == 3 {
        // Exactly X cards of a specific suit
        validate_exact_suit_count(hand, value, suit)
    } else if condition_id == 4 {
        // Exactly X even cards
        validate_exact_even_count(hand, value)
    } else if condition_id == 5 {
        // Exactly X odd cards
        validate_exact_odd_count(hand, value)
    } else if condition_id == 6 {
        // Exactly X cards of a specific value
        validate_exact_value_count(hand, value, suit) // suit param reused as target_value
    } else if condition_id == 7 {
        // Exactly X cards with the same value (pairs, trips)
        validate_exact_matching_cards(hand, value)
    } else if condition_id == 8 {
        // Exactly X cards less/greater than a specific value
        validate_exact_compared_to_value(hand, value, comparator, suit) // suit reused as threshold
    } else if condition_id == 9 {
        // X distinct cards (no repeated values)
        validate_distinct_cards(hand, value)
    } else if condition_id == 10 {
        // Cards from exactly X different suits
        validate_exact_suit_diversity(hand, value)
    } else if condition_id == 11 {
        // Highest card compared to X
        validate_highest_card(hand, comparator, value)
    } else if condition_id == 12 {
        // Lowest card compared to X
        validate_lowest_card(hand, comparator, value)
    } else if condition_id == 13 {
        // At least X cards of a specific suit
        validate_at_least_suit_count(hand, value, suit)
    } else {
        false
    }
}

// Condition 1: Sum more than X
fn validate_sum_greater(hand: Hand, threshold: u8) -> bool {
    let sum = hand.card1_value + hand.card2_value + hand.card3_value;
    sum > threshold
}

// Condition 2: Sum less than X
fn validate_sum_less(hand: Hand, threshold: u8) -> bool {
    let sum = hand.card1_value + hand.card2_value + hand.card3_value;
    sum < threshold
}

// Condition 3: Exactly X cards of a specific suit
fn validate_exact_suit_count(hand: Hand, count: u8, target_suit: u8) -> bool {
    let mut matches = 0;
    if hand.card1_suit == target_suit { matches += 1; }
    if hand.card2_suit == target_suit { matches += 1; }
    if hand.card3_suit == target_suit { matches += 1; }
    matches == count
}

// Condition 4: Exactly X even cards
fn validate_exact_even_count(hand: Hand, count: u8) -> bool {
    let mut even_count = 0;
    if is_even(hand.card1_value) { even_count += 1; }
    if is_even(hand.card2_value) { even_count += 1; }
    if is_even(hand.card3_value) { even_count += 1; }
    even_count == count
}

// Condition 5: Exactly X odd cards
fn validate_exact_odd_count(hand: Hand, count: u8) -> bool {
    let mut odd_count = 0;
    if !is_even(hand.card1_value) { odd_count += 1; }
    if !is_even(hand.card2_value) { odd_count += 1; }
    if !is_even(hand.card3_value) { odd_count += 1; }
    odd_count == count
}

// Condition 6: Exactly X cards of a specific value
fn validate_exact_value_count(hand: Hand, count: u8, target_value: u8) -> bool {
    let mut matches = 0;
    if hand.card1_value == target_value { matches += 1; }
    if hand.card2_value == target_value { matches += 1; }
    if hand.card3_value == target_value { matches += 1; }
    matches == count
}

// Condition 7: Exactly X cards with the same value (matching cards)
fn validate_exact_matching_cards(hand: Hand, count: u8) -> bool {
    // Check if card1 matches others
    if hand.card1_value == hand.card2_value {
        if hand.card1_value == hand.card3_value {
            // All three match
            count == 3
        } else {
            // Two match (card1 and card2)
            count == 2
        }
    } else if hand.card1_value == hand.card3_value {
        // Two match (card1 and card3)
        count == 2
    } else if hand.card2_value == hand.card3_value {
        // Two match (card2 and card3)
        count == 2
    } else {
        // No matches
        count == 0
    }
}

// Condition 8: Exactly X cards less/greater than a specific value
fn validate_exact_compared_to_value(hand: Hand, count: u8, comparator: u8, threshold: u8) -> bool {
    let mut matches = 0;

    if comparator == 1 {
        // Greater than
        if hand.card1_value > threshold { matches += 1; }
        if hand.card2_value > threshold { matches += 1; }
        if hand.card3_value > threshold { matches += 1; }
    } else if comparator == 2 {
        // Less than
        if hand.card1_value < threshold { matches += 1; }
        if hand.card2_value < threshold { matches += 1; }
        if hand.card3_value < threshold { matches += 1; }
    } else {
        // Equal to
        if hand.card1_value == threshold { matches += 1; }
        if hand.card2_value == threshold { matches += 1; }
        if hand.card3_value == threshold { matches += 1; }
    }

    matches == count
}

// Condition 9: X distinct cards (no repeated values)
fn validate_distinct_cards(hand: Hand, count: u8) -> bool {
    let mut distinct = 0;

    // Card 1 is always distinct
    distinct = 1;

    // Check if card 2 is distinct
    if hand.card2_value != hand.card1_value {
        distinct += 1;
    }

    // Check if card 3 is distinct from card 1 and card 2
    if (hand.card3_value != hand.card1_value) & (hand.card3_value != hand.card2_value) {
        distinct += 1;
    }

    distinct == count
}

// Condition 10: Cards from exactly X different suits
fn validate_exact_suit_diversity(hand: Hand, count: u8) -> bool {
    let mut distinct_suits = 0;

    // Card 1 suit is always counted
    distinct_suits = 1;

    // Check if card 2 has a different suit
    if hand.card2_suit != hand.card1_suit {
        distinct_suits += 1;
    }

    // Check if card 3 has a different suit from both
    if (hand.card3_suit != hand.card1_suit) & (hand.card3_suit != hand.card2_suit) {
        distinct_suits += 1;
    }

    distinct_suits == count
}

// Condition 11: Highest card compared to X
fn validate_highest_card(hand: Hand, comparator: u8, threshold: u8) -> bool {
    let max_val = max_of_three(hand.card1_value, hand.card2_value, hand.card3_value);

    if comparator == 0 {
        max_val == threshold
    } else if comparator == 1 {
        max_val > threshold
    } else {
        max_val < threshold
    }
}

// Condition 12: Lowest card compared to X
fn validate_lowest_card(hand: Hand, comparator: u8, threshold: u8) -> bool {
    let min_val = min_of_three(hand.card1_value, hand.card2_value, hand.card3_value);

    if comparator == 0 {
        min_val == threshold
    } else if comparator == 1 {
        min_val > threshold
    } else {
        min_val < threshold
    }
}

// Condition 13: At least X cards of a specific suit
fn validate_at_least_suit_count(hand: Hand, count: u8, target_suit: u8) -> bool {
    let mut matches = 0;
    if hand.card1_suit == target_suit { matches += 1; }
    if hand.card2_suit == target_suit { matches += 1; }
    if hand.card3_suit == target_suit { matches += 1; }
    matches >= count
}

// Helper: Check if a value is even
fn is_even(value: u8) -> bool {
    (value % 2) == 0
}

// Helper: Find max of three values
fn max_of_three(a: u8, b: u8, c: u8) -> u8 {
    let max_ab = if a > b { a } else { b };
    if max_ab > c { max_ab } else { c }
}

// Helper: Find min of three values
fn min_of_three(a: u8, b: u8, c: u8) -> u8 {
    let min_ab = if a < b { a } else { b };
    if min_ab < c { min_ab } else { c }
}

// Tests
#[test]
fn test_sum_greater() {
    let hand = Hand {
        card1_value: 10,
        card1_suit: 1,
        card2_value: 5,
        card2_suit: 2,
        card3_value: 8,
        card3_suit: 3,
    };

    assert(validate_sum_greater(hand, 20));
    assert(!validate_sum_greater(hand, 25));
}

#[test]
fn test_sum_less() {
    let hand = Hand {
        card1_value: 2,
        card1_suit: 1,
        card2_value: 3,
        card2_suit: 2,
        card3_value: 4,
        card3_suit: 3,
    };

    assert(validate_sum_less(hand, 10));
    assert(!validate_sum_less(hand, 9));
}

#[test]
fn test_exact_suit_count() {
    let hand = Hand {
        card1_value: 5,
        card1_suit: 1,
        card2_value: 7,
        card2_suit: 1,
        card3_value: 9,
        card3_suit: 2,
    };

    assert(validate_exact_suit_count(hand, 2, 1));
    assert(!validate_exact_suit_count(hand, 3, 1));
}

#[test]
fn test_even_odd_count() {
    let hand = Hand {
        card1_value: 2,
        card1_suit: 1,
        card2_value: 4,
        card2_suit: 2,
        card3_value: 5,
        card3_suit: 3,
    };

    assert(validate_exact_even_count(hand, 2));
    assert(validate_exact_odd_count(hand, 1));
}

#[test]
fn test_distinct_cards() {
    let hand = Hand {
        card1_value: 2,
        card1_suit: 1,
        card2_value: 3,
        card2_suit: 2,
        card3_value: 4,
        card3_suit: 3,
    };

    assert(validate_distinct_cards(hand, 3));

    let hand_with_pair = Hand {
        card1_value: 2,
        card1_suit: 1,
        card2_value: 2,
        card2_suit: 2,
        card3_value: 4,
        card3_suit: 3,
    };

    assert(validate_distinct_cards(hand_with_pair, 2));
}

#[test]
fn test_highest_lowest_card() {
    let hand = Hand {
        card1_value: 3,
        card1_suit: 1,
        card2_value: 7,
        card2_suit: 2,
        card3_value: 5,
        card3_suit: 3,
    };

    // Highest is 7
    assert(validate_highest_card(hand, 0, 7)); // equal
    assert(validate_highest_card(hand, 1, 6)); // greater than 6
    assert(validate_highest_card(hand, 2, 10)); // less than 10

    // Lowest is 3
    assert(validate_lowest_card(hand, 0, 3)); // equal
    assert(validate_lowest_card(hand, 1, 2)); // greater than 2
    assert(validate_lowest_card(hand, 2, 5)); // less than 5
}

#[test]
fn test_hand_commitment() {
    let hand = Hand {
        card1_value: 5,
        card1_suit: 1,
        card2_value: 10,
        card2_suit: 2,
        card3_value: 13,
        card3_suit: 3,
    };

    let card1 = pack_card(5, 1);
    let card2 = pack_card(10, 2);
    let card3 = pack_card(13, 3);

    let temp = pedersen_hash([card1, card2]);
    let commitment = pedersen_hash([temp, card3]);

    verify_hand_commitment(hand, commitment);
}

#[test]
fn test_full_circuit() {
    let hand = Hand {
        card1_value: 10,
        card1_suit: 1,
        card2_value: 5,
        card2_suit: 2,
        card3_value: 8,
        card3_suit: 3,
    };

    let card1 = pack_card(10, 1);
    let card2 = pack_card(5, 2);
    let card3 = pack_card(8, 3);

    let temp = pedersen_hash([card1, card2]);
    let commitment = pedersen_hash([temp, card3]);

    // Test condition 1: sum greater than 20
    main(hand, 1, commitment, 1, 0, 20, 0);
}
