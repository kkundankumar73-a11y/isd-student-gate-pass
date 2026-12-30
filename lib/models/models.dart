enum StaffRole {
  superAdmin,
  securityGuard,
  hostelWarden,
  reception,
  management,
}

extension StaffRoleX on StaffRole {
  String get labelEn {
    switch (this) {
      case StaffRole.superAdmin:
        return 'Super Admin (Principal / Director)';
      case StaffRole.securityGuard:
        return 'Security Guard';
      case StaffRole.hostelWarden:
        return 'Hostel Warden';
      case StaffRole.reception:
        return 'Reception Staff';
      case StaffRole.management:
        return 'Management';
    }
  }

  String get shortLabel {
    switch (this) {
      case StaffRole.superAdmin:
        return 'Principal / Admin';
      case StaffRole.securityGuard:
        return 'Security Guard';
      case StaffRole.hostelWarden:
        return 'Hostel Warden';
      case StaffRole.reception:
        return 'Reception';
      case StaffRole.management:
        return 'Management';
    }
  }

  bool get canManageSettings => this == StaffRole.superAdmin;
  bool get canManageStudents =>
      this == StaffRole.superAdmin || this == StaffRole.management;
  bool get canCheckoutCheckin =>
      this == StaffRole.superAdmin ||
      this == StaffRole.securityGuard ||
      this == StaffRole.management ||
      this == StaffRole.hostelWarden;
  bool get canRegisterVisitor =>
      this == StaffRole.superAdmin ||
      this == StaffRole.securityGuard ||
      this == StaffRole.reception ||
      this == StaffRole.management;
  bool get canApproveSpecial =>
      this == StaffRole.superAdmin || this == StaffRole.management;
  bool get canDownloadReports =>
      this == StaffRole.superAdmin ||
      this == StaffRole.management ||
      this == StaffRole.hostelWarden;
  bool get canDeleteOrCorrectHistory => this == StaffRole.superAdmin;
}

class StaffAccount {
  final String id;
  final String name;
  final StaffRole role;
  final String pin;
  final String mobile;
  final bool isActive;

  const StaffAccount({
    required this.id,
    required this.name,
    required this.role,
    required this.pin,
    required this.mobile,
    this.isActive = true,
  });

  StaffAccount copyWith({
    String? name,
    StaffRole? role,
    String? pin,
    String? mobile,
    bool? isActive,
  }) {
    return StaffAccount(
      id: id,
      name: name ?? this.name,
      role: role ?? this.role,
      pin: pin ?? this.pin,
      mobile: mobile ?? this.mobile,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'role': role.name,
        'pin': pin,
        'mobile': mobile,
        'isActive': isActive,
      };

  factory StaffAccount.fromJson(Map<String, dynamic> j) => StaffAccount(
        id: j['id'] as String,
        name: j['name'] as String,
        role: StaffRole.values.firstWhere(
          (r) => r.name == j['role'],
          orElse: () => StaffRole.securityGuard,
        ),
        pin: j['pin'] as String,
        mobile: (j['mobile'] as String?) ?? '',
        isActive: (j['isActive'] as bool?) ?? true,
      );
}

class AuthorisedGuardian {
  final String id;
  final String name;
  final String relationship;
  final String mobile;
  final bool isApproved;
  final bool isTemporary;
  final String verifiedDate;
  final String validUntil;
  final String notes;

  const AuthorisedGuardian({
    required this.id,
    required this.name,
    required this.relationship,
    required this.mobile,
    this.isApproved = true,
    this.isTemporary = false,
    required this.verifiedDate,
    this.validUntil = 'Permanent',
    this.notes = '',
  });

