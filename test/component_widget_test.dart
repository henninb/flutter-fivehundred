import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fivehundred/src/game/engine/game_state.dart';
import 'package:fivehundred/src/game/models/card.dart';
import 'package:fivehundred/src/game/models/game_models.dart';
import 'package:fivehundred/src/models/game_settings.dart';
import 'package:fivehundred/src/models/theme_models.dart';
import 'package:fivehundred/src/ui/widgets/action_bar.dart';
import 'package:fivehundred/src/ui/widgets/card_back_widget.dart';
import 'package:fivehundred/src/ui/widgets/overlays/test_hands_dialog.dart';
import 'package:fivehundred/src/ui/widgets/setup_screen.dart';
import 'package:fivehundred/src/ui/widgets/suit_nomination_dialog.dart';
import 'package:fivehundred/src/ui/screens/settings_screen.dart';
import 'package:fivehundred/src/ui/widgets/trick_area.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    home: Scaffold(body: child),
  );
}

ActionBar _makeActionBar({
  required GameState state,
  bool canClaimTricks = false,
  VoidCallback? onClaimTricks,
}) {
  return ActionBar(
    state: state,
    onStartGame: () {},
    onCutForDeal: () {},
    onDealCards: () {},
    onConfirmKitty: () {},
    onNextHand: () {},
    canClaimTricks: canClaimTricks,
    onClaimTricks: onClaimTricks,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // ============================================================
  // CardBackWidget
  // ============================================================
  group('CardBackWidget', () {
    testWidgets('renders without crashing', (tester) async {
      await tester.pumpWidget(
        _wrap(const CardBackWidget(width: 60)),
      );
      await tester.pumpAndSettle();
      expect(find.byType(CardBackWidget), findsOneWidget);
    });

    testWidgets('uses provided height when given', (tester) async {
      await tester.pumpWidget(
        _wrap(const CardBackWidget(width: 60, height: 90)),
      );
      await tester.pumpAndSettle();
      expect(find.byType(CardBackWidget), findsOneWidget);
    });

    testWidgets('shows style icon', (tester) async {
      await tester.pumpWidget(
        _wrap(const CardBackWidget(width: 60)),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.style), findsOneWidget);
    });

    testWidgets('renders with large width and height', (tester) async {
      await tester.pumpWidget(
        _wrap(const CardBackWidget(width: 120, height: 168)),
      );
      await tester.pumpAndSettle();
      expect(find.byType(CardBackWidget), findsOneWidget);
    });

    testWidgets('renders multiple instances', (tester) async {
      await tester.pumpWidget(
        _wrap(
          Row(
            children: const [
              CardBackWidget(width: 40),
              CardBackWidget(width: 40),
              CardBackWidget(width: 40),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(CardBackWidget), findsNWidgets(3));
    });
  });

  // ============================================================
  // SuitNominationDialog
  // ============================================================
  group('SuitNominationDialog', () {
    testWidgets('renders dialog with suit buttons', (tester) async {
      await tester.pumpWidget(
        _wrap(SuitNominationDialog(onSuitSelected: (_) {})),
      );
      await tester.pumpAndSettle();
      expect(find.text('Nominate a Suit'), findsOneWidget);
      expect(find.text('♠ Spades'), findsOneWidget);
      expect(find.text('♣ Clubs'), findsOneWidget);
      expect(find.text('♦ Diamonds'), findsOneWidget);
      expect(find.text('♥ Hearts'), findsOneWidget);
    });

    testWidgets('tapping spades calls callback with spades', (tester) async {
      Suit? selected;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SuitNominationDialog(onSuitSelected: (s) => selected = s),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('♠ Spades'));
      await tester.pumpAndSettle();

      expect(selected, equals(Suit.spades));
    });

    testWidgets('tapping clubs calls callback with clubs', (tester) async {
      Suit? selected;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SuitNominationDialog(onSuitSelected: (s) => selected = s),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('♣ Clubs'));
      await tester.pumpAndSettle();

      expect(selected, equals(Suit.clubs));
    });

    testWidgets('tapping hearts calls callback with hearts', (tester) async {
      Suit? selected;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SuitNominationDialog(onSuitSelected: (s) => selected = s),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('♥ Hearts'));
      await tester.pumpAndSettle();

      expect(selected, equals(Suit.hearts));
    });

    testWidgets('tapping diamonds calls callback with diamonds',
        (tester) async {
      Suit? selected;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SuitNominationDialog(onSuitSelected: (s) => selected = s),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('♦ Diamonds'));
      await tester.pumpAndSettle();

      expect(selected, equals(Suit.diamonds));
    });
  });

  // ============================================================
  // SettingsScreen
  // ============================================================
  group('SettingsScreen', () {
    testWidgets('renders settings title', (tester) async {
      await tester.pumpWidget(
        _wrap(
          SettingsScreen(
            currentSettings: const GameSettings(),
            onSettingsChange: (_) {},
            onBackPressed: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Settings'), findsOneWidget);
    });

    testWidgets('renders Theme section header', (tester) async {
      await tester.pumpWidget(
        _wrap(
          SettingsScreen(
            currentSettings: const GameSettings(),
            onSettingsChange: (_) {},
            onBackPressed: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Theme'), findsOneWidget);
    });

    testWidgets('shows back button', (tester) async {
      await tester.pumpWidget(
        _wrap(
          SettingsScreen(
            currentSettings: const GameSettings(),
            onSettingsChange: (_) {},
            onBackPressed: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    });

    testWidgets('back button calls onBackPressed', (tester) async {
      bool backPressed = false;
      await tester.pumpWidget(
        _wrap(
          SettingsScreen(
            currentSettings: const GameSettings(),
            onSettingsChange: (_) {},
            onBackPressed: () => backPressed = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      expect(backPressed, isTrue);
    });

    testWidgets('renders with pre-selected theme', (tester) async {
      await tester.pumpWidget(
        _wrap(
          SettingsScreen(
            currentSettings:
                const GameSettings(selectedTheme: ThemeType.spring),
            onSettingsChange: (_) {},
            onBackPressed: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
    });

    testWidgets('shows auto date-based option in dropdown', (tester) async {
      await tester.pumpWidget(
        _wrap(
          SettingsScreen(
            currentSettings: const GameSettings(),
            onSettingsChange: (_) {},
            onBackPressed: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Auto'), findsOneWidget);
    });

    testWidgets('shows dropdown arrow icon', (tester) async {
      await tester.pumpWidget(
        _wrap(
          SettingsScreen(
            currentSettings: const GameSettings(),
            onSettingsChange: (_) {},
            onBackPressed: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.arrow_drop_down), findsOneWidget);
    });
  });

  // ============================================================
  // ActionBar
  // ============================================================
  group('ActionBar', () {
    testWidgets('shows Start New Game when game not started', (tester) async {
      const state = GameState();
      await tester.pumpWidget(_wrap(_makeActionBar(state: state)));
      await tester.pumpAndSettle();
      expect(find.text('Start New Game'), findsOneWidget);
    });

    testWidgets('shows Cut for Deal in setup phase', (tester) async {
      const state = GameState(
        gameStarted: true,
        currentPhase: GamePhase.setup,
        gameStatus: 'Cut for Deal',
      );
      await tester.pumpWidget(_wrap(_makeActionBar(state: state)));
      await tester.pumpAndSettle();
      expect(find.text('Cut for Deal'), findsOneWidget);
    });

    testWidgets('shows Deal in setup phase without Cut for Deal status',
        (tester) async {
      const state = GameState(
        gameStarted: true,
        currentPhase: GamePhase.setup,
        gameStatus: 'Ready to deal',
      );
      await tester.pumpWidget(_wrap(_makeActionBar(state: state)));
      await tester.pumpAndSettle();
      expect(find.text('Deal'), findsOneWidget);
    });

    testWidgets('shows Deal in cutForDeal after player selected',
        (tester) async {
      const state = GameState(
        gameStarted: true,
        currentPhase: GamePhase.cutForDeal,
        playerHasSelectedCutCard: true,
      );
      await tester.pumpWidget(_wrap(_makeActionBar(state: state)));
      await tester.pumpAndSettle();
      expect(find.text('Deal'), findsOneWidget);
    });

    testWidgets('shows nothing in cutForDeal before player selects',
        (tester) async {
      const state = GameState(
        gameStarted: true,
        currentPhase: GamePhase.cutForDeal,
        playerHasSelectedCutCard: false,
      );
      await tester.pumpWidget(_wrap(_makeActionBar(state: state)));
      await tester.pumpAndSettle();
      expect(find.byType(FilledButton), findsNothing);
    });

    testWidgets('shows kitty discard button when contractor is south',
        (tester) async {
      const state = GameState(
        gameStarted: true,
        currentPhase: GamePhase.kittyExchange,
        contractor: Position.south,
      );
      await tester.pumpWidget(_wrap(_makeActionBar(state: state)));
      await tester.pumpAndSettle();
      expect(find.textContaining('Select'), findsOneWidget);
    });

    testWidgets('shows Discard button when 5 cards selected', (tester) async {
      const state = GameState(
        gameStarted: true,
        currentPhase: GamePhase.kittyExchange,
        contractor: Position.south,
        selectedCardIndices: {0, 1, 2, 3, 4},
      );
      await tester.pumpWidget(_wrap(_makeActionBar(state: state)));
      await tester.pumpAndSettle();
      expect(find.textContaining('Discard'), findsOneWidget);
    });

    testWidgets('shows Claim button during play when canClaimTricks=true',
        (tester) async {
      const state = GameState(
        gameStarted: true,
        currentPhase: GamePhase.play,
      );
      await tester.pumpWidget(
        _wrap(
          _makeActionBar(
            state: state,
            canClaimTricks: true,
            onClaimTricks: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Claim'), findsOneWidget);
    });

    testWidgets('shows Next Hand in scoring phase', (tester) async {
      const state = GameState(
        gameStarted: true,
        currentPhase: GamePhase.scoring,
      );
      await tester.pumpWidget(_wrap(_makeActionBar(state: state)));
      await tester.pumpAndSettle();
      expect(find.text('Next Hand'), findsOneWidget);
    });

    testWidgets('shows New Game in gameOver phase', (tester) async {
      const state = GameState(
        gameStarted: true,
        currentPhase: GamePhase.gameOver,
      );
      await tester.pumpWidget(_wrap(_makeActionBar(state: state)));
      await tester.pumpAndSettle();
      expect(find.text('New Game'), findsOneWidget);
    });

    testWidgets('shows nothing in bidding phase', (tester) async {
      const state = GameState(
        gameStarted: true,
        currentPhase: GamePhase.bidding,
      );
      await tester.pumpWidget(_wrap(_makeActionBar(state: state)));
      await tester.pumpAndSettle();
      expect(find.byType(FilledButton), findsNothing);
    });

    testWidgets('shows nothing in play phase without claim ability',
        (tester) async {
      const state = GameState(
        gameStarted: true,
        currentPhase: GamePhase.play,
      );
      await tester.pumpWidget(_wrap(_makeActionBar(state: state)));
      await tester.pumpAndSettle();
      expect(find.byType(FilledButton), findsNothing);
    });

    testWidgets('kitty exchange shows nothing when contractor is not south',
        (tester) async {
      const state = GameState(
        gameStarted: true,
        currentPhase: GamePhase.kittyExchange,
        contractor: Position.north,
      );
      await tester.pumpWidget(_wrap(_makeActionBar(state: state)));
      await tester.pumpAndSettle();
      expect(find.byType(FilledButton), findsNothing);
    });
  });

  // ============================================================
  // SetupScreen
  // ============================================================
  group('SetupScreen', () {
    testWidgets('renders ReadyToStart when not in cutForDeal', (tester) async {
      const state = GameState(
        currentPhase: GamePhase.setup,
        gameStatus: 'Cut for Deal to begin',
      );
      await tester.pumpWidget(_wrap(SetupScreen(state: state)));
      await tester.pumpAndSettle();
      expect(find.text('Ready to Play!'), findsOneWidget);
    });

    testWidgets('shows tap Cut for Deal message when status contains it',
        (tester) async {
      const state = GameState(
        currentPhase: GamePhase.setup,
        gameStatus: 'Cut for Deal',
      );
      await tester.pumpWidget(_wrap(SetupScreen(state: state)));
      await tester.pumpAndSettle();
      expect(find.textContaining('Cut for Deal'), findsWidgets);
    });

    testWidgets('shows Deal message when status does not contain Cut for Deal',
        (tester) async {
      const state = GameState(
        currentPhase: GamePhase.setup,
        gameStatus: 'Ready',
      );
      await tester.pumpWidget(_wrap(SetupScreen(state: state)));
      await tester.pumpAndSettle();
      expect(find.textContaining('Deal'), findsOneWidget);
    });

    testWidgets('shows spread deck in cutForDeal phase', (tester) async {
      final cutDeck = List.generate(
        10,
        (i) => PlayingCard(
          rank: Rank.values[i % Rank.values.length],
          suit: Suit.hearts,
        ),
      );
      final state = GameState(
        currentPhase: GamePhase.cutForDeal,
        cutDeck: cutDeck,
        playerHasSelectedCutCard: false,
      );
      await tester.pumpWidget(
        _wrap(SetupScreen(state: state, onSelectCutCard: (_) {})),
      );
      await tester.pumpAndSettle();
      expect(find.byType(CardBackWidget), findsWidgets);
    });

    testWidgets('shows ReadyToStart after player selected cut card',
        (tester) async {
      final cutDeck = List.generate(
        5,
        (i) => PlayingCard(
          rank: Rank.values[i % Rank.values.length],
          suit: Suit.spades,
        ),
      );
      final state = GameState(
        currentPhase: GamePhase.cutForDeal,
        cutDeck: cutDeck,
        playerHasSelectedCutCard: true,
      );
      await tester.pumpWidget(_wrap(SetupScreen(state: state)));
      await tester.pumpAndSettle();
      expect(find.text('Ready to Play!'), findsOneWidget);
    });

    testWidgets('tapping card in spread deck calls callback', (tester) async {
      int? tappedIndex;
      final cutDeck = List.generate(
        5,
        (i) => PlayingCard(
          rank: Rank.values[i % Rank.values.length],
          suit: Suit.clubs,
        ),
      );
      final state = GameState(
        currentPhase: GamePhase.cutForDeal,
        cutDeck: cutDeck,
        playerHasSelectedCutCard: false,
      );
      await tester.pumpWidget(
        _wrap(
          SetupScreen(
            state: state,
            onSelectCutCard: (i) => tappedIndex = i,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(CardBackWidget).first);
      await tester.pumpAndSettle();

      expect(tappedIndex, isNotNull);
    });
  });

  // ============================================================
  // TestHandsDialog
  // ============================================================
  group('TestHandsDialog', () {
    testWidgets('renders without crashing', (tester) async {
      await tester.pumpWidget(
        _wrap(TestHandsDialog(onTestHandSelected: (_) {})),
      );
      await tester.pumpAndSettle();
      expect(find.byType(TestHandsDialog), findsOneWidget);
    });

    testWidgets('shows Test Hands title', (tester) async {
      await tester.pumpWidget(
        _wrap(TestHandsDialog(onTestHandSelected: (_) {})),
      );
      await tester.pumpAndSettle();
      expect(find.text('Test Hands'), findsOneWidget);
    });

    testWidgets('shows Canned Scenarios tab', (tester) async {
      await tester.pumpWidget(
        _wrap(TestHandsDialog(onTestHandSelected: (_) {})),
      );
      await tester.pumpAndSettle();
      expect(find.text('Canned Scenarios'), findsOneWidget);
    });

    testWidgets('shows Random + Constraints tab', (tester) async {
      await tester.pumpWidget(
        _wrap(TestHandsDialog(onTestHandSelected: (_) {})),
      );
      await tester.pumpAndSettle();
      expect(find.text('Random + Constraints'), findsOneWidget);
    });

    testWidgets('shows close icon button', (tester) async {
      await tester.pumpWidget(
        _wrap(TestHandsDialog(onTestHandSelected: (_) {})),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.close), findsOneWidget);
    });

    testWidgets('shows list of scenarios', (tester) async {
      await tester.pumpWidget(
        _wrap(TestHandsDialog(onTestHandSelected: (_) {})),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ListTile), findsWidgets);
    });

    testWidgets('tapping first canned scenario fires callback', (tester) async {
      List<PlayingCard>? received;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TestHandsDialog(
              onTestHandSelected: (hand) => received = hand,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(ListTile).first);
      await tester.pumpAndSettle();

      expect(received, isNotNull);
      expect(received, isNotEmpty);
    });

    testWidgets('switching to constraints tab shows shuffle icons',
        (tester) async {
      await tester.pumpWidget(
        _wrap(TestHandsDialog(onTestHandSelected: (_) {})),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Random + Constraints'));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.shuffle), findsWidgets);
    });

    testWidgets('tapping constraint fires callback with a hand',
        (tester) async {
      List<PlayingCard>? received;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TestHandsDialog(
              onTestHandSelected: (hand) => received = hand,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Random + Constraints'));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(ListTile).first);
      await tester.pumpAndSettle();

      expect(received, isNotNull);
    });

    testWidgets('description text is shown for debugging', (tester) async {
      await tester.pumpWidget(
        _wrap(TestHandsDialog(onTestHandSelected: (_) {})),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('debugging'), findsOneWidget);
    });

    testWidgets('forward icons shown in canned scenarios', (tester) async {
      await tester.pumpWidget(
        _wrap(TestHandsDialog(onTestHandSelected: (_) {})),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.arrow_forward), findsWidgets);
    });
  });

  // ============================================================
  // TrickArea
  // ============================================================
  group('TrickArea', () {
    testWidgets('shows placeholder icon when trick is null', (tester) async {
      await tester.pumpWidget(
        _wrap(const SizedBox(width: 400, height: 400, child: TrickArea())),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.blur_circular), findsOneWidget);
    });

    testWidgets('shows placeholder icon when trick is empty', (tester) async {
      final trick = Trick(plays: [], leader: Position.north);
      await tester.pumpWidget(
        _wrap(
          SizedBox(width: 400, height: 400, child: TrickArea(trick: trick)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.blur_circular), findsOneWidget);
    });

    testWidgets('renders cards in trick including south position',
        (tester) async {
      final trick = Trick(
        plays: [
          CardPlay(
            card: const PlayingCard(rank: Rank.ace, suit: Suit.clubs),
            player: Position.north,
          ),
          CardPlay(
            card: const PlayingCard(rank: Rank.king, suit: Suit.clubs),
            player: Position.south,
          ),
        ],
        leader: Position.north,
      );
      await tester.pumpWidget(
        _wrap(
          SizedBox(width: 400, height: 400, child: TrickArea(trick: trick)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(TrickArea), findsOneWidget);
      expect(find.text('♣'), findsWidgets);
    });

    testWidgets('renders diamonds suit label for diamonds lead',
        (tester) async {
      final trick = Trick(
        plays: [
          CardPlay(
            card: const PlayingCard(rank: Rank.ace, suit: Suit.diamonds),
            player: Position.north,
          ),
        ],
        leader: Position.north,
      );
      await tester.pumpWidget(
        _wrap(
          SizedBox(width: 400, height: 400, child: TrickArea(trick: trick)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('♦'), findsWidgets);
    });
  });
}
