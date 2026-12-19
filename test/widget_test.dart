import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opportunity_hub/models/app_user.dart';
import 'package:opportunity_hub/models/opportunity.dart';
import 'package:opportunity_hub/screens/auth_screen.dart';

void main() {
  test('AppUser preserves assigned role and optional company metadata', () {
    final user = AppUser.fromMap('user-1', {
      'email': 'person@example.com',
      'role': 'employer',
      'name': 'Career Team',
      'companyId': 'company-1',
    });

    expect(user.uid, 'user-1');
    expect(user.role, 'employer');
    expect(user.companyId, 'company-1');
  });

  test('Opportunity parses Firestore timestamps and defaults optional fields',
      () {
    final createdAt = DateTime.utc(2025, 1, 2);
    final opportunity = Opportunity.fromMap('listing-1', {
      'title': 'Software developer',
      'ownerId': 'employer-1',
      'status': 'published',
      'createdAt': Timestamp.fromDate(createdAt),
    });

    expect(opportunity.title, 'Software developer');
    expect(opportunity.status, 'published');
    expect(opportunity.companyName, isEmpty);
    expect(
      opportunity.createdAt?.millisecondsSinceEpoch,
      createdAt.millisecondsSinceEpoch,
    );
  });

  testWidgets('password visibility control reveals and hides the password',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AuthScreen()));

    final passwordField = find.byType(TextFormField).last;
    Finder innerField() =>
        find.descendant(of: passwordField, matching: find.byType(TextField));
    expect(tester.widget<TextField>(innerField()).obscureText, isTrue);

    await tester.tap(find.byTooltip('Show password'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(innerField()).obscureText, isFalse);

    await tester.tap(find.byTooltip('Hide password'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(innerField()).obscureText, isTrue);
  });
}