  AuthorisedGuardian copyWith({
    String? name,
    String? relationship,
    String? mobile,
    bool? isApproved,
    bool? isTemporary,
    String? verifiedDate,
    String? validUntil,
    String? notes,
  }) {
    return AuthorisedGuardian(
      id: id,
      name: name ?? this.name,
      relationship: relationship ?? this.relationship,
      mobile: mobile ?? this.mobile,
      isApproved: isApproved ?? this.isApproved,
      isTemporary: isTemporary ?? this.isTemporary,
      verifiedDate: verifiedDate ?? this.verifiedDate,
      validUntil: validUntil ?? this.validUntil,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'relationship': relationship,
        'mobile': mobile,
        'isApproved': isApproved,
        'isTemporary': isTemporary,
        'verifiedDate': verifiedDate,
        'validUntil': validUntil,
        'notes': notes,
      };

  factory AuthorisedGuardian.fromJson(Map<String, dynamic> j) =>
      AuthorisedGuardian(
        id: j['id'] as String,
        name: j['name'] as String,
        relationship: j['relationship'] as String,
        mobile: j['mobile'] as String,
        isApproved: (j['isApproved'] as bool?) ?? true,
        isTemporary: (j['isTemporary'] as bool?) ?? false,
        verifiedDate: (j['verifiedDate'] as String?) ?? '',
        validUntil: (j['validUntil'] as String?) ?? 'Permanent',
        notes: (j['notes'] as String?) ?? '',
      );
}

enum HostelCategory { boysHostel, girlsHostel, dayScholar }

extension HostelCategoryX on HostelCategory {
  String get label {
    switch (this) {
      case HostelCategory.boysHostel:
        return 'Boys Hostel';
      case HostelCategory.girlsHostel:
        return 'Girls Hostel';
      case HostelCategory.dayScholar:
        return 'Day Scholar';
    }
  }

  bool get isHostel => this != HostelCategory.dayScholar;
}

class Student {
  final String id;
  final String name;
  final String hostelRollNo;
  final String admissionNo;
  final String classSection;
  final HostelCategory hostelCategory;
  final String fatherName;
  final String motherName;
  final String parentMobile;
  final String address;
  final String emergencyContact;
  final String specialInstructions;
  final List<AuthorisedGuardian> guardians;
  final bool isActive;
  final int avatarColorValue;

  const Student({
    required this.id,
    required this.name,
    required this.hostelRollNo,
    required this.admissionNo,
    required this.classSection,
    required this.hostelCategory,
    required this.fatherName,
    required this.motherName,
    required this.parentMobile,
    required this.address,
    required this.emergencyContact,
    this.specialInstructions = '',
    this.guardians = const [],
    this.isActive = true,
    this.avatarColorValue = 0xFF0A5C36,
  });

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  List<AuthorisedGuardian> get activeGuardians =>
      guardians.where((g) => g.isApproved).toList();

