import 'package:flutter_test/flutter_test.dart';

import 'package:fivehundred/src/game/logic/bidding_engine.dart';
import 'package:fivehundred/src/game/models/game_models.dart';

void main() {
  group('BiddingEngine', () {
    test('bidding order starts to the dealer left and wraps clockwise', () {
      final engine = BiddingEngine(dealer: Position.south);
      expect(engine.getBiddingOrder(), [
        Position.west,
        Position.north,
        Position.east,
        Position.south,
      ]);
    });

    test('canInkle only allows first two bidders on first turn', () {
      final engine = BiddingEngine(dealer: Position.west);
      final bids = <BidEntry>[];

      expect(engine.canInkle(Position.north, bids), isTrue);
      expect(engine.canInkle(Position.east, bids), isTrue);

      bids.add(
        BidEntry(
          bidder: Position.north,
          action: BidAction.bid,
          bid: Bid(tricks: 7, suit: BidSuit.spades, bidder: Position.north),
        ),
      );

      expect(engine.canInkle(Position.north, bids), isFalse);
      expect(engine.canInkle(Position.south, bids), isFalse);
    });

    test('validateBid enforces order and beating high bid rules', () {
      final engine = BiddingEngine(dealer: Position.north);
      final current = <BidEntry>[
        BidEntry(
          bidder: Position.east,
          action: BidAction.bid,
          bid: Bid(tricks: 7, suit: BidSuit.clubs, bidder: Position.east),
        ),
      ];

      final lowBid =
          Bid(tricks: 7, suit: BidSuit.spades, bidder: Position.south);
      expect(
        engine
            .validateBid(
              bidder: Position.south,
              proposedBid: lowBid,
              currentBids: current,
              isInkle: false,
            )
            .isValid,
        isFalse,
      );

      final higher =
          Bid(tricks: 8, suit: BidSuit.spades, bidder: Position.south);
      expect(
        engine
            .validateBid(
              bidder: Position.south,
              proposedBid: higher,
              currentBids: current,
              isInkle: false,
            )
            .isValid,
        isTrue,
      );
    });

    test('determineWinner identifies winning bid or redeal states', () {
      final engine = BiddingEngine(dealer: Position.south);
      final bids = engine.getBiddingOrder().map((position) {
        return BidEntry(
          bidder: position,
          action: BidAction.bid,
          bid: Bid(tricks: 7, suit: BidSuit.hearts, bidder: position),
        );
      }).toList();

      final result = engine.determineWinner(bids);
      expect(result.status, AuctionStatus.won);
      expect(result.winner, Position.west);

      final inkles = engine.getBiddingOrder().map((position) {
        return BidEntry(
          bidder: position,
          action: BidAction.inkle,
          bid: Bid(tricks: 6, suit: BidSuit.spades, bidder: position),
        );
      }).toList();

      final redeal = engine.determineWinner(inkles);
      expect(redeal.status, AuctionStatus.redeal);
    });

    test('validateBid rejects bid when player has already bid', () {
      final engine = BiddingEngine(dealer: Position.north);
      // East has already bid
      final current = [
        BidEntry(
          bidder: Position.east,
          action: BidAction.bid,
          bid: Bid(tricks: 7, suit: BidSuit.hearts, bidder: Position.east),
        ),
      ];

      final result = engine.validateBid(
        bidder: Position.east, // Already in currentBids
        proposedBid:
            Bid(tricks: 8, suit: BidSuit.spades, bidder: Position.east),
        currentBids: current,
        isInkle: false,
      );

      expect(result.isValid, isFalse);
      expect(result.errorMessage, contains('already bid'));
    });

    test('validateBid rejects inkle when canInkle returns false', () {
      final engine = BiddingEngine(dealer: Position.north);
      // After one bid, only the dealer can inkle (and only on first round)
      // Third bidder cannot inkle
      final current = [
        BidEntry(
          bidder: Position.east,
          action: BidAction.pass,
          bid: null,
        ),
        BidEntry(
          bidder: Position.south,
          action: BidAction.bid,
          bid: Bid(tricks: 7, suit: BidSuit.hearts, bidder: Position.south),
        ),
      ];

      final result = engine.validateBid(
        bidder: Position.west,
        proposedBid:
            Bid(tricks: 6, suit: BidSuit.spades, bidder: Position.west),
        currentBids: current,
        isInkle: true,
      );

      expect(result.isValid, isFalse);
    });

    test('validateBid rejects inkle with tricks not equal to 6', () {
      final engine = BiddingEngine(dealer: Position.north);
      // No bids yet, east can inkle but must bid tricks=6
      final result = engine.validateBid(
        bidder: Position.east,
        proposedBid:
            Bid(tricks: 7, suit: BidSuit.hearts, bidder: Position.east),
        currentBids: [],
        isInkle: true,
      );

      expect(result.isValid, isFalse);
      expect(result.errorMessage, contains('6'));
    });

    test('validateBid accepts valid inkle with tricks=6 and eligible bidder',
        () {
      // Dealer is north, so first bidder is east who can inkle
      final engine = BiddingEngine(dealer: Position.north);
      final result = engine.validateBid(
        bidder: Position.east,
        proposedBid:
            Bid(tricks: 6, suit: BidSuit.spades, bidder: Position.east),
        currentBids: [],
        isInkle: true,
      );

      expect(result.isValid, isTrue);
    });

    test('determineWinner returns redeal when all 4 players pass', () {
      final engine = BiddingEngine(dealer: Position.north);
      final allPass = [
        BidEntry(bidder: Position.east, action: BidAction.pass, bid: null),
        BidEntry(bidder: Position.south, action: BidAction.pass, bid: null),
        BidEntry(bidder: Position.west, action: BidAction.pass, bid: null),
        BidEntry(bidder: Position.north, action: BidAction.pass, bid: null),
      ];

      final result = engine.determineWinner(allPass);
      expect(result.status, AuctionStatus.redeal);
    });

    test('determineWinner returns redeal when highest bid is only level 6', () {
      final engine = BiddingEngine(dealer: Position.north);
      // All four players bid level 6 (not inkle) — should trigger redeal
      final bids = [
        BidEntry(
          bidder: Position.east,
          action: BidAction.bid,
          bid: Bid(tricks: 6, suit: BidSuit.noTrump, bidder: Position.east),
        ),
        BidEntry(bidder: Position.south, action: BidAction.pass, bid: null),
        BidEntry(bidder: Position.west, action: BidAction.pass, bid: null),
        BidEntry(bidder: Position.north, action: BidAction.pass, bid: null),
      ];

      final result = engine.determineWinner(bids);
      expect(result.status, AuctionStatus.redeal);
    });

    test('determineWinner returns incomplete when fewer than 4 bids', () {
      final engine = BiddingEngine(dealer: Position.north);
      final partial = [
        BidEntry(
          bidder: Position.east,
          action: BidAction.bid,
          bid: Bid(tricks: 7, suit: BidSuit.hearts, bidder: Position.east),
        ),
      ];

      final result = engine.determineWinner(partial);
      expect(result.status, AuctionStatus.incomplete);
    });
  });
}
