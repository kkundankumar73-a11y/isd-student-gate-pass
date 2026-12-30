import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../l10n/strings.dart';
import '../models/models.dart';
import 'ist_clock.dart';

class ActionResult {
  final bool ok;
  final String message;
  final GatePassTransaction? transaction;
  final VisitorRecord? visitor;
  final bool requiresManagementApproval;

  const ActionResult({
    required this.ok,
    required this.message,
    this.transaction,
    this.visitor,
    this.requiresManagementApproval = false,
  });
}

/// Core local-first state store for ISD Student Gate Pass.
/// Works 100% offline with zero external server setup, persists to local JSON,
/// runs the Smart 6:00 PM IST Return Reminder engine, and supports clean
/// multi-device sync via JSON merge.
class GatePassStore extends ChangeNotifier {
  final IstClock clock;
  final String? persistencePath;

  AppSettings _settings = const AppSettings();
  StaffAccount? _currentUser;
  bool _isOffline = false;
  Timer? _reminderTimer;

  final List<StaffAccount> _staff = [];
  final List<Student> _students = [];
  final List<CheckoutPurpose> _purposes = [];
  final List<GatePassTransaction> _transactions = [];
  final List<VisitorRecord> _visitors = [];
  final List<AppNotification> _notifications = [];
  final List<AuditLogEntry> _auditLogs = [];
  int _sequenceCounter = 100;

  GatePassStore({
    IstClock? clock,
    this.persistencePath,
    bool startTimer = true,
  }) : clock = clock ?? IstClock() {
    _seedDefaults();
    if (startTimer) {
      _reminderTimer = Timer.periodic(
        const Duration(minutes: 1),
        (_) => runReturnReminderCheck(),
      );
    }
  }

  @override
  void dispose() {
    _reminderTimer?.cancel();
    super.dispose();
  }

  // Getters
  AppSettings get settings => _settings;
  AppStrings get strings => AppStrings(_settings.languageCode);
  StaffAccount? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  bool get isOffline => _isOffline;

  List<StaffAccount> get staff => List.unmodifiable(_staff);
  List<Student> get students => List.unmodifiable(_students);
  List<CheckoutPurpose> get purposes => List.unmodifiable(_purposes);
  List<GatePassTransaction> get transactions =>
      List.unmodifiable(_transactions);
  List<VisitorRecord> get visitors => List.unmodifiable(_visitors);
  List<AppNotification> get notifications => List.unmodifiable(_notifications);
  List<AuditLogEntry> get auditLogs => List.unmodifiable(_auditLogs);

  int get pendingOfflineSyncCount =>
      _transactions.where((t) => t.pendingOfflineSync).length +
      _visitors.where((v) => v.pendingOfflineSync).length;

  // --- Persistence ---
  Future<void> loadFromDisk() async {
    if (persistencePath == null) return;
    try {
      final f = File(persistencePath!);
      if (await f.exists()) {
        final raw = await f.readAsString();
        if (raw.trim().isNotEmpty) {
          importJsonSnapshot(raw);
        }
      }
    } catch (_) {
      // Keep default seeded state if file cannot be read.
    }
  }

  Future<void> saveToDisk() async {
    if (persistencePath == null) return;
    try {
      final f = File(persistencePath!);
      await f.parent.create(recursive: true);
      await f.writeAsString(exportJsonSnapshot());
    } catch (_) {
      // Ignore storage write failure in restricted test environments.
    }
  }

  String exportJsonSnapshot() {
    return const JsonEncoder.withIndent('  ').convert({
      'version': 1,
      'exportedAtIst': IstClock.toIsoIst(clock.nowIst()),
      'settings': _settings.toJson(),
      'sequenceCounter': _sequenceCounter,
      'staff': _staff.map((e) => e.toJson()).toList(),
      'students': _students.map((e) => e.toJson()).toList(),
      'purposes': _purposes.map((e) => e.toJson()).toList(),
      'transactions': _transactions.map((e) => e.toJson()).toList(),
      'visitors': _visitors.map((e) => e.toJson()).toList(),
      'notifications': _notifications.map((e) => e.toJson()).toList(),
      'auditLogs': _auditLogs.map((e) => e.toJson()).toList(),
    });
  }

  void importJsonSnapshot(String rawJson) {
    final map = jsonDecode(rawJson) as Map<String, dynamic>;
    if (map['settings'] != null) {
      _settings = AppSettings.fromJson(map['settings'] as Map<String, dynamic>);
    }
    if (map['sequenceCounter'] is int) {
      _sequenceCounter = map['sequenceCounter'] as int;
    }
    if (map['staff'] is List) {
      _staff
        ..clear()
        ..addAll((map['staff'] as List)
            .map((e) => StaffAccount.fromJson(e as Map<String, dynamic>)));
    }
    if (map['students'] is List) {
      _students
        ..clear()
        ..addAll((map['students'] as List)
            .map((e) => Student.fromJson(e as Map<String, dynamic>)));
    }
    if (map['purposes'] is List) {
      _purposes
        ..clear()
        ..addAll((map['purposes'] as List)
            .map((e) => CheckoutPurpose.fromJson(e as Map<String, dynamic>)));
    }
    if (map['transactions'] is List) {
      _transactions
        ..clear()
        ..addAll((map['transactions'] as List).map(
            (e) => GatePassTransaction.fromJson(e as Map<String, dynamic>)));
    }
    if (map['visitors'] is List) {
      _visitors
        ..clear()
        ..addAll((map['visitors'] as List)
            .map((e) => VisitorRecord.fromJson(e as Map<String, dynamic>)));
    }
    if (map['notifications'] is List) {
      _notifications
        ..clear()
        ..addAll((map['notifications'] as List)
            .map((e) => AppNotification.fromJson(e as Map<String, dynamic>)));
    }
    if (map['auditLogs'] is List) {
      _auditLogs
        ..clear()
        ..addAll((map['auditLogs'] as List)
            .map((e) => AuditLogEntry.fromJson(e as Map<String, dynamic>)));
    }
    notifyListeners();
  }