  Student copyWith({
    String? name,
    String? hostelRollNo,
    String? admissionNo,
    String? classSection,
    HostelCategory? hostelCategory,
    String? fatherName,
    String? motherName,
    String? parentMobile,
    String? address,
    String? emergencyContact,
    String? specialInstructions,
    List<AuthorisedGuardian>? guardians,
    bool? isActive,
    int? avatarColorValue,
  }) {
    return Student(
      id: id,
      name: name ?? this.name,
      hostelRollNo: hostelRollNo ?? this.hostelRollNo,
      admissionNo: admissionNo ?? this.admissionNo,
      classSection: classSection ?? this.classSection,
      hostelCategory: hostelCategory ?? this.hostelCategory,
      fatherName: fatherName ?? this.fatherName,
      motherName: motherName ?? this.motherName,
      parentMobile: parentMobile ?? this.parentMobile,
      address: address ?? this.address,
      emergencyContact: emergencyContact ?? this.emergencyContact,
      specialInstructions: specialInstructions ?? this.specialInstructions,
      guardians: guardians ?? this.guardians,
      isActive: isActive ?? this.isActive,
      avatarColorValue: avatarColorValue ?? this.avatarColorValue,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'hostelRollNo': hostelRollNo,
        'admissionNo': admissionNo,
        'classSection': classSection,
        'hostelCategory': hostelCategory.name,
        'fatherName': fatherName,
        'motherName': motherName,
        'parentMobile': parentMobile,
        'address': address,
        'emergencyContact': emergencyContact,
        'specialInstructions': specialInstructions,
        'guardians': guardians.map((g) => g.toJson()).toList(),
        'isActive': isActive,
        'avatarColorValue': avatarColorValue,
      };

  factory Student.fromJson(Map<String, dynamic> j) => Student(
        id: j['id'] as String,
        name: j['name'] as String,
        hostelRollNo: j['hostelRollNo'] as String,
        admissionNo: j['admissionNo'] as String,
        classSection: j['classSection'] as String,
        hostelCategory: HostelCategory.values.firstWhere(
          (c) => c.name == j['hostelCategory'],
          orElse: () => HostelCategory.boysHostel,
        ),
        fatherName: (j['fatherName'] as String?) ?? '',
        motherName: (j['motherName'] as String?) ?? '',
        parentMobile: (j['parentMobile'] as String?) ?? '',
        address: (j['address'] as String?) ?? '',
        emergencyContact: (j['emergencyContact'] as String?) ?? '',
        specialInstructions: (j['specialInstructions'] as String?) ?? '',
        guardians: ((j['guardians'] as List?) ?? [])
            .map((e) => AuthorisedGuardian.fromJson(e as Map<String, dynamic>))
            .toList(),
        isActive: (j['isActive'] as bool?) ?? true,
        avatarColorValue: (j['avatarColorValue'] as int?) ?? 0xFF0A5C36,
      );
}

class CheckoutPurpose {
  final String id;
  final String nameEn;
  final String nameHi;
  final bool requiresReturnReminder;
  final bool isHomePurpose;

  const CheckoutPurpose({
    required this.id,
    required this.nameEn,
    required this.nameHi,
    required this.requiresReturnReminder,
    this.isHomePurpose = false,
  });

  CheckoutPurpose copyWith({
    String? nameEn,
    String? nameHi,
    bool? requiresReturnReminder,
    bool? isHomePurpose,
  }) {
    return CheckoutPurpose(
      id: id,
      nameEn: nameEn ?? this.nameEn,
      nameHi: nameHi ?? this.nameHi,
      requiresReturnReminder:
          requiresReturnReminder ?? this.requiresReturnReminder,
      isHomePurpose: isHomePurpose ?? this.isHomePurpose,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nameEn': nameEn,
        'nameHi': nameHi,
        'requiresReturnReminder': requiresReturnReminder,
        'isHomePurpose': isHomePurpose,
      };

  factory CheckoutPurpose.fromJson(Map<String, dynamic> j) => CheckoutPurpose(
        id: j['id'] as String,
        nameEn: j['nameEn'] as String,
        nameHi: (j['nameHi'] as String?) ?? (j['nameEn'] as String),
        requiresReturnReminder: (j['requiresReturnReminder'] as bool?) ?? true,
        isHomePurpose: (j['isHomePurpose'] as bool?) ?? false,
      );
}

class GatePassTransaction {
  final String passNo;
  final String studentId;
  final String studentName;
  final String hostelRollNo;
  final String classSection;
  final HostelCategory hostelCategory;
  final String purposeId;
  final String purposeName;
  final bool requiresReturnReminder;
  final bool isHomePurpose;
  final String accompanyingRelation;
  final String accompanyingPersonName;
  final String accompanyingMobile;
  final bool isAuthorisedGuardian;
  final bool goingHomeAlone;
  final bool priorConsentVerified;
  final bool managementApproved;
  final String approvedBy;
  final bool isEmergency;
  final String emergencyReason;
  final bool hasDigitalSignature;
  final String photoRef;
  final String checkoutTimeIso;
  final String expectedReturnTime;
  final String? checkinTimeIso;
  final String checkoutStaffName;
  final String checkinStaffName;
  final bool reminder6PmSent;
  final bool secondReminderSent;
  final bool pendingOfflineSync;
  final String updatedAtIso;
  final String correctionNote;

