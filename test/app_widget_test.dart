import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lab4_pam/app.dart';
import 'package:lab4_pam/presentation/screens/appointment_details_screen.dart';
import 'package:lab4_pam/presentation/widgets/doctor_card.dart';

import 'helpers/fake_api.dart';

/// End-to-end flow through every layer:
/// UI -> Cubit -> UseCase -> Repository -> DataSource -> ApiClient -> (fake) HTTP
void main() {
  late FakeApi api;

  setUp(() {
    api = FakeApi();
    stripRemoteImages(api);
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('home loads from the API, filters, opens details and books', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 3200);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MedicalApp(dependencies: api.dependencies()));
    expect(find.text('Loading your health data...'), findsOneWidget);
    await settle(tester);

    expect(find.text('Hi, Jonathan'), findsOneWidget);
    expect(find.text('Dr. Richar Kandowen'), findsWidgets);
    expect(find.byType(DoctorCard), findsNWidgets(2));
    expect(api.requests, ['GET /feed']);

    await tester.tap(find.text('Tooth'));
    await tester.pump();
    expect(find.text('Dr. Sonja Litel'), findsOneWidget);
    expect(find.text('Dr. Emmly Lestiryno'), findsNothing);

    await tester.tap(find.text('Dr. Sonja Litel'));
    await tester.pumpAndSettle();
    expect(find.byType(AppointmentDetailsScreen), findsOneWidget);
    expect(find.textContaining('Denteeth'), findsOneWidget);
    expect(find.text(r'$120.00'), findsOneWidget);
    expect(api.requests, ['GET /feed', 'GET /feed/details']);

    await tester.tap(find.text('Book an Appointment'));
    await settle(tester);
    expect(find.text('Appointment booked'), findsOneWidget);
    expect(find.textContaining('Dr. Sonja Litel is set for'), findsOneWidget);
  });

  testWidgets('shows the error view and recovers with "Try again"', (
    tester,
  ) async {
    api.networkError = const SocketException('Connection refused');
    await tester.pumpWidget(MedicalApp(dependencies: api.dependencies()));
    await settle(tester);

    expect(find.text('Something went wrong'), findsOneWidget);
    expect(find.textContaining('Cannot reach the server'), findsOneWidget);

    api.networkError = null;
    await tester.tap(find.text('Try again'));
    await settle(tester);
    expect(find.text('Hi, Jonathan'), findsOneWidget);
  });
}
