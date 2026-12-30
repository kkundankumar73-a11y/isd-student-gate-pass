import 'package:material_ui/material_ui.dart';

import '../services/gate_pass_store.dart';
import '../services/ist_clock.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class DashboardScreen extends StatelessWidget {
  final GatePassStore store;
  final ValueChanged<int> onNavigateTab;
  final ValueChanged<String> onOpenSection;

  const DashboardScreen({
    super.key,
    required this.store,
    required this.onNavigateTab,
    required this.onOpenSection,
  });

  @override
  Widget build(BuildContext context) {
    final s = store.strings;
    final overdue = store.overdueTransactions;
    final nowIst = store.clock.nowIst();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        // Welcome & live IST header card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [IsdTheme.bottleGreen, IsdTheme.bottleGreenDark],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              const IsdLogoWidget(height: 58),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.t('org_name'),
                      style: const TextStyle(
                        color: IsdTheme.goldenYellow,
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      s.t('motto'),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${IstClock.formatDate(nowIst)} • ${IstClock.formatTime(nowIst)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      'Staff: ${store.currentUser?.name ?? ""}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Offline / Sync status bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: store.isOffline
                ? const Color(0xFFFFF7ED)
                : IsdTheme.bottleGreenLight,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: store.isOffline
                  ? IsdTheme.statusOverdueOrange
                  : IsdTheme.bottleGreen.withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            children: [
              Icon(
                store.isOffline ? Icons.cloud_off : Icons.cloud_done,
                size: 18,
                color: store.isOffline
                    ? IsdTheme.statusOverdueOrange
                    : IsdTheme.bottleGreen,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  store.isOffline
                      ? '${s.t("offline_mode")} (${store.pendingOfflineSyncCount} queued)'
                      : (store.pendingOfflineSyncCount > 0
                          ? '${store.pendingOfflineSyncCount} ${s.t("pending_sync")}'
                          : s.t('online_synced')),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
              TextButton(
                onPressed: () {
                  final synced = store.setOfflineMode(!store.isOffline);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(store.isOffline
                          ? 'Switched to Offline Mode. Transactions will save locally.'
                          : 'Back Online! Synchronised $synced offline records.'),
                    ),
                  );
                },
                child: Text(store.isOffline ? 'Go Online & Sync' : 'Offline Test'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // BIG PRIMARY ACTION BUTTONS (Easy for Security Guards)
        Row(
          children: [
            Expanded(
              child: _BigActionButton(
                label: s.t('checkout').toUpperCase(),
                subtitle: 'Student Leaving',
                icon: Icons.logout_rounded,
                color: IsdTheme.statusOutsideRed,
                onTap: () => onNavigateTab(1),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _BigActionButton(
                label: s.t('checkin').toUpperCase(),
                subtitle: 'Student Returning',
                icon: Icons.login_rounded,
                color: IsdTheme.statusInsideGreen,
                onTap: () => onNavigateTab(2),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => onNavigateTab(3),
                icon: const Icon(Icons.badge_outlined, size: 18),
                label: Text(s.t('visitor_entry')),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => onOpenSection('reports'),
                icon: const Icon(Icons.assessment_outlined, size: 18),
                label: Text(s.t('daily_reports')),
              ),
            ),
          ],
        ),

        // 6 PM OVERDUE ALERT BANNER
        if (overdue.isNotEmpty) ...[
          const SizedBox(height: 14),
          InkWell(
            onTap: () => onOpenSection('not_returned'),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7ED),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: IsdTheme.statusOverdueOrange,
                  width: 2,
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: IsdTheme.statusOverdueOrange,
                    size: 30,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'STUDENTS NOT RETURNED BY ${store.settings.reminderTimeFormatted}: ${overdue.length}',
                          style: const TextStyle(
                            color: Color(0xFF9A3412),
                            fontWeight: FontWeight.w900,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          overdue
                              .take(2)
                              .map((t) => '${t.studentName} (${t.hostelRollNo})')
                              .join(', '),
                          style: const TextStyle(
                            color: Color(0xFF7C2D12),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right,
                      color: IsdTheme.statusOverdueOrange),
                ],
              ),
            ),
          ),
        ],

        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'LIVE CAMPUS STATUS',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 13,
                color: IsdTheme.bottleGreenDark,
                letterSpacing: 0.6,
              ),
            ),
            TextButton.icon(
              onPressed: () {
                final alerts = store.runReturnReminderCheck();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(alerts.isEmpty
                        ? '6 PM check complete: No new overdue alerts.'
                        : '6 PM check triggered ${alerts.length} overdue alert(s)!'),
                  ),
                );
              },
              icon: const Icon(Icons.notifications_active_outlined, size: 16),
              label: Text(s.t('run_6pm_check')),
            ),
          ],
        ),

        // 10 REQUIRED DASHBOARD COUNTERS
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 2.05,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          children: [
            _StatCard(
              label: s.t('inside_campus'),
              value: '${store.studentsInsideCount}',
              color: IsdTheme.statusInsideGreen,
              icon: Icons.check_circle_outline,
              onTap: () => onOpenSection('students'),
            ),
            _StatCard(
              label: s.t('outside_campus'),
              value: '${store.studentsOutsideCount}',
              color: IsdTheme.statusOutsideRed,
              icon: Icons.exit_to_app,
              onTap: () => onOpenSection('outside'),
            ),
            _StatCard(
              label: s.t('not_returned'),
              value: '${store.studentsNotReturnedCount}',
              color: IsdTheme.statusOverdueOrange,
              icon: Icons.alarm_on,
              onTap: () => onOpenSection('not_returned'),
            ),
            _StatCard(
              label: s.t('visitors_inside'),
              value: '${store.visitorsInside.length}',
              color: IsdTheme.statusVisitorBlue,
              icon: Icons.people_outline,
              onTap: () => onNavigateTab(3),
            ),
            _StatCard(
              label: s.t('total_hostel'),
              value: '${store.totalHostelStudents}',
              color: IsdTheme.bottleGreen,
              icon: Icons.apartment,
              onTap: () => onOpenSection('students'),
            ),
            _StatCard(
              label: s.t('gone_home'),
              value: '${store.studentsGoneHomeCount}',
              color: IsdTheme.shieldTeal,
              icon: Icons.home_outlined,
              onTap: () => onOpenSection('outside'),
            ),
            _StatCard(
              label: s.t('gone_market'),
              value: '${store.studentsGoneMarketCount}',
              color: const Color(0xFFB45309),
              icon: Icons.shopping_bag_outlined,
              onTap: () => onOpenSection('outside'),
            ),
            _StatCard(
              label: s.t('gone_medical'),
              value: '${store.studentsGoneMedicalCount}',
              color: const Color(0xFFBE123C),
              icon: Icons.local_hospital_outlined,
              onTap: () => onOpenSection('outside'),
            ),
            _StatCard(
              label: s.t('checkouts_today'),
              value: '${store.totalCheckoutsToday}',
              color: const Color(0xFF374151),
              icon: Icons.north_east,
              onTap: () => onOpenSection('history'),
            ),
            _StatCard(
              label: s.t('checkins_today'),
              value: '${store.totalCheckinsToday}',
              color: const Color(0xFF047857),
              icon: Icons.south_west,
              onTap: () => onOpenSection('history'),
            ),
          ],
        ),

        const SizedBox(height: 12),
        // Status colour legend
        const Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            StatusBadge(label: 'Inside Campus', color: IsdTheme.statusInsideGreen),
            StatusBadge(label: 'Outside Campus', color: IsdTheme.statusOutsideRed),
            StatusBadge(label: 'Return Overdue', color: IsdTheme.statusOverdueOrange),
            StatusBadge(label: 'Visitor', color: IsdTheme.statusVisitorBlue),
            StatusBadge(label: 'Inactive', color: IsdTheme.statusInactiveGrey),
          ],
        ),
        const SizedBox(height: 16),

        // Quick preview of currently outside students
        if (store.activeOutsideTransactions.isNotEmpty) ...[
          const Text(
            'CURRENTLY OUTSIDE CAMPUS',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 13,
              color: IsdTheme.bottleGreenDark,
            ),
          ),
          const SizedBox(height: 6),
          ...store.activeOutsideTransactions.take(4).map((tx) {
            final isLate = store.isTransactionOverdue(tx);
            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: isLate
                      ? IsdTheme.statusOverdueOrange
                      : IsdTheme.statusOutsideRed,
                  child: const Icon(Icons.person_outline, color: Colors.white),
                ),
                title: Text(
                  '${tx.studentName} (${tx.hostelRollNo})',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${tx.purposeName} • With: ${tx.accompanyingPersonName}\nOut: ${IstClock.formatTime(IstClock.parseIst(tx.checkoutTimeIso))}',
                ),
                isThreeLine: true,
                trailing: StatusBadge(
                  label: isLate ? 'OVERDUE' : 'OUTSIDE',
                  color: isLate
                      ? IsdTheme.statusOverdueOrange
                      : IsdTheme.statusOutsideRed,
                ),
                onTap: () => onNavigateTab(2),
              ),
            );
          }),
        ],
      ],
    );
  }
}

class _BigActionButton extends StatelessWidget {
  final String label;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _BigActionButton({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(16),
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
          child: Column(
            children: [
              Icon(icon, color: Colors.white, size: 32),
              const SizedBox(height: 6),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      value,
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        color: color,
                      ),
                    ),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF4B5563),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