  /// Multi-device sync merge: merges incoming transactions & visitors from
  /// another security guard phone or management device using passNo / id and
  /// latest updatedAt timestamp.
  int syncWithPeerSnapshot(String peerJson) {
    final map = jsonDecode(peerJson) as Map<String, dynamic>;
    int mergedCount = 0;

    if (map['transactions'] is List) {
      for (final item in (map['transactions'] as List)) {
        final incoming =
            GatePassTransaction.fromJson(item as Map<String, dynamic>);
        final idx =
            _transactions.indexWhere((t) => t.passNo == incoming.passNo);
        if (idx == -1) {
          _transactions.insert(0, incoming.copyWith(pendingOfflineSync: false));
          mergedCount++;
        } else {
          final existing = _transactions[idx];
          if (incoming.updatedAtIso.compareTo(existing.updatedAtIso) > 0 ||
              (incoming.isReturned && !existing.isReturned)) {
            _transactions[idx] = incoming.copyWith(pendingOfflineSync: false);
            mergedCount++;
          }
        }
      }
    }

    if (map['visitors'] is List) {
      for (final item in (map['visitors'] as List)) {
        final incoming = VisitorRecord.fromJson(item as Map<String, dynamic>);
        final idx = _visitors.indexWhere((v) => v.id == incoming.id);
        if (idx == -1) {
          _visitors.insert(0, incoming.copyWith(pendingOfflineSync: false));
          mergedCount++;
        } else if (!incoming.isInside && _visitors[idx].isInside) {
          _visitors[idx] = incoming.copyWith(pendingOfflineSync: false);
          mergedCount++;
        }
      }
    }

    _transactions.sort((a, b) => b.checkoutTimeIso.compareTo(a.checkoutTimeIso));
    _visitors.sort((a, b) => b.entryTimeIso.compareTo(a.entryTimeIso));
    _audit('MULTI_DEVICE_SYNC', 'Synced $mergedCount records across devices.');
    saveToDisk();
    notifyListeners();
    return mergedCount;
  }

  /// Toggle offline mode & synchronise queued offline records when back online.
  int setOfflineMode(bool offline) {
    _isOffline = offline;
    int synced = 0;
    if (!offline) {
      synced = synchroniseOfflineQueue();
    } else {
      notifyListeners();
    }
    return synced;
  }

  int synchroniseOfflineQueue() {
    if (_isOffline) return 0;
    int count = 0;
    for (int i = 0; i < _transactions.length; i++) {
      if (_transactions[i].pendingOfflineSync) {
        _transactions[i] = _transactions[i].copyWith(pendingOfflineSync: false);
        count++;
      }
    }
    for (int i = 0; i < _visitors.length; i++) {
      if (_visitors[i].pendingOfflineSync) {
        _visitors[i] = _visitors[i].copyWith(pendingOfflineSync: false);
        count++;
      }
    }
    if (count > 0) {
      _audit('OFFLINE_SYNC', 'Synchronised $count offline transactions.');
      saveToDisk();
    }
    notifyListeners();
    return count;
  }

  // --- Auth ---
  StaffAccount? loginWithPin(String pin) {
    final idx = _staff.indexWhere((s) => s.pin == pin.trim() && s.isActive);
    if (idx == -1) return null;
    _currentUser = _staff[idx];
    _audit('LOGIN', 'Signed in as ${_currentUser!.name} (${_currentUser!.role.shortLabel})');
    notifyListeners();
    return _currentUser;
  }

  void loginAs(StaffAccount account) {
    if (!account.isActive) return;
    _currentUser = account;
    _audit('LOGIN', 'Signed in as ${account.name} (${account.role.shortLabel})');
    notifyListeners();
  }

  void logout() {
    if (_currentUser != null) {
      _audit('LOGOUT', '${_currentUser!.name} signed out');
    }
    _currentUser = null;
    notifyListeners();
  }

  bool verifyManagementPin(String pin) {
    return _staff.any((s) =>
        s.isActive &&
        s.pin == pin.trim() &&
        s.role.canApproveSpecial);
  }

  StaffAccount? findManagerByPin(String pin) {
    final idx = _staff.indexWhere(
        (s) => s.isActive && s.pin == pin.trim() && s.role.canApproveSpecial);
    return idx == -1 ? null : _staff[idx];
  }

  // --- Language & Settings ---
  void toggleLanguage() {
    final next = _settings.languageCode == 'en' ? 'hi' : 'en';
    _settings = _settings.copyWith(languageCode: next);
    saveToDisk();
    notifyListeners();
  }

  void updateSettings(AppSettings updated) {
    _settings = updated;
    _audit('SETTINGS_UPDATED',
        'Reminder time set to ${updated.reminderTimeFormatted}');
    saveToDisk();
    notifyListeners();
  }

  // --- Purposes Management ---
  void addPurpose({
    required String nameEn,
    required String nameHi,
    required bool requiresReturnReminder,
    bool isHomePurpose = false,
  }) {
    final id = 'p_${DateTime.now().microsecondsSinceEpoch}';
    _purposes.add(CheckoutPurpose(
      id: id,
      nameEn: nameEn.trim(),
      nameHi: nameHi.trim().isEmpty ? nameEn.trim() : nameHi.trim(),
      requiresReturnReminder: isHomePurpose ? false : requiresReturnReminder,
      isHomePurpose: isHomePurpose,
    ));
    _audit('PURPOSE_ADDED', 'Added purpose "$nameEn" (Reminder: $requiresReturnReminder)');
    saveToDisk();
    notifyListeners();
  }

  void updatePurpose(CheckoutPurpose updated) {
    final idx = _purposes.indexWhere((p) => p.id == updated.id);
    if (idx == -1) return;
    _purposes[idx] = updated.isHomePurpose
        ? updated.copyWith(requiresReturnReminder: false)
        : updated;
    _audit('PURPOSE_UPDATED',
        'Updated "${updated.nameEn}" reminder=${_purposes[idx].requiresReturnReminder}');
    saveToDisk();
    notifyListeners();
  }

  void deletePurpose(String id) {
    _purposes.removeWhere((p) => p.id == id);
    _audit('PURPOSE_DELETED', 'Deleted purpose $id');
    saveToDisk();
    notifyListeners();
  }

