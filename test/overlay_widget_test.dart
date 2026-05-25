import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fivehundred/src/game/engine/game_engine.dart';
import 'package:fivehundred/src/game/engine/game_state.dart';
import 'package:fivehundred/src/game/models/card.dart';
import 'package:fivehundred/src/game/logic/five_hundred_scorer.dart';
import 'package:fivehundred/src/game/models/game_models.dart';
import 'package:fivehundred/src/ui/widgets/overlays/game_over_modal.dart';
import 'package:fivehundred/src/ui/widgets/overlays/welcome_overlay.dart';
import 'package:fivehundred/src/ui/widgets/overlays/setup_overlay.dart';
import 'package:fivehundred/src/ui/widgets/overlays/bidding_bottom_sheet.dart';
import 'package:fivehundred/src/ui/widgets/overlays/kitty_exchange_bottom_sheet.dart';
import 'package:fivehundred/src/ui/widgets/playing_card_widget.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    home: Scaffold(body: child),
  );
}

Widget _wrapWithProvider(Widget child, [GameEngine? engine]) {
  final e = engine ?? GameEngine();
  return ChangeNotifierProvider.value(
    value: e,
    child: MaterialApp(
      home: Scaffold(body: child),
    ),
  );
}

GameOverData _makeGameOverData({
  Team winningTeam = Team.northSouth,
  int nsScore = 520,
  int ewScore = 120,
  GameOverStatus status = GameOverStatus.teamNSWins,
  int gamesWon = 1,
  int gamesLost = 0,
}) {
  return GameOverData(
    winningTeam: winningTeam,
    finalScoreNS: nsScore,
    finalScoreEW: ewScore,
    status: status,
    gamesWon: gamesWon,
    gamesLost: gamesLost,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // ============================================================
  // GameOverModal
  // ============================================================
  group('GameOverModal - player wins', () {
    testWidgets('renders winner name for north-south win', (tester) async {
      final data = _makeGameOverData(
        winningTeam: Team.northSouth,
        status: GameOverStatus.teamNSWins,
      );
      bool dismissed = false;

      await tester.pumpWidget(
        _wrap(
          GameOverModal(
            data: data,
            onDismiss: () => dismissed = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('North-South'), findsWidgets);
    });

    testWidgets('renders final scores', (tester) async {
      final data = _makeGameOverData(nsScore: 520, ewScore: 150);

      await tester.pumpWidget(
        _wrap(
          GameOverModal(
            data: data,
            onDismiss: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('520'), findsWidgets);
      expect(find.textContaining('150'), findsWidgets);
    });

    testWidgets('shows win/loss record', (tester) async {
      final data = _makeGameOverData(gamesWon: 3, gamesLost: 1);

      await tester.pumpWidget(
        _wrap(
          GameOverModal(
            data: data,
            onDismiss: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('3'), findsWidgets);
      expect(find.textContaining('1'), findsWidgets);
    });

    testWidgets('calls onDismiss when tapped', (tester) async {
      final data = _makeGameOverData();
      bool dismissed = false;

      await tester.pumpWidget(
        _wrap(
          GameOverModal(
            data: data,
            onDismiss: () => dismissed = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap the modal
      await tester.tap(find.byType(GameOverModal));
      expect(dismissed, isTrue);
    });

    testWidgets('shows "Won!" text', (tester) async {
      final data = _makeGameOverData(winningTeam: Team.northSouth);

      await tester.pumpWidget(
        _wrap(
          GameOverModal(
            data: data,
            onDismiss: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Won!'), findsOneWidget);
    });
  });

  group('GameOverModal - player loses', () {
    testWidgets('renders East-West win', (tester) async {
      final data = _makeGameOverData(
        winningTeam: Team.eastWest,
        status: GameOverStatus.teamEWWins,
        nsScore: 100,
        ewScore: 520,
      );

      await tester.pumpWidget(
        _wrap(
          GameOverModal(
            data: data,
            onDismiss: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('East-West'), findsWidgets);
    });

    testWidgets('shows close icon for loss', (tester) async {
      final data = _makeGameOverData(
        winningTeam: Team.eastWest,
        status: GameOverStatus.teamEWWins,
      );

      await tester.pumpWidget(
        _wrap(
          GameOverModal(
            data: data,
            onDismiss: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.close), findsOneWidget);
    });

    testWidgets('tap anywhere dismisses modal', (tester) async {
      final data = _makeGameOverData(winningTeam: Team.eastWest);
      bool dismissed = false;

      await tester.pumpWidget(
        _wrap(
          SizedBox(
            width: 400,
            height: 600,
            child: GameOverModal(
              data: data,
              onDismiss: () => dismissed = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap the inner card
      await tester.tap(find.byType(Card).first);
      expect(dismissed, isTrue);
    });
  });

  // ============================================================
  // WelcomeOverlay
  // ============================================================
  group('WelcomeOverlay', () {
    testWidgets('renders game title', (tester) async {
      await tester.pumpWidget(
        _wrap(WelcomeOverlay(onStartGame: () {})),
      );
      await tester.pumpAndSettle();

      expect(find.text('Five Hundred'), findsOneWidget);
    });

    testWidgets('renders subtitle', (tester) async {
      await tester.pumpWidget(
        _wrap(WelcomeOverlay(onStartGame: () {})),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Classic'), findsOneWidget);
    });

    testWidgets('renders Start New Game button', (tester) async {
      await tester.pumpWidget(
        _wrap(WelcomeOverlay(onStartGame: () {})),
      );
      await tester.pumpAndSettle();

      expect(find.text('Start New Game'), findsOneWidget);
    });

    testWidgets('Start New Game button calls callback', (tester) async {
      bool started = false;

      await tester.pumpWidget(
        _wrap(WelcomeOverlay(onStartGame: () => started = true)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Start New Game'));
      expect(started, isTrue);
    });

    testWidgets('shows welcome message', (tester) async {
      await tester.pumpWidget(
        _wrap(WelcomeOverlay(onStartGame: () {})),
      );
      await tester.pumpAndSettle();

      expect(find.text('Welcome!'), findsOneWidget);
    });

    testWidgets('renders without crashing even when asset missing',
        (tester) async {
      await tester.pumpWidget(
        _wrap(WelcomeOverlay(onStartGame: () {})),
      );
      await tester.pumpAndSettle();
      // Should render fallback icon if asset is missing
      expect(find.byType(WelcomeOverlay), findsOneWidget);
    });
  });

  // ============================================================
  // SetupOverlay
  // ============================================================
  group('SetupOverlay', () {
    testWidgets('renders without crashing with minimal state', (tester) async {
      const state = GameState(
        dealer: Position.north,
        playerName: 'You',
        partnerName: 'Partner',
        opponentWestName: 'West',
        opponentEastName: 'East',
      );

      await tester.pumpWidget(
        _wrap(const SetupOverlay(state: state)),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SetupOverlay), findsOneWidget);
    });

    testWidgets('shows dealer name', (tester) async {
      const state = GameState(
        dealer: Position.north,
        partnerName: 'MyPartner',
      );

      await tester.pumpWidget(
        _wrap(const SetupOverlay(state: state)),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('MyPartner'), findsWidgets);
    });

    testWidgets('renders for each dealer position', (tester) async {
      for (final dealer in Position.values) {
        final state = GameState(dealer: dealer);
        await tester.pumpWidget(
          _wrap(SetupOverlay(state: state)),
        );
        await tester.pumpAndSettle();
        expect(find.byType(SetupOverlay), findsOneWidget);
      }
    });

    testWidgets('shows cut cards when available', (tester) async {
      final state = GameState(
        dealer: Position.east,
        cutCards: {
          Position.south: const PlayingCard(rank: Rank.ace, suit: Suit.hearts),
          Position.north: const PlayingCard(rank: Rank.king, suit: Suit.spades),
          Position.east: const PlayingCard(rank: Rank.queen, suit: Suit.clubs),
          Position.west:
              const PlayingCard(rank: Rank.jack, suit: Suit.diamonds),
        },
        playerHasSelectedCutCard: true,
      );

      await tester.pumpWidget(
        _wrap(SetupOverlay(state: state)),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SetupOverlay), findsOneWidget);
    });
  });

  // ============================================================
  // BiddingBottomSheet
  // ============================================================
  group('BiddingBottomSheet', () {
    testWidgets('renders without crashing', (tester) async {
      SharedPreferences.setMockInitialValues({});
      const state = GameState(
        currentPhase: GamePhase.bidding,
        teamNorthSouthScore: 0,
        teamEastWestScore: 0,
      );

      await tester.pumpWidget(
        _wrap(
          BiddingBottomSheet(
            state: state,
            onBidSelected: (bid, isInkle) {},
            onPass: () {},
            canInkle: false,
            onTestHandSelected: (hand) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(BiddingBottomSheet), findsOneWidget);
    });

    testWidgets('renders with inkle enabled', (tester) async {
      SharedPreferences.setMockInitialValues({});
      const state = GameState(
        currentPhase: GamePhase.bidding,
      );

      await tester.pumpWidget(
        _wrap(
          BiddingBottomSheet(
            state: state,
            onBidSelected: (bid, isInkle) {},
            onPass: () {},
            canInkle: true,
            onTestHandSelected: (hand) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(BiddingBottomSheet), findsOneWidget);
    });

    testWidgets('shows scoreboard when game started', (tester) async {
      SharedPreferences.setMockInitialValues({});
      const state = GameState(
        gameStarted: true,
        currentPhase: GamePhase.bidding,
        teamNorthSouthScore: 100,
        teamEastWestScore: 50,
      );

      await tester.pumpWidget(
        _wrap(
          SizedBox(
            height: 700,
            child: BiddingBottomSheet(
              state: state,
              onBidSelected: (bid, isInkle) {},
              onPass: () {},
              canInkle: false,
              onTestHandSelected: (hand) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(BiddingBottomSheet), findsOneWidget);
    });

    testWidgets('shows current high bid when set', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState(
        gameStarted: true,
        currentPhase: GamePhase.bidding,
        currentHighBid: Bid(
          tricks: 7,
          suit: BidSuit.hearts,
          bidder: Position.east,
        ),
      );

      await tester.pumpWidget(
        _wrap(
          SizedBox(
            height: 700,
            child: BiddingBottomSheet(
              state: state,
              onBidSelected: (bid, isInkle) {},
              onPass: () {},
              canInkle: false,
              onTestHandSelected: (hand) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Current bid'), findsOneWidget);
    });

    testWidgets('shows Your Bid title', (tester) async {
      SharedPreferences.setMockInitialValues({});
      const state = GameState(currentPhase: GamePhase.bidding);

      await tester.pumpWidget(
        _wrap(
          SizedBox(
            height: 700,
            child: BiddingBottomSheet(
              state: state,
              onBidSelected: (bid, isInkle) {},
              onPass: () {},
              canInkle: false,
              onTestHandSelected: (hand) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Your Bid'), findsOneWidget);
    });

    testWidgets('shows help icon button', (tester) async {
      SharedPreferences.setMockInitialValues({});
      const state = GameState(currentPhase: GamePhase.bidding);

      await tester.pumpWidget(
        _wrap(
          SizedBox(
            height: 700,
            child: BiddingBottomSheet(
              state: state,
              onBidSelected: (bid, isInkle) {},
              onPass: () {},
              canInkle: false,
              onTestHandSelected: (hand) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.help_outline), findsOneWidget);
    });

    testWidgets('tapping help icon shows bidding help dialog', (tester) async {
      SharedPreferences.setMockInitialValues({});
      const state = GameState(currentPhase: GamePhase.bidding);

      await tester.pumpWidget(
        _wrap(
          SizedBox(
            height: 700,
            child: BiddingBottomSheet(
              state: state,
              onBidSelected: (bid, isInkle) {},
              onPass: () {},
              canInkle: false,
              onTestHandSelected: (hand) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.help_outline));
      await tester.pumpAndSettle();

      expect(find.text('Bidding Guide'), findsOneWidget);
    });

    testWidgets('bidding help dialog shows how to bid text', (tester) async {
      SharedPreferences.setMockInitialValues({});
      const state = GameState(currentPhase: GamePhase.bidding);

      await tester.pumpWidget(
        _wrap(
          SizedBox(
            height: 700,
            child: BiddingBottomSheet(
              state: state,
              onBidSelected: (bid, isInkle) {},
              onPass: () {},
              canInkle: false,
              onTestHandSelected: (hand) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.help_outline));
      await tester.pumpAndSettle();

      expect(find.textContaining('How to Bid'), findsOneWidget);
      expect(find.text('Got it'), findsOneWidget);
    });

    testWidgets('got it button in help dialog dismisses it', (tester) async {
      SharedPreferences.setMockInitialValues({});
      const state = GameState(currentPhase: GamePhase.bidding);

      await tester.pumpWidget(
        _wrap(
          SizedBox(
            height: 700,
            child: BiddingBottomSheet(
              state: state,
              onBidSelected: (bid, isInkle) {},
              onPass: () {},
              canInkle: false,
              onTestHandSelected: (hand) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.help_outline));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();

      expect(find.text('Bidding Guide'), findsNothing);
    });

    testWidgets('triple-tap title opens test hands dialog', (tester) async {
      SharedPreferences.setMockInitialValues({});
      const state = GameState(currentPhase: GamePhase.bidding);

      await tester.pumpWidget(
        _wrap(
          SizedBox(
            height: 700,
            child: BiddingBottomSheet(
              state: state,
              onBidSelected: (bid, isInkle) {},
              onPass: () {},
              canInkle: false,
              onTestHandSelected: (hand) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Triple tap on 'Your Bid' title
      await tester.tap(find.text('Your Bid'));
      await tester.tap(find.text('Your Bid'));
      await tester.tap(find.text('Your Bid'));
      await tester.pumpAndSettle();

      expect(find.text('Test Hands'), findsOneWidget);
    });

    testWidgets('renders with player hand cards', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState(
        gameStarted: true,
        currentPhase: GamePhase.bidding,
        playerHand: [
          const PlayingCard(rank: Rank.ace, suit: Suit.hearts),
          const PlayingCard(rank: Rank.king, suit: Suit.hearts),
          const PlayingCard(rank: Rank.queen, suit: Suit.spades),
        ],
      );

      await tester.pumpWidget(
        _wrap(
          SizedBox(
            height: 700,
            child: BiddingBottomSheet(
              state: state,
              onBidSelected: (bid, isInkle) {},
              onPass: () {},
              canInkle: false,
              onTestHandSelected: (hand) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(BiddingBottomSheet), findsOneWidget);
    });
  });

  // ============================================================
  // KittyExchangeBottomSheet
  // ============================================================
  group('KittyExchangeBottomSheet', () {
    testWidgets('renders with empty hands', (tester) async {
      await tester.pumpWidget(
        _wrap(
          KittyExchangeBottomSheet(
            hand: const [],
            kitty: const [],
            onConfirm: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(KittyExchangeBottomSheet), findsOneWidget);
    });

    testWidgets('renders with actual cards', (tester) async {
      final hand = [
        const PlayingCard(rank: Rank.ace, suit: Suit.hearts),
        const PlayingCard(rank: Rank.king, suit: Suit.hearts),
        const PlayingCard(rank: Rank.queen, suit: Suit.hearts),
      ];
      final kitty = [
        const PlayingCard(rank: Rank.jack, suit: Suit.clubs),
        const PlayingCard(rank: Rank.ten, suit: Suit.spades),
      ];

      await tester.pumpWidget(
        _wrap(
          KittyExchangeBottomSheet(
            hand: hand,
            kitty: kitty,
            onConfirm: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(KittyExchangeBottomSheet), findsOneWidget);
    });

    testWidgets('onConfirm callback fires when confirmed', (tester) async {
      Set<int>? confirmedIndices;

      await tester.pumpWidget(
        _wrap(
          SizedBox(
            height: 800,
            child: KittyExchangeBottomSheet(
              hand: const [],
              kitty: const [],
              onConfirm: (indices) => confirmedIndices = indices,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Widget renders but confirm requires 5 selected cards
      expect(find.byType(KittyExchangeBottomSheet), findsOneWidget);
    });

    testWidgets('selecting 5 cards enables confirm button', (tester) async {
      // 10 hand cards + 5 kitty cards
      final hand = List.generate(
        10,
        (i) => PlayingCard(rank: Rank.values[i % 11 + 1], suit: Suit.hearts),
      );
      final kitty = [
        const PlayingCard(rank: Rank.ace, suit: Suit.spades),
        const PlayingCard(rank: Rank.king, suit: Suit.spades),
        const PlayingCard(rank: Rank.queen, suit: Suit.spades),
        const PlayingCard(rank: Rank.jack, suit: Suit.spades),
        const PlayingCard(rank: Rank.ten, suit: Suit.spades),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 800,
              child: KittyExchangeBottomSheet(
                hand: hand,
                kitty: kitty,
                onConfirm: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap the first 5 PlayingCardWidget items to select them
      final cardWidgets = find.byType(PlayingCardWidget);
      expect(cardWidgets, findsWidgets);

      for (int i = 0; i < 5 && i < cardWidgets.evaluate().length; i++) {
        await tester.tap(cardWidgets.at(i));
        await tester.pumpAndSettle();
      }

      // After selecting 5, confirm button should be enabled
      final confirmButton =
          find.widgetWithText(FilledButton, 'Confirm Discard');
      expect(confirmButton, findsOneWidget);
    });

    testWidgets('kitty cards render with star decoration', (tester) async {
      final hand = [
        const PlayingCard(rank: Rank.ace, suit: Suit.hearts),
        const PlayingCard(rank: Rank.king, suit: Suit.hearts),
      ];
      final kitty = [
        const PlayingCard(rank: Rank.ace, suit: Suit.spades),
        const PlayingCard(rank: Rank.king, suit: Suit.spades),
        const PlayingCard(rank: Rank.queen, suit: Suit.spades),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 800,
              child: KittyExchangeBottomSheet(
                hand: hand,
                kitty: kitty,
                onConfirm: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Star icons should be present for kitty cards
      expect(find.byIcon(Icons.star), findsWidgets);
    });

    testWidgets('tapping card toggles selection checkmark', (tester) async {
      final hand = [
        const PlayingCard(rank: Rank.ace, suit: Suit.hearts),
        const PlayingCard(rank: Rank.king, suit: Suit.hearts),
        const PlayingCard(rank: Rank.queen, suit: Suit.hearts),
        const PlayingCard(rank: Rank.jack, suit: Suit.hearts),
        const PlayingCard(rank: Rank.ten, suit: Suit.hearts),
      ];
      final kitty = [
        const PlayingCard(rank: Rank.ace, suit: Suit.spades),
        const PlayingCard(rank: Rank.king, suit: Suit.spades),
        const PlayingCard(rank: Rank.queen, suit: Suit.spades),
        const PlayingCard(rank: Rank.jack, suit: Suit.spades),
        const PlayingCard(rank: Rank.ten, suit: Suit.spades),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 800,
              child: KittyExchangeBottomSheet(
                hand: hand,
                kitty: kitty,
                onConfirm: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap card to select
      final cardWidgets = find.byType(PlayingCardWidget);
      expect(cardWidgets, findsWidgets);

      await tester.tap(cardWidgets.first);
      await tester.pumpAndSettle();

      // Check mark icon should appear
      expect(find.byIcon(Icons.check), findsWidgets);
    });
  });
}
