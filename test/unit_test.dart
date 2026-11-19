import 'package:flutter_test/flutter_test.dart';
import 'package:mynotes/extentions/list/filter.dart';
import 'package:mynotes/services/auth/auth_user.dart';

void main() {
  group('AuthUser', () {
    test('stores authentication fields', () {
      const user = AuthUser(
        id: '42',
        email: 'person@example.com',
        isEmailVerified: true,
      );

      expect(user.id, '42');
      expect(user.email, 'person@example.com');
      expect(user.isEmailVerified, isTrue);
    });
  });

  group('Filter extension', () {
    test('filters a stream without changing nonmatching behavior', () async {
      final result = Stream<List<int>>.fromIterable([
        [1, 2, 3, 4],
      ]).filter((value) => value.isEven).first;

      expect(await result, [2, 4]);
    });

    test('emits an empty list when nothing matches', () async {
      final result = Stream<List<String>>.fromIterable([
        ['one', 'two'],
      ]).filter((value) => value.startsWith('x')).first;

      expect(await result, isEmpty);
    });
  });
}
