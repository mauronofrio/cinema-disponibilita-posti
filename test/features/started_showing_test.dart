import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:thespace_companion/core/models/cinema.dart';
import 'package:thespace_companion/core/models/film.dart';
import 'package:thespace_companion/features/seat_map/widgets/time_switcher.dart';

Cinema _cinema(CinemaChain chain) => Cinema(
  cinemaId: '1',
  name: 'X',
  slug: 'x',
  address: '',
  lat: 0,
  lng: 0,
  chain: chain,
);

final _start = DateTime(2026, 12, 27, 22);

DateTime _after(int minutes) => _start.add(Duration(minutes: minutes));

void main() {
  test('The Space: seats stay reachable until 15 minutes after the start', () {
    final c = _cinema(CinemaChain.theSpace);
    expect(c.isSeatMapClosed(_start, _after(-1)), isFalse);
    expect(c.isSeatMapClosed(_start, _after(14)), isFalse);
    expect(c.isSeatMapClosed(_start, _after(15)), isTrue);
  });

  test('every other chain closes at the start, as before', () {
    for (final chain in CinemaChain.values) {
      if (chain == CinemaChain.theSpace) continue;
      final c = _cinema(chain);
      expect(c.isSeatMapClosed(_start, _after(-1)), isFalse, reason: '$chain');
      expect(c.isSeatMapClosed(_start, _after(1)), isTrue, reason: '$chain');
    }
  });

  testWidgets('time strip: a The Space showing started 10 minutes ago can '
      'still be picked, one started 20 minutes ago cannot', (tester) async {
    final session = Session(
      sessionId: 's',
      startTime: _start,
      endTime: _after(120),
      screenName: '1',
      isSoldOut: false,
      formattedPrice: null,
      isPriceVisible: false,
      attributes: const [],
      bookingPath: null,
    );
    Future<bool> enabledAt(int minutes) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TimeSwitcher(
              cinema: _cinema(CinemaChain.theSpace),
              sessions: [session],
              selectedSessionId: 'other',
              now: _after(minutes),
              onSelect: (_) {},
            ),
          ),
        ),
      );
      return tester.widget<ChoiceChip>(find.byType(ChoiceChip)).onSelected !=
          null;
    }

    expect(await enabledAt(10), isTrue);
    expect(await enabledAt(20), isFalse);
  });
}
