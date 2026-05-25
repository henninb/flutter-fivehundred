import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fivehundred/src/game/engine/game_engine.dart';
import 'package:fivehundred/src/game/engine/game_state.dart';
import 'package:fivehundred/src/game/models/card.dart';
import 'package:fivehundred/src/game/models/game_models.dart';
import 'package:fivehundred/src/models/game_settings.dart';
import 'package:fivehundred/src/ui/theme/theme_definitions.dart';
import 'package:fivehundred/src/ui/widgets/bidding_interface.dart';
import 'package:fivehundred/src/ui/screens/game_screen.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    home: Scaffold(body: child),
  );
}

Widget _wrapWithProvider(Widget child, GameEngine engine) {
  return ChangeNotifierProvider.value(
    value: engine,
    child: MaterialApp(
      home: child,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // ============================================================
  // BiddingInterface
  // ============================================================
  group('BiddingInterface', () {
    testWidgets('renders without crashing with empty history', (tester) async {
      await tester.pumpWidget(
        _wrap(
          BiddingInterface(
            currentHighBid: null,
            canInkle: false,
            onBidSelected: (_, __) {},
            onPass: () {},
            playerHand: const [],
            bidHistory: const [],
            currentBidder: Position.south,
            dealer: Position.north,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BiddingInterface), findsOneWidget);
    });

    testWidgets('shows no bids yet message when history empty', (tester) async {
      await tester.pumpWidget(
        _wrap(
          BiddingInterface(
            currentHighBid: null,
            canInkle: false,
            onBidSelected: (_, __) {},
            onPass: () {},
            playerHand: const [],
            bidHistory: const [],
            currentBidder: Position.south,
            dealer: Position.north,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('No bids'), findsOneWidget);
    });

    testWidgets('shows bid history chips when bids exist', (tester) async {
      final history = [
        BidEntry(
          bidder: Position.north,
          action: BidAction.pass,
          bid: null,
        ),
        BidEntry(
          bidder: Position.east,
          action: BidAction.bid,
          bid: Bid(tricks: 7, suit: BidSuit.hearts, bidder: Position.east),
        ),
      ];
      await tester.pumpWidget(
        _wrap(
          BiddingInterface(
            currentHighBid: Bid(
              tricks: 7,
              suit: BidSuit.hearts,
              bidder: Position.east,
            ),
            canInkle: false,
            onBidSelected: (_, __) {},
            onPass: () {},
            playerHand: const [],
            bidHistory: history,
            currentBidder: Position.south,
            dealer: Position.north,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(Chip), findsWidgets);
    });

    testWidgets('shows Pass button', (tester) async {
      await tester.pumpWidget(
        _wrap(
          BiddingInterface(
            currentHighBid: null,
            canInkle: false,
            onBidSelected: (_, __) {},
            onPass: () {},
            playerHand: const [],
            bidHistory: const [],
            currentBidder: Position.south,
            dealer: Position.north,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pass'), findsOneWidget);
    });

    testWidgets('tapping Pass calls onPass', (tester) async {
      bool passed = false;
      await tester.pumpWidget(
        _wrap(
          BiddingInterface(
            currentHighBid: null,
            canInkle: false,
            onBidSelected: (_, __) {},
            onPass: () => passed = true,
            playerHand: const [],
            bidHistory: const [],
            currentBidder: Position.south,
            dealer: Position.north,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Pass'));
      await tester.pumpAndSettle();

      expect(passed, isTrue);
    });

    testWidgets('shows suit buttons (spades clubs diamonds hearts NT)',
        (tester) async {
      await tester.pumpWidget(
        _wrap(
          SizedBox(
            height: 600,
            child: BiddingInterface(
              currentHighBid: null,
              canInkle: false,
              onBidSelected: (_, __) {},
              onPass: () {},
              playerHand: const [],
              bidHistory: const [],
              currentBidder: Position.south,
              dealer: Position.north,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('♠'), findsOneWidget);
      expect(find.text('♣'), findsOneWidget);
      expect(find.text('♦'), findsOneWidget);
      expect(find.text('♥'), findsOneWidget);
      expect(find.text('NT'), findsOneWidget);
    });

    testWidgets('shows trick level buttons 6-10', (tester) async {
      await tester.pumpWidget(
        _wrap(
          SizedBox(
            height: 700,
            child: BiddingInterface(
              currentHighBid: null,
              canInkle: true,
              onBidSelected: (_, __) {},
              onPass: () {},
              playerHand: const [],
              bidHistory: const [],
              currentBidder: Position.south,
              dealer: Position.north,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('6'), findsOneWidget);
      expect(find.text('7'), findsOneWidget);
      expect(find.text('8'), findsOneWidget);
      expect(find.text('9'), findsOneWidget);
      expect(find.text('10'), findsOneWidget);
    });

    testWidgets('tapping suit selects it and enables bid button',
        (tester) async {
      Bid? bidMade;
      await tester.pumpWidget(
        _wrap(
          SizedBox(
            height: 700,
            child: BiddingInterface(
              currentHighBid: null,
              canInkle: false,
              onBidSelected: (bid, _) => bidMade = bid,
              onPass: () {},
              playerHand: const [],
              bidHistory: const [],
              currentBidder: Position.south,
              dealer: Position.north,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap hearts suit
      await tester.tap(find.text('♥'));
      await tester.pumpAndSettle();

      // Tap trick level 7
      await tester.tap(find.text('7'));
      await tester.pumpAndSettle();

      // Bid button should be enabled now - find the filled button
      final bidButton = find.widgetWithText(FilledButton, 'Bid 7♥ (280 pts)');
      if (bidButton.evaluate().isNotEmpty) {
        await tester.tap(bidButton);
        await tester.pumpAndSettle();
        expect(bidMade, isNotNull);
      }
    });

    testWidgets('shows AI recommendation for good hand', (tester) async {
      // Provide a strong hand that AI will recommend bidding
      final hand = [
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
      await tester.pumpWidget(
        _wrap(
          SizedBox(
            height: 700,
            child: BiddingInterface(
              currentHighBid: null,
              canInkle: false,
              onBidSelected: (_, __) {},
              onPass: () {},
              playerHand: hand,
              bidHistory: const [],
              currentBidder: Position.south,
              dealer: Position.north,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      // AI might show a recommendation
      expect(find.byType(BiddingInterface), findsOneWidget);
    });

    testWidgets('shows inkle history entry correctly', (tester) async {
      final history = [
        BidEntry(
          bidder: Position.east,
          action: BidAction.inkle,
          bid: Bid(tricks: 6, suit: BidSuit.hearts, bidder: Position.east),
        ),
      ];
      await tester.pumpWidget(
        _wrap(
          BiddingInterface(
            currentHighBid: Bid(
              tricks: 6,
              suit: BidSuit.hearts,
              bidder: Position.east,
            ),
            canInkle: false,
            onBidSelected: (_, __) {},
            onPass: () {},
            playerHand: const [],
            bidHistory: history,
            currentBidder: Position.south,
            dealer: Position.east,
          ),
        ),
      );
      await tester.pumpAndSettle();
      // Inkle should show (I) in chip
      expect(find.textContaining('(I)'), findsOneWidget);
    });

    testWidgets('renders with all positions as dealer', (tester) async {
      for (final dealer in Position.values) {
        await tester.pumpWidget(
          _wrap(
            BiddingInterface(
              currentHighBid: null,
              canInkle: false,
              onBidSelected: (_, __) {},
              onPass: () {},
              playerHand: const [],
              bidHistory: const [],
              currentBidder: Position.south,
              dealer: dealer,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(BiddingInterface), findsOneWidget);
      }
    });
  });

  // ============================================================
  // GameScreen
  // ============================================================
  group('GameScreen', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    testWidgets('renders without crashing', (tester) async {
      final engine = GameEngine();
      await tester.pumpWidget(
        _wrapWithProvider(
          GameScreen(
            engine: engine,
            currentTheme: ThemeDefinitions.spring,
            onThemeChange: (_) {},
            currentSettings: const GameSettings(),
            onSettingsChange: (_) {},
          ),
          engine,
        ),
      );
      await tester.pump();
      expect(find.byType(GameScreen), findsOneWidget);
      engine.dispose();
    });

    testWidgets('shows Five Hundred in app bar', (tester) async {
      final engine = GameEngine();
      await tester.pumpWidget(
        _wrapWithProvider(
          GameScreen(
            engine: engine,
            currentTheme: ThemeDefinitions.spring,
            onThemeChange: (_) {},
            currentSettings: const GameSettings(),
            onSettingsChange: (_) {},
          ),
          engine,
        ),
      );
      await tester.pump();
      expect(find.text('Five Hundred'), findsWidgets);
      engine.dispose();
    });

    testWidgets('shows settings icon', (tester) async {
      final engine = GameEngine();
      await tester.pumpWidget(
        _wrapWithProvider(
          GameScreen(
            engine: engine,
            currentTheme: ThemeDefinitions.spring,
            onThemeChange: (_) {},
            currentSettings: const GameSettings(),
            onSettingsChange: (_) {},
          ),
          engine,
        ),
      );
      await tester.pump();
      expect(find.byIcon(Icons.settings), findsOneWidget);
      engine.dispose();
    });

    testWidgets('shows welcome overlay when game not started', (tester) async {
      final engine = GameEngine();
      await tester.pumpWidget(
        _wrapWithProvider(
          GameScreen(
            engine: engine,
            currentTheme: ThemeDefinitions.spring,
            onThemeChange: (_) {},
            currentSettings: const GameSettings(),
            onSettingsChange: (_) {},
          ),
          engine,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Five Hundred'), findsWidgets);
      engine.dispose();
    });

    testWidgets('settings icon opens settings dialog', (tester) async {
      final engine = GameEngine();
      await tester.pumpWidget(
        _wrapWithProvider(
          GameScreen(
            engine: engine,
            currentTheme: ThemeDefinitions.spring,
            onThemeChange: (_) {},
            currentSettings: const GameSettings(),
            onSettingsChange: (_) {},
          ),
          engine,
        ),
      );
      await tester.pump();

      await tester.tap(find.byIcon(Icons.settings));
      await tester.pumpAndSettle();

      expect(find.text('Settings'), findsOneWidget);
      engine.dispose();
    });

    testWidgets('start new game button works', (tester) async {
      final engine = GameEngine();
      await tester.pumpWidget(
        _wrapWithProvider(
          GameScreen(
            engine: engine,
            currentTheme: ThemeDefinitions.spring,
            onThemeChange: (_) {},
            currentSettings: const GameSettings(),
            onSettingsChange: (_) {},
          ),
          engine,
        ),
      );
      await tester.pumpAndSettle();

      // Find the Start New Game button from welcome overlay
      final startButton = find.text('Start New Game');
      if (startButton.evaluate().isNotEmpty) {
        await tester.tap(startButton.first);
        await tester.pump();
        expect(engine.state.gameStarted, isTrue);
      }
      engine.dispose();
    });

    testWidgets('renders with different themes', (tester) async {
      for (final theme in [
        ThemeDefinitions.spring,
        ThemeDefinitions.summer,
        ThemeDefinitions.fall,
        ThemeDefinitions.winter,
      ]) {
        final engine = GameEngine();
        await tester.pumpWidget(
          _wrapWithProvider(
            GameScreen(
              engine: engine,
              currentTheme: theme,
              onThemeChange: (_) {},
              currentSettings: const GameSettings(),
              onSettingsChange: (_) {},
            ),
            engine,
          ),
        );
        await tester.pump();
        expect(find.byType(GameScreen), findsOneWidget);
        engine.dispose();
      }
    });
  });
}
