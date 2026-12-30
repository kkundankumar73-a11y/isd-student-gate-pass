import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/gate_pass_store.dart';
import '../services/ist_clock.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class StudentsScreen extends StatefulWidget {
  final GatePassStore store;
  const StudentsScreen({super.key, required this.store});

  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  final _searchCtrl = TextEditingController();
  bool _showInactive = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _showAddEditStudentDialog({Student? existing}) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final rollCtrl = TextEditingController(text: existing?.hostelRollNo ?? '');
    final admCtrl = TextEditingController(text: existing?.admissionNo ?? '');
    final clsCtrl = TextEditingController(text: existing?.classSection ?? '');
    final fatherCtrl = TextEditingController(text: existing?.fatherName ?? '');
    final motherCtrl = TextEditingController(text: existing?.motherName ?? '');
    final phoneCtrl = TextEditingController(text: existing?.parentMobile ?? '');
    final addrCtrl =
        TextEditingController(text: existing?.address ?? 'Dumka, Jharkhand');
    final emergCtrl =
        TextEditingController(text: existing?.emergencyContact ?? '');
    final noteCtrl =
        TextEditingController(text: existing?.specialInstructions ?? '');
    HostelCategory cat = existing?.hostelCategory ?? HostelCategory.boysHostel;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(existing == null ? 'Add New Student' : 'Edit Student'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Student Name *')),
                const SizedBox(height: 8),
                TextField(
                    controller: rollCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Hostel Roll No *')),
                const SizedBox(height: 8),
                TextField(
                    controller: admCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Admission Number')),
                const SizedBox(height: 8),
                TextField(
                    controller: clsCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Class & Section *')),
                const SizedBox(height: 8),
                DropdownButtonFormField<HostelCategory>(
                  initialValue: cat,
                  decoration: const InputDecoration(labelText: 'Hostel / Day Scholar'),
                  items: HostelCategory.values
                      .map((c) => DropdownMenuItem(value: c, child: Text(c.label)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setD(() => cat = v);
                  },
                ),
                const SizedBox(height: 8),
                TextField(
                    controller: fatherCtrl,
                    decoration: const InputDecoration(labelText: "Father's Name")),
                const SizedBox(height: 8),
                TextField(
                    controller: motherCtrl,
                    decoration: const InputDecoration(labelText: "Mother's Name")),
                const SizedBox(height: 8),
                TextField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration:
                        const InputDecoration(labelText: 'Parent Contact Number')),
                const SizedBox(height: 8),
                TextField(
                    controller: emergCtrl,
                    keyboardType: TextInputType.phone,
                    decoration:
                        const InputDecoration(labelText: 'Emergency Contact')),
                const SizedBox(height: 8),
                TextField(
                    controller: addrCtrl,
                    decoration: const InputDecoration(labelText: 'Address')),
                const SizedBox(height: 8),
                TextField(
                    controller: noteCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Special Instructions (Optional)')),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: const Size(100, 44)),
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty ||
                    rollCtrl.text.trim().isEmpty) {
                  return;
                }
                final id = existing?.id ??
                    'stu_${DateTime.now().microsecondsSinceEpoch}';
                final today = IstClock.dateKey(widget.store.clock.nowIst());
                final guardians = existing?.guardians ??
                    [
                      if (fatherCtrl.text.trim().isNotEmpty)
                        AuthorisedGuardian(
                          id: 'g_${id}_f',
                          name: fatherCtrl.text.trim(),
                          relationship: 'Father',
                          mobile: phoneCtrl.text.trim(),
                          verifiedDate: today,
                        ),
                    ];
                widget.store.addOrUpdateStudent(
                  Student(
                    id: id,
                    name: nameCtrl.text.trim(),
                    hostelRollNo: rollCtrl.text.trim(),
                    admissionNo: admCtrl.text.trim(),
                    classSection: clsCtrl.text.trim(),
                    hostelCategory: cat,
                    fatherName: fatherCtrl.text.trim(),
                    motherName: motherCtrl.text.trim(),
                    parentMobile: phoneCtrl.text.trim(),
                    address: addrCtrl.text.trim(),
                    emergencyContact: emergCtrl.text.trim(),
                    specialInstructions: noteCtrl.text.trim(),
                    guardians: guardians,
                    isActive: existing?.isActive ?? true,
                  ),
                );
                Navigator.of(ctx).pop();
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _showBulkImportDialog() {
    final ctrl = TextEditingController(
      text:
          'Name,HostelRollNo,AdmissionNo,Class,Hostel,FatherName,MotherName,ParentMobile\n'
          'Kunal Verma,BH-105,ISD-2026-0105,Class 9-B,Boys Hostel,Dinesh Verma,Meera Verma,9835001122\n'
          'Riya Kumari,GH-205,ISD-2026-0205,Class 10-B,Girls Hostel,Suresh Prasad,Rekha Prasad,9431002233',
    );
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Bulk Import Students (Excel CSV)'),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Paste rows exported from Excel (CSV format):',
                style: TextStyle(fontSize: 12.5),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: ctrl,
                maxLines: 7,
                style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(minimumSize: const Size(120, 44)),
            onPressed: () {
              final count = widget.store.importStudentsFromCsv(ctrl.text);
              Navigator.of(ctx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Imported $count student(s) successfully.')),
              );
            },
            child: const Text('Import Now'),
          ),
        ],
      ),
    );
  }

  void _openStudentDetail(Student stu) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _StudentProfileDetailPage(
          store: widget.store,
          studentId: stu.id,
          onEdit: () => _showAddEditStudentDialog(existing: stu),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canEdit = widget.store.currentUser?.role.canManageStudents ?? false;
    final list = widget.store.searchStudents(
      _searchCtrl.text,
      includeInactive: _showInactive,
    );

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        TextField(
          controller: _searchCtrl,
          decoration: InputDecoration(
            labelText: widget.store.strings.t('search_hint'),
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searchCtrl.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () => setState(() => _searchCtrl.clear()),
                  )
                : null,
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            if (canEdit) ...[
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 42)),
                  onPressed: () => _showAddEditStudentDialog(),
                  icon: const Icon(Icons.person_add, size: 18),
                  label: const Text('Add Student'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _showBulkImportDialog,
                  icon: const Icon(Icons.upload_file, size: 18),
                  label: const Text('Excel Import'),
                ),
              ),
            ],
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Showing ${list.length} students',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
            ),
            Row(
              children: [
                const Text('Show Inactive', style: TextStyle(fontSize: 12)),
                Switch(
                  value: _showInactive,
                  onChanged: (v) => setState(() => _showInactive = v),
                ),
              ],
            ),
          ],
        ),
        ...list.map((stu) {
          final activeOut = widget.store.activeCheckoutForStudent(stu.id);
          final isLate =
              activeOut != null && widget.store.isTransactionOverdue(activeOut);
          final statusColor = !stu.isActive
              ? IsdTheme.statusInactiveGrey
              : (isLate
                  ? IsdTheme.statusOverdueOrange
                  : (activeOut != null
                      ? IsdTheme.statusOutsideRed
                      : IsdTheme.statusInsideGreen));
          final statusLabel = !stu.isActive
              ? 'INACTIVE'
              : (isLate
                  ? 'OVERDUE'
                  : (activeOut != null ? 'OUTSIDE' : 'INSIDE'));

          return Card(
            child: ListTile(
              leading: StudentAvatar(student: stu),
              title: Text(
                '${stu.name} (${stu.hostelRollNo})',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                '${stu.classSection} • ${stu.hostelCategory.label}\n'
                'Father: ${stu.fatherName} • ${stu.parentMobile}',
              ),
              isThreeLine: true,
              trailing: StatusBadge(label: statusLabel, color: statusColor),
              onTap: () => _openStudentDetail(stu),
            ),
          );
        }),
      ],
    );
  }
}

