import 'package:flutter_test/flutter_test.dart';

import 'package:clubhub/features/clubs/domain/club.dart';

void main() {
  test('Club parses the API response', () {
    final club = Club.fromJson({
      '_id': 'club-1',
      'name': 'Robotics',
      'description': 'Student robotics association',
      'category': 'Science',
    });

    expect(club.id, 'club-1');
    expect(club.name, 'Robotics');
    expect(club.category, 'Science');
  });
}
