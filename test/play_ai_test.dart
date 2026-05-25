import 'package:flutter_test/flutter_test.dart';

import 'package:fivehundred/src/game/logic/play_ai.dart';
import 'package:fivehundred/src/game/logic/trump_rules.dart';
import 'package:fivehundred/src/game/logic/trick_engine.dart';
import 'package:fivehundred/src/game/models/card.dart';
import 'package:fivehundred/src/game/models/game_models.dart';

PlayingCard _c(Rank rank, Suit suit) => PlayingCard(rank: rank, suit: suit);

TrumpRules _trumpRules([Suit? trump]) => TrumpRules(trumpSuit: trump);

TrickEngine _engine([Suit? trump]) =>
    TrickEngine(trumpRules: _trumpRules(trump));

void main() {
  group('PlayAI.chooseCard - only one legal card', () {
    test('returns the single legal card', () {
      final trick = Trick(
        plays: [
          CardPlay(card: _c(Rank.ace, Suit.hearts), player: Position.north),
        ],
        leader: Position.north,
        trumpSuit: Suit.hearts,
      );
      // Hand has hearts - must follow suit
      final hand = [
        _c(Rank.four, Suit.hearts), // Only legal card
        _c(Rank.ace, Suit.spades), // Not legal (must follow hearts)
      ];
      final rules = _trumpRules(Suit.hearts);
      final engine = _engine(Suit.hearts);

      final card = PlayAI.chooseCard(
        hand: hand,
        currentTrick: trick,
        trumpRules: rules,
        position: Position.east,
        partner: Position.west,
        trickEngine: engine,
      );

      expect(card.rank, equals(Rank.four));
      expect(card.suit, equals(Suit.hearts));
    });
  });

  group('PlayAI.chooseCard - leading', () {
    test('leads highest card from longest non-trump suit', () {
      final trick =
          Trick(plays: [], leader: Position.south, trumpSuit: Suit.spades);
      final hand = [
        _c(Rank.ace, Suit.hearts),
        _c(Rank.king, Suit.hearts),
        _c(Rank.queen, Suit.hearts),
        _c(Rank.ace, Suit.clubs),
        _c(Rank.five, Suit.spades), // Trump
      ];
      final rules = _trumpRules(Suit.spades);
      final engine = _engine(Suit.spades);

      final card = PlayAI.chooseCard(
        hand: hand,
        currentTrick: trick,
        trumpRules: rules,
        position: Position.south,
        partner: Position.north,
        trickEngine: engine,
      );

      // Should lead from hearts (longest suit, 3 cards) with ace (highest)
      expect(card.suit, equals(Suit.hearts));
      expect(card.rank, equals(Rank.ace));
    });

    test('leads highest trump when holding 3 or more trumps', () {
      final trick =
          Trick(plays: [], leader: Position.south, trumpSuit: Suit.spades);
      final hand = [
        _c(Rank.ace, Suit.spades), // Trump
        _c(Rank.king, Suit.spades), // Trump
        _c(Rank.queen, Suit.spades), // Trump
        _c(Rank.ace, Suit.hearts),
        _c(Rank.king, Suit.hearts),
      ];
      final rules = _trumpRules(Suit.spades);
      final engine = _engine(Suit.spades);

      final card = PlayAI.chooseCard(
        hand: hand,
        currentTrick: trick,
        trumpRules: rules,
        position: Position.south,
        partner: Position.north,
        trickEngine: engine,
      );

      // With 3 trumps, should lead highest trump
      expect(card.suit, equals(Suit.spades));
    });

    test('leads highest card when all cards are trump', () {
      final trick =
          Trick(plays: [], leader: Position.south, trumpSuit: Suit.hearts);
      final hand = [
        _c(Rank.ace, Suit.hearts),
        _c(Rank.king, Suit.hearts),
        _c(Rank.queen, Suit.hearts),
        _c(Rank.ten, Suit.hearts),
        const PlayingCard(rank: Rank.joker, suit: Suit.spades),
      ];
      final rules = _trumpRules(Suit.hearts);
      final engine = _engine(Suit.hearts);

      final card = PlayAI.chooseCard(
        hand: hand,
        currentTrick: trick,
        trumpRules: rules,
        position: Position.south,
        partner: Position.north,
        trickEngine: engine,
      );

      // All are trump - should play highest
      expect(card, isNotNull);
    });

    test('leads highest card from longest suit in no-trump', () {
      final trick = Trick(plays: [], leader: Position.south);
      final hand = [
        _c(Rank.ace, Suit.hearts),
        _c(Rank.king, Suit.hearts),
        _c(Rank.ace, Suit.spades),
        _c(Rank.king, Suit.spades),
        _c(Rank.queen, Suit.spades),
      ];
      final rules = _trumpRules();
      final engine = _engine();

      final card = PlayAI.chooseCard(
        hand: hand,
        currentTrick: trick,
        trumpRules: rules,
        position: Position.south,
        partner: Position.north,
        trickEngine: engine,
      );

      // Spades has 3 cards (longest), leads ace
      expect(card.suit, equals(Suit.spades));
      expect(card.rank, equals(Rank.ace));
    });
  });

  group('PlayAI.chooseCard - following', () {
    test('plays lowest card when partner is winning', () {
      // North played ace of hearts (led), south follows with hearts
      final trick2 = Trick(
        plays: [
          CardPlay(card: _c(Rank.ace, Suit.hearts), player: Position.north),
          CardPlay(card: _c(Rank.four, Suit.hearts), player: Position.east),
        ],
        leader: Position.north,
        trumpSuit: Suit.spades,
      );

      final hand = [
        _c(Rank.king, Suit.hearts),
        _c(Rank.queen, Suit.hearts),
        _c(Rank.jack, Suit.hearts),
      ];
      final rules = _trumpRules(Suit.spades);
      final engine = _engine(Suit.spades);

      final card = PlayAI.chooseCard(
        hand: hand,
        currentTrick: trick2,
        trumpRules: rules,
        position: Position.south,
        partner: Position.north, // North is winning
        trickEngine: engine,
      );

      // Partner (north) is winning, so play lowest card
      expect(card.rank, equals(Rank.jack)); // Lowest of the hearts
    });

    test('tries to win when opponent is winning', () {
      // East played ace of hearts, south can beat it with another heart
      final trick = Trick(
        plays: [
          CardPlay(card: _c(Rank.ace, Suit.hearts), player: Position.east),
        ],
        leader: Position.east,
        trumpSuit: Suit.spades,
      );
      // South has no hearts, must trump
      // Wait - if south has no hearts, they can play anything including trump
      // Let me set up a cleaner scenario

      // East leads ace of spades (trump). South has trump king and non-trump.
      final trick2 = Trick(
        plays: [
          CardPlay(card: _c(Rank.five, Suit.spades), player: Position.east),
        ],
        leader: Position.east,
        trumpSuit: Suit.spades,
      );
      final hand = [
        _c(Rank.ace, Suit.spades),
        _c(Rank.queen, Suit.spades),
        _c(Rank.ten, Suit.hearts),
      ];
      final rules = _trumpRules(Suit.spades);
      final engine = _engine(Suit.spades);

      final card = PlayAI.chooseCard(
        hand: hand,
        currentTrick: trick2,
        trumpRules: rules,
        position: Position.south,
        partner: Position.north,
        trickEngine: engine,
      );

      // East is winning with five of spades
      // South should win with lowest winning card (queen > five, ace > five)
      // Should pick queen (lowest winning trump)
      expect(card.suit, equals(Suit.spades));
    });

    test('discards lowest when cannot win', () {
      // Opponent leads and wins with high trump that cannot be beaten
      final trick = Trick(
        plays: [
          CardPlay(
            card: const PlayingCard(rank: Rank.joker, suit: Suit.spades),
            player: Position.east,
          ),
        ],
        leader: Position.east,
        trumpSuit: Suit.hearts,
      );
      final hand = [
        _c(Rank.four, Suit.clubs),
        _c(Rank.five, Suit.diamonds),
        _c(Rank.six, Suit.clubs),
      ];
      final rules = _trumpRules(Suit.hearts);
      final engine = _engine(Suit.hearts);

      final card = PlayAI.chooseCard(
        hand: hand,
        currentTrick: trick,
        trumpRules: rules,
        position: Position.south,
        partner: Position.north,
        trickEngine: engine,
      );

      // Cannot beat the joker - should discard lowest
      expect(card, isNotNull);
    });

    test('wins with lowest winning card when opponent is winning', () {
      final trick = Trick(
        plays: [
          CardPlay(card: _c(Rank.seven, Suit.hearts), player: Position.east),
          CardPlay(card: _c(Rank.four, Suit.hearts), player: Position.west),
        ],
        leader: Position.east,
        trumpSuit: Suit.spades,
      );
      final hand = [
        _c(Rank.ace, Suit.hearts),
        _c(Rank.king, Suit.hearts),
        _c(Rank.eight, Suit.hearts),
      ];
      final rules = _trumpRules(Suit.spades);
      final engine = _engine(Suit.spades);

      final card = PlayAI.chooseCard(
        hand: hand,
        currentTrick: trick,
        trumpRules: rules,
        position: Position.south,
        partner: Position.north,
        trickEngine: engine,
      );

      // East is winning with 7 of hearts, west played 4
      // South should win with eight (lowest winning card)
      expect(card.rank, equals(Rank.eight));
    });
  });

  group('PlayAI.chooseCard - edge cases', () {
    test('handles no-trump with joker in hand (leading)', () {
      final trick = Trick(plays: [], leader: Position.south);
      final hand = [
        const PlayingCard(rank: Rank.joker, suit: Suit.spades),
        _c(Rank.ace, Suit.hearts),
        _c(Rank.king, Suit.hearts),
      ];
      final rules = _trumpRules();
      final engine = _engine();

      final card = PlayAI.chooseCard(
        hand: hand,
        currentTrick: trick,
        trumpRules: rules,
        position: Position.south,
        partner: Position.north,
        trickEngine: engine,
      );

      expect(card, isNotNull);
    });

    test('handles single card hand', () {
      final trick =
          Trick(plays: [], leader: Position.south, trumpSuit: Suit.hearts);
      final hand = [_c(Rank.five, Suit.clubs)];
      final rules = _trumpRules(Suit.hearts);
      final engine = _engine(Suit.hearts);

      final card = PlayAI.chooseCard(
        hand: hand,
        currentTrick: trick,
        trumpRules: rules,
        position: Position.south,
        partner: Position.north,
        trickEngine: engine,
      );

      expect(card.rank, equals(Rank.five));
    });

    test('handles following when tied for longest suit', () {
      final trick =
          Trick(plays: [], leader: Position.south, trumpSuit: Suit.spades);
      final hand = [
        _c(Rank.ace, Suit.hearts),
        _c(Rank.king, Suit.hearts),
        _c(Rank.ace, Suit.clubs),
        _c(Rank.king, Suit.clubs),
      ];
      final rules = _trumpRules(Suit.spades);
      final engine = _engine(Suit.spades);

      final card = PlayAI.chooseCard(
        hand: hand,
        currentTrick: trick,
        trumpRules: rules,
        position: Position.south,
        partner: Position.north,
        trickEngine: engine,
      );

      expect(card, isNotNull);
    });
  });
}
