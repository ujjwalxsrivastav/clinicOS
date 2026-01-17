import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:clinic_os_patient/main.dart' as app;
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// Mock data for testing
const String testDoctorId = 'dr_ujjwal';
const String testDoctorName = 'Dr. Ujjwal Walia';
const String testDoctorSpecialty = 'General Physician';
const String testCity = 'Test City';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Booking Flow Integration Test', () {
    setUpAll(() async {
      // Initialize Firebase for testing
      await Firebase.initializeApp();

      // Setup test data in Firestore
      await _setupTestData();
    });

    tearDownAll(() async {
      // Clean up test data
      await _cleanupTestData();
    });

    testWidgets('Complete booking flow for Dr. Ujjwal', (WidgetTester tester) async {
      app.main();

      await tester.pumpAndSettle();

      // Step 1: Navigate to Appointments screen
      await tester.tap(find.text('Appointments'));
      await tester.pumpAndSettle();

      // Step 2: Verify we're on the Doctors tab
      expect(find.text('Doctors'), findsOneWidget);
      expect(find.text('My Bookings'), findsOneWidget);

      // Step 3: Search for Dr. Ujjwal
      await tester.enterText(find.byType(TextField).first, 'Ujjwal');
      await tester.pumpAndSettle();

      // Step 4: Verify doctor card appears
      expect(find.text(testDoctorName), findsOneWidget);
      expect(find.text(testDoctorSpecialty), findsOneWidget);

      // Step 5: Tap on Dr. Ujjwal's card to navigate to details
      await tester.tap(find.text(testDoctorName));
      await tester.pumpAndSettle();

      // Step 6: Verify we're on doctor detail screen
      expect(find.text(testDoctorName), findsOneWidget);
      expect(find.text('Available Days'), findsOneWidget);

      // Step 7: Select a date (assuming Monday is available)
      final mondayButton = find.byWidgetPredicate((widget) {
        if (widget is Container && widget.child is Column) {
          final column = widget.child as Column;
          if (column.children.length >= 3) {
            final dayText = column.children[0] as Text;
            return dayText.data == 'Mon';
          }
        }
        return false;
      });

      if (mondayButton.evaluate().isNotEmpty) {
        await tester.tap(mondayButton.first);
        await tester.pumpAndSettle();

        // Step 8: Select a time slot
        final timeSlot = find.byWidgetPredicate((widget) {
          return widget is Container &&
                 widget.child is Text &&
                 (widget.child as Text).data?.contains(':') == true;
        });

        if (timeSlot.evaluate().isNotEmpty) {
          await tester.tap(timeSlot.first);
          await tester.pumpAndSettle();

          // Step 9: Confirm booking in modal
          await tester.tap(find.text('Pay Now'));
          await tester.pumpAndSettle();

          // Step 10: Verify success modal appears
          expect(find.text('Booking Confirmed!'), findsOneWidget);
          expect(find.text('View My Appointments'), findsOneWidget);

          // Step 11: Navigate to My Bookings
          await tester.tap(find.text('View My Appointments'));
          await tester.pumpAndSettle();

          // Step 12: Verify we're on My Bookings tab
          final tabBar = find.byType(TabBar);
          await tester.tap(find.text('My Bookings'));
          await tester.pumpAndSettle();

          // Step 13: Verify appointment appears in My Bookings
          expect(find.text('Upcoming Appointments'), findsOneWidget);

          // Step 14: Test cancellation (if within 6 hours)
          final cancelButton = find.byIcon(Icons.cancel_outlined);
          if (cancelButton.evaluate().isNotEmpty) {
            await tester.tap(cancelButton.first);
            await tester.pumpAndSettle();

            // Step 15: Confirm cancellation
            await tester.tap(find.text('Cancel Appointment'));
            await tester.pumpAndSettle();

            // Step 16: Verify cancellation success
            expect(find.text('Appointment cancelled successfully'), findsOneWidget);
          }
        }
      }
    });

    testWidgets('My Bookings screen functionality', (WidgetTester tester) async {
      app.main();

      await tester.pumpAndSettle();

      // Navigate directly to Appointments screen
      await tester.tap(find.text('Appointments'));
      await tester.pumpAndSettle();

      // Switch to My Bookings tab
      await tester.tap(find.text('My Bookings'));
      await tester.pumpAndSettle();

      // Verify My Bookings content
      expect(find.byType(StreamBuilder), findsWidgets);

      // Test empty state (if no appointments)
      final emptyState = find.text('No appointments yet');
      if (emptyState.evaluate().isNotEmpty) {
        expect(find.text('Find Doctors'), findsOneWidget);
      }
    });

    testWidgets('Doctor search and filtering', (WidgetTester tester) async {
      app.main();

      await tester.pumpAndSettle();

      // Navigate to Appointments screen
      await tester.tap(find.text('Appointments'));
      await tester.pumpAndSettle();

      // Test search functionality
      await tester.enterText(find.byType(TextField).first, 'General');
      await tester.pumpAndSettle();

      // Verify search results
      expect(find.byType(ListView), findsOneWidget);

      // Clear search
      await tester.enterText(find.byType(TextField).first, '');
      await tester.pumpAndSettle();

      // Test city selection
      await tester.tap(find.byIcon(Icons.location_on));
      await tester.pumpAndSettle();

      // Verify city picker modal appears
      expect(find.text('Select City'), findsOneWidget);
    });
  });
}

/// Setup test data in Firestore
Future<void> _setupTestData() async {
  final firestore = FirebaseFirestore.instance;

  // Create test doctor
  await firestore.collection('doctors').doc(testDoctorId).set({
    'name': testDoctorName,
    'specialty': testDoctorSpecialty,
    'city': testCity,
    'fee': 500,
    'rating': 4.5,
    'workingDays': ['mon', 'tue', 'wed', 'thu', 'fri'],
    'startTime': '09:00',
    'endTime': '17:00',
    'slotDurationMinutes': 30,
    'photoUrl': '',
    'bio': 'Experienced general physician with 10+ years of practice.',
    'createdAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
  });

  print('✅ Test data setup completed');
}

/// Cleanup test data from Firestore
Future<void> _cleanupTestData() async {
  final firestore = FirebaseFirestore.instance;

  // Delete test doctor
  await firestore.collection('doctors').doc(testDoctorId).delete();

  // Delete test appointments (if any)
  final appointmentsQuery = await firestore
      .collection('appointments')
      .where('doctorId', isEqualTo: testDoctorId)
      .get();

  for (final doc in appointmentsQuery.docs) {
    await doc.reference.delete();
  }

  print('✅ Test data cleanup completed');
}

/// Helper function to find widgets by text content
Finder findText(String text) {
  return find.byWidgetPredicate((widget) {
    if (widget is Text) {
      return widget.data?.contains(text) == true;
    }
    return false;
  });
}