  const GatePassTransaction({
    required this.passNo,
    required this.studentId,
    required this.studentName,
    required this.hostelRollNo,
    required this.classSection,
    required this.hostelCategory,
    required this.purposeId,
    required this.purposeName,
    required this.requiresReturnReminder,
    this.isHomePurpose = false,
    required this.accompanyingRelation,
    required this.accompanyingPersonName,
    required this.accompanyingMobile,
    required this.isAuthorisedGuardian,
    this.goingHomeAlone = false,
    this.priorConsentVerified = false,
    this.managementApproved = false,
    this.approvedBy = '',
    this.isEmergency = false,
    this.emergencyReason = '',
    this.hasDigitalSignature = false,
    this.photoRef = '',
    required this.checkoutTimeIso,
    this.expectedReturnTime = '',
    this.checkinTimeIso,
    required this.checkoutStaffName,
    this.checkinStaffName = '',
    this.reminder6PmSent = false,
    this.secondReminderSent = false,
    this.pendingOfflineSync = false,
    required this.updatedAtIso,
    this.correctionNote = '',
  });

  bool get isReturned => checkinTimeIso != null && checkinTimeIso!.isNotEmpty;
  bool get isOutside => !isReturned;

  GatePassTransaction copyWith({
    String? checkinTimeIso,
    String? checkinStaffName,
    bool? reminder6PmSent,
    bool? secondReminderSent,
    bool? pendingOfflineSync,
    String? updatedAtIso,
    String? correctionNote,
    String? photoRef,
  }) {
    return GatePassTransaction(
      passNo: passNo,
      studentId: studentId,
      studentName: studentName,
      hostelRollNo: hostelRollNo,
      classSection: classSection,
      hostelCategory: hostelCategory,
      purposeId: purposeId,
      purposeName: purposeName,
      requiresReturnReminder: requiresReturnReminder,
      isHomePurpose: isHomePurpose,
      accompanyingRelation: accompanyingRelation,
      accompanyingPersonName: accompanyingPersonName,
      accompanyingMobile: accompanyingMobile,
      isAuthorisedGuardian: isAuthorisedGuardian,
      goingHomeAlone: goingHomeAlone,
      priorConsentVerified: priorConsentVerified,
      managementApproved: managementApproved,
      approvedBy: approvedBy,
      isEmergency: isEmergency,
      emergencyReason: emergencyReason,
      hasDigitalSignature: hasDigitalSignature,
      photoRef: photoRef ?? this.photoRef,
      checkoutTimeIso: checkoutTimeIso,
      expectedReturnTime: expectedReturnTime,
      checkinTimeIso: checkinTimeIso ?? this.checkinTimeIso,
      checkoutStaffName: checkoutStaffName,
      checkinStaffName: checkinStaffName ?? this.checkinStaffName,
      reminder6PmSent: reminder6PmSent ?? this.reminder6PmSent,
      secondReminderSent: secondReminderSent ?? this.secondReminderSent,
      pendingOfflineSync: pendingOfflineSync ?? this.pendingOfflineSync,
      updatedAtIso: updatedAtIso ?? this.updatedAtIso,
      correctionNote: correctionNote ?? this.correctionNote,
    );
  }

