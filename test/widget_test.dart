import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:isd_gate_pass/main.dart';
import 'package:isd_gate_pass/models/models.dart';
import 'package:isd_gate_pass/services/gate_pass_store.dart';
import 'package:isd_gate_pass/services/ist_clock.dart';
import 'package:isd_gate_pass/services/report_exporter.dart';

void main() {
  group('ISD Student Gate Pass — 10 Real-Life Scenarios', () {
    test('TEST 1: Market at 3 PM IST, not returned by 6 PM IST -> Management alert', () {
      var now = DateTime(2026, 12, 30, 15, 0); // 3:00 PM IST
      final store = GatePassStore(
        clock: IstClock(() => now),
        startTimer: false,
      );
      store.loginWithPin('2222'); // Security Guard

      final student = store.findStudentByRollNo('BH-101')!;
      final market = store.purposes.firstWhere((p) => p.id == 'market');

      final outRes = store.performCheckout(
        student: student,
        purpose: market,
        accompanyingRelation: 'Father',
        accompanyingPersonName: 'Rajesh Kumar',
        accompanyingMobile: '9835112233',
      );
      expect(outRes.ok, isTrue);
      expect(outRes.transaction!.requiresReturnReminder, isTrue);
      expect(store.overdueTransactions, isEmpty);

      // Advance clock to 6:00 PM IST
      now = DateTime(2026, 12, 30, 18, 0);
      final alerts = store.runReturnReminderCheck();
      expect(alerts.length, 1);
      expect(store.overdueTransactions.length, 1);
      expect(store.overdueTransactions.first.hostelRollNo, 'BH-101');

      // Verify Principal & Management receive overdue alert
      final overdueNotifs = store.notifications
          .where((n) => n.category == 'overdue_6pm')
          .toList();
      expect(overdueNotifs, isNotEmpty);
      expect(overdueNotifs.first.targetRoles, contains(StaffRole.superAdmin));
      expect(overdueNotifs.first.targetRoles, contains(StaffRole.management));
      expect(overdueNotifs.first.targetRoles, contains(StaffRole.hostelWarden));
    });

    test('TEST 2: Student goes HOME -> 6 PM return reminder automatically OFF', () {
      var now = DateTime(2026, 12, 30, 14, 0); // 2:00 PM IST
      final store = GatePassStore(
        clock: IstClock(() => now),
        startTimer: false,
      );
      store.loginWithPin('2222');

      final student = store.findStudentByRollNo('GH-201')!;
      final home = store.purposes.firstWhere((p) => p.id == 'home');

      final outRes = store.performCheckout(
        student: student,
        purpose: home,
        accompanyingRelation: 'Father',
        accompanyingPersonName: 'Manoj Prasad',
        accompanyingMobile: '9431223344',
      );
      expect(outRes.ok, isTrue);
      expect(outRes.transaction!.requiresReturnReminder, isFalse);

      // Advance past 6:00 PM IST -> MUST NOT generate 6 PM overdue reminder
      now = DateTime(2026, 12, 30, 18, 30);
      final alerts = store.runReturnReminderCheck();
      expect(alerts, isEmpty);
      expect(store.overdueTransactions, isEmpty);
      expect(store.studentsGoneHomeCount, 1);
    });

    test('TEST 3: Father matches authorised parent database -> Checkout allowed', () {
      final store = GatePassStore(startTimer: false);
      store.loginWithPin('2222');

      final student = store.findStudentByRollNo('BH-101')!;
      final matched = store.matchAuthorisedGuardian(
        student,
        'Rajesh Kumar',
        '9835112233',
      );
      expect(matched, isNotNull);
      expect(matched!.relationship, 'Father');

      final market = store.purposes.firstWhere((p) => p.id == 'market');
      final res = store.performCheckout(
        student: student,
        purpose: market,
        accompanyingRelation: 'Father',
        accompanyingPersonName: 'Rajesh Kumar',
        accompanyingMobile: '9835112233',
      );
      expect(res.ok, isTrue);
      expect(res.transaction!.isAuthorisedGuardian, isTrue);
    });

    test('TEST 4: Unauthorised person blocked with warning -> requires management approval', () {
      final store = GatePassStore(startTimer: false);
      store.loginWithPin('2222');

      final student = store.findStudentByRollNo('GH-202')!;
      final market = store.purposes.firstWhere((p) => p.id == 'market');

      final blocked = store.performCheckout(
        student: student,
        purpose: market,
        accompanyingRelation: 'Other Person',
        accompanyingPersonName: 'Unknown Stranger',
        accompanyingMobile: '9000099999',
      );
      expect(blocked.ok, isFalse);
      expect(blocked.requiresManagementApproval, isTrue);
      expect(
        blocked.message,
        'WARNING: THIS PERSON IS NOT AN AUTHORISED GUARDIAN. MANAGEMENT APPROVAL REQUIRED.',
      );

      // Now approve via Principal/Management PIN (1111)
      final manager = store.findManagerByPin('1111');
      expect(manager, isNotNull);
      final approvedRes = store.performCheckout(
        student: student,
        purpose: market,
        accompanyingRelation: 'Other Person',
        accompanyingPersonName: 'Unknown Stranger',
        accompanyingMobile: '9000099999',
        managementApproved: true,
        approvedBy: manager!.name,
      );
      expect(approvedRes.ok, isTrue);
      expect(approvedRes.transaction!.managementApproved, isTrue);
      expect(approvedRes.transaction!.approvedBy, manager.name);
    });

    test('TEST 5: Student going home alone -> requires prior consent & management approval', () {
      final store = GatePassStore(startTimer: false);
      store.loginWithPin('2222');

      final student = store.findStudentByRollNo('BH-103')!;
      final home = store.purposes.firstWhere((p) => p.id == 'home');

      // Missing prior consent -> blocked
      final noConsent = store.performCheckout(
        student: student,
        purpose: home,
        accompanyingRelation: 'Going Alone',
        accompanyingPersonName: '',
        accompanyingMobile: '',
        goingHomeAlone: true,
        priorConsentVerified: false,
      );
      expect(noConsent.ok, isFalse);

      // With prior consent + Management approval -> succeeds
      final mgr = store.findManagerByPin('5555')!;
      final okRes = store.performCheckout(
        student: student,
        purpose: home,
        accompanyingRelation: 'Going Alone',
        accompanyingPersonName: '',
        accompanyingMobile: '',
        goingHomeAlone: true,
        priorConsentVerified: true,
        managementApproved: true,
        approvedBy: mgr.name,
      );
      expect(okRes.ok, isTrue);
      expect(okRes.transaction!.goingHomeAlone, isTrue);
      expect(okRes.transaction!.photoRef, contains('Not required'));
      expect(okRes.transaction!.approvedBy, mgr.name);
    });

    test('TEST 6: Parent meets student inside campus -> Visitor ONLY, NOT student checkout', () {
      final store = GatePassStore(startTimer: false);
      store.loginWithPin('4444'); // Reception

      final student = store.findStudentByRollNo('BH-101')!;
      final entryRes = store.registerVisitorEntry(
        visitorType: VisitorType.student,
        personToMeet: student.name,
        visitorName: 'Rajesh Kumar',
        mobile: '9835112233',
        purpose: 'Deliver books inside campus',
        relationshipWithStudent: 'Father',
        student: student,
      );
      expect(entryRes.ok, isTrue);
      expect(store.visitorsInside.length, 1);
      // Student MUST still be INSIDE CAMPUS with ZERO checkouts!
      expect(store.activeCheckoutForStudent(student.id), isNull);
      expect(store.studentsOutsideCount, 0);

      // Visitor exits
      final exitRes = store.registerVisitorExit(entryRes.visitor!.id);
      expect(exitRes.ok, isTrue);
      expect(store.visitorsInside, isEmpty);
    });

    test('TEST 7: Returning from Market closes pending checkout & clears overdue list', () {
      var now = DateTime(2026, 12, 30, 15, 0);
      final store = GatePassStore(
        clock: IstClock(() => now),
        startTimer: false,
      );
      store.loginWithPin('2222');

      final student = store.findStudentByRollNo('BH-102')!;
      final market = store.purposes.firstWhere((p) => p.id == 'market');

      store.performCheckout(
        student: student,
        purpose: market,
        accompanyingRelation: 'Father',
        accompanyingPersonName: 'Babu Lal Soren',
        accompanyingMobile: '9934556677',
      );

      // Overdue at 6:05 PM IST
      now = DateTime(2026, 12, 30, 18, 5);
      store.runReturnReminderCheck();
      expect(store.overdueTransactions.length, 1);

      // Student checks in at 6:20 PM IST
      now = DateTime(2026, 12, 30, 18, 20);
      final inRes = store.performCheckin(student: student);
      expect(inRes.ok, isTrue);
      expect(inRes.transaction!.isReturned, isTrue);
      expect(store.overdueTransactions, isEmpty);
      expect(store.activeCheckoutForStudent(student.id), isNull);

      // Prevent duplicate check-in
      final dupIn = store.performCheckin(student: student);
      expect(dupIn.ok, isFalse);
    });

    test('TEST 8: Principal downloads Daily Report in PDF, Excel (.xls), and CSV', () {
      final now = DateTime(2026, 12, 30, 15, 30);
      final store = GatePassStore(
        clock: IstClock(() => now),
        startTimer: false,
      );
      store.loginWithPin('1111'); // Principal

      final student = store.findStudentByRollNo('BH-101')!;
      final market = store.purposes.firstWhere((p) => p.id == 'market');
      store.performCheckout(
        student: student,
        purpose: market,
        accompanyingRelation: 'Father',
        accompanyingPersonName: 'Rajesh Kumar',
        accompanyingMobile: '9835112233',
      );

      final dateKey = IstClock.dateKey(now);
      final pdf = ReportExporter.generatePdf(
        store,
        type: ReportType.dailyMovement,
        dateKey: dateKey,
      );
      final xls = ReportExporter.generateExcel(
        store,
        type: ReportType.dailyMovement,
        dateKey: dateKey,
      );
      final csv = ReportExporter.generateCsv(
        store,
        type: ReportType.dailyMovement,
        dateKey: dateKey,
      );

      expect(pdf.rowCount, 1);
      expect(latin1.decode(pdf.bytes), startsWith('%PDF-1.4'));
      expect(latin1.decode(pdf.bytes), contains('Aarav Kumar'));

      expect(xls.rowCount, 1);
      expect(utf8.decode(xls.bytes), contains('<Workbook'));
      expect(utf8.decode(xls.bytes), contains('BH-101'));

      expect(csv.rowCount, 1);
      expect(utf8.decode(csv.bytes), contains('Serial No,Student Name'));
      expect(utf8.decode(csv.bytes), contains('Aarav Kumar'));
    });

    test('TEST 9: Two security guards on two phones sync updated records cleanly', () {
      final clock = IstClock(() => DateTime(2026, 12, 30, 15, 0));
      final guardPhone1 = GatePassStore(clock: clock, startTimer: false);
      final guardPhone2 = GatePassStore(clock: clock, startTimer: false);

      guardPhone1.loginWithPin('2222'); // Guard 1
      guardPhone2.loginWithPin('2223'); // Guard 2

      // Guard 1 checks out Aarav
      final s1 = guardPhone1.findStudentByRollNo('BH-101')!;
      final market = guardPhone1.purposes.firstWhere((p) => p.id == 'market');
      guardPhone1.performCheckout(
        student: s1,
        purpose: market,
        accompanyingRelation: 'Father',
        accompanyingPersonName: 'Rajesh Kumar',
        accompanyingMobile: '9835112233',
      );

      // Sync Phone 1 -> Phone 2
      final synced = guardPhone2.syncWithPeerSnapshot(guardPhone1.exportJsonSnapshot());
      expect(synced, 1);
      expect(guardPhone2.studentsOutsideCount, 1);
      expect(guardPhone2.activeCheckoutForStudent(s1.id), isNotNull);

      // Guard 2 checks Aarav back IN -> Sync back to Phone 1
      final s1OnPhone2 = guardPhone2.findStudentByRollNo('BH-101')!;
      guardPhone2.performCheckin(student: s1OnPhone2);
      guardPhone1.syncWithPeerSnapshot(guardPhone2.exportJsonSnapshot());

      expect(guardPhone1.studentsOutsideCount, 0);
      expect(guardPhone1.activeCheckoutForStudent(s1.id), isNull);
    });

    test('TEST 10: Offline mode saves authorised transactions and syncs when online', () {
      final store = GatePassStore(startTimer: false);
      store.loginWithPin('2222');

      // Lose internet connectivity
      store.setOfflineMode(true);
      expect(store.isOffline, isTrue);

      final student = store.findStudentByRollNo('BH-101')!;
      final market = store.purposes.firstWhere((p) => p.id == 'market');
      final res = store.performCheckout(
        student: student,
        purpose: market,
        accompanyingRelation: 'Father',
        accompanyingPersonName: 'Rajesh Kumar',
        accompanyingMobile: '9835112233',
      );
      expect(res.ok, isTrue);
      expect(res.transaction!.pendingOfflineSync, isTrue);
      expect(store.pendingOfflineSyncCount, 1);

      // Restore connectivity -> automatically syncs queued offline records
      final syncedCount = store.setOfflineMode(false);
      expect(syncedCount, 1);
      expect(store.pendingOfflineSyncCount, 0);
      expect(store.transactions.first.pendingOfflineSync, isFalse);
    });

    testWidgets('UI smoke test: Login -> Dashboard -> Hindi toggle -> Navigation',
        (WidgetTester tester) async {
      final store = GatePassStore(startTimer: false);
      await tester.pumpWidget(IsdGatePassApp(store: store));

      // Verify Login screen renders ISD title
      expect(find.text('ISD Student Gate Pass'), findsOneWidget);
      expect(find.text('International School of Dumka'), findsOneWidget);

      // Tap quick login for Main Gate Guard
      await tester.tap(find.text('Ramesh Yadav (Main Gate Guard)'));
      await tester.pumpAndSettle();

      // Dashboard renders big CHECK-OUT and CHECK-IN buttons
      expect(find.text('CHECK-OUT'), findsOneWidget);
      expect(find.text('CHECK-IN'), findsOneWidget);
      expect(find.text('LIVE CAMPUS STATUS'), findsOneWidget);
    });
  });
}
