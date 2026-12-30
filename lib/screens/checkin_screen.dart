import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/gate_pass_store.dart';
import '../services/ist_clock.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class CheckinScreen extends StatefulWidget {
  final GatePassStore store;
  const CheckinScreen({super.key, required this.store});

  @override
  State<CheckinScreen> createState() => _CheckinScreenState();
}

class _CheckinScreenState extends State<CheckinScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _confirmCheckin(GatePassTransaction tx) {
    final student = widget.store.findStudentById(tx.studentId);
    if (student == null) return;

    final res = widget.store.performCheckin(
      student: student,
      photoNote: 'Verified at Gate',
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor:
            res.ok ? IsdTheme.statusInsideGreen : IsdTheme.statusOutsideRed,
        content: Text(res.message),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store.strings;
    final q = _searchCtrl.text.trim().toLowerCase();
    final outside = widget.store.activeOutsideTransactions.where((t) {
      if (q.isEmpty) return true;
      return t.hostelRollNo.toLowerCase().contains(q) ||
          t.studentName.toLowerCase().contains(q) ||
          t.passNo.toLowerCase().contains(q);
    }).toList();

    final nowIst = widget.store.clock.nowIst();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        TextField(
          controller: _searchCtrl,
          decoration: InputDecoration(
            labelText: 'Search Returning Student by Hostel Roll No or Name',
            hintText: 'e.g. BH-101, GH-201',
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
        const SizedBox(height: 12),
        if (outside.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    size: 52,
                    color: IsdTheme.statusInsideGreen,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    q.isEmpty
                        ? 'All students are currently INSIDE CAMPUS!'
                        : 'No active outside pass found matching "$q".',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            ),
          )
        else ...[
          Text(
            'STUDENTS CURRENTLY OUTSIDE (${outside.length})',
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 13,
              color: IsdTheme.bottleGreenDark,
            ),
          ),
          const SizedBox(height: 8),
          ...outside.map((tx) {
            final isLate = widget.store.isTransactionOverdue(tx);
            final duration = IstClock.formatDurationOutside(
              tx.checkoutTimeIso,
              null,
              nowIst,
            );
            return Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: isLate
                      ? IsdTheme.statusOverdueOrange
                      : const Color(0xFFE2E8E4),
                  width: isLate ? 2 : 1,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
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
                              fontSize: 16,
                            ),
                          ),
                        ),
                        StatusBadge(
                          label: isLate ? 'OVERDUE (6 PM)' : 'OUTSIDE',
                          color: isLate
                              ? IsdTheme.statusOverdueOrange
                              : IsdTheme.statusOutsideRed,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Pass: ${tx.passNo} • ${tx.classSection} • Purpose: ${tx.purposeName}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      'With: ${tx.accompanyingPersonName} (${tx.accompanyingRelation}) • ${tx.accompanyingMobile}',
                      style: const TextStyle(fontSize: 12.5),
                    ),
                    Text(
                      'Out: ${IstClock.formatDateTime(tx.checkoutTimeIso)} • Outside for: $duration',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: IsdTheme.statusInsideGreen,
                        minimumSize: const Size(double.infinity, 46),
                      ),
                      onPressed: () => _confirmCheckin(tx),
                      icon: const Icon(Icons.login_rounded),
                      label: Text(s.t('confirm_checkin')),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ],
    );
  }
}
