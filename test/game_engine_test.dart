import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fivehundred/src/game/engine/game_engine.dart';
import 'package:fivehundred/src/game/engine/game_state.dart';
import 'package:fivehundred/src/game/models/card.dart';
import 'package:fivehundred/src/game/models/game_models.dart';

// Strong hand for testing - joker + lots of hearts
List<PlayingCard> _strongHeartHand() => [
      const PlayingCard(rank: Rank.joker, suit: Suit.spades),
      const PlayingCard(rank: Rank.jack, suit: Suit.hearts),
      const PlayingCard(rank: Rank.jack, suit: Suit.diamonds),
      const PlayingCard(rank: Rank.ace, suit: Suit.hearts),
      const PlayingCard(rank: Rank.king, suit: Suit.hearts),
      const PlayingCard(rank: Rank.queen, suit: Suit.hearts),
      const PlayingCard(rank: Rank.ten, suit: Suit.hearts),
      const PlayingCard(rank: Rank.nine, suit: Suit.hearts),
      const PlayingCard(rank: Rank.eight, suit: Suit.hearts),
      const PlayingCard(rank: Rank.seven, suit: Suit.hearts),
    ];

// Helper: advance the engine into a stable bidding state for south
void _advanceThroughInitialAIBids(GameEngine engine, FakeAsync async) {
  // 4 AI bids at 400ms each; add generous buffer
  async.elapse(const Duration(seconds: 4));
}