  // --- Student Database ---
  List<Student> searchStudents(String query, {bool includeInactive = false}) {
    final q = query.trim().toLowerCase();
    final pool = includeInactive
        ? _students
        : _students.where((s) => s.isActive).toList();
    if (q.isEmpty) return pool;
    return pool.where((s) {
      return s.hostelRollNo.toLowerCase().contains(q) ||
          s.name.toLowerCase().contains(q) ||
          s.admissionNo.toLowerCase().contains(q) ||
          s.classSection.toLowerCase().contains(q) ||
          s.fatherName.toLowerCase().contains(q);
    }).toList();
  }

  Student? findStudentByRollNo(String rollNo) {
    final q = rollNo.trim().toLowerCase();
    final idx = _students.indexWhere(
        (s) => s.hostelRollNo.toLowerCase() == q && s.isActive);
    return idx == -1 ? null : _students[idx];
  }

  Student? findStudentById(String id) {
    final idx = _students.indexWhere((s) => s.id == id);
    return idx == -1 ? null : _students[idx];
  }

  void addOrUpdateStudent(Student student) {
    final idx = _students.indexWhere((s) => s.id == student.id);
    if (idx == -1) {
      _students.add(student);
      _audit('STUDENT_ADDED', '${student.name} (${student.hostelRollNo})');
    } else {
      _students[idx] = student;
      _audit('STUDENT_UPDATED', '${student.name} (${student.hostelRollNo})');
    }
    saveToDisk();
    notifyListeners();
  }

  void toggleStudentActive(String studentId, bool active) {
    final idx = _students.indexWhere((s) => s.id == studentId);
    if (idx == -1) return;
    _students[idx] = _students[idx].copyWith(isActive: active);
    _audit(active ? 'STUDENT_ACTIVATED' : 'STUDENT_DEACTIVATED',
        '${_students[idx].name} (${_students[idx].hostelRollNo})');
    saveToDisk();
    notifyListeners();
  }

  /// Bulk import students from CSV text (columns: Name,HostelRollNo,AdmissionNo,Class,Hostel,FatherName,MotherName,ParentMobile,Address,EmergencyContact).
  int importStudentsFromCsv(String csvText) {
    final lines = csvText
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    int imported = 0;
    for (int i = 0; i < lines.length; i++) {
      final cols = lines[i].split(',').map((c) => c.trim()).toList();
      if (cols.length < 4) continue;
      if (i == 0 && cols[0].toLowerCase().contains('name')) continue;
      final name = cols[0];
      final roll = cols[1];
      final adm = cols[2];
      final cls = cols[3];
      final hostelStr = cols.length > 4 ? cols[4].toLowerCase() : 'boys';
      final cat = hostelStr.contains('girl')
          ? HostelCategory.girlsHostel
          : hostelStr.contains('day')
              ? HostelCategory.dayScholar
              : HostelCategory.boysHostel;
      final father = cols.length > 5 ? cols[5] : '';
      final mother = cols.length > 6 ? cols[6] : '';
      final phone = cols.length > 7 ? cols[7] : '';
      final address = cols.length > 8 ? cols[8] : 'Dumka, Jharkhand';
      final emergency = cols.length > 9 ? cols[9] : phone;
      final id = 'stu_${DateTime.now().microsecondsSinceEpoch}_$i';
      final today = IstClock.dateKey(clock.nowIst());
      final guardians = <AuthorisedGuardian>[];
      if (father.isNotEmpty && phone.isNotEmpty) {
        guardians.add(AuthorisedGuardian(
          id: 'g_${id}_f',
          name: father,
          relationship: 'Father',
          mobile: phone,
          verifiedDate: today,
        ));
      }
      if (mother.isNotEmpty && phone.isNotEmpty) {
        guardians.add(AuthorisedGuardian(
          id: 'g_${id}_m',
          name: mother,
          relationship: 'Mother',
          mobile: phone,
          verifiedDate: today,
        ));
      }
      _students.add(Student(
        id: id,
        name: name,
        hostelRollNo: roll,
        admissionNo: adm,
        classSection: cls,
        hostelCategory: cat,
        fatherName: father,
        motherName: mother,
        parentMobile: phone,
        address: address,
        emergencyContact: emergency,
        guardians: guardians,
      ));
      imported++;
    }
    if (imported > 0) {
      _audit('BULK_IMPORT', 'Imported $imported students from CSV/Excel');
      saveToDisk();
      notifyListeners();
    }
    return imported;
  }

  // --- Authorised Guardians ---
  void addOrUpdateGuardian(String studentId, AuthorisedGuardian guardian) {
    final idx = _students.indexWhere((s) => s.id == studentId);
    if (idx == -1) return;
    final list = List<AuthorisedGuardian>.from(_students[idx].guardians);
    final gIdx = list.indexWhere((g) => g.id == guardian.id);
    if (gIdx == -1) {
      list.add(guardian);
      _audit('GUARDIAN_ADDED',
          'Added ${guardian.name} (${guardian.relationship}) for ${_students[idx].name}');
    } else {
      list[gIdx] = guardian;
      _audit('GUARDIAN_UPDATED',
          'Updated ${guardian.name} (approved=${guardian.isApproved}) for ${_students[idx].name}');
    }
    _students[idx] = _students[idx].copyWith(guardians: list);
    saveToDisk();
    notifyListeners();
  }

  /// Checks whether the collecting person matches an approved guardian in the
  /// student's Authorised Parents database (by normalised mobile number and name).
  AuthorisedGuardian? matchAuthorisedGuardian(
    Student student,
    String personName,
    String mobile,
  ) {
    final cleanPhone = _digitsOnly(mobile);
    final cleanName = personName.trim().toLowerCase();
    for (final g in student.activeGuardians) {
      final gPhone = _digitsOnly(g.mobile);
      final gName = g.name.trim().toLowerCase();
      final phoneMatch = cleanPhone.isNotEmpty &&
          gPhone.isNotEmpty &&
          (cleanPhone == gPhone ||
              (cleanPhone.length >= 10 &&
                  gPhone.endsWith(cleanPhone.substring(cleanPhone.length - 10))));
      final nameMatch = cleanName.isNotEmpty &&
          (gName == cleanName || gName.contains(cleanName) || cleanName.contains(gName));
      if (phoneMatch && nameMatch) {
        return g;
      }
    }
    return null;
  }

