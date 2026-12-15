import 'dart:convert';

import 'package:arsita_mobile/data/repositories/profile/remote_profile_repository.dart';
import 'package:arsita_mobile/data/services/api/api_client.dart';
import 'package:arsita_mobile/domain/models/employee_profile.dart';
import 'package:arsita_mobile/utils/result.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../../../testing/fixtures/api_fixtures.dart';

void main() {
  group('RemoteProfileRepository', () {
    test('loads /v1/me, caches in memory, and clears on clear()', () async {
      var hits = 0;
      final apiClient = ApiClient(
        baseUri: Uri.parse('https://api.example.test'),
        client: MockClient((_) async {
          hits++;
          return http.Response(jsonEncode(ApiFixtures.me), 200);
        }),
      );
      final repo = RemoteProfileRepository(apiClient: apiClient);

      final first = await repo.loadProfile();
      expect(first, isA<Ok<EmployeeProfile>>());
      expect(repo.profile?.name, 'Budi Santoso');
      expect(hits, 1);

      await repo.loadProfile();
      expect(hits, 1);

      repo.clear();
      expect(repo.profile, isNull);

      await repo.loadProfile();
      expect(hits, 2);
    });
  });
}
