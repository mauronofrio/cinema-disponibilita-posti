import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// UCI's own content backend (movies/theatres/programming) - confirmed live
/// to need no cookies/auth at all, unlike thespacecinema.it which at least
/// wants a warmed-up cookie jar. See PROJECT_NOTES.md.
const myUciBaseUrl =
    'https://myuci---uci-backend-production-nfluwp7wga-oc.a.run.app/api';

final myUciDioProvider = Provider<Dio>((ref) {
  return Dio(
    BaseOptions(
      baseUrl: myUciBaseUrl,
      headers: {'Accept': 'application/json'},
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
    ),
  );
});