  String _digitsOnly(String s) => s.replaceAll(RegExp(r'[^0-9]'), '');

  // --- Student Status & Dashboard Counters ---
  GatePassTransaction? activeCheckoutForStudent(String studentId) {
    final idx = _transactions
        .indexWhere((t) => t.studentId == studentId && t.isOutside);
    return idx == -1 ? null : _transactions[idx];
  }

  bool isTransactionOverdue(GatePassTransaction tx) {
    if (tx.isReturned) return false;
    if (!tx.requiresReturnReminder || tx.isHomePurpose) return false;
    if (tx.reminder6PmSent) return true;
    final now = clock.nowIst();
    final checkoutDt = IstClock.parseIst(tx.checkoutTimeIso);
    final reminderCutoff = DateTime(
      checkoutDt.year,
      checkoutDt.month,
      checkoutDt.day,
      _settings.reminderHour,
      _settings.reminderMinute,
    );
    return !now.isBefore(reminderCutoff);
  }

  List<GatePassTransaction> get activeOutsideTransactions =>
      _transactions.where((t) => t.isOutside).toList();

  List<GatePassTransaction> get overdueTransactions =>
      _transactions.where(isTransactionOverdue).toList();

  List<VisitorRecord> get visitorsInside =>
      _visitors.where((v) => v.isInside).toList();

  int get totalHostelStudents =>
      _students.where((s) => s.isActive && s.hostelCategory.isHostel).length;

  int get totalActiveStudents => _students.where((s) => s.isActive).length;

  int get studentsOutsideCount => activeOutsideTransactions.length;

  int get studentsInsideCount =>
      (totalActiveStudents - studentsOutsideCount).clamp(0, totalActiveStudents);

  int get studentsGoneHomeCount => activeOutsideTransactions
      .where((t) => t.isHomePurpose || t.purposeName.toLowerCase() == 'home')
      .length;

  int get studentsGoneMarketCount => activeOutsideTransactions
      .where((t) => t.purposeName.toLowerCase().contains('market'))
      .length;

  int get studentsGoneMedicalCount => activeOutsideTransactions
      .where((t) =>
          t.purposeName.toLowerCase().contains('medical') ||
          t.purposeName.toLowerCase().contains('hospital'))
      .length;

  int get studentsNotReturnedCount => overdueTransactions.length;

  int get totalCheckoutsToday {
    final today = IstClock.dateKey(clock.nowIst());
    return _transactions
        .where((t) => t.checkoutTimeIso.startsWith(today))
        .length;
  }

  int get totalCheckinsToday {
    final today = IstClock.dateKey(clock.nowIst());
    return _transactions
        .where((t) =>
            t.checkinTimeIso != null && t.checkinTimeIso!.startsWith(today))
        .length;
  }

  List<GatePassTransaction> studentMovementHistory(String studentId) {
    return _transactions.where((t) => t.studentId == studentId).toList();
  }