  Map<String, dynamic> toJson() => {
        'passNo': passNo,
        'studentId': studentId,
        'studentName': studentName,
        'hostelRollNo': hostelRollNo,
        'classSection': classSection,
        'hostelCategory': hostelCategory.name,
        'purposeId': purposeId,
        'purposeName': purposeName,
        'requiresReturnReminder': requiresReturnReminder,
        'isHomePurpose': isHomePurpose,
        'accompanyingRelation': accompanyingRelation,
        'accompanyingPersonName': accompanyingPersonName,
        'accompanyingMobile': accompanyingMobile,
        'isAuthorisedGuardian': isAuthorisedGuardian,
        'goingHomeAlone': goingHomeAlone,
        'priorConsentVerified': priorConsentVerified,
        'managementApproved': managementApproved,
        'approvedBy': approvedBy,
        'isEmergency': isEmergency,
        'emergencyReason': emergencyReason,
        'hasDigitalSignature': hasDigitalSignature,
        'photoRef': photoRef,
        'checkoutTimeIso': checkoutTimeIso,
        'expectedReturnTime': expectedReturnTime,
        'checkinTimeIso': checkinTimeIso,
        'checkoutStaffName': checkoutStaffName,
        'checkinStaffName': checkinStaffName,
        'reminder6PmSent': reminder6PmSent,
        'secondReminderSent': secondReminderSent,
        'pendingOfflineSync': pendingOfflineSync,
        'updatedAtIso': updatedAtIso,
        'correctionNote': correctionNote,
      };

  factory GatePassTransaction.fromJson(Map<String, dynamic> j) =>
      GatePassTransaction(
        passNo: j['passNo'] as String,
        studentId: j['studentId'] as String,
        studentName: j['studentName'] as String,
        hostelRollNo: j['hostelRollNo'] as String,
        classSection: j['classSection'] as String,
        hostelCategory: HostelCategory.values.firstWhere(
          (c) => c.name == j['hostelCategory'],
          orElse: () => HostelCategory.boysHostel,
        ),
        purposeId: j['purposeId'] as String,
        purposeName: j['purposeName'] as String,
        requiresReturnReminder: (j['requiresReturnReminder'] as bool?) ?? true,
        isHomePurpose: (j['isHomePurpose'] as bool?) ?? false,
        accompanyingRelation: (j['accompanyingRelation'] as String?) ?? '',
        accompanyingPersonName: (j['accompanyingPersonName'] as String?) ?? '',
        accompanyingMobile: (j['accompanyingMobile'] as String?) ?? '',
        isAuthorisedGuardian: (j['isAuthorisedGuardian'] as bool?) ?? false,
        goingHomeAlone: (j['goingHomeAlone'] as bool?) ?? false,
        priorConsentVerified: (j['priorConsentVerified'] as bool?) ?? false,
        managementApproved: (j['managementApproved'] as bool?) ?? false,
        approvedBy: (j['approvedBy'] as String?) ?? '',
        isEmergency: (j['isEmergency'] as bool?) ?? false,
        emergencyReason: (j['emergencyReason'] as String?) ?? '',
        hasDigitalSignature: (j['hasDigitalSignature'] as bool?) ?? false,
        photoRef: (j['photoRef'] as String?) ?? '',
        checkoutTimeIso: j['checkoutTimeIso'] as String,
        expectedReturnTime: (j['expectedReturnTime'] as String?) ?? '',
        checkinTimeIso: j['checkinTimeIso'] as String?,
        checkoutStaffName: (j['checkoutStaffName'] as String?) ?? '',
        checkinStaffName: (j['checkinStaffName'] as String?) ?? '',
        reminder6PmSent: (j['reminder6PmSent'] as bool?) ?? false,
        secondReminderSent: (j['secondReminderSent'] as bool?) ?? false,
        pendingOfflineSync: (j['pendingOfflineSync'] as bool?) ?? false,
        updatedAtIso:
            (j['updatedAtIso'] as String?) ?? (j['checkoutTimeIso'] as String),
        correctionNote: (j['correctionNote'] as String?) ?? '',
      );
}

enum VisitorType { management, student }

class VisitorRecord {
  final String id;
  final VisitorType visitorType;
  final String personToMeet;
  final String visitorName;
  final String mobile;
  final String relationshipWithStudent;
  final String studentId;
  final String studentName;
  final String hostelRollNo;
  final String purpose;
  final String entryTimeIso;
  final String? exitTimeIso;
  final bool hasSignature;
  final String staffName;
  final String exitStaffName;
  final bool pendingOfflineSync;

