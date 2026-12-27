import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:thespace_companion/core/chains/uci/uci_film_parser.dart';
import 'package:thespace_companion/core/models/film.dart';

void main() {
  group('parseUciProgrammingDay', () {
    late List<dynamic> filmsJson;

    setUpAll(() {
      final raw = File(
        'test/fixtures/uci_programming_sample.json',
      ).readAsStringSync();
      filmsJson =
          (json.decode(raw) as Map<String, dynamic>)['data'] as List<dynamic>;
    });

    test(
      'flattens every format/variant performance into one session list per film',
      () {
        final date = DateTime(2026, 7, 7);
        final days = parseUciProgrammingDay(filmsJson, date);
        final minions = days.firstWhere((d) => d.title == 'Minions & Monsters');
        // The real cinema this fixture came from shows it 8 times that day
        // across 3 rooms (Sala 7/5/1) - see PROJECT_NOTES.md.
        expect(minions.sessions, hasLength(8));
        expect(minions.sessions.map((s) => s.sessionId), contains('83114'));
      },
    );

    test(
      'carries room_id through as webticScreenId, matching a known real session',
      () {
        final date = DateTime(2026, 7, 7);
        final days = parseUciProgrammingDay(filmsJson, date);
        final minions = days.firstWhere((d) => d.title == 'Minions & Monsters');
        // Confirmed against a real booking: session 83114 is Sala 5, room_id 104.
        final session = minions.sessions.firstWhere(
          (s) => s.sessionId == '83114',
        );
        expect(session.webticScreenId, 104);
        expect(session.screenName, 'SALA 5');
      },
    );

    test('sessions within a film are sorted by start time', () {
      final date = DateTime(2026, 7, 7);
      final days = parseUciProgrammingDay(filmsJson, date);
      final minions = days.firstWhere((d) => d.title == 'Minions & Monsters');
      for (var i = 1; i < minions.sessions.length; i++) {
        expect(
          minions.sessions[i].startTime.isAfter(
            minions.sessions[i - 1].startTime,
          ),
          isTrue,
        );
      }
    });

    test(
      'every session carries a Language attribute, matching The Space\'s own '
      'convention - the real fixture is ITA-only, confirmed live at UCI '
      'Bicocca Milano for its "Oceania" showings',
      () {
        final date = DateTime(2026, 7, 7);
        final days = parseUciProgrammingDay(filmsJson, date);
        final minions = days.firstWhere((d) => d.title == 'Minions & Monsters');
        for (final session in minions.sessions) {
          final language = session.attributes.where(
            (a) => a.attributeType == 'Language',
          );
          expect(language, hasLength(1));
          expect(language.first.name, 'ITA');
        }
      },
    );

    test(
      'this is the actual feature: ITA and original-language (name "ENG") '
      'performances of the same film both get tagged, so they can be split '
      'into groups the same way The Space\'s ITALIANO/LINGUA ORIGINALE are',
      () {
        final mixedLanguageJson = jsonDecode('''
        {"data": [{
          "id": 1, "title": "Oceania", "slug": "oceania",
          "screens": [{"2D": [
            {
              "language": {"name": "ITA", "slug": "ITA"},
              "duration": "01:40",
              "performances": [
                {"external_id": 1, "starts_at": "2026-08-24 18:00:00", "ends_at": "2026-08-24 19:40:00", "room": "SALA 1"}
              ]
            },
            {
              "language": {"name": "ENG", "slug": "EN"},
              "duration": "01:40",
              "performances": [
                {"external_id": 2, "starts_at": "2026-08-24 14:00:00", "ends_at": "2026-08-24 15:40:00", "room": "SALA 6"}
              ]
            }
          ]}]
        }]}
        ''') as Map<String, dynamic>;
        final days = parseUciProgrammingDay(
          mixedLanguageJson['data'] as List<dynamic>,
          DateTime(2026, 8, 24),
        );
        final oceania = days.first;
        final groups = groupSessionsByLanguage(oceania.sessions);
        expect(groups.keys, containsAll(['ITA', 'ENG']));
        expect(groups['ITA'], hasLength(1));
        expect(groups['ENG'], hasLength(1));
      },
    );

    test('films with no performances that day are skipped entirely', () {
      final date = DateTime(2026, 7, 7);
      final days = parseUciProgrammingDay(filmsJson, date);
      // Every entry returned must actually have at least one session -
      // "not_today"/no-screens films shouldn't produce an empty ParsedUciDay.
      expect(days.every((d) => d.sessions.isNotEmpty), isTrue);
    });
  });
}