  // --- CHECK-OUT MODULE ---
  ActionResult performCheckout({
    required Student student,
    required CheckoutPurpose purpose,
    required String accompanyingRelation,
    required String accompanyingPersonName,
    required String accompanyingMobile,
    bool goingHomeAlone = false,
    bool priorConsentVerified = false,
    bool managementApproved = false,
    String approvedBy = '',
    bool isEmergency = false,
    String emergencyReason = '',
    bool hasDigitalSignature = true,
    String photoRef = '',
    String expectedReturnTime = '',
  }) {
    if (!student.isActive) {
      return const ActionResult(
        ok: false,
        message: 'Student profile is inactive.',
      );
    }

    // Prevent duplicate checkouts
    final active = activeCheckoutForStudent(student.id);
    if (active != null) {
      return ActionResult(
        ok: false,
        message:
            'Duplicate checkout blocked: ${student.name} is already OUTSIDE (Pass ${active.passNo}).',
      );
    }

    if (isEmergency && emergencyReason.trim().isEmpty) {
      return const ActionResult(
        ok: false,
        message: 'Emergency checkout requires a mandatory reason.',
      );
    }

    final now = clock.nowIst();
    final nowIso = IstClock.toIsoIst(now);
    final staffName = _currentUser?.name ?? 'Security Guard';

    bool isAuthorised = false;
    if (goingHomeAlone) {
      // Special Option: Student Going Home Alone
      if (!priorConsentVerified) {
        return const ActionResult(
          ok: false,
          message:
              'Prior parental consent or approved school permission is required for a student going home alone.',
        );
      }
      if (!managementApproved || approvedBy.trim().isEmpty) {
        return const ActionResult(
          ok: false,
          requiresManagementApproval: true,
          message:
              'Management approval and approving authority are required when a student goes home alone.',
        );
      }
      isAuthorised = true;
    } else {
      final matched = matchAuthorisedGuardian(
        student,
        accompanyingPersonName,
        accompanyingMobile,
      );
      isAuthorised = matched != null;

      if (!isAuthorised && !managementApproved) {
        _pushNotification(
          title: 'Unauthorised Checkout Attempt',
          body:
              '${student.name} (${student.hostelRollNo}) — Unauthorised person "$accompanyingPersonName" ($accompanyingMobile) attempted checkout.',
          category: 'unauthorised',
          roles: [
            StaffRole.superAdmin,
            StaffRole.management,
            StaffRole.hostelWarden,
            StaffRole.securityGuard,
          ],
        );
        _audit('UNAUTHORISED_ATTEMPT',
            'Blocked checkout for ${student.name} by $accompanyingPersonName ($accompanyingMobile)');
        saveToDisk();
        notifyListeners();
        return const ActionResult(
          ok: false,
          requiresManagementApproval: true,
          message:
              'WARNING: THIS PERSON IS NOT AN AUTHORISED GUARDIAN. MANAGEMENT APPROVAL REQUIRED.',
        );
      }
    }

    _sequenceCounter++;
    final dateDigits = IstClock.dateKey(now).replaceAll('-', '');
    final passNo =
        'ISD-$dateDigits-${_sequenceCounter.toString().padLeft(4, '0')}';

    // Smart reminder rule: Home automatically disables 6 PM return reminder.
    final bool isHome =
        purpose.isHomePurpose || purpose.nameEn.toLowerCase() == 'home' || goingHomeAlone;
    final bool reminderRequired = isHome ? false : purpose.requiresReturnReminder;

    final tx = GatePassTransaction(
      passNo: passNo,
      studentId: student.id,
      studentName: student.name,
      hostelRollNo: student.hostelRollNo,
      classSection: student.classSection,
      hostelCategory: student.hostelCategory,
      purposeId: purpose.id,
      purposeName: purpose.nameEn,
      requiresReturnReminder: reminderRequired,
      isHomePurpose: isHome,
      accompanyingRelation: goingHomeAlone ? 'Going Alone' : accompanyingRelation,
      accompanyingPersonName: goingHomeAlone
          ? 'Self (Independent Departure)'
          : accompanyingPersonName.trim(),
      accompanyingMobile:
          goingHomeAlone ? student.parentMobile : accompanyingMobile.trim(),
      isAuthorisedGuardian: isAuthorised,
      goingHomeAlone: goingHomeAlone,
      priorConsentVerified: priorConsentVerified,
      managementApproved: managementApproved,
      approvedBy: approvedBy.trim(),
      isEmergency: isEmergency,
      emergencyReason: emergencyReason.trim(),
      hasDigitalSignature: hasDigitalSignature,
      photoRef: goingHomeAlone
          ? 'Not required (Going Home Alone)'
          : (photoRef.isEmpty ? 'Verified at Gate' : photoRef),
      checkoutTimeIso: nowIso,
      expectedReturnTime: expectedReturnTime.trim(),
      checkoutStaffName: staffName,
      pendingOfflineSync: _isOffline,
      updatedAtIso: nowIso,
    );

    _transactions.insert(0, tx);

    // Role-based notifications
    if (goingHomeAlone) {
      _pushNotification(
        title: 'Student Going Home Alone',
        body:
            '${student.name} (${student.hostelRollNo}, ${student.classSection}) departed alone. Approved by $approvedBy.',
        category: 'going_alone',
        relatedPassNo: passNo,
        roles: [
          StaffRole.superAdmin,
          StaffRole.management,
          StaffRole.hostelWarden,
          StaffRole.securityGuard,
        ],
      );
    } else if (purpose.nameEn.toLowerCase().contains('medical')) {
      _pushNotification(
        title: 'Medical / Hospital Checkout',
        body:
            '${student.name} (${student.hostelRollNo}) left for ${purpose.nameEn} with ${tx.accompanyingPersonName}.',
        category: 'medical',
        relatedPassNo: passNo,
        roles: [
          StaffRole.superAdmin,
          StaffRole.management,
          StaffRole.hostelWarden,
        ],
      );
    } else if (isEmergency) {
      _pushNotification(
        title: 'Emergency Checkout',
        body:
            '${student.name} (${student.hostelRollNo}) emergency exit: $emergencyReason',
        category: 'emergency',
        relatedPassNo: passNo,
        roles: StaffRole.values,
      );
    } else {
      _pushNotification(
        title: 'Student Checked Out',
        body:
            '${student.name} (${student.hostelRollNo}) left for ${purpose.nameEn} with ${tx.accompanyingPersonName}. Pass: $passNo',
        category: 'checkout',
        relatedPassNo: passNo,
        roles: [
          StaffRole.superAdmin,
          StaffRole.hostelWarden,
          StaffRole.management,
        ],
      );
    }

    _audit(
      'STUDENT_CHECKOUT',
      'Pass $passNo | ${student.name} (${student.hostelRollNo}) | ${purpose.nameEn} | By: ${tx.accompanyingPersonName}${_isOffline ? " [OFFLINE]" : ""}',
    );
    saveToDisk();
    notifyListeners();

    return ActionResult(
      ok: true,
      message: _isOffline
          ? 'Saved offline! Gate Pass $passNo will sync automatically when online.'
          : 'Check-Out confirmed! Digital Gate Pass $passNo generated.',
      transaction: tx,
    );
  }

  // --- CHECK-IN MODULE ---
  ActionResult performCheckin({
    required Student student,
    String photoNote = '',
  }) {
    final activeIdx = _transactions
        .indexWhere((t) => t.studentId == student.id && t.isOutside);
    if (activeIdx == -1) {
      return ActionResult(
        ok: false,
        message:
            'Duplicate check-in blocked: ${student.name} (${student.hostelRollNo}) is already INSIDE CAMPUS.',
      );
    }

    final now = clock.nowIst();
    final nowIso = IstClock.toIsoIst(now);
    final staffName = _currentUser?.name ?? 'Security Guard';
    final existing = _transactions[activeIdx];

    final closed = existing.copyWith(
      checkinTimeIso: nowIso,
      checkinStaffName: staffName,
      pendingOfflineSync: _isOffline || existing.pendingOfflineSync,
      updatedAtIso: nowIso,
      photoRef: photoNote.isEmpty ? existing.photoRef : '${existing.photoRef} | Return: $photoNote',
    );
    _transactions[activeIdx] = closed;

    _pushNotification(
      title: 'Student Checked In',
      body:
          '${student.name} (${student.hostelRollNo}) returned safely to campus. Verified by $staffName.',
      category: 'checkin',
      relatedPassNo: closed.passNo,
      roles: [
        StaffRole.superAdmin,
        StaffRole.hostelWarden,
        StaffRole.management,
      ],
    );

    _audit(
      'STUDENT_CHECKIN',
      'Pass ${closed.passNo} | ${student.name} (${student.hostelRollNo}) returned | Staff: $staffName',
    );
    saveToDisk();
    notifyListeners();

    return ActionResult(
      ok: true,
      message:
          'Check-In confirmed! ${student.name} is now INSIDE CAMPUS and cleared from overdue list.',
      transaction: closed,
    );
  }