  const VisitorRecord({
    required this.id,
    required this.visitorType,
    required this.personToMeet,
    required this.visitorName,
    required this.mobile,
    this.relationshipWithStudent = '',
    this.studentId = '',
    this.studentName = '',
    this.hostelRollNo = '',
    required this.purpose,
    required this.entryTimeIso,
    this.exitTimeIso,
    this.hasSignature = false,
    required this.staffName,
    this.exitStaffName = '',
    this.pendingOfflineSync = false,
  });

  bool get isInside => exitTimeIso == null || exitTimeIso!.isEmpty;

  VisitorRecord copyWith({
    String? exitTimeIso,
    String? exitStaffName,
    bool? pendingOfflineSync,
  }) {
    return VisitorRecord(
      id: id,
      visitorType: visitorType,
      personToMeet: personToMeet,
      visitorName: visitorName,
      mobile: mobile,
      relationshipWithStudent: relationshipWithStudent,
      studentId: studentId,
      studentName: studentName,
      hostelRollNo: hostelRollNo,
      purpose: purpose,
      entryTimeIso: entryTimeIso,
      exitTimeIso: exitTimeIso ?? this.exitTimeIso,
      hasSignature: hasSignature,
      staffName: staffName,
      exitStaffName: exitStaffName ?? this.exitStaffName,
      pendingOfflineSync: pendingOfflineSync ?? this.pendingOfflineSync,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'visitorType': visitorType.name,
        'personToMeet': personToMeet,
        'visitorName': visitorName,
        'mobile': mobile,
        'relationshipWithStudent': relationshipWithStudent,
        'studentId': studentId,
        'studentName': studentName,
        'hostelRollNo': hostelRollNo,
        'purpose': purpose,
        'entryTimeIso': entryTimeIso,
        'exitTimeIso': exitTimeIso,
        'hasSignature': hasSignature,
        'staffName': staffName,
        'exitStaffName': exitStaffName,
        'pendingOfflineSync': pendingOfflineSync,
      };

  factory VisitorRecord.fromJson(Map<String, dynamic> j) => VisitorRecord(
        id: j['id'] as String,
        visitorType: VisitorType.values.firstWhere(
          (v) => v.name == j['visitorType'],
          orElse: () => VisitorType.management,
        ),
        personToMeet: (j['personToMeet'] as String?) ?? '',
        visitorName: j['visitorName'] as String,
        mobile: (j['mobile'] as String?) ?? '',
        relationshipWithStudent: (j['relationshipWithStudent'] as String?) ?? '',
        studentId: (j['studentId'] as String?) ?? '',
        studentName: (j['studentName'] as String?) ?? '',
        hostelRollNo: (j['hostelRollNo'] as String?) ?? '',
        purpose: (j['purpose'] as String?) ?? '',
        entryTimeIso: j['entryTimeIso'] as String,
        exitTimeIso: j['exitTimeIso'] as String?,
        hasSignature: (j['hasSignature'] as bool?) ?? false,
        staffName: (j['staffName'] as String?) ?? '',
        exitStaffName: (j['exitStaffName'] as String?) ?? '',
        pendingOfflineSync: (j['pendingOfflineSync'] as bool?) ?? false,
      );
}

class AppNotification {
  final String id;
  final String title;
  final String body;
  final String category;
  final String timestampIso;
  final List<StaffRole> targetRoles;
  final bool isRead;
  final String relatedPassNo;

  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.timestampIso,
    required this.targetRoles,
    this.isRead = false,
    this.relatedPassNo = '',
  });