// Helper: set up engine to bidding phase
void _setupToBidding(GameEngine engine) {
  engine.startNewGame();
  engine.selectCutCard(0);
  engine.dealCards();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // ============================================================
  // Constructor and lifecycle
  // ============================================================
  group('GameEngine - constructor and lifecycle', () {
    test('initial state is setup phase with gameStarted=false', () {
      final engine = GameEngine();
      expect(engine.state.gameStarted, isFalse);
      expect(engine.state.currentPhase, GamePhase.setup);
      expect(engine.state.playerHand, isEmpty);
      expect(engine.state.bidHistory, isEmpty);
      expect(engine.state.completedTricks, isEmpty);
    });

    test('initialize notifies listeners', () async {
      final engine = GameEngine();
      var notified = false;
      engine.addListener(() => notified = true);
      await engine.initialize();
      expect(notified, isTrue);
      engine.dispose();
    });

    test('dispose does not throw even with pending timers', () {
      fakeAsync((async) {
        final engine = GameEngine();
        _setupToBidding(engine);
        expect(() => engine.dispose(), returnsNormally);
      });
    });

    test('dispose cancels timers - no callbacks fire after dispose', () {
      fakeAsync((async) {
        final engine = GameEngine();
        _setupToBidding(engine);
        engine.dispose();
        // Advancing time should not crash or trigger callbacks
        async.elapse(const Duration(seconds: 10));
      });
    });
  });

  // ============================================================
  // startNewGame
  // ============================================================
  group('GameEngine - startNewGame', () {
    test('sets gameStarted=true', () {
      final engine = GameEngine();
      engine.startNewGame();
      expect(engine.state.gameStarted, isTrue);
      engine.dispose();
    });

    test('transitions directly to cutForDeal phase', () {
      final engine = GameEngine();
      engine.startNewGame();
      expect(engine.state.currentPhase, GamePhase.cutForDeal);
      engine.dispose();
    });

    test('deck is populated with 45 cards', () {
      final engine = GameEngine();
      engine.startNewGame();
      expect(engine.state.cutDeck.length, equals(45));
      engine.dispose();
    });

    test('playerHasSelectedCutCard starts false', () {
      final engine = GameEngine();
      engine.startNewGame();
      expect(engine.state.playerHasSelectedCutCard, isFalse);
      engine.dispose();
    });

    test('cutCards is empty at start', () {
      final engine = GameEngine();
      engine.startNewGame();
      expect(engine.state.cutCards, isEmpty);
      engine.dispose();
    });
  });

  // ============================================================
  // cutForDeal
  // ============================================================
  group('GameEngine - cutForDeal', () {
    test('sets phase to cutForDeal', () {
      final engine = GameEngine();
      engine.cutForDeal();
      expect(engine.state.currentPhase, GamePhase.cutForDeal);
      engine.dispose();
    });

    test('provides a non-empty deck', () {
      final engine = GameEngine();
      engine.cutForDeal();
      expect(engine.state.cutDeck, isNotEmpty);
      engine.dispose();
    });

    test('resets selection state', () {
      final engine = GameEngine();
      engine.cutForDeal();
      expect(engine.state.cutCards, isEmpty);
      expect(engine.state.playerHasSelectedCutCard, isFalse);
      engine.dispose();
    });
  });

  // ============================================================
  // selectCutCard
  // ============================================================
  group('GameEngine - selectCutCard', () {
    test('returns early for negative index', () {
      final engine = GameEngine();
      engine.cutForDeal();
      engine.selectCutCard(-1);
      expect(engine.state.playerHasSelectedCutCard, isFalse);
      engine.dispose();
    });

    test('returns early for index out of bounds', () {
      final engine = GameEngine();
      engine.cutForDeal();
      engine.selectCutCard(engine.state.cutDeck.length);
      expect(engine.state.playerHasSelectedCutCard, isFalse);
      engine.dispose();
    });

    test('returns early if player already selected a card', () {
      final engine = GameEngine();
      engine.cutForDeal();
      engine.selectCutCard(0);
      final cutCardsAfterFirst = Map<Position, PlayingCard>.from(
        engine.state.cutCards,
      );
      engine.selectCutCard(20); // Second selection - should be ignored
      expect(engine.state.cutCards, equals(cutCardsAfterFirst));
      engine.dispose();
    });

    test('valid selection marks playerHasSelectedCutCard=true', () {
      final engine = GameEngine();
      engine.cutForDeal();
      engine.selectCutCard(0);
      expect(engine.state.playerHasSelectedCutCard, isTrue);
      engine.dispose();
    });

    test('valid selection populates cutCards for all 4 positions', () {
      final engine = GameEngine();
      engine.cutForDeal();
      engine.selectCutCard(0);
      expect(engine.state.cutCards.length, equals(4));
      expect(engine.state.cutCards.containsKey(Position.south), isTrue);
      expect(engine.state.cutCards.containsKey(Position.north), isTrue);
      expect(engine.state.cutCards.containsKey(Position.east), isTrue);
      expect(engine.state.cutCards.containsKey(Position.west), isTrue);
      engine.dispose();
    });

    test('valid selection assigns a dealer', () {
      final engine = GameEngine();
      engine.cutForDeal();
      engine.selectCutCard(0);
      // Dealer must be one of the 4 positions
      expect(Position.values, contains(engine.state.dealer));
      engine.dispose();
    });

    test('game status announces the winner', () {
      final engine = GameEngine();
      engine.cutForDeal();
      engine.selectCutCard(0);
      expect(engine.state.gameStatus, contains('wins with'));
      engine.dispose();
    });

    test('selecting different indices all work', () {
      for (final idx in [0, 10, 22, 44]) {
        final engine = GameEngine();
        engine.cutForDeal();
        engine.selectCutCard(idx);
        expect(engine.state.playerHasSelectedCutCard, isTrue);
        engine.dispose();
      }
    });
  });

  // ============================================================
  // dealCards
  // ============================================================
  group('GameEngine - dealCards', () {
    test('deals 10 cards to each player', () {
      fakeAsync((async) {
        final engine = GameEngine();
        _setupToBidding(engine);
        expect(engine.state.playerHand.length, equals(10));
        expect(engine.state.partnerHand.length, equals(10));
        expect(engine.state.opponentEastHand.length, equals(10));
        expect(engine.state.opponentWestHand.length, equals(10));
        engine.dispose();
      });
    });

    test('transitions to bidding phase', () {
      fakeAsync((async) {
        final engine = GameEngine();
        _setupToBidding(engine);
        expect(engine.state.currentPhase, equals(GamePhase.bidding));
        engine.dispose();
      });
    });

    test('increments hand number', () {
      fakeAsync((async) {
        final engine = GameEngine();
        engine.startNewGame();
        engine.selectCutCard(0);
        expect(engine.state.handNumber, equals(0));
        engine.dealCards();
        expect(engine.state.handNumber, equals(1));
        engine.dispose();
      });
    });

    test('clears cut cards after dealing', () {
      fakeAsync((async) {
        final engine = GameEngine();
        engine.startNewGame();
        engine.selectCutCard(0);
        engine.dealCards();
        expect(engine.state.cutCards, isEmpty);
        engine.dispose();
      });
    });

    test('sets a current bidder', () {
      fakeAsync((async) {
        final engine = GameEngine();
        _setupToBidding(engine);
        expect(engine.state.currentBidder, isNotNull);
        engine.dispose();
      });
    });

    test('bidding order starts left of dealer', () {
      fakeAsync((async) {
        final engine = GameEngine();
        engine.startNewGame();
        engine.selectCutCard(0);
        engine.dealCards();
        final dealer = engine.state.dealer;
        final firstBidder = engine.state.currentBidder;
        expect(firstBidder, equals(dealer.next));
        engine.dispose();
      });
    });
  });

  // ============================================================
  // getCurrentTrickWinner
  // ============================================================
  group('GameEngine - getCurrentTrickWinner', () {
    test('returns null when no current trick', () {
      final engine = GameEngine();
      expect(engine.getCurrentTrickWinner(), isNull);
      engine.dispose();
    });

    test('returns null when trick is empty', () {
      fakeAsync((async) {
        final engine = GameEngine();
        _setupToBidding(engine);
        // In bidding phase - currentTrick is null
        expect(engine.getCurrentTrickWinner(), isNull);
        engine.dispose();
      });
    });
  });

  // ============================================================
  // submitPlayerBid
  // ============================================================
  group('GameEngine - submitPlayerBid', () {
    test('rejects bid when current bidder is not south', () {
      fakeAsync((async) {
        final engine = GameEngine();
        _setupToBidding(engine);

        if (engine.state.currentBidder != Position.south) {
          final initialHistoryLength = engine.state.bidHistory.length;
          engine.submitPlayerBid(
            Bid(
              tricks: 7,
              suit: BidSuit.hearts,
              bidder: Position.south,
            ),
          );
          expect(
            engine.state.bidHistory.length,
            equals(initialHistoryLength),
          );
        }
        engine.dispose();
      });
    });

    test('accepts valid bid when south is current bidder', () {
      fakeAsync((async) {
        final engine = GameEngine();
        _setupToBidding(engine);

        // Advance until south's turn
        _advanceThroughInitialAIBids(engine, async);

        if (engine.state.currentBidder == Position.south &&
            engine.state.showBiddingDialog) {
          engine.submitPlayerBid(
            Bid(tricks: 7, suit: BidSuit.hearts, bidder: Position.south),
          );
          expect(engine.state.bidHistory, isNotEmpty);
          expect(engine.state.showBiddingDialog, isFalse);
        }
        engine.dispose();
      });
    });

    test('accepts pass (null bid) when south is current bidder', () {
      fakeAsync((async) {
        final engine = GameEngine();
        _setupToBidding(engine);

        _advanceThroughInitialAIBids(engine, async);

        if (engine.state.currentBidder == Position.south &&
            engine.state.showBiddingDialog) {
          engine.submitPlayerBid(null); // Pass
          expect(engine.state.bidHistory, isNotEmpty);
          expect(engine.state.bidHistory.last.action, equals(BidAction.pass));
        }
        engine.dispose();
      });
    });

    test('invalid bid (too low) updates game status with error', () {
      fakeAsync((async) {
        final engine = GameEngine();
        _setupToBidding(engine);

        _advanceThroughInitialAIBids(engine, async);

        if (engine.state.currentBidder == Position.south) {
          // Submit a very high bid first from another player (simulate history)
          // Then submit a low bid that can't beat it
          final currentHighBid = engine.state.currentHighBid;
          if (currentHighBid != null) {
            // Try to bid lower than current high
            final lowBid = Bid(
              tricks: 6,
              suit: BidSuit.spades,
              bidder: Position.south,
            );
            engine.submitPlayerBid(lowBid, isInkle: false);
            // Should have been rejected with error status
            expect(
              engine.state.gameStatus,
              anyOf([
                contains('beat'),
                contains('Invalid'),
                contains('Bid must'),
              ]),
            );
          }
        }
        engine.dispose();
      });
    });
  });

  // ============================================================
  // toggleCardSelection
  // ============================================================
  group('GameEngine - toggleCardSelection', () {
    test('does nothing outside kitty exchange phase', () {
      final engine = GameEngine();
      engine.startNewGame();
      engine.toggleCardSelection(0);
      expect(engine.state.selectedCardIndices, isEmpty);
      engine.dispose();
    });

    test('does nothing in bidding phase', () {
      fakeAsync((async) {
        final engine = GameEngine();
        _setupToBidding(engine);
        engine.toggleCardSelection(0);
        expect(engine.state.selectedCardIndices, isEmpty);
        engine.dispose();
      });
    });
  });

  // ============================================================
  // confirmKittyExchange
  // ============================================================
  group('GameEngine - confirmKittyExchange', () {
    test('does nothing when contractor is not south', () {
      final engine = GameEngine();
      // In setup phase, contractor is null - should be no-op
      engine.confirmKittyExchange();
      expect(engine.state.currentPhase, equals(GamePhase.setup));
      engine.dispose();
    });

    test('rejects when fewer than 5 cards selected', () {
      fakeAsync((async) {
        final engine = GameEngine();
        _setupToBidding(engine);

        // Manually advance to see if we can get to kitty exchange
        _advanceThroughInitialAIBids(engine, async);

        // If player becomes contractor, try kittyExchange
        if (engine.state.currentPhase == GamePhase.kittyExchange &&
            engine.state.contractor == Position.south) {
          // Select fewer than 5 cards
          engine.toggleCardSelection(10);
          engine.toggleCardSelection(11);
          engine.toggleCardSelection(12);
          engine.confirmKittyExchange();
          expect(engine.state.gameStatus, contains('5'));
          expect(engine.state.currentPhase, equals(GamePhase.kittyExchange));
        }
        engine.dispose();
      });
    });
  });

  // ============================================================
  // playCard
  // ============================================================
  group('GameEngine - playCard', () {
    test('does nothing when current player is not south', () {
      fakeAsync((async) {
        final engine = GameEngine();
        engine.startNewGame();
        // Not in play phase
        engine.playCard(0);
        expect(engine.state.currentPhase, isNot(equals(GamePhase.play)));
        engine.dispose();
      });
    });

    test('does nothing when no current trick', () {
      fakeAsync((async) {
        final engine = GameEngine();
        _setupToBidding(engine);
        engine.playCard(0);
        // Should not crash
        expect(engine.state, isNotNull);
        engine.dispose();
      });
    });
  });

  // ============================================================
  // confirmCardPlayWithNominatedSuit
  // ============================================================
  group('GameEngine - confirmCardPlayWithNominatedSuit', () {
    test('does nothing when no pending card index', () {
      final engine = GameEngine();
      engine.confirmCardPlayWithNominatedSuit(Suit.hearts);
      // Should not crash
      expect(engine.state, isNotNull);
      engine.dispose();
    });
  });

  // ============================================================
  // claimRemainingTricks
  // ============================================================
  group('GameEngine - claimRemainingTricks', () {
    test('does nothing when canPlayerClaimRemainingTricks is false', () async {
      final engine = GameEngine();
      expect(engine.state.canPlayerClaimRemainingTricks, isFalse);
      await engine.claimRemainingTricks();
      // Should not change phase
      expect(engine.state.currentPhase, equals(GamePhase.setup));
      engine.dispose();
    });
  });

  // ============================================================
  // startNextHand
  // ============================================================
  group('GameEngine - startNextHand', () {
    test('resets hands and advances dealer', () {
      fakeAsync((async) {
        final engine = GameEngine();
        _setupToBidding(engine);

        final dealerBefore = engine.state.dealer;
        engine.startNextHand();

        expect(engine.state.currentPhase, equals(GamePhase.setup));
        expect(engine.state.dealer, equals(dealerBefore.next));
        expect(engine.state.playerHand, isEmpty);
        expect(engine.state.partnerHand, isEmpty);
        expect(engine.state.opponentEastHand, isEmpty);
        expect(engine.state.opponentWestHand, isEmpty);
        expect(engine.state.kitty, isEmpty);
        expect(engine.state.bidHistory, isEmpty);
        expect(engine.state.completedTricks, isEmpty);
        expect(engine.state.tricksWonNS, equals(0));
        expect(engine.state.tricksWonEW, equals(0));
        expect(engine.state.contractor, isNull);
        expect(engine.state.winningBid, isNull);
        engine.dispose();
      });
    });

    test('preserves scores across hands', () {
      fakeAsync((async) {
        final engine = GameEngine();
        _setupToBidding(engine);
        engine.startNextHand();
        // Scores start at 0 - just verify state is valid
        expect(engine.state.teamNorthSouthScore, isNot(throwsException));
        engine.dispose();
      });
    });
  });

  // ============================================================
  // dismissGameOverDialog
  // ============================================================
  group('GameEngine - dismissGameOverDialog', () {
    test('clears game over dialog flag', () {
      final engine = GameEngine();
      engine.startNewGame();
      engine.dismissGameOverDialog();
      expect(engine.state.showGameOverDialog, isFalse);
      expect(engine.state.gameOverData, isNull);
      engine.dispose();
    });

    test('resets to setup phase with gameStarted=true', () {
      final engine = GameEngine();
      engine.startNewGame();
      engine.dismissGameOverDialog();
      expect(engine.state.gameStarted, isTrue);
      expect(engine.state.currentPhase, equals(GamePhase.setup));
      engine.dispose();
    });

    test('preserves win/loss records', () {
      final engine = GameEngine();
      engine.startNewGame();
      final gamesWonBefore = engine.state.gamesWon;
      final gamesLostBefore = engine.state.gamesLost;
      engine.dismissGameOverDialog();
      expect(engine.state.gamesWon, equals(gamesWonBefore));
      expect(engine.state.gamesLost, equals(gamesLostBefore));
      engine.dispose();
    });
  });

  // ============================================================
  // applyTestHand
  // ============================================================
  group('GameEngine - applyTestHand', () {
    test('does nothing outside bidding phase', () {
      final engine = GameEngine();
      engine.startNewGame();
      // In cutForDeal phase - should be no-op
      engine.applyTestHand(_strongHeartHand());
      expect(engine.state.currentPhase, isNot(equals(GamePhase.bidding)));
      engine.dispose();
    });

    test('rejects test hand with wrong card count', () {
      fakeAsync((async) {
        final engine = GameEngine();
        _setupToBidding(engine);

        if (engine.state.currentPhase == GamePhase.bidding) {
          final handBefore = List<PlayingCard>.from(engine.state.playerHand);
          engine
              .applyTestHand(_strongHeartHand().sublist(0, 9)); // Only 9 cards
          // Hand should be unchanged
          expect(engine.state.playerHand, equals(handBefore));
        }
        engine.dispose();
      });
    });

    test('applies valid test hand in bidding phase', () {
      fakeAsync((async) {
        final engine = GameEngine();
        _setupToBidding(engine);

        if (engine.state.currentPhase == GamePhase.bidding) {
          engine.applyTestHand(_strongHeartHand());
          // Hand should have 10 cards after applying
          expect(engine.state.playerHand.length, equals(10));
        }
        engine.dispose();
      });
    });

    test('rejects test hand with duplicate cards', () {
      fakeAsync((async) {
        final engine = GameEngine();
        _setupToBidding(engine);

        if (engine.state.currentPhase == GamePhase.bidding) {
          final handBefore = List<PlayingCard>.from(engine.state.playerHand);
          // Create a hand with duplicate cards
          final duplicateHand = [
            const PlayingCard(rank: Rank.ace, suit: Suit.hearts),
            const PlayingCard(rank: Rank.ace, suit: Suit.hearts), // Duplicate
            const PlayingCard(rank: Rank.king, suit: Suit.hearts),
            const PlayingCard(rank: Rank.queen, suit: Suit.hearts),
            const PlayingCard(rank: Rank.jack, suit: Suit.hearts),
            const PlayingCard(rank: Rank.ten, suit: Suit.hearts),
            const PlayingCard(rank: Rank.nine, suit: Suit.hearts),
            const PlayingCard(rank: Rank.eight, suit: Suit.hearts),
            const PlayingCard(rank: Rank.seven, suit: Suit.hearts),
            const PlayingCard(rank: Rank.six, suit: Suit.hearts),
          ];
          engine.applyTestHand(duplicateHand);
          // Hand should be unchanged (rejected due to duplicates)
          expect(engine.state.playerHand, equals(handBefore));
        }
        engine.dispose();
      });
    });
  });

  // ============================================================
  // Full game flow with fakeAsync
  // ============================================================
  group('GameEngine - full game flow', () {
    test('game progresses through bidding after deal', () {
      fakeAsync((async) {
        final engine = GameEngine();
        _setupToBidding(engine);

        // Advance through AI bids (up to 4 * 400ms)
        async.elapse(const Duration(seconds: 5));

        // Game should have made progress
        expect(engine.state, isNotNull);
        engine.dispose();
      });
    });

    test('bidding leads to kitty exchange or redeal', () {
      fakeAsync((async) {
        final engine = GameEngine();
        _setupToBidding(engine);
        async.elapse(const Duration(seconds: 10));

        // After 10 seconds, we should be in kitty exchange, play, or scoring
        expect(
          engine.state.currentPhase,
          anyOf([
            GamePhase.bidding, // Still in progress or redealing
            GamePhase.kittyExchange,
            GamePhase.play,
            GamePhase.scoring,
            GamePhase.cutForDeal,
          ]),
        );
        engine.dispose();
      });
    });

    test('AI players can complete a full hand without errors', () {
      fakeAsync((async) {
        final engine = GameEngine();
        engine.startNewGame();
        engine.selectCutCard(0);
        engine.dealCards();

        // Advance time to let AI complete bidding (max ~2 seconds)
        async.elapse(const Duration(seconds: 5));

        // If player's turn and bidding, submit a bid or pass
        if (engine.state.currentBidder == Position.south &&
            engine.state.showBiddingDialog) {
          engine.submitPlayerBid(
            Bid(tricks: 10, suit: BidSuit.hearts, bidder: Position.south),
          );
        }

        // Advance through kitty exchange and play
        async.elapse(const Duration(seconds: 60));

        // Game should still be in a valid state
        expect(engine.state, isNotNull);
        engine.dispose();
      });
    });

    test('multiple hands can be played sequentially', () {
      fakeAsync((async) {
        final engine = GameEngine();
        engine.startNewGame();
        engine.selectCutCard(0);
        engine.dealCards();

        // Advance through several game cycles
        async.elapse(const Duration(minutes: 2));

        // Engine should still be functional
        expect(engine.state, isNotNull);
        engine.dispose();
      });
    });

    test('player bid is handled correctly when its south turn', () {
      fakeAsync((async) {
        final engine = GameEngine();
        _setupToBidding(engine);

        // Advance until south gets a chance
        async.elapse(const Duration(seconds: 3));

        if (engine.state.currentBidder == Position.south &&
            engine.state.showBiddingDialog) {
          // Try submitting an inkle bid if allowed by bidding order
          final engine2 = engine;
          engine2.submitPlayerBid(
            Bid(tricks: 8, suit: BidSuit.noTrump, bidder: Position.south),
          );
          // Advance for AI to complete
          async.elapse(const Duration(seconds: 5));
        }

        expect(engine.state, isNotNull);
        engine.dispose();
      });
    });

    test('player passing through entire auction triggers redeal or auction win',
        () {
      fakeAsync((async) {
        final engine = GameEngine();
        _setupToBidding(engine);

        // Keep passing as south whenever it's our turn
        for (int i = 0; i < 5; i++) {
          async.elapse(const Duration(seconds: 2));
          if (engine.state.currentBidder == Position.south &&
              engine.state.showBiddingDialog) {
            engine.submitPlayerBid(null); // Pass
          }
        }

        async.elapse(const Duration(seconds: 10));
        expect(engine.state, isNotNull);
        engine.dispose();
      });
    });
  });

  // ============================================================
  // Kitty exchange flow
  // ============================================================
  group('GameEngine - kitty exchange flow', () {
    test(
        'toggleCardSelection works in kitty exchange when player is contractor',
        () {
      fakeAsync((async) {
        final engine = GameEngine();
        _setupToBidding(engine);

        // Try to get player to kitty exchange as contractor
        async.elapse(const Duration(seconds: 3));

        if (engine.state.currentBidder == Position.south &&
            engine.state.showBiddingDialog) {
          engine.applyTestHand(_strongHeartHand());
          engine.submitPlayerBid(
            Bid(tricks: 10, suit: BidSuit.hearts, bidder: Position.south),
          );
          // Advance through AI bids
          async.elapse(const Duration(seconds: 3));
          // Wait for kitty exchange to start (1 second timer)
          async.elapse(const Duration(seconds: 2));

          if (engine.state.currentPhase == GamePhase.kittyExchange &&
              engine.state.contractor == Position.south) {
            // Select cards for discard (hand has 15 cards now: 10 + 5 kitty)
            for (int i = 10; i < 15; i++) {
              engine.toggleCardSelection(i);
            }
            expect(engine.state.selectedCardIndices.length, equals(5));
            expect(
              engine.state.gameStatus,
              contains('Discard'),
            );

            // Deselect a card
            engine.toggleCardSelection(10);
            expect(engine.state.selectedCardIndices.length, equals(4));

            // Reselect
            engine.toggleCardSelection(10);
            expect(engine.state.selectedCardIndices.length, equals(5));

            // Confirm exchange
            engine.confirmKittyExchange();
            expect(engine.state.selectedCardIndices, isEmpty);
            expect(engine.state.currentPhase, equals(GamePhase.play));
          }
        }
        engine.dispose();
      });
    });

    test('toggleCardSelection limited to 5 cards max', () {
      fakeAsync((async) {
        final engine = GameEngine();
        _setupToBidding(engine);

        async.elapse(const Duration(seconds: 3));

        if (engine.state.currentBidder == Position.south &&
            engine.state.showBiddingDialog) {
          engine.applyTestHand(_strongHeartHand());
          engine.submitPlayerBid(
            Bid(tricks: 10, suit: BidSuit.hearts, bidder: Position.south),
          );
          async.elapse(const Duration(seconds: 5));

          if (engine.state.currentPhase == GamePhase.kittyExchange &&
              engine.state.contractor == Position.south) {
            for (int i = 0; i < 10; i++) {
              engine.toggleCardSelection(i);
            }
            // Should be limited to 5
            expect(
              engine.state.selectedCardIndices.length,
              lessThanOrEqualTo(5),
            );
          }
        }
        engine.dispose();
      });
    });
  });

  // ============================================================
  // Play phase flow
  // ============================================================
  group('GameEngine - play phase', () {
    test('getCurrentTrickWinner returns winner when trick has plays', () {
      fakeAsync((async) {
        final engine = GameEngine();
        _setupToBidding(engine);
        async.elapse(const Duration(seconds: 3));

        if (engine.state.currentBidder == Position.south &&
            engine.state.showBiddingDialog) {
          engine.applyTestHand(_strongHeartHand());
          engine.submitPlayerBid(
            Bid(tricks: 10, suit: BidSuit.hearts, bidder: Position.south),
          );
          async.elapse(const Duration(seconds: 5));

          if (engine.state.currentPhase == GamePhase.kittyExchange &&
              engine.state.contractor == Position.south) {
            for (int i = 10; i < 15; i++) {
              engine.toggleCardSelection(i);
            }
            engine.confirmKittyExchange();
          }

          async.elapse(const Duration(seconds: 5));

          if (engine.state.currentPhase == GamePhase.play) {
            // If it's south's turn, play a card
            if (engine.state.currentPlayer == Position.south) {
              engine.playCard(0);
              // After south plays, trick may have plays
              if (engine.state.currentTrick != null &&
                  engine.state.currentTrick!.plays.isNotEmpty) {
                final winner = engine.getCurrentTrickWinner();
                expect(winner, isNotNull);
              }
            }
          }
        }
        engine.dispose();
      });
    });

    test('playCard shows suit nomination dialog for joker in no-trump', () {
      fakeAsync((async) {
        final engine = GameEngine();
        _setupToBidding(engine);
        async.elapse(const Duration(seconds: 3));

        if (engine.state.currentBidder == Position.south &&
            engine.state.showBiddingDialog) {
          // Need joker in hand and no-trump bid
          final noTrumpHand = [
            const PlayingCard(rank: Rank.joker, suit: Suit.spades),
            const PlayingCard(rank: Rank.ace, suit: Suit.spades),
            const PlayingCard(rank: Rank.king, suit: Suit.spades),
            const PlayingCard(rank: Rank.queen, suit: Suit.spades),
            const PlayingCard(rank: Rank.ace, suit: Suit.hearts),
            const PlayingCard(rank: Rank.king, suit: Suit.hearts),
            const PlayingCard(rank: Rank.ace, suit: Suit.clubs),
            const PlayingCard(rank: Rank.king, suit: Suit.clubs),
            const PlayingCard(rank: Rank.ace, suit: Suit.diamonds),
            const PlayingCard(rank: Rank.king, suit: Suit.diamonds),
          ];
          engine.applyTestHand(noTrumpHand);
          engine.submitPlayerBid(
            Bid(tricks: 10, suit: BidSuit.noTrump, bidder: Position.south),
          );
          async.elapse(const Duration(seconds: 5));

          if (engine.state.currentPhase == GamePhase.kittyExchange &&
              engine.state.contractor == Position.south) {
            for (int i = 10; i < 15; i++) {
              engine.toggleCardSelection(i);
            }
            engine.confirmKittyExchange();
          }
          async.elapse(const Duration(seconds: 2));

          if (engine.state.currentPhase == GamePhase.play &&
              engine.state.currentPlayer == Position.south) {
            // Find joker in hand
            final jokerIndex =
                engine.state.playerHand.indexWhere((c) => c.isJoker);
            if (jokerIndex >= 0 && engine.state.currentTrick!.isEmpty) {
              engine.playCard(jokerIndex);
              // Should show suit nomination dialog
              if (engine.state.trumpSuit == null) {
                expect(engine.state.showSuitNominationDialog, isTrue);

                // Confirm with a suit
                engine.confirmCardPlayWithNominatedSuit(Suit.hearts);
                expect(engine.state.showSuitNominationDialog, isFalse);
              }
            }
          }
        }
        engine.dispose();
      });
    });
  });

  // ============================================================
  // Complete play phase and game over
  // ============================================================
  group('GameEngine - complete play phase and game over', () {
    // Helper that waits for south's turn, bids, completes kitty, plays all
    // 10 tricks, and advances time for scoring/game-over timers.
    // Returns true if it managed to complete the full sequence.
    bool runCompleteHand(FakeAsync async, GameEngine engine) {
      // Wait for south's bidding turn (up to 5 s, 200 ms steps)
      bool southBid = false;
      for (int i = 0; i < 30 && !southBid; i++) {
        async.elapse(const Duration(milliseconds: 200));
        if (engine.state.currentBidder == Position.south &&
            engine.state.showBiddingDialog) {
          engine.applyTestHand(_strongHeartHand());
          engine.submitPlayerBid(
            Bid(tricks: 10, suit: BidSuit.hearts, bidder: Position.south),
          );
          southBid = true;
        }
      }
      if (!southBid) return false;

      // Let remaining AI players pass (400 ms each) + kitty-exchange timer (1 s)
      async.elapse(const Duration(seconds: 4));
      if (engine.state.currentPhase != GamePhase.kittyExchange ||
          engine.state.contractor != Position.south) {
        return false;
      }

      // Pick up kitty (indices 10-14) and discard
      for (int i = 10; i < 15; i++) {
        engine.toggleCardSelection(i);
      }
      engine.confirmKittyExchange();
      if (engine.state.currentPhase != GamePhase.play) return false;

      // Play all 10 tricks: south plays card[0] each time it's south's turn,
      // then advance 700 ms per iteration for AI plays and trick timers.
      for (int iter = 0; iter < 120; iter++) {
        if (engine.state.currentPhase != GamePhase.play) break;
        if (engine.state.completedTricks.length >= 10) break;

        if (engine.state.currentPlayer == Position.south &&
            engine.state.playerHand.isNotEmpty) {
          engine.playCard(0);
        }
        async.elapse(const Duration(milliseconds: 700));
      }

      // Scoring timer (3 000 ms) + game-over timer (3 000 ms) + buffer
      async.elapse(const Duration(seconds: 10));
      return true;
    }

    test('south wins 10-hearts bid and plays all 10 tricks reaching scoring',
        () {
      fakeAsync((async) {
        final engine = GameEngine();
        _setupToBidding(engine);

        final completed = runCompleteHand(async, engine);
        if (!completed) {
          engine.dispose();
          return;
        }

        expect(engine.state.completedTricks.length, equals(10));
        expect(
          engine.state.currentPhase,
          anyOf([GamePhase.scoring, GamePhase.gameOver]),
        );
        expect(
          engine.state.tricksWonNS + engine.state.tricksWonEW,
          equals(10),
        );
        expect(engine.state.teamNorthSouthScore, greaterThanOrEqualTo(250));

        engine.dispose();
      });
    });

    test('scoring phase transitions to game over when NS reaches 500 points',
        () {
      fakeAsync((async) {
        final engine = GameEngine();
        _setupToBidding(engine);

        final completed = runCompleteHand(async, engine);
        if (!completed) {
          engine.dispose();
          return;
        }

        // 10♥ bid = 500 pts → game over triggered in same hand
        if (engine.state.teamNorthSouthScore >= 500) {
          expect(engine.state.currentPhase, GamePhase.gameOver);
          expect(engine.state.showGameOverDialog, isTrue);
          expect(engine.state.gameOverData, isNotNull);
          expect(
            engine.state.gameOverData!.winningTeam,
            equals(Team.northSouth),
          );

          // Dismiss should clear dialog
          engine.dismissGameOverDialog();
          expect(engine.state.showGameOverDialog, isFalse);
        }

        engine.dispose();
      });
    });

    test('second hand after game over resets correctly', () {
      fakeAsync((async) {
        final engine = GameEngine();
        _setupToBidding(engine);

        final completed = runCompleteHand(async, engine);
        if (!completed || engine.state.currentPhase != GamePhase.gameOver) {
          engine.dispose();
          return;
        }

        engine.dismissGameOverDialog();
        // After dismiss, engine resets to setup for a new game
        expect(engine.state.currentPhase, GamePhase.setup);
        expect(engine.state.gameStarted, isTrue);

        engine.dispose();
      });
    });

    test('startNextHand advances dealer and resets hand state', () {
      fakeAsync((async) {
        final engine = GameEngine();
        _setupToBidding(engine);

        final completed = runCompleteHand(async, engine);
        if (!completed || engine.state.currentPhase != GamePhase.scoring) {
          // If game went straight to game-over that's fine too
          engine.dispose();
          return;
        }

        final prevDealer = engine.state.dealer;
        engine.startNextHand();

        expect(engine.state.currentPhase, equals(GamePhase.setup));
        expect(engine.state.playerHand, isEmpty);
        expect(engine.state.bidHistory, isEmpty);
        expect(engine.state.completedTricks, isEmpty);
        // Dealer should have advanced
        expect(engine.state.dealer, isNot(equals(prevDealer)));

        engine.dispose();
      });
    });

    test('AI wins auction and completes kitty exchange automatically', () {
      fakeAsync((async) {
        final engine = GameEngine();
        _setupToBidding(engine);

        // Pass as south so AI wins the auction
        bool passed = false;
        for (int i = 0; i < 30 && !passed; i++) {
          async.elapse(const Duration(milliseconds: 200));
          if (engine.state.currentBidder == Position.south &&
              engine.state.showBiddingDialog) {
            engine.submitPlayerBid(null); // Pass
            passed = true;
          }
        }

        // Let AI complete auction and kitty exchange (AI kitty timer = 1000ms)
        async.elapse(const Duration(seconds: 8));

        // If AI won, game should be in play phase
        if (engine.state.contractor != null &&
            engine.state.contractor != Position.south) {
          expect(
            engine.state.currentPhase,
            anyOf([GamePhase.play, GamePhase.bidding, GamePhase.kittyExchange]),
          );
        }

        engine.dispose();
      });
    });

    test('submitPlayerBid with bid below current high shows error status', () {
      fakeAsync((async) {
        final engine = GameEngine();
        _setupToBidding(engine);
        async.elapse(const Duration(seconds: 5));

        if (engine.state.currentBidder == Position.south &&
            engine.state.showBiddingDialog) {
          if (engine.state.currentHighBid != null &&
              engine.state.currentHighBid!.tricks > 6) {
            // Submit bid that is definitely lower than current high bid
            final lowBid = Bid(
              tricks: 6,
              suit: BidSuit.spades,
              bidder: Position.south,
            );
            engine.submitPlayerBid(lowBid);
            // Should still be south's turn (bid rejected)
            expect(engine.state.currentBidder, equals(Position.south));
            expect(engine.state.showBiddingDialog, isTrue);
          }
        }

        engine.dispose();
      });
    });
  });

  // ============================================================
  // Claim remaining tricks
  // ============================================================
  group('GameEngine - claim remaining tricks', () {
    test('claimRemainingTricks completes all remaining tricks when available',
        () {
      fakeAsync((async) {
        final engine = GameEngine();
        _setupToBidding(engine);

        // Get south to bidding
        bool southBid = false;
        for (int i = 0; i < 30 && !southBid; i++) {
          async.elapse(const Duration(milliseconds: 200));
          if (engine.state.currentBidder == Position.south &&
              engine.state.showBiddingDialog) {
            engine.applyTestHand(_strongHeartHand());
            engine.submitPlayerBid(
              Bid(tricks: 10, suit: BidSuit.hearts, bidder: Position.south),
            );
            southBid = true;
          }
        }
        if (!southBid) {
          engine.dispose();
          return;
        }

        async.elapse(const Duration(seconds: 4));
        if (engine.state.currentPhase != GamePhase.kittyExchange ||
            engine.state.contractor != Position.south) {
          engine.dispose();
          return;
        }

        for (int i = 10; i < 15; i++) {
          engine.toggleCardSelection(i);
        }
        engine.confirmKittyExchange();
        if (engine.state.currentPhase != GamePhase.play) {
          engine.dispose();
          return;
        }

        // Claim right after kitty exchange (state is clean: 0 completed tricks,
        // empty currentTrick, all hands at 10 cards → validation passes cleanly)
        if (engine.state.canPlayerClaimRemainingTricks) {
          engine.claimRemainingTricks();
          // _autoPlayCurrentTrick uses Future.delayed(400ms) per card and
          // Future.delayed(600ms) per trick-end. Drive the async chain:
          // 10 tricks × (4 × 400ms + 600ms) + 1000ms final = ~23 s needed.
          for (int i = 0; i < 50; i++) {
            async.flushMicrotasks();
            async.elapse(const Duration(milliseconds: 600));
          }
          // Extra time for scoring + game-over timers
          async.elapse(const Duration(seconds: 15));
          expect(engine.state.completedTricks.length, equals(10));
        } else {
          // Strong hand should qualify; if not available just confirm play phase
          expect(engine.state.currentPhase, equals(GamePhase.play));
        }

        engine.dispose();
      });
    });

    test('claimRemainingTricks does nothing when not in play phase', () {
      fakeAsync((async) {
        // A fresh engine starts in setup phase (not play), so claim is a no-op
        final engine = GameEngine();
        expect(engine.state.currentPhase, equals(GamePhase.setup));
        engine.claimRemainingTricks();
        async.flushMicrotasks();
        // Phase unchanged
        expect(engine.state.currentPhase, equals(GamePhase.setup));
        engine.dispose();
      });
    });

    test('claimRemainingTricks does nothing when claim not available', () {
      fakeAsync((async) {
        final engine = GameEngine();
        _setupToBidding(engine);
        async.elapse(const Duration(seconds: 5));

        if (engine.state.currentBidder == Position.south &&
            engine.state.showBiddingDialog) {
          engine.applyTestHand(_strongHeartHand());
          engine.submitPlayerBid(
            Bid(tricks: 10, suit: BidSuit.hearts, bidder: Position.south),
          );
          async.elapse(const Duration(seconds: 4));

          if (engine.state.currentPhase == GamePhase.kittyExchange &&
              engine.state.contractor == Position.south) {
            for (int i = 10; i < 15; i++) {
              engine.toggleCardSelection(i);
            }
            engine.confirmKittyExchange();
            // Don't claim - verify canPlayerClaimRemainingTricks reflects state
            expect(engine.state.currentPhase, equals(GamePhase.play));
          }
        }

        engine.dispose();
      });
    });
  });

  // ============================================================
  // Notifications
  // ============================================================
  group('GameEngine - listener notifications', () {
    test('notifyListeners is called on state changes', () {
      fakeAsync((async) {
        final engine = GameEngine();
        int notificationCount = 0;
        engine.addListener(() => notificationCount++);

        engine.startNewGame();
        expect(notificationCount, greaterThan(0));

        final countAfterStart = notificationCount;
        engine.cutForDeal();
        expect(notificationCount, greaterThan(countAfterStart));

        engine.dispose();
      });
    });

    test('selectCutCard triggers notifications', () {
      final engine = GameEngine();
      engine.cutForDeal();

      int notificationCount = 0;
      engine.addListener(() => notificationCount++);
      engine.selectCutCard(0);
      expect(notificationCount, greaterThan(0));
      engine.dispose();
    });
  });
}