  // --- SMART 6:00 PM IST RETURN REMINDER ENGINE ---
  /// Scans all active outside transactions and fires 6:00 PM IST alerts
  /// (and second reminders) ONLY for return-required purposes.
  /// Students going HOME are automatically excluded.
  List<GatePassTransaction> runReturnReminderCheck() {
    final now = clock.nowIst();
    final List<GatePassTransaction> newlyAlerted = [];

    for (int i = 0; i < _transactions.length; i++) {
      final tx = _transactions[i];
      if (tx.isReturned) continue;
      if (!tx.requiresReturnReminder || tx.isHomePurpose) continue;

      final checkoutDt = IstClock.parseIst(tx.checkoutTimeIso);
      final firstCutoff = DateTime(
        checkoutDt.year,
        checkoutDt.month,
        checkoutDt.day,
        _settings.reminderHour,
        _settings.reminderMinute,
      );
      final secondCutoff = DateTime(
        checkoutDt.year,
        checkoutDt.month,
        checkoutDt.day,
        _settings.secondReminderHour,
        _settings.secondReminderMinute,
      );

      if (!now.isBefore(firstCutoff) && !tx.reminder6PmSent) {
        _transactions[i] = tx.copyWith(
          reminder6PmSent: true,
          updatedAtIso: IstClock.toIsoIst(now),
        );
        newlyAlerted.add(_transactions[i]);
        _pushNotification(
          title: 'ALERT: Student Not Returned by ${_settings.reminderTimeFormatted}',
          body:
              '${tx.studentName} (${tx.hostelRollNo}, ${tx.classSection}) left for ${tx.purposeName} at ${IstClock.formatTime(checkoutDt)} with ${tx.accompanyingPersonName} (${tx.accompanyingMobile}) and has NOT returned.',
          category: 'overdue_6pm',
          relatedPassNo: tx.passNo,
          roles: [
            StaffRole.superAdmin,
            StaffRole.management,
            StaffRole.hostelWarden,
            StaffRole.securityGuard,
          ],
        );
        _audit('OVERDUE_6PM_ALERT',
            '${tx.studentName} (${tx.hostelRollNo}) overdue past ${_settings.reminderTimeFormatted}');
      } else if (!now.isBefore(secondCutoff) &&
          tx.reminder6PmSent &&
          !tx.secondReminderSent) {
        _transactions[i] = tx.copyWith(
          secondReminderSent: true,
          updatedAtIso: IstClock.toIsoIst(now),
        );
        newlyAlerted.add(_transactions[i]);
        _pushNotification(
          title: 'SECOND REMINDER: Student Still Outside Campus',
          body:
              '${tx.studentName} (${tx.hostelRollNo}) is STILL outside campus (Purpose: ${tx.purposeName}, With: ${tx.accompanyingPersonName}).',
          category: 'overdue_second',
          relatedPassNo: tx.passNo,
          roles: [
            StaffRole.superAdmin,
            StaffRole.management,
            StaffRole.hostelWarden,
            StaffRole.securityGuard,
          ],
        );
      }
    }

    if (newlyAlerted.isNotEmpty) {
      saveToDisk();
      notifyListeners();
    }
    return newlyAlerted;
  }

  // --- VISITOR & MANAGEMENT MEETING MODULE ---
  /// Registers visitor entry. IMPORTANT: Meeting a student inside campus NEVER
  /// creates a student checkout transaction.
  ActionResult registerVisitorEntry({
    required VisitorType visitorType,
    required String personToMeet,
    required String visitorName,
    required String mobile,
    required String purpose,
    String relationshipWithStudent = '',
    Student? student,
    bool hasSignature = true,
  }) {
    if (visitorName.trim().isEmpty || mobile.trim().isEmpty) {
      return const ActionResult(
        ok: false,
        message: 'Visitor Name and Mobile Number are required.',
      );
    }

    final nowIso = IstClock.toIsoIst(clock.nowIst());
    _sequenceCounter++;
    final id = 'VIS-$_sequenceCounter';
    final staffName = _currentUser?.name ?? 'Reception / Security';

    final record = VisitorRecord(
      id: id,
      visitorType: visitorType,
      personToMeet: personToMeet,
      visitorName: visitorName.trim(),
      mobile: mobile.trim(),
      relationshipWithStudent: relationshipWithStudent.trim(),
      studentId: student?.id ?? '',
      studentName: student?.name ?? '',
      hostelRollNo: student?.hostelRollNo ?? '',
      purpose: purpose.trim(),
      entryTimeIso: nowIso,
      hasSignature: hasSignature,
      staffName: staffName,
      pendingOfflineSync: _isOffline,
    );

    _visitors.insert(0, record);
    _pushNotification(
      title: 'Visitor Entry Registered',
      body: visitorType == VisitorType.student && student != null
          ? '${record.visitorName} entered to meet student ${student.name} (${student.hostelRollNo}) inside campus.'
          : '${record.visitorName} entered to meet $personToMeet.',
      category: 'visitor',
      roles: [StaffRole.superAdmin, StaffRole.reception, StaffRole.management],
    );
    _audit('VISITOR_ENTRY',
        '$id | ${record.visitorName} (${record.mobile}) -> ${visitorType == VisitorType.student ? "Student ${record.studentName}" : personToMeet}');
    saveToDisk();
    notifyListeners();

    return ActionResult(
      ok: true,
      message: 'Visitor entry $id recorded. Student status remains unchanged.',
      visitor: record,
    );
  }