  AppNotification copyWith({bool? isRead}) => AppNotification(
        id: id,
        title: title,
        body: body,
        category: category,
        timestampIso: timestampIso,
        targetRoles: targetRoles,
        isRead: isRead ?? this.isRead,
        relatedPassNo: relatedPassNo,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'category': category,
        'timestampIso': timestampIso,
        'targetRoles': targetRoles.map((r) => r.name).toList(),
        'isRead': isRead,
        'relatedPassNo': relatedPassNo,
      };

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
        id: j['id'] as String,
        title: j['title'] as String,
        body: j['body'] as String,
        category: (j['category'] as String?) ?? 'info',
        timestampIso: j['timestampIso'] as String,
        targetRoles: ((j['targetRoles'] as List?) ?? [])
            .map((r) => StaffRole.values.firstWhere(
                  (v) => v.name == r,
                  orElse: () => StaffRole.superAdmin,
                ))
            .toList(),
        isRead: (j['isRead'] as bool?) ?? false,
        relatedPassNo: (j['relatedPassNo'] as String?) ?? '',
      );
}

class AuditLogEntry {
  final String id;
  final String timestampIso;
  final String staffName;
  final String staffRole;
  final String action;
  final String details;

  const AuditLogEntry({
    required this.id,
    required this.timestampIso,
    required this.staffName,
    required this.staffRole,
    required this.action,
    required this.details,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'timestampIso': timestampIso,
        'staffName': staffName,
        'staffRole': staffRole,
        'action': action,
        'details': details,
      };

  factory AuditLogEntry.fromJson(Map<String, dynamic> j) => AuditLogEntry(
        id: j['id'] as String,
        timestampIso: j['timestampIso'] as String,
        staffName: j['staffName'] as String,
        staffRole: j['staffRole'] as String,
        action: j['action'] as String,
        details: j['details'] as String,
      );
}

class AppSettings {
  final String schoolName;
  final String motto;
  final int reminderHour; // Default 18 (6:00 PM IST)
  final int reminderMinute; // Default 0
  final int secondReminderHour; // Default 19 (7:00 PM IST)
  final int secondReminderMinute; // Default 0
  final String languageCode; // 'en' or 'hi'

  const AppSettings({
    this.schoolName = 'International School of Dumka',
    this.motto = 'Truth, Harmony & Excellence',
    this.reminderHour = 18,
    this.reminderMinute = 0,
    this.secondReminderHour = 19,
    this.secondReminderMinute = 0,
    this.languageCode = 'en',
  });

  String get reminderTimeFormatted {
    final h12 = reminderHour % 12 == 0 ? 12 : reminderHour % 12;
    final mm = reminderMinute.toString().padLeft(2, '0');
    final ap = reminderHour >= 12 ? 'PM' : 'AM';
    return '$h12:$mm $ap IST';
  }

  AppSettings copyWith({
    String? schoolName,
    String? motto,
    int? reminderHour,
    int? reminderMinute,
    int? secondReminderHour,
    int? secondReminderMinute,
    String? languageCode,
  }) {
    return AppSettings(
      schoolName: schoolName ?? this.schoolName,
      motto: motto ?? this.motto,
      reminderHour: reminderHour ?? this.reminderHour,
      reminderMinute: reminderMinute ?? this.reminderMinute,
      secondReminderHour: secondReminderHour ?? this.secondReminderHour,
      secondReminderMinute: secondReminderMinute ?? this.secondReminderMinute,
      languageCode: languageCode ?? this.languageCode,
    );
  }

  Map<String, dynamic> toJson() => {
        'schoolName': schoolName,
        'motto': motto,
        'reminderHour': reminderHour,
        'reminderMinute': reminderMinute,
        'secondReminderHour': secondReminderHour,
        'secondReminderMinute': secondReminderMinute,
        'languageCode': languageCode,
      };

  factory AppSettings.fromJson(Map<String, dynamic> j) => AppSettings(
        schoolName: (j['schoolName'] as String?) ??
            'International School of Dumka',
        motto: (j['motto'] as String?) ?? 'Truth, Harmony & Excellence',
        reminderHour: (j['reminderHour'] as int?) ?? 18,
        reminderMinute: (j['reminderMinute'] as int?) ?? 0,
        secondReminderHour: (j['secondReminderHour'] as int?) ?? 19,
        secondReminderMinute: (j['secondReminderMinute'] as int?) ?? 0,
        languageCode: (j['languageCode'] as String?) ?? 'en',
      );
}
