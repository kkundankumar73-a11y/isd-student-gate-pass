import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/gate_pass_store.dart';
import '../services/ist_clock.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

/// Displays either Students Currently Outside OR Students Not Returned by 6 PM.
class OutsideStudentsScreen extends StatelessWidget {
  final GatePassStore store;
  final bool overdueOnly;

  const OutsideStudentsScreen({
    super.key,
    required this.store,
    this.overdueOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    final list = overdueOnly
        ? store.overdueTransactions
        : store.activeOutsideTransactions;
    final nowIst = store.clock.nowIst();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        if (overdueOnly)
          Card(
            color: const Color(0xFFFFF7ED),
            child: ListTile(
              leading: const Icon(Icons.alarm_on,
                  color: IsdTheme.statusOverdueOrange, size: 30),
              title: Text(
                'STUDENTS NOT RETURNED BY ${store.settings.reminderTimeFormatted}',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 13.5,
                  color: Color(0xFF9A3412),
                ),
              ),
              subtitle: const Text(
                'Students marked as going HOME are automatically excluded from 6 PM alerts.',
                style: TextStyle(fontSize: 12),
              ),
              trailing: TextButton(
                onPressed: () {
                  final triggered = store.runReturnReminderCheck();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Overdue check done. ${triggered.length} new alert(s).',
                      ),
                    ),
                  );
                },
                child: const Text('Check Now'),
              ),
            ),
          ),
        const SizedBox(height: 8),
        if (list.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Text(
                  overdueOnly
                      ? 'Great! Zero students overdue past ${store.settings.reminderTimeFormatted}.'
                      : 'All students are currently INSIDE CAMPUS.',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          )
        else
          ...list.map((tx) {
            final isLate = store.isTransactionOverdue(tx);
            final stu = store.findStudentById(tx.studentId);
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${tx.studentName} (${tx.hostelRollNo})',
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        StatusBadge(
                          label: isLate ? 'OVERDUE (6 PM)' : tx.purposeName,
                          color: isLate
                              ? IsdTheme.statusOverdueOrange
                              : IsdTheme.statusOutsideRed,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('${tx.classSection} • Pass: ${tx.passNo}'),
                    Text(
                      'Accompanying: ${tx.accompanyingPersonName} (${tx.accompanyingRelation}) • ${tx.accompanyingMobile}',
                    ),
                    Text(
                      'Out: ${IstClock.formatDateTime(tx.checkoutTimeIso)} • Outside: ${IstClock.formatDurationOutside(tx.checkoutTimeIso, null, nowIst)}',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        if (stu != null)
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: IsdTheme.statusInsideGreen,
                                minimumSize: const Size(0, 42),
                              ),
                              onPressed: () {
                                final res = store.performCheckin(student: stu);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(res.message)),
                                );
                              },
                              icon: const Icon(Icons.login, size: 18),
                              label: const Text('Check-In Now'),
                            ),
                          ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: () => showDigitalGatePassDialog(context, tx),
                          icon: const Icon(Icons.qr_code, size: 18),
                          label: const Text('Gate Pass'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

/// Complete searchable Movement History screen.
class MovementHistoryScreen extends StatefulWidget {
  final GatePassStore store;
  const MovementHistoryScreen({super.key, required this.store});

  @override
  State<MovementHistoryScreen> createState() => _MovementHistoryScreenState();
}

class _MovementHistoryScreenState extends State<MovementHistoryScreen> {
  final _qCtrl = TextEditingController();

  @override
  void dispose() {
    _qCtrl.dispose();
    super.dispose();
  }

  void _correctNote(GatePassTransaction tx) {
    final ctrl = TextEditingController(text: tx.correctionNote);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Correct Entry (${tx.passNo})'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'Mandatory Reason for Correction',
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(minimumSize: const Size(100, 42)),
            onPressed: () {
              final res = widget.store.addCorrectionNote(tx.passNo, ctrl.text);
              Navigator.of(ctx).pop();
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(res.message)));
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = _qCtrl.text.trim().toLowerCase();
    final canCorrect =
        widget.store.currentUser?.role.canDeleteOrCorrectHistory ?? false;
    final txs = widget.store.transactions.where((t) {
      if (q.isEmpty) return true;
      return t.studentName.toLowerCase().contains(q) ||
          t.hostelRollNo.toLowerCase().contains(q) ||
          t.passNo.toLowerCase().contains(q) ||
          t.purposeName.toLowerCase().contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        TextField(
          controller: _qCtrl,
          decoration: const InputDecoration(
            labelText: 'Search Movement History (Roll No, Name, Pass No)',
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        if (txs.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: Text('No movement records found.')),
            ),
          )
        else
          ...txs.map((tx) => Card(
                child: ListTile(
                  title: Text(
                    '${tx.studentName} (${tx.hostelRollNo}) — ${tx.purposeName}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    'Pass: ${tx.passNo} • With: ${tx.accompanyingPersonName}\n'
                    'Out: ${IstClock.formatDateTime(tx.checkoutTimeIso)} (by ${tx.checkoutStaffName})\n'
                    'In: ${IstClock.formatDateTime(tx.checkinTimeIso)}'
                    '${tx.checkinStaffName.isNotEmpty ? " (by ${tx.checkinStaffName})" : ""}'
                    '${tx.correctionNote.isNotEmpty ? "\nCorrection: ${tx.correctionNote}" : ""}',
                  ),
                  isThreeLine: true,
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      StatusBadge(
                        label: tx.isReturned ? 'RETURNED' : 'OUTSIDE',
                        color: tx.isReturned
                            ? IsdTheme.statusInsideGreen
                            : IsdTheme.statusOutsideRed,
                      ),
                      if (canCorrect)
                        InkWell(
                          onTap: () => _correctNote(tx),
                          child: const Padding(
                            padding: EdgeInsets.only(top: 4),
                            child: Text(
                              'Correct',
                              style: TextStyle(
                                fontSize: 11,
                                color: IsdTheme.bottleGreen,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  onTap: () => showDigitalGatePassDialog(context, tx),
                ),
              )),
      ],
    );
  }
}

/// Notifications Screen filtered by user role.
class NotificationsScreen extends StatelessWidget {
  final GatePassStore store;
  const NotificationsScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final list = store.notificationsForCurrentRole();
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'ALERTS FOR ${(store.currentUser?.role.shortLabel ?? "").toUpperCase()}',
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 13,
                color: IsdTheme.bottleGreenDark,
              ),
            ),
            TextButton(
              onPressed: store.markAllNotificationsRead,
              child: const Text('Mark All Read'),
            ),
          ],
        ),
        if (list.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('No notifications yet.')),
            ),
          )
        else
          ...list.map((n) {
            final isAlert = n.category.contains('overdue') ||
                n.category == 'unauthorised' ||
                n.category == 'emergency';
            return Card(
              color: n.isRead ? Colors.white : IsdTheme.goldenYellowLight,
              child: ListTile(
                leading: Icon(
                  isAlert ? Icons.warning_amber_rounded : Icons.notifications,
                  color: isAlert
                      ? IsdTheme.statusOverdueOrange
                      : IsdTheme.bottleGreen,
                ),
                title: Text(
                  n.title,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  '${n.body}\n${IstClock.formatDateTime(n.timestampIso)}',
                ),
                isThreeLine: true,
              ),
            );
          }),
      ],
    );
  }
}

