import 'dart:convert';

import 'package:caregiving/components/profile_avatar_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('avatar data URLs are decoded as memory images', () {
    final provider = profileAvatarImageProvider(
      'data:image/png;base64,${base64Encode([1, 2, 3])}',
    );

    expect(provider, isA<MemoryImage>());
    expect((provider! as MemoryImage).bytes, [1, 2, 3]);
  });

  test(
    'avatar URLs use network images and unsupported images are rejected',
    () {
      expect(
        profileAvatarImageProvider('https://example.test/avatar.png'),
        isA<NetworkImage>(),
      );
      expect(profileImageMimeType('portrait.jpg', null), 'image/jpeg');
      expect(profileImageMimeType('portrait.png', 'image/heic'), isNull);
      expect(profileImageMimeType('portrait.svg', null), isNull);
    },
  );

  testWidgets('invalid image bytes fall back without a layout exception', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SizedBox(
          width: 96,
          height: 96,
          child: ProfileAvatarImage(
            source: 'data:image/png;base64,',
            size: 96,
            placeholderIcon: Icons.person,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.person), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
