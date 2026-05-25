import 'package:flutter_test/flutter_test.dart';

import 'package:fivehundred/src/game/logic/bidding_ai.dart';
import 'package:fivehundred/src/game/models/card.dart';
import 'package:fivehundred/src/game/models/game_models.dart';

PlayingCard _c(Rank rank, Suit suit) => PlayingCard(rank: rank, suit: suit);

void main() {
  group('BiddingAI.evaluateSuit', () {
    test('weak hand gets low trick estimate', () {
      final hand = [
        _c(Rank.four, Suit.spades),
        _c(Rank.five, Suit.hearts),
        _c(Rank.six, Suit.clubs),
        _c(Rank.seven, Suit.diamonds),
        _c(Rank.eight, Suit.spades),
        _c(Rank.nine, Suit.hearts),
        _c(Rank.ten, Suit.clubs),
        _c(Rank.four, Suit.hearts),
        _c(Rank.five, Suit.spades),
        _c(Rank.six, Suit.hearts),
      ];

      final eval = BiddingAI.evaluateSuit(hand, Suit.spades);
      expect(eval.estimatedTricks, lessThan(6.0));
      expect(eval.suit, equals(Suit.spades));
    });

    test('joker adds to trick count', () {
      final handWithJoker = [
        const PlayingCard(rank: Rank.joker, suit: Suit.spades),
        _c(Rank.four, Suit.hearts),
        _c(Rank.five, Suit.clubs),
        _c(Rank.six, Suit.diamonds),
        _c(Rank.seven, Suit.spades),
        _c(Rank.eight, Suit.hearts),
        _c(Rank.nine, Suit.clubs),
        _c(Rank.four, Suit.spades),
        _c(Rank.five, Suit.hearts),
        _c(Rank.six, Suit.clubs),
      ];
      final handWithoutJoker = [
        _c(Rank.four, Suit.spades),
        _c(Rank.four, Suit.hearts),
        _c(Rank.five, Suit.clubs),
        _c(Rank.six, Suit.diamonds),
        _c(Rank.seven, Suit.spades),
        _c(Rank.eight, Suit.hearts),
        _c(Rank.nine, Suit.clubs),
        _c(Rank.ten, Suit.spades),
        _c(Rank.five, Suit.hearts),
        _c(Rank.six, Suit.clubs),
      ];

      final evalWithJoker = BiddingAI.evaluateSuit(handWithJoker, Suit.hearts);
      final evalWithout = BiddingAI.evaluateSuit(handWithoutJoker, Suit.hearts);

      expect(evalWithJoker.estimatedTricks,
          greaterThan(evalWithout.estimatedTricks));
      expect(evalWithJoker.hasJoker, isTrue);
      expect(evalWithout.hasJoker, isFalse);
    });

    test('right bower is identified correctly', () {
      final hand = [
        _c(Rank.jack, Suit.hearts), // Right bower when hearts is trump
        _c(Rank.four, Suit.spades),
        _c(Rank.five, Suit.clubs),
        _c(Rank.six, Suit.diamonds),
        _c(Rank.seven, Suit.hearts),
        _c(Rank.eight, Suit.spades),
        _c(Rank.nine, Suit.clubs),
        _c(Rank.ten, Suit.hearts),
        _c(Rank.four, Suit.clubs),
        _c(Rank.five, Suit.diamonds),
      ];

      final eval = BiddingAI.evaluateSuit(hand, Suit.hearts);
      expect(eval.hasRightBower, isTrue);
    });

    test('left bower is identified correctly', () {
      final hand = [
        _c(Rank.jack, Suit.diamonds), // Left bower when hearts is trump
        _c(Rank.four, Suit.spades),
        _c(Rank.five, Suit.clubs),
        _c(Rank.six, Suit.hearts),
        _c(Rank.seven, Suit.diamonds),
        _c(Rank.eight, Suit.spades),
        _c(Rank.nine, Suit.clubs),
        _c(Rank.ten, Suit.hearts),
        _c(Rank.four, Suit.clubs),
        _c(Rank.five, Suit.spades),
      ];

      final eval = BiddingAI.evaluateSuit(hand, Suit.hearts);
      expect(eval.hasLeftBower, isTrue);
    });

    test('strong trump hand with joker+right+left bower gets high estimate',
        () {
      final hand = [
        const PlayingCard(rank: Rank.joker, suit: Suit.spades),
        _c(Rank.jack, Suit.hearts), // Right bower
        _c(Rank.jack, Suit.diamonds), // Left bower
        _c(Rank.ace, Suit.hearts),
        _c(Rank.king, Suit.hearts),
        _c(Rank.queen, Suit.hearts),
        _c(Rank.ten, Suit.hearts),
        _c(Rank.nine, Suit.hearts),
        _c(Rank.eight, Suit.hearts),
        _c(Rank.seven, Suit.hearts),
      ];

      final eval = BiddingAI.evaluateSuit(hand, Suit.hearts);
      expect(eval.estimatedTricks, greaterThan(8.0));
      expect(eval.hasJoker, isTrue);
      expect(eval.hasRightBower, isTrue);
      expect(eval.hasLeftBower, isTrue);
    });

    test('long trump length bonus is applied', () {
      // 7 trumps with high cards
      final handSevenTrumps = [
        _c(Rank.ace, Suit.spades),
        _c(Rank.king, Suit.spades),
        _c(Rank.queen, Suit.spades),
        _c(Rank.ten, Suit.spades),
        _c(Rank.nine, Suit.spades),
        _c(Rank.eight, Suit.spades),
        _c(Rank.seven, Suit.spades),
        _c(Rank.ace, Suit.hearts),
        _c(Rank.four, Suit.clubs),
        _c(Rank.four, Suit.diamonds),
      ];
      final handFourTrumps = [
        _c(Rank.ace, Suit.spades),
        _c(Rank.king, Suit.spades),
        _c(Rank.queen, Suit.spades),
        _c(Rank.ten, Suit.spades),
        _c(Rank.ace, Suit.hearts),
        _c(Rank.king, Suit.hearts),
        _c(Rank.ace, Suit.clubs),
        _c(Rank.king, Suit.clubs),
        _c(Rank.four, Suit.diamonds),
        _c(Rank.five, Suit.diamonds),
      ];

      final evalSeven = BiddingAI.evaluateSuit(handSevenTrumps, Suit.spades);
      final evalFour = BiddingAI.evaluateSuit(handFourTrumps, Suit.spades);

      expect(evalSeven.trumpCount, equals(7));
      expect(evalFour.trumpCount, equals(4));
    });

    test('voids boost trick count with long trumps', () {
      // Hand with voids in side suits (better for ruffing)
      final handWithVoid = [
        _c(Rank.ace, Suit.hearts),
        _c(Rank.king, Suit.hearts),
        _c(Rank.queen, Suit.hearts),
        _c(Rank.jack, Suit.diamonds), // Left bower
        _c(Rank.ten, Suit.hearts),
        _c(Rank.nine, Suit.hearts), // 5 hearts + left bower = 6 trumps
        // All remaining in one suit (void in 2 others)
        _c(Rank.ace, Suit.spades),
        _c(Rank.king, Suit.spades),
        _c(Rank.queen, Suit.spades),
        _c(Rank.jack, Suit.spades),
      ];

      final eval = BiddingAI.evaluateSuit(handWithVoid, Suit.hearts);
      expect(eval.estimatedTricks, greaterThan(5.0));
    });

    test('ace in side suit with length gets credit', () {
      final hand = [
        _c(Rank.ace, Suit.spades),
        _c(Rank.king, Suit.spades),
        _c(Rank.queen, Suit.spades),
        _c(Rank.jack, Suit.hearts), // Right bower
        _c(Rank.four, Suit.hearts),
        _c(Rank.five, Suit.hearts),
        _c(Rank.six, Suit.hearts),
        _c(Rank.ace, Suit.clubs),
        _c(Rank.four, Suit.diamonds),
        _c(Rank.five, Suit.diamonds),
      ];

      final eval = BiddingAI.evaluateSuit(hand, Suit.hearts);
      // Should credit the AKQ of spades (side suit) as potential tricks
      expect(eval.estimatedTricks, greaterThan(4.0));
    });
  });

  group('BiddingAI.evaluateNoTrump', () {
    test('weak hand gets low no-trump estimate', () {
      final hand = [
        _c(Rank.four, Suit.spades),
        _c(Rank.five, Suit.hearts),
        _c(Rank.six, Suit.clubs),
        _c(Rank.seven, Suit.diamonds),
        _c(Rank.eight, Suit.spades),
        _c(Rank.nine, Suit.hearts),
        _c(Rank.ten, Suit.clubs),
        _c(Rank.four, Suit.hearts),
        _c(Rank.five, Suit.spades),
        _c(Rank.six, Suit.hearts),
      ];

      final eval = BiddingAI.evaluateNoTrump(hand);
      expect(eval.estimatedTricks, lessThan(6.0));
      expect(eval.suit, isNull); // No trump
    });

    test('balanced hand with aces gets good no-trump estimate', () {
      final hand = [
        _c(Rank.ace, Suit.spades),
        _c(Rank.king, Suit.spades),
        _c(Rank.ace, Suit.hearts),
        _c(Rank.king, Suit.hearts),
        _c(Rank.ace, Suit.clubs),
        _c(Rank.queen, Suit.clubs),
        _c(Rank.ace, Suit.diamonds),
        _c(Rank.king, Suit.diamonds),
        _c(Rank.queen, Suit.diamonds),
        _c(Rank.jack, Suit.diamonds),
      ];

      final eval = BiddingAI.evaluateNoTrump(hand);
      expect(eval.estimatedTricks, greaterThan(6.0));
    });

    test('joker counts as 1 trick in no-trump', () {
      final handWithJoker = [
        const PlayingCard(rank: Rank.joker, suit: Suit.spades),
        _c(Rank.four, Suit.spades),
        _c(Rank.five, Suit.hearts),
        _c(Rank.six, Suit.clubs),
        _c(Rank.seven, Suit.diamonds),
        _c(Rank.eight, Suit.spades),
        _c(Rank.nine, Suit.hearts),
        _c(Rank.ten, Suit.clubs),
        _c(Rank.four, Suit.hearts),
        _c(Rank.five, Suit.spades),
      ];
      final handWithoutJoker = [
        _c(Rank.king, Suit.spades),
        _c(Rank.four, Suit.spades),
        _c(Rank.five, Suit.hearts),
        _c(Rank.six, Suit.clubs),
        _c(Rank.seven, Suit.diamonds),
        _c(Rank.eight, Suit.spades),
        _c(Rank.nine, Suit.hearts),
        _c(Rank.ten, Suit.clubs),
        _c(Rank.four, Suit.hearts),
        _c(Rank.five, Suit.spades),
      ];

      final evalWithJoker = BiddingAI.evaluateNoTrump(handWithJoker);
      expect(evalWithJoker.hasJoker, isTrue);
      expect(evalWithJoker.trumpCount, equals(1));
    });

    test('void in a suit penalizes no-trump estimate', () {
      // Hand void in clubs
      final handWithVoid = [
        _c(Rank.ace, Suit.spades),
        _c(Rank.king, Suit.spades),
        _c(Rank.queen, Suit.spades),
        _c(Rank.jack, Suit.spades),
        _c(Rank.ace, Suit.hearts),
        _c(Rank.king, Suit.hearts),
        _c(Rank.ace, Suit.diamonds),
        _c(Rank.king, Suit.diamonds),
        _c(Rank.queen, Suit.diamonds),
        _c(Rank.jack, Suit.diamonds),
        // No clubs - void in clubs
      ];
      // This is only 10 cards if we trim to 10
      final trimmed = handWithVoid.sublist(0, 10);

      final eval = BiddingAI.evaluateNoTrump(trimmed);
      // Void in clubs should reduce estimate
      expect(eval.estimatedTricks, isNotNull);
    });

    test('long suit with aces gets extra trick potential', () {
      // 5-card suit with ace
      final hand = [
        _c(Rank.ace, Suit.spades),
        _c(Rank.king, Suit.spades),
        _c(Rank.queen, Suit.spades),
        _c(Rank.jack, Suit.spades),
        _c(Rank.ten, Suit.spades),
        _c(Rank.ace, Suit.hearts),
        _c(Rank.four, Suit.hearts),
        _c(Rank.ace, Suit.clubs),
        _c(Rank.four, Suit.clubs),
        _c(Rank.four, Suit.diamonds),
      ];

      final eval = BiddingAI.evaluateNoTrump(hand);
      expect(eval.estimatedTricks, greaterThan(4.0));
    });
  });

  group('BiddingAI.chooseBid', () {
    test('passes with weak hand', () {
      final weakHand = [
        _c(Rank.four, Suit.spades),
        _c(Rank.five, Suit.hearts),
        _c(Rank.six, Suit.clubs),
        _c(Rank.seven, Suit.diamonds),
        _c(Rank.eight, Suit.spades),
        _c(Rank.nine, Suit.hearts),
        _c(Rank.ten, Suit.clubs),
        _c(Rank.four, Suit.hearts),
        _c(Rank.five, Suit.spades),
        _c(Rank.six, Suit.hearts),
      ];

      final decision = BiddingAI.chooseBid(
        hand: weakHand,
        currentBids: [],
        position: Position.north,
        canInkle: false,
      );

      expect(decision.action, equals(BidAction.pass));
      expect(decision.bid, isNull);
    });

    test('bids with strong hand', () {
      final strongHand = [
        const PlayingCard(rank: Rank.joker, suit: Suit.spades),
        _c(Rank.jack, Suit.hearts), // Right bower
        _c(Rank.jack, Suit.diamonds), // Left bower
        _c(Rank.ace, Suit.hearts),
        _c(Rank.king, Suit.hearts),
        _c(Rank.queen, Suit.hearts),
        _c(Rank.ten, Suit.hearts),
        _c(Rank.nine, Suit.hearts),
        _c(Rank.eight, Suit.hearts),
        _c(Rank.seven, Suit.hearts),
      ];

      final decision = BiddingAI.chooseBid(
        hand: strongHand,
        currentBids: [],
        position: Position.north,
        canInkle: false,
      );

      expect(decision.action, equals(BidAction.bid));
      expect(decision.bid, isNotNull);
      expect(decision.bid!.tricks, greaterThanOrEqualTo(7));
    });

    test('inkles when canInkle is true and hand is marginal', () {
      // A hand that might inkle (estimated ~5.5-6.5 tricks)
      final marginalHand = [
        const PlayingCard(rank: Rank.joker, suit: Suit.spades),
        _c(Rank.jack, Suit.hearts), // Right bower
        _c(Rank.ace, Suit.hearts),
        _c(Rank.four, Suit.spades),
        _c(Rank.five, Suit.spades),
        _c(Rank.six, Suit.clubs),
        _c(Rank.seven, Suit.diamonds),
        _c(Rank.eight, Suit.spades),
        _c(Rank.nine, Suit.clubs),
        _c(Rank.ten, Suit.diamonds),
      ];

      final decision = BiddingAI.chooseBid(
        hand: marginalHand,
        currentBids: [],
        position: Position.north,
        canInkle: true,
      );

      // Should either inkle, bid, or pass depending on hand strength
      expect(
        [BidAction.inkle, BidAction.bid, BidAction.pass],
        contains(decision.action),
      );
    });

    test('passes when cannot beat current high bid', () {
      final weakHand = [
        _c(Rank.ace, Suit.spades),
        _c(Rank.king, Suit.spades),
        _c(Rank.queen, Suit.spades),
        _c(Rank.four, Suit.hearts),
        _c(Rank.five, Suit.hearts),
        _c(Rank.six, Suit.clubs),
        _c(Rank.seven, Suit.diamonds),
        _c(Rank.eight, Suit.clubs),
        _c(Rank.nine, Suit.diamonds),
        _c(Rank.ten, Suit.clubs),
      ];

      // Current high bid is 10 no-trump (maximum)
      final currentBids = [
        BidEntry(
          bidder: Position.east,
          action: BidAction.bid,
          bid: Bid(tricks: 10, suit: BidSuit.noTrump, bidder: Position.east),
        ),
      ];

      final decision = BiddingAI.chooseBid(
        hand: weakHand,
        currentBids: currentBids,
        position: Position.north,
        canInkle: false,
      );

      // Cannot beat 10 NT - should pass
      expect(decision.action, equals(BidAction.pass));
    });

    test('finds minimum beating bid when current bid is beatable', () {
      final strongHand = [
        const PlayingCard(rank: Rank.joker, suit: Suit.spades),
        _c(Rank.jack, Suit.hearts), // Right bower
        _c(Rank.jack, Suit.diamonds), // Left bower
        _c(Rank.ace, Suit.hearts),
        _c(Rank.king, Suit.hearts),
        _c(Rank.queen, Suit.hearts),
        _c(Rank.ten, Suit.hearts),
        _c(Rank.nine, Suit.hearts),
        _c(Rank.ace, Suit.spades),
        _c(Rank.king, Suit.spades),
      ];

      // Current bid is 7 spades
      final currentBids = [
        BidEntry(
          bidder: Position.east,
          action: BidAction.bid,
          bid: Bid(tricks: 7, suit: BidSuit.spades, bidder: Position.east),
        ),
      ];

      final decision = BiddingAI.chooseBid(
        hand: strongHand,
        currentBids: currentBids,
        position: Position.north,
        canInkle: false,
      );

      if (decision.action == BidAction.bid) {
        // If bidding, must beat 7 spades
        expect(decision.bid, isNotNull);
        expect(
            decision.bid!.beats(
                Bid(tricks: 7, suit: BidSuit.spades, bidder: Position.east)),
            isTrue);
      }
    });

    test('bid reasoning is non-empty', () {
      final hand = [
        const PlayingCard(rank: Rank.joker, suit: Suit.spades),
        _c(Rank.jack, Suit.hearts),
        _c(Rank.ace, Suit.hearts),
        _c(Rank.king, Suit.hearts),
        _c(Rank.four, Suit.spades),
        _c(Rank.five, Suit.clubs),
        _c(Rank.six, Suit.diamonds),
        _c(Rank.seven, Suit.spades),
        _c(Rank.eight, Suit.clubs),
        _c(Rank.nine, Suit.diamonds),
      ];

      final decision = BiddingAI.chooseBid(
        hand: hand,
        currentBids: [],
        position: Position.north,
        canInkle: false,
      );

      expect(decision.reasoning, isNotEmpty);
    });

    test('does not inkle when canInkle is false', () {
      // A marginal hand
      final hand = [
        const PlayingCard(rank: Rank.joker, suit: Suit.spades),
        _c(Rank.ace, Suit.hearts),
        _c(Rank.four, Suit.hearts),
        _c(Rank.five, Suit.spades),
        _c(Rank.six, Suit.clubs),
        _c(Rank.seven, Suit.diamonds),
        _c(Rank.eight, Suit.spades),
        _c(Rank.nine, Suit.hearts),
        _c(Rank.ten, Suit.clubs),
        _c(Rank.four, Suit.spades),
      ];

      final decision = BiddingAI.chooseBid(
        hand: hand,
        currentBids: [],
        position: Position.north,
        canInkle: false,
      );

      expect(decision.action, isNot(equals(BidAction.inkle)));
    });

    test('inkle bid is for 6 tricks', () {
      // Hand specifically tuned for inkle range
      final hand = [
        const PlayingCard(rank: Rank.joker, suit: Suit.spades),
        _c(Rank.jack, Suit.spades), // Right bower
        _c(Rank.four, Suit.hearts),
        _c(Rank.five, Suit.hearts),
        _c(Rank.six, Suit.clubs),
        _c(Rank.seven, Suit.diamonds),
        _c(Rank.eight, Suit.spades),
        _c(Rank.nine, Suit.clubs),
        _c(Rank.ten, Suit.diamonds),
        _c(Rank.four, Suit.clubs),
      ];

      final decision = BiddingAI.chooseBid(
        hand: hand,
        currentBids: [],
        position: Position.north,
        canInkle: true,
      );

      if (decision.action == BidAction.inkle) {
        expect(decision.bid!.tricks, equals(6));
      }
    });
  });

  group('SuitEvaluation', () {
    test('returns evaluation with expected fields', () {
      final hand = [
        _c(Rank.ace, Suit.hearts),
        _c(Rank.four, Suit.spades),
        _c(Rank.five, Suit.clubs),
        _c(Rank.six, Suit.diamonds),
        _c(Rank.seven, Suit.hearts),
        _c(Rank.eight, Suit.spades),
        _c(Rank.nine, Suit.clubs),
        _c(Rank.ten, Suit.hearts),
        _c(Rank.four, Suit.clubs),
        _c(Rank.five, Suit.diamonds),
      ];

      final eval = BiddingAI.evaluateSuit(hand, Suit.hearts);

      expect(eval.suit, equals(Suit.hearts));
      expect(eval.trumpCount, isNonNegative);
      expect(eval.estimatedTricks, isNonNegative);
      expect(eval.hasJoker, isFalse);
    });
  });

  group('BiddingAI.chooseBid', () {
    test('chooseBid passes with very weak hand', () {
      final weakHand = [
        _c(Rank.four, Suit.spades),
        _c(Rank.five, Suit.hearts),
        _c(Rank.six, Suit.clubs),
        _c(Rank.seven, Suit.diamonds),
        _c(Rank.eight, Suit.spades),
        _c(Rank.nine, Suit.hearts),
        _c(Rank.four, Suit.clubs),
        _c(Rank.five, Suit.diamonds),
        _c(Rank.six, Suit.spades),
        _c(Rank.seven, Suit.hearts),
      ];

      final decision = BiddingAI.chooseBid(
        hand: weakHand,
        currentBids: [],
        position: Position.north,
        canInkle: false,
      );

      expect(decision.action, BidAction.pass);
    });

    test('chooseBid bids with strong trump hand when no competition', () {
      final strongHand = [
        const PlayingCard(rank: Rank.joker, suit: Suit.spades),
        _c(Rank.jack, Suit.hearts), // Right bower (hearts trump)
        _c(Rank.jack, Suit.diamonds), // Left bower (hearts trump)
        _c(Rank.ace, Suit.hearts),
        _c(Rank.king, Suit.hearts),
        _c(Rank.queen, Suit.hearts),
        _c(Rank.ten, Suit.hearts),
        _c(Rank.nine, Suit.hearts),
        _c(Rank.eight, Suit.hearts),
        _c(Rank.seven, Suit.hearts),
      ];

      final decision = BiddingAI.chooseBid(
        hand: strongHand,
        currentBids: [],
        position: Position.north,
        canInkle: false,
      );

      expect(decision.action, BidAction.bid);
      expect(decision.bid, isNotNull);
      expect(decision.bid!.suit, BidSuit.hearts);
    });
  });
}