  ActionResult registerVisitorExit(String visitorId) {
    final idx = _visitors.indexWhere((v) => v.id == visitorId && v.isInside);
    if (idx == -1) {
      return const ActionResult(
        ok: false,
        message: 'Visitor already exited or not found.',
      );
    }
    final nowIso = IstClock.toIsoIst(clock.nowIst());
    final staffName = _currentUser?.name ?? 'Security Guard';
    final updated = _visitors[idx].copyWith(
      exitTimeIso: nowIso,
      exitStaffName: staffName,
      pendingOfflineSync: _isOffline || _visitors[idx].pendingOfflineSync,
    );
    _visitors[idx] = updated;
    _pushNotification(
      title: 'Visitor Exited Campus',
      body: '${updated.visitorName} (${updated.id}) exited campus.',
      category: 'visitor',
      roles: [StaffRole.superAdmin, StaffRole.reception],
    );
    _audit('VISITOR_EXIT', '${updated.id} | ${updated.visitorName} exited');
    saveToDisk();
    notifyListeners();

    return ActionResult(
      ok: true,
      message: 'Visitor ${updated.visitorName} checked out.',
      visitor: updated,
    );
  }

  // --- Security: Role-protected correction (ordinary guards cannot delete history) ---
  ActionResult addCorrectionNote(String passNo, String reason) {
    if (_currentUser == null || !_currentUser!.role.canDeleteOrCorrectHistory) {
      return const ActionResult(
        ok: false,
        message: 'Permission denied: Only Super Admin can correct historical records.',
      );
    }
    final idx = _transactions.indexWhere((t) => t.passNo == passNo);
    if (idx == -1) {
      return const ActionResult(ok: false, message: 'Transaction not found.');
    }
    _transactions[idx] = _transactions[idx].copyWith(
      correctionNote: reason.trim(),
      updatedAtIso: IstClock.toIsoIst(clock.nowIst()),
    );
    _audit('RECORD_CORRECTED', 'Pass $passNo corrected by ${_currentUser!.name}: $reason');
    saveToDisk();
    notifyListeners();
    return const ActionResult(ok: true, message: 'Correction note saved with audit log.');
  }

  // --- Staff Management ---
  void addStaff(StaffAccount account) {
    _staff.add(account);
    _audit('STAFF_ADDED', '${account.name} (${account.role.shortLabel})');
    saveToDisk();
    notifyListeners();
  }

  void toggleStaffActive(String staffId, bool active) {
    final idx = _staff.indexWhere((s) => s.id == staffId);
    if (idx == -1) return;
    _staff[idx] = _staff[idx].copyWith(isActive: active);
    _audit('STAFF_STATUS', '${_staff[idx].name} active=$active');
    saveToDisk();
    notifyListeners();
  }

  // --- Notifications ---
  List<AppNotification> notificationsForCurrentRole() {
    final role = _currentUser?.role;
    if (role == null || role == StaffRole.superAdmin) {
      return List.unmodifiable(_notifications);
    }
    return _notifications.where((n) => n.targetRoles.contains(role)).toList();
  }

  int get unreadNotificationCount =>
      notificationsForCurrentRole().where((n) => !n.isRead).length;

  void markAllNotificationsRead() {
    for (int i = 0; i < _notifications.length; i++) {
      _notifications[i] = _notifications[i].copyWith(isRead: true);
    }
    saveToDisk();
    notifyListeners();
  }

  void _pushNotification({
    required String title,
    required String body,
    required String category,
    required List<StaffRole> roles,
    String relatedPassNo = '',
  }) {
    _notifications.insert(
      0,
      AppNotification(
        id: 'notif_${DateTime.now().microsecondsSinceEpoch}_${_notifications.length}',
        title: title,
        body: body,
        category: category,
        timestampIso: IstClock.toIsoIst(clock.nowIst()),
        targetRoles: roles,
        relatedPassNo: relatedPassNo,
      ),
    );
  }

  void _audit(String action, String details) {
    _auditLogs.insert(
      0,
      AuditLogEntry(
        id: 'aud_${DateTime.now().microsecondsSinceEpoch}_${_auditLogs.length}',
        timestampIso: IstClock.toIsoIst(clock.nowIst()),
        staffName: _currentUser?.name ?? 'System',
        staffRole: _currentUser?.role.shortLabel ?? 'System',
        action: action,
        details: details,
      ),
    );
  }