/// Staff Management & Immutable Audit History Screen.
class StaffAuditScreen extends StatelessWidget {
  final GatePassStore store;
  const StaffAuditScreen({super.key, required this.store});

  void _addStaffDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final pinCtrl = TextEditingController();
    final mobCtrl = TextEditingController();
    StaffRole role = StaffRole.securityGuard;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Add Staff Account'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Staff Name *')),
              const SizedBox(height: 8),
              DropdownButtonFormField<StaffRole>(
                initialValue: role,
                decoration: const InputDecoration(labelText: 'Role'),
                items: StaffRole.values
                    .map((r) => DropdownMenuItem(value: r, child: Text(r.shortLabel)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setD(() => role = v);
                },
              ),
              const SizedBox(height: 8),
              TextField(
                  controller: pinCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: '4-Digit PIN *')),
              const SizedBox(height: 8),
              TextField(
                  controller: mobCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Mobile Number')),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: const Size(90, 42)),
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty ||
                    pinCtrl.text.trim().isEmpty) {
                  return;
                }
                store.addStaff(StaffAccount(
                  id: 'st_${DateTime.now().microsecondsSinceEpoch}',
                  name: nameCtrl.text.trim(),
                  role: role,
                  pin: pinCtrl.text.trim(),
                  mobile: mobCtrl.text.trim(),
                ));
                Navigator.of(ctx).pop();
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = store.currentUser?.role.canManageSettings ?? false;
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'STAFF ACCOUNTS',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 13,
                color: IsdTheme.bottleGreenDark,
              ),
            ),
            if (isAdmin)
              TextButton.icon(
                onPressed: () => _addStaffDialog(context),
                icon: const Icon(Icons.person_add, size: 18),
                label: const Text('Add Staff'),
              ),
          ],
        ),
        ...store.staff.map((acc) => Card(
              child: ListTile(
                leading: const Icon(Icons.badge, color: IsdTheme.bottleGreen),
                title: Text(acc.name,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                    '${acc.role.labelEn}\nMobile: ${acc.mobile} • PIN: ${isAdmin ? acc.pin : "****"}'),
                isThreeLine: true,
                trailing: isAdmin
                    ? Switch(
                        value: acc.isActive,
                        onChanged: (v) => store.toggleStaffActive(acc.id, v),
                      )
                    : StatusBadge(
                        label: acc.isActive ? 'ACTIVE' : 'DISABLED',
                        color: acc.isActive
                            ? IsdTheme.statusInsideGreen
                            : IsdTheme.statusInactiveGrey,
                      ),
              ),
            )),
        const SizedBox(height: 16),
        const Text(
          'SECURITY AUDIT LOG (IMMUTABLE)',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 13,
            color: IsdTheme.bottleGreenDark,
          ),
        ),
        const SizedBox(height: 6),
        ...store.auditLogs.take(25).map((log) => Card(
              child: ListTile(
                dense: true,
                title: Text(
                  '${log.action} — ${log.staffName}',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 12.5),
                ),
                subtitle: Text(
                  '${log.details}\n${IstClock.formatDateTime(log.timestampIso)}',
                  style: const TextStyle(fontSize: 11.5),
                ),
              ),
            )),
      ],
    );
  }
}