class _StudentProfileDetailPage extends StatelessWidget {
  final GatePassStore store;
  final String studentId;
  final VoidCallback onEdit;

  const _StudentProfileDetailPage({
    required this.store,
    required this.studentId,
    required this.onEdit,
  });

  void _showAddGuardianDialog(BuildContext context, Student stu) {
    final nameCtrl = TextEditingController();
    final relCtrl = TextEditingController(text: 'Authorised Guardian');
    final phoneCtrl = TextEditingController();
    bool isTemp = false;
    final validCtrl = TextEditingController(text: 'Permanent');

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Add Authorised Guardian'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Guardian Name *')),
                const SizedBox(height: 8),
                TextField(
                    controller: relCtrl,
                    decoration: const InputDecoration(labelText: 'Relationship *')),
                const SizedBox(height: 8),
                TextField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'Mobile Number *')),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: isTemp,
                  title: const Text('Temporary Authorised Guardian'),
                  onChanged: (v) => setD(() {
                    isTemp = v ?? false;
                    validCtrl.text = isTemp ? '7 Days' : 'Permanent';
                  }),
                ),
                TextField(
                    controller: validCtrl,
                    decoration: const InputDecoration(labelText: 'Validity Period')),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: const Size(100, 44)),
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty ||
                    phoneCtrl.text.trim().isEmpty) {
                  return;
                }
                store.addOrUpdateGuardian(
                  stu.id,
                  AuthorisedGuardian(
                    id: 'g_${DateTime.now().microsecondsSinceEpoch}',
                    name: nameCtrl.text.trim(),
                    relationship: relCtrl.text.trim(),
                    mobile: phoneCtrl.text.trim(),
                    isTemporary: isTemp,
                    validUntil: validCtrl.text.trim(),
                    verifiedDate: IstClock.dateKey(store.clock.nowIst()),
                  ),
                );
                Navigator.of(ctx).pop();
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final stu = store.findStudentById(studentId);
        if (stu == null) {
          return const Scaffold(body: Center(child: Text('Student not found')));
        }
        final history = store.studentMovementHistory(stu.id);
        final canManage = store.currentUser?.role.canManageStudents ?? false;

        return Scaffold(
          appBar: AppBar(
            title: Text('${stu.name} (${stu.hostelRollNo})'),
            actions: [
              if (canManage)
                IconButton(icon: const Icon(Icons.edit), onPressed: onEdit),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      StudentAvatar(student: stu, radius: 32),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              stu.name,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text('Hostel Roll: ${stu.hostelRollNo}'),
                            Text('Admission No: ${stu.admissionNo}'),
                            Text('${stu.classSection} • ${stu.hostelCategory.label}'),
                          ],
                        ),
                      ),
                      SimpleQrCodeBox(
                        data: 'ISD-STU-${stu.hostelRollNo}-${stu.admissionNo}',
                        size: 72,
                      ),
                    ],
                  ),
                ),
              ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Father's Name: ${stu.fatherName}"),
                      Text("Mother's Name: ${stu.motherName}"),
                      Text('Parent Mobile: ${stu.parentMobile}'),
                      Text('Emergency Contact: ${stu.emergencyContact}'),
                      Text('Address: ${stu.address}'),
                      if (stu.specialInstructions.isNotEmpty)
                        Text(
                          'Special Instructions: ${stu.specialInstructions}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: IsdTheme.statusOverdueOrange,
                          ),
                        ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Dialing Parent (${stu.fatherName}): tel:${stu.parentMobile}',
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.call, size: 18),
                              label: Text('Call ${stu.parentMobile}'),
                            ),
                          ),
                          if (canManage) ...[
                            const SizedBox(width: 8),
                            TextButton(
                              onPressed: () => store.toggleStudentActive(
                                  stu.id, !stu.isActive),
                              child: Text(
                                stu.isActive ? 'Deactivate' : 'Activate',
                                style: TextStyle(
                                  color: stu.isActive
                                      ? IsdTheme.statusOutsideRed
                                      : IsdTheme.statusInsideGreen,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 10),
              // AUTHORISED PARENTS SECTION
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'AUTHORISED PARENTS / GUARDIANS',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 13,
                      color: IsdTheme.bottleGreenDark,
                    ),
                  ),
                  if (canManage)
                    TextButton.icon(
                      onPressed: () => _showAddGuardianDialog(context, stu),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add Guardian'),
                    ),
                ],
              ),
              ...stu.guardians.map((g) => Card(
                    child: ListTile(
                      leading: Icon(
                        g.isApproved ? Icons.verified_user : Icons.block,
                        color: g.isApproved
                            ? IsdTheme.statusInsideGreen
                            : IsdTheme.statusOutsideRed,
                      ),
                      title: Text(
                        '${g.name} (${g.relationship})',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        'Mobile: ${g.mobile} • Valid: ${g.validUntil} • Verified: ${g.verifiedDate}',
                      ),
                      trailing: canManage
                          ? Switch(
                              value: g.isApproved,
                              onChanged: (v) => store.addOrUpdateGuardian(
                                stu.id,
                                g.copyWith(isApproved: v),
                              ),
                            )
                          : StatusBadge(
                              label: g.isApproved ? 'APPROVED' : 'REVOKED',
                              color: g.isApproved
                                  ? IsdTheme.statusInsideGreen
                                  : IsdTheme.statusOutsideRed,
                            ),
                    ),
                  )),

              const SizedBox(height: 14),
              // INDIVIDUAL STUDENT MOVEMENT HISTORY
              const Text(
                'STUDENT MOVEMENT HISTORY',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                  color: IsdTheme.bottleGreenDark,
                ),
              ),
              const SizedBox(height: 6),
              if (history.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No previous checkout/check-in history yet.'),
                  ),
                )
              else
                ...history.map((tx) => Card(
                      child: ListTile(
                        title: Text(
                          '${tx.purposeName} • Pass ${tx.passNo}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          'Out: ${IstClock.formatDateTime(tx.checkoutTimeIso)}\n'
                          'In: ${IstClock.formatDateTime(tx.checkinTimeIso)}\n'
                          'With: ${tx.accompanyingPersonName} (${tx.accompanyingRelation})'
                          '${tx.managementApproved ? "\nApproved by: ${tx.approvedBy}" : ""}',
                        ),
                        isThreeLine: true,
                        trailing: StatusBadge(
                          label: tx.isReturned ? 'RETURNED' : 'OUTSIDE',
                          color: tx.isReturned
                              ? IsdTheme.statusInsideGreen
                              : IsdTheme.statusOutsideRed,
                        ),
                      ),
                    )),
            ],
          ),
        );
      },
    );
  }
}
