import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/api_endpoints.dart';
import '../storage/hive_boxes.dart';

class ApiBaseUrlNotifier extends Notifier<String> {
  @override
  String build() {
    final override = HiveBoxes.userPreferences.get(HiveBoxes.apiBaseUrlKey);
    return override is String && override.isNotEmpty
        ? override
        : ApiEndpoints.defaultServerUrl;
  }

  Future<void> setUrl(String url) async {
    final normalized = url.trim().replaceAll(RegExp(r'/+$'), '');
    await HiveBoxes.userPreferences.put(HiveBoxes.apiBaseUrlKey, normalized);
    state = normalized;
  }

  Future<void> reset() async {
    await HiveBoxes.userPreferences.delete(HiveBoxes.apiBaseUrlKey);
    state = ApiEndpoints.defaultServerUrl;
  }
}

final apiBaseUrlProvider = NotifierProvider<ApiBaseUrlNotifier, String>(
  ApiBaseUrlNotifier.new,
);

/// Shared HTTP client; attaches the stored session token to every request.
final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: ref.watch(apiBaseUrlProvider),
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 10),
      contentType: Headers.jsonContentType,
    ),
  );
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        final token = HiveBoxes.userPreferences.get(HiveBoxes.authTokenKey);
        if (token is String && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
    ),
  );
  return dio;
});