/// Simple Admin & App Settings Screen (Language, 6 PM Reminder Time, Purpose Rules, Sync/Backup).
class SettingsScreen extends StatelessWidget {
  final GatePassStore store;
  const SettingsScreen({super.key, required this.store});

  Future<void> _pickReminderTime(BuildContext context, bool isSecond) async {
    final initial = TimeOfDay(
      hour: isSecond
          ? store.settings.secondReminderHour
          : store.settings.reminderHour,
      minute: isSecond
          ? store.settings.secondReminderMinute
          : store.settings.reminderMinute,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null) {
      store.updateSettings(
        isSecond
            ? store.settings.copyWith(
                secondReminderHour: picked.hour,
                secondReminderMinute: picked.minute,
              )
            : store.settings.copyWith(
                reminderHour: picked.hour,
                reminderMinute: picked.minute,
              ),
      );
    }
  }

  void _addPurposeDialog(BuildContext context) {
    final enCtrl = TextEditingController();
    final hiCtrl = TextEditingController();
    bool req = true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Add Checkout Purpose'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: enCtrl,
                decoration: const InputDecoration(labelText: 'Purpose (English) *'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: hiCtrl,
                decoration: const InputDecoration(labelText: 'Purpose (Hindi)'),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Require 6 PM Return Reminder'),
                value: req,
                onChanged: (v) => setD(() => req = v),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: const Size(90, 42)),
              onPressed: () {
                if (enCtrl.text.trim().isEmpty) return;
                store.addPurpose(
                  nameEn: enCtrl.text,
                  nameHi: hiCtrl.text,
                  requiresReturnReminder: req,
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

  void _showBackupSyncDialog(BuildContext context) {
    final ctrl = TextEditingController(text: store.exportJsonSnapshot());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Simple Backup & Multi-Device Sync'),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Copy this JSON snapshot to back up or paste another guard phone snapshot below and tap Merge Sync:',
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: ctrl,
                maxLines: 8,
                style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(minimumSize: const Size(110, 42)),
            onPressed: () {
              try {
                final count = store.syncWithPeerSnapshot(ctrl.text);
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Synced $count records successfully!')),
                );
              } catch (_) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Invalid JSON snapshot.')),
                );
              }
            },
            child: const Text('Merge Sync'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = store.currentUser?.role.canManageSettings ?? false;
    final s = store.settings;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.translate, color: IsdTheme.bottleGreen),
                title: const Text('App Language (English / हिंदी)'),
                subtitle: Text(s.languageCode == 'hi' ? 'हिंदी (Hindi)' : 'English'),
                trailing: Switch(
                  value: s.languageCode == 'hi',
                  onChanged: (_) => store.toggleLanguage(),
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.alarm, color: IsdTheme.statusOverdueOrange),
                title: const Text('Daily Return Reminder Time (IST)'),
                subtitle: Text(s.reminderTimeFormatted),
                trailing: isAdmin
                    ? TextButton(
                        onPressed: () => _pickReminderTime(context, false),
                        child: const Text('Change'),
                      )
                    : null,
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.notifications_active,
                    color: IsdTheme.statusOverdueOrange),
                title: const Text('Second Reminder Time (IST)'),
                subtitle: Text(
                    '${s.secondReminderHour.toString().padLeft(2, "0")}:${s.secondReminderMinute.toString().padLeft(2, "0")} IST'),
                trailing: isAdmin
                    ? TextButton(
                        onPressed: () => _pickReminderTime(context, true),
                        child: const Text('Change'),
                      )
                    : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Checkout Purpose Reminder Rules
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'CHECKOUT PURPOSES & 6 PM REMINDER RULES',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 12.5,
                color: IsdTheme.bottleGreenDark,
              ),
            ),
            if (isAdmin)
              TextButton.icon(
                onPressed: () => _addPurposeDialog(context),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add'),
              ),
          ],
        ),
        ...store.purposes.map((p) => Card(
              child: ListTile(
                title: Text('${p.nameEn} (${p.nameHi})',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                  p.isHomePurpose
                      ? 'HOME: 6 PM Reminder automatically DISABLED'
                      : (p.requiresReturnReminder
                          ? '6 PM Return Reminder REQUIRED'
                          : 'Return Reminder OFF'),
                ),
                trailing: Switch(
                  value: p.requiresReturnReminder,
                  onChanged: (!isAdmin || p.isHomePurpose)
                      ? null
                      : (v) => store.updatePurpose(
                            p.copyWith(requiresReturnReminder: v),
                          ),
                ),
              ),
            )),

        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.sync, color: IsdTheme.bottleGreen),
                title: const Text('Backup & Multi-Device Sync'),
                subtitle: const Text(
                    'Export local backup or merge records from another guard phone'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _showBackupSyncDialog(context),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.logout, color: IsdTheme.statusOutsideRed),
                title: const Text('Sign Out'),
                subtitle: Text('Signed in as ${store.currentUser?.name ?? ""}'),
                onTap: store.logout,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
