import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:thespace_companion/core/chains/uci_chain_api.dart';
import 'package:thespace_companion/core/models/cinema.dart';
import 'package:thespace_companion/core/models/film.dart';
import 'package:thespace_companion/core/network/api_client.dart'
    show ApiException;
import 'package:thespace_companion/core/network/myuci_api_client.dart';
import 'package:thespace_companion/core/network/webtic_platform_api_client.dart';

class _FakeWebtic extends WebticPlatformApiClient {
  _FakeWebtic() : super(Dio());

  final calls = <String>[];

  String _fx(String n) => File('test/fixtures/$n').readAsStringSync();

  @override
  Future<String> getMapSeats(int localId, int screenId) async {
    calls.add('map $localId/$screenId');
    return _fx('webtic_map_seats_sample.json');
  }

  @override
  Future<String> getOccupancy(int localId, String performanceId) async {
    calls.add('occupancy $localId/$performanceId');
    return _fx('webtic_occupancy_sample.json');
  }
}

const _gioia = Cinema(
  cinemaId: 'uci-cinemas-seven-gioia-del-colle-bari',
  name: 'UCI Cinemas Seven Gioia del Colle',
  slug: 'uci-cinemas-seven-gioia-del-colle-bari',
  address: 'Via Federico Fellini, 80',
  lat: 40.8,
  lng: 16.9,
  chain: CinemaChain.uci,
  webticLocalId: 5399,
);

Session _session({int? screenId}) => Session(
  sessionId: '86005',
  startTime: DateTime(2026, 12, 27, 22, 40),
  endTime: DateTime(2026, 12, 28),
  screenName: 'SALA 6',
  isSoldOut: false,
  formattedPrice: null,
  isPriceVisible: false,
  attributes: const [],
  bookingPath: null,
  webticScreenId: screenId,
);

void main() {
  test('this is the actual regression case: UCI\'s own seat proxy started '
      'answering 401 to everyone (Dec 2026), so the seat map is read from '
      'the public Webtic service, with the programme\'s room and showing '
      'ids', () async {
    final webtic = _FakeWebtic();
    final api = UciChainApi(MyUciApiClient(Dio()), webtic);
    final map = await api.getSeatMap(_gioia, _session(screenId: 105));
    expect(webtic.calls, unorderedEquals(['map 5399/105', 'occupancy 5399/86005']));
    expect(map.totalSeatCount, greaterThan(0));
  });

  test('a showing without a room id fails cleanly, without any request', () async {
    final webtic = _FakeWebtic();
    final api = UciChainApi(MyUciApiClient(Dio()), webtic);
    await expectLater(
      api.getSeatMap(_gioia, _session()),
      throwsA(isA<ApiException>()),
    );
    expect(webtic.calls, isEmpty);
  });
}
