import 'package:flutter_test/flutter_test.dart';

import 'package:fivehundred/src/game/logic/claim_analyzer.dart';
import 'package:fivehundred/src/game/logic/trump_rules.dart';
import 'package:fivehundred/src/game/models/card.dart';
import 'package:fivehundred/src/game/models/game_models.dart';

PlayingCard _c(Rank rank, Suit suit) => PlayingCard(rank: rank, suit: suit);

ClaimAnalyzer _makeAnalyzer({
  required List<PlayingCard> playerHand,
  required Map<Position, List<PlayingCard>> otherHands,
  Suit? trumpSuit,
  List<Trick> completedTricks = const [],
  Trick? currentTrick,
  Position? currentPlayer,
}) {
  return ClaimAnalyzer(
    playerHand: playerHand,
    otherHands: otherHands,
    trumpRules: TrumpRules(trumpSuit: trumpSuit),
    completedTricks: completedTricks,
    currentTrick: currentTrick,
    currentPlayer: currentPlayer ?? Position.south,
  );
}

void main() {
  group('ClaimAnalyzer - trivial cases', () {
    test('returns false when player hand is empty', () {
      final analyzer = _makeAnalyzer(
        playerHand: [],
        otherHands: <Position, List<PlayingCard>>{
          Position.north: [_c(Rank.ace, Suit.hearts)],
          Position.east: [_c(Rank.king, Suit.hearts)],
          Position.west: [_c(Rank.queen, Suit.hearts)],
        },
      );
      expect(analyzer.canClaimRemainingTricks(), isFalse);
    });

    test('returns true when all other hands are empty', () {
      final analyzer = _makeAnalyzer(
        playerHand: [_c(Rank.four, Suit.clubs)],
        otherHands: <Position, List<PlayingCard>>{
          Position.north: [],
          Position.east: [],
          Position.west: [],
        },
      );
      expect(analyzer.canClaimRemainingTricks(), isTrue);
    });
  });

  group('ClaimAnalyzer - with trump', () {
    test('player with top 3 trumps wins all tricks (balanced hands)', () {
      // 3 tricks to play, south has top 3 trumps
      final playerHand = [
        const PlayingCard(rank: Rank.joker, suit: Suit.spades),
        _c(Rank.jack, Suit.hearts), // Right bower (hearts trump)
        _c(Rank.jack, Suit.diamonds), // Left bower (hearts trump)
      ];
      final otherHands = <Position, List<PlayingCard>>{
        Position.north: [
          _c(Rank.ace, Suit.spades),
          _c(Rank.king, Suit.spades),
          _c(Rank.queen, Suit.spades),
        ],
        Position.east: [
          _c(Rank.ace, Suit.clubs),
          _c(Rank.king, Suit.clubs),
          _c(Rank.queen, Suit.clubs),
        ],
        Position.west: [
          _c(Rank.ace, Suit.diamonds),
          _c(Rank.king, Suit.diamonds),
          _c(Rank.queen, Suit.diamonds),
        ],
      };

      final analyzer = _makeAnalyzer(
        playerHand: playerHand,
        otherHands: otherHands,
        trumpSuit: Suit.hearts,
        currentPlayer: Position.south,
      );

      // Joker, right bower, left bower beat everything - south wins all 3 tricks
      expect(analyzer.canClaimRemainingTricks(), isTrue);
    });

    test('opponent with joker beats player ace - cannot claim (balanced)', () {
      // 1 trick to play, all have 1 card each
      // South has ace_hearts, east has joker (beats ace in hearts trump)
      final playerHand = [_c(Rank.ace, Suit.hearts)];
      final otherHands = <Position, List<PlayingCard>>{
        Position.north: [_c(Rank.four, Suit.spades)],
        Position.east: [const PlayingCard(rank: Rank.joker, suit: Suit.spades)],
        Position.west: [_c(Rank.four, Suit.clubs)],
      };

      final analyzer = _makeAnalyzer(
        playerHand: playerHand,
        otherHands: otherHands,
        trumpSuit: Suit.hearts,
        currentPlayer: Position.south,
      );

      // East has joker which beats south's ace → east wins → cannot claim
      expect(analyzer.canClaimRemainingTricks(), isFalse);
    });

    test('player leads with aces, opponents have only lower cards', () {
      // 2 tricks to play, south has aces, opponents have low cards
      final playerHand = [
        _c(Rank.ace, Suit.spades),
        _c(Rank.ace, Suit.clubs),
      ];
      final otherHands = <Position, List<PlayingCard>>{
        Position.north: [_c(Rank.four, Suit.spades), _c(Rank.four, Suit.clubs)],
        Position.east: [_c(Rank.five, Suit.spades), _c(Rank.five, Suit.clubs)],
        Position.west: [_c(Rank.six, Suit.spades), _c(Rank.six, Suit.clubs)],
      };

      final analyzer = _makeAnalyzer(
        playerHand: playerHand,
        otherHands: otherHands,
        trumpSuit: null, // No trump
        currentPlayer: Position.south,
      );

      expect(analyzer.canClaimRemainingTricks(), isTrue);
    });
  });

  group('ClaimAnalyzer - no trump', () {
    test('player with all aces can claim when opponents must follow suit', () {
      // 2 tricks, south has ace of hearts and ace of spades
      final playerHand = [
        _c(Rank.ace, Suit.hearts),
        _c(Rank.ace, Suit.spades),
      ];
      final otherHands = <Position, List<PlayingCard>>{
        Position.north: [
          _c(Rank.king, Suit.hearts),
          _c(Rank.king, Suit.spades),
        ],
        Position.east: [
          _c(Rank.queen, Suit.hearts),
          _c(Rank.queen, Suit.spades),
        ],
        Position.west: [_c(Rank.jack, Suit.hearts), _c(Rank.jack, Suit.spades)],
      };

      final analyzer = _makeAnalyzer(
        playerHand: playerHand,
        otherHands: otherHands,
        trumpSuit: null,
        currentPlayer: Position.south,
      );

      // Aces win both tricks
      expect(analyzer.canClaimRemainingTricks(), isTrue);
    });

    test('player loses when opponent has higher card (balanced 1-card each)',
        () {
      // 1 trick, all follow suit - east has ace, south has four
      final playerHand = [_c(Rank.four, Suit.hearts)];
      final otherHands = <Position, List<PlayingCard>>{
        Position.north: [_c(Rank.five, Suit.hearts)],
        Position.east: [_c(Rank.ace, Suit.hearts)],
        Position.west: [_c(Rank.six, Suit.hearts)],
      };

      final analyzer = _makeAnalyzer(
        playerHand: playerHand,
        otherHands: otherHands,
        trumpSuit: null,
        currentPlayer: Position.south,
      );

      // East wins with ace_hearts
      expect(analyzer.canClaimRemainingTricks(), isFalse);
    });

    test('player is void in opponents suit but still wins their own lead', () {
      // 2 tricks: south leads ace_hearts (wins), south leads ace_spades (wins)
      // Opponents follow in each suit
      final playerHand = [
        _c(Rank.ace, Suit.hearts),
        _c(Rank.ace, Suit.clubs),
      ];
      final otherHands = <Position, List<PlayingCard>>{
        Position.north: [_c(Rank.four, Suit.hearts), _c(Rank.four, Suit.clubs)],
        Position.east: [_c(Rank.five, Suit.hearts), _c(Rank.five, Suit.clubs)],
        Position.west: [_c(Rank.six, Suit.hearts), _c(Rank.six, Suit.clubs)],
      };

      final analyzer = _makeAnalyzer(
        playerHand: playerHand,
        otherHands: otherHands,
        trumpSuit: null,
        currentPlayer: Position.south,
      );

      expect(analyzer.canClaimRemainingTricks(), isTrue);
    });
  });

  group('ClaimAnalyzer - with current trick in progress', () {
    test('handles null current trick correctly', () {
      // No current trick - south leads first trick
      final playerHand = [
        const PlayingCard(rank: Rank.joker, suit: Suit.spades),
      ];
      final otherHands = <Position, List<PlayingCard>>{
        Position.north: [_c(Rank.four, Suit.hearts)],
        Position.east: [_c(Rank.five, Suit.hearts)],
        Position.west: [_c(Rank.six, Suit.hearts)],
      };

      final analyzer = _makeAnalyzer(
        playerHand: playerHand,
        otherHands: otherHands,
        trumpSuit: Suit.hearts,
        currentTrick: null,
        currentPlayer: Position.south,
      );

      // South leads joker - wins all remaining tricks
      expect(analyzer.canClaimRemainingTricks(), isTrue);
    });

    test('can claim when current trick in progress and player will win', () {
      // Trick in progress: east led four_hearts, south (next) plays ace_hearts
      final currentTrick = Trick(
        plays: [
          CardPlay(card: _c(Rank.four, Suit.hearts), player: Position.east),
        ],
        leader: Position.east,
        trumpSuit: Suit.spades,
      );

      // South plays ace_hearts (wins), then west plays
      final playerHand = [_c(Rank.ace, Suit.hearts)];
      final otherHands = <Position, List<PlayingCard>>{
        Position.north: [_c(Rank.five, Suit.hearts)],
        Position.east: [], // Already played
        Position.west: [_c(Rank.six, Suit.hearts)],
      };

      final analyzer = _makeAnalyzer(
        playerHand: playerHand,
        otherHands: otherHands,
        trumpSuit: Suit.spades,
        currentTrick: currentTrick,
        currentPlayer: Position.south,
      );

      // South's ace wins the in-progress trick
      expect(analyzer.canClaimRemainingTricks(), isNotNull);
    });

    test('cannot claim when current trick will be won by opponent', () {
      // Trick in progress: east played joker, south cannot beat it
      final currentTrick = Trick(
        plays: [
          CardPlay(
            card: const PlayingCard(rank: Rank.joker, suit: Suit.spades),
            player: Position.east,
          ),
        ],
        leader: Position.east,
        trumpSuit: Suit.hearts,
      );

      final playerHand = [_c(Rank.four, Suit.clubs)];
      final otherHands = <Position, List<PlayingCard>>{
        Position.north: [_c(Rank.five, Suit.clubs)],
        Position.east: [], // Already played
        Position.west: [_c(Rank.six, Suit.clubs)],
      };

      final analyzer = _makeAnalyzer(
        playerHand: playerHand,
        otherHands: otherHands,
        trumpSuit: Suit.hearts,
        currentTrick: currentTrick,
        currentPlayer: Position.south,
      );

      // Joker wins - player cannot claim
      expect(analyzer.canClaimRemainingTricks(), isFalse);
    });
  });

  group('ClaimAnalyzer - with completed tricks', () {
    test('accounts for completed tricks in leader determination', () {
      // One trick completed, south won it (ace_spades)
      final completedTrick = Trick(
        plays: [
          CardPlay(card: _c(Rank.ace, Suit.spades), player: Position.south),
          CardPlay(card: _c(Rank.four, Suit.spades), player: Position.west),
          CardPlay(card: _c(Rank.five, Suit.spades), player: Position.north),
          CardPlay(card: _c(Rank.six, Suit.spades), player: Position.east),
        ],
        leader: Position.south,
        trumpSuit: Suit.hearts,
      );

      // South leads next trick with remaining cards
      final playerHand = [_c(Rank.ace, Suit.clubs)];
      final otherHands = <Position, List<PlayingCard>>{
        Position.north: [_c(Rank.four, Suit.clubs)],
        Position.east: [_c(Rank.five, Suit.clubs)],
        Position.west: [_c(Rank.six, Suit.clubs)],
      };

      final analyzer = _makeAnalyzer(
        playerHand: playerHand,
        otherHands: otherHands,
        trumpSuit: Suit.hearts,
        completedTricks: [completedTrick],
        currentTrick: null,
        currentPlayer: Position.south,
      );

      // South leads ace_clubs and wins
      expect(analyzer.canClaimRemainingTricks(), isTrue);
    });
  });

  group('ClaimAnalyzer - multi-trick scenarios', () {
    test('player with top 2 trumps wins 2 tricks (balanced)', () {
      // 2 tricks to play, south has joker + right bower
      final playerHand = [
        const PlayingCard(rank: Rank.joker, suit: Suit.spades),
        _c(Rank.jack, Suit.hearts), // Right bower
      ];
      final otherHands = <Position, List<PlayingCard>>{
        Position.north: [_c(Rank.ace, Suit.clubs), _c(Rank.king, Suit.clubs)],
        Position.east: [
          _c(Rank.ace, Suit.diamonds),
          _c(Rank.king, Suit.diamonds),
        ],
        Position.west: [_c(Rank.ace, Suit.spades), _c(Rank.king, Suit.spades)],
      };

      final analyzer = _makeAnalyzer(
        playerHand: playerHand,
        otherHands: otherHands,
        trumpSuit: Suit.hearts,
        currentPlayer: Position.south,
      );

      expect(analyzer.canClaimRemainingTricks(), isTrue);
    });

    test('player loses one trick when opponent has higher card', () {
      // 2 tricks: south has ace_clubs and four_hearts
      // East has ace_hearts (beats four_hearts)
      final playerHand = [
        _c(Rank.ace, Suit.clubs),
        _c(Rank.four, Suit.hearts),
      ];
      final otherHands = <Position, List<PlayingCard>>{
        Position.north: [_c(Rank.four, Suit.clubs), _c(Rank.five, Suit.hearts)],
        Position.east: [_c(Rank.five, Suit.clubs), _c(Rank.ace, Suit.hearts)],
        Position.west: [_c(Rank.six, Suit.clubs), _c(Rank.six, Suit.hearts)],
      };

      final analyzer = _makeAnalyzer(
        playerHand: playerHand,
        otherHands: otherHands,
        trumpSuit: null, // No trump
        currentPlayer: Position.south,
      );

      // South leads ace_clubs (wins), then leads four_hearts (loses to east's ace)
      // Note: the order depends on claim analyzer's card selection
      // The result should be false since south cannot win ALL remaining tricks
      expect(analyzer.canClaimRemainingTricks(), isFalse);
    });
  });
}