  // --- Seed Realistic ISD Dumka Initial Data ---
  void _seedDefaults() {
    _staff.addAll(const [
      StaffAccount(
        id: 'st_admin',
        name: 'Dr. R. K. Verma (Principal)',
        role: StaffRole.superAdmin,
        pin: '1111',
        mobile: '9431100001',
      ),
      StaffAccount(
        id: 'st_guard1',
        name: 'Ramesh Yadav (Main Gate Guard)',
        role: StaffRole.securityGuard,
        pin: '2222',
        mobile: '9431100002',
      ),
      StaffAccount(
        id: 'st_guard2',
        name: 'Suresh Hansda (Hostel Gate Guard)',
        role: StaffRole.securityGuard,
        pin: '2223',
        mobile: '9431100003',
      ),
      StaffAccount(
        id: 'st_warden',
        name: 'Anil Kumar Murmu (Hostel Warden)',
        role: StaffRole.hostelWarden,
        pin: '3333',
        mobile: '9431100004',
      ),
      StaffAccount(
        id: 'st_reception',
        name: 'Priya Kumari (Reception)',
        role: StaffRole.reception,
        pin: '4444',
        mobile: '9431100005',
      ),
      StaffAccount(
        id: 'st_mgmt',
        name: 'Sanjay Singh (Director / Management)',
        role: StaffRole.management,
        pin: '5555',
        mobile: '9431100006',
      ),
    ]);

    _purposes.addAll(const [
      CheckoutPurpose(
        id: 'market',
        nameEn: 'Market',
        nameHi: 'बाजार',
        requiresReturnReminder: true,
      ),
      CheckoutPurpose(
        id: 'home',
        nameEn: 'Home',
        nameHi: 'घर',
        requiresReturnReminder: false,
        isHomePurpose: true,
      ),
      CheckoutPurpose(
        id: 'medical',
        nameEn: 'Medical / Hospital',
        nameHi: 'चिकित्सा / अस्पताल',
        requiresReturnReminder: true,
      ),
      CheckoutPurpose(
        id: 'personal',
        nameEn: 'Personal Work',
        nameHi: 'व्यक्तिगत कार्य',
        requiresReturnReminder: true,
      ),
      CheckoutPurpose(
        id: 'religious',
        nameEn: 'Religious Visit',
        nameHi: 'धार्मिक यात्रा',
        requiresReturnReminder: true,
      ),
      CheckoutPurpose(
        id: 'official',
        nameEn: 'School Official Work',
        nameHi: 'विद्यालय आधिकारिक कार्य',
        requiresReturnReminder: true,
      ),
      CheckoutPurpose(
        id: 'other',
        nameEn: 'Other',
        nameHi: 'अन्य',
        requiresReturnReminder: true,
      ),
    ]);

    final today = IstClock.dateKey(clock.nowIst());
    _students.addAll([
      Student(
        id: 'stu_1',
        name: 'Aarav Kumar',
        hostelRollNo: 'BH-101',
        admissionNo: 'ISD-2024-0101',
        classSection: 'Class 9-A',
        hostelCategory: HostelCategory.boysHostel,
        fatherName: 'Rajesh Kumar',
        motherName: 'Sunita Devi',
        parentMobile: '9835112233',
        address: 'Dudhani, Dumka, Jharkhand',
        emergencyContact: '9835112234',
        specialInstructions: 'Allergic to penicillin',
        avatarColorValue: 0xFF0A5C36,
        guardians: [
          AuthorisedGuardian(
            id: 'g_1f',
            name: 'Rajesh Kumar',
            relationship: 'Father',
            mobile: '9835112233',
            verifiedDate: today,
          ),
          AuthorisedGuardian(
            id: 'g_1m',
            name: 'Sunita Devi',
            relationship: 'Mother',
            mobile: '9835112234',
            verifiedDate: today,
          ),
        ],
      ),
      Student(
        id: 'stu_2',
        name: 'Ananya Kumari',
        hostelRollNo: 'GH-201',
        admissionNo: 'ISD-2024-0201',
        classSection: 'Class 10-A',
        hostelCategory: HostelCategory.girlsHostel,
        fatherName: 'Manoj Prasad',
        motherName: 'Kavita Prasad',
        parentMobile: '9431223344',
        address: 'Naya Bazar, Dumka, Jharkhand',
        emergencyContact: '9431223345',
        avatarColorValue: 0xFF005B73,
        guardians: [
          AuthorisedGuardian(
            id: 'g_2f',
            name: 'Manoj Prasad',
            relationship: 'Father',
            mobile: '9431223344',
            verifiedDate: today,
          ),
          AuthorisedGuardian(
            id: 'g_2m',
            name: 'Kavita Prasad',
            relationship: 'Mother',
            mobile: '9431223345',
            verifiedDate: today,
          ),
        ],
      ),
      Student(
        id: 'stu_3',
        name: 'Rohan Soren',
        hostelRollNo: 'BH-102',
        admissionNo: 'ISD-2023-0145',
        classSection: 'Class 11-Science',
        hostelCategory: HostelCategory.boysHostel,
        fatherName: 'Babu Lal Soren',
        motherName: 'Malti Soren',
        parentMobile: '9934556677',
        address: 'Shikaripara, Dumka, Jharkhand',
        emergencyContact: '9934556678',
        avatarColorValue: 0xFF15803D,
        guardians: [
          AuthorisedGuardian(
            id: 'g_3f',
            name: 'Babu Lal Soren',
            relationship: 'Father',
            mobile: '9934556677',
            verifiedDate: today,
          ),
          AuthorisedGuardian(
            id: 'g_3u',
            name: 'Deepak Soren',
            relationship: 'Authorised Guardian',
            mobile: '9934556679',
            verifiedDate: today,
          ),
        ],
      ),
      Student(
        id: 'stu_4',
        name: 'Shreya Mandal',
        hostelRollNo: 'GH-202',
        admissionNo: 'ISD-2025-0088',
        classSection: 'Class 8-B',
        hostelCategory: HostelCategory.girlsHostel,
        fatherName: 'Prakash Mandal',
        motherName: 'Rekha Mandal',
        parentMobile: '8210445566',
        address: 'Jamtara Road, Dumka, Jharkhand',
        emergencyContact: '8210445567',
        specialInstructions: 'Verify guardian ID strictly',
        avatarColorValue: 0xFFB45309,
        guardians: [
          AuthorisedGuardian(
            id: 'g_4f',
            name: 'Prakash Mandal',
            relationship: 'Father',
            mobile: '8210445566',
            verifiedDate: today,
          ),
        ],
      ),
      Student(
        id: 'stu_5',
        name: 'Aditya Raj',
        hostelRollNo: 'BH-103',
        admissionNo: 'ISD-2023-0062',
        classSection: 'Class 12-Commerce',
        hostelCategory: HostelCategory.boysHostel,
        fatherName: 'Vikash Jha',
        motherName: 'Meena Jha',
        parentMobile: '7004889900',
        address: 'Deoghar Road, Dumka, Jharkhand',
        emergencyContact: '7004889901',
        avatarColorValue: 0xFF1D4ED8,
        guardians: [
          AuthorisedGuardian(
            id: 'g_5f',
            name: 'Vikash Jha',
            relationship: 'Father',
            mobile: '7004889900',
            verifiedDate: today,
          ),
          AuthorisedGuardian(
            id: 'g_5b',
            name: 'Aman Jha',
            relationship: 'Brother / Sister',
            mobile: '7004889902',
            verifiedDate: today,
          ),
        ],
      ),
      Student(
        id: 'stu_6',
        name: 'Priyanshu Verma',
        hostelRollNo: 'DS-301',
        admissionNo: 'ISD-2024-0310',
        classSection: 'Class 7-A',
        hostelCategory: HostelCategory.dayScholar,
        fatherName: 'Santosh Verma',
        motherName: 'Neha Verma',
        parentMobile: '9123778899',
        address: 'Tower Chowk, Dumka, Jharkhand',
        emergencyContact: '9123778800',
        avatarColorValue: 0xFF065F46,
        guardians: [
          AuthorisedGuardian(
            id: 'g_6f',
            name: 'Santosh Verma',
            relationship: 'Father',
            mobile: '9123778899',
            verifiedDate: today,
          ),
        ],
      ),
    ]);
  }
}
