import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/gate_pass_store.dart';
import '../services/ist_clock.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class CheckoutScreen extends StatefulWidget {
  final GatePassStore store;
  const CheckoutScreen({super.key, required this.store});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _searchCtrl = TextEditingController();
  final _personNameCtrl = TextEditingController();
  final _mobileCtrl = TextEditingController();
  final _expectedReturnCtrl = TextEditingController();
  final _emergencyReasonCtrl = TextEditingController();
  final _photoNoteCtrl = TextEditingController();
  final _sigKey = GlobalKey<SignaturePadState>();

  Student? _selectedStudent;
  CheckoutPurpose? _selectedPurpose;
  String _accompanyingRelation = 'Father';
  bool _goingHomeAlone = false;
  bool _priorConsentVerified = false;
  bool _isEmergency = false;
  bool _hasSignature = false;
  bool _managementApproved = false;
  String _approvedBy = '';
  bool _photoCaptured = false;

  static const _relations = [
    'Father',
    'Mother',
    'Brother / Sister',
    'Grandfather / Grandmother',
    'Authorised Guardian',
    'Other Person',
    'Going Alone',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.store.purposes.isNotEmpty) {
      _selectedPurpose = widget.store.purposes.first;
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _personNameCtrl.dispose();
    _mobileCtrl.dispose();
    _expectedReturnCtrl.dispose();
    _emergencyReasonCtrl.dispose();
    _photoNoteCtrl.dispose();
    super.dispose();
  }

  void _selectStudent(Student s) {
    setState(() {
      _selectedStudent = s;
      _managementApproved = false;
      _approvedBy = '';
      _goingHomeAlone = false;
      _priorConsentVerified = false;
      if (s.activeGuardians.isNotEmpty) {
        final g = s.activeGuardians.first;
        _accompanyingRelation = _relations.contains(g.relationship)
            ? g.relationship
            : 'Authorised Guardian';
        _personNameCtrl.text = g.name;
        _mobileCtrl.text = g.mobile;
      } else {
        _personNameCtrl.clear();
        _mobileCtrl.clear();
      }
    });
  }

  bool get _isCurrentPersonAuthorised {
    if (_selectedStudent == null) return false;
    if (_goingHomeAlone) return true;
    return widget.store.matchAuthorisedGuardian(
          _selectedStudent!,
          _personNameCtrl.text,
          _mobileCtrl.text,
        ) !=
        null;
  }

  Future<void> _requestManagementApproval() async {
    final pinCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();
    String? err;

    final result = await showDialog<StaffAccount>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.verified_user, color: IsdTheme.bottleGreen),
              SizedBox(width: 8),
              Expanded(child: Text('Management Approval')),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Enter Principal / Management PIN (e.g. 1111 or 5555) to approve this exceptional checkout.',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: pinCtrl,
                obscureText: true,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Management PIN',
                  prefixIcon: Icon(Icons.pin),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: reasonCtrl,
                decoration: const InputDecoration(
                  labelText: 'Approval Remark (optional)',
                ),
              ),
              if (err != null) ...[
                const SizedBox(height: 8),
                Text(err!, style: const TextStyle(color: Colors.red)),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: const Size(110, 44)),
              onPressed: () {
                final mgr = widget.store.findManagerByPin(pinCtrl.text);
                if (mgr == null) {
                  setDialogState(
                      () => err = 'Invalid Management/Principal PIN.');
                  return;
                }
                Navigator.of(ctx).pop(mgr);
              },
              child: const Text('Approve'),
            ),
          ],
        ),
      ),
    );

    if (result != null) {
      setState(() {
        _managementApproved = true;
        _approvedBy = result.name;
      });
    }
  }

  void _submitCheckout() {
    if (_selectedStudent == null || _selectedPurpose == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a student and purpose.')),
      );
      return;
    }

    final res = widget.store.performCheckout(
      student: _selectedStudent!,
      purpose: _selectedPurpose!,
      accompanyingRelation: _accompanyingRelation,
      accompanyingPersonName: _personNameCtrl.text,
      accompanyingMobile: _mobileCtrl.text,
      goingHomeAlone: _goingHomeAlone,
      priorConsentVerified: _priorConsentVerified,
      managementApproved: _managementApproved,
      approvedBy: _approvedBy,
      isEmergency: _isEmergency,
      emergencyReason: _emergencyReasonCtrl.text,
      hasDigitalSignature: _hasSignature,
      photoRef: _photoCaptured
          ? 'Photo captured (${IstClock.formatTime(widget.store.clock.nowIst())})'
          : _photoNoteCtrl.text,
      expectedReturnTime: _expectedReturnCtrl.text,
    );

    if (!res.ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: IsdTheme.statusOutsideRed,
          content: Text(res.message),
          action: res.requiresManagementApproval
              ? SnackBarAction(
                  label: 'APPROVE',
                  textColor: IsdTheme.goldenYellow,
                  onPressed: _requestManagementApproval,
                )
              : null,
        ),
      );
      return;
    }

    final tx = res.transaction!;
    setState(() {
      _selectedStudent = null;
      _searchCtrl.clear();
      _personNameCtrl.clear();
      _mobileCtrl.clear();
      _expectedReturnCtrl.clear();
      _emergencyReasonCtrl.clear();
      _goingHomeAlone = false;
      _priorConsentVerified = false;
      _isEmergency = false;
      _managementApproved = false;
      _approvedBy = '';
      _photoCaptured = false;
      _hasSignature = false;
    });
    _sigKey.currentState?.clear();
    showDigitalGatePassDialog(context, tx);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store.strings;
    final matches = widget.store.searchStudents(_searchCtrl.text);

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        // Step 1: Search student
        TextField(
          controller: _searchCtrl,
          decoration: InputDecoration(
            labelText: 'Step 1: Search Student (Hostel Roll No / Name)',
            hintText: 'e.g. BH-101, GH-201, Aarav',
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

        if (_selectedStudent == null) ...[
          const Text(
            'Tap a student to start Check-Out:',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
          const SizedBox(height: 6),
          ...matches.map((stu) {
            final activeOut = widget.store.activeCheckoutForStudent(stu.id);
            return Card(
              child: ListTile(
                leading: StudentAvatar(student: stu),
                title: Text(
                  '${stu.name} (${stu.hostelRollNo})',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${stu.classSection} • ${stu.hostelCategory.label}\nFather: ${stu.fatherName}',
                ),
                isThreeLine: true,
                trailing: activeOut != null
                    ? const StatusBadge(
                        label: 'ALREADY OUT',
                        color: IsdTheme.statusOutsideRed,
                      )
                    : const Icon(Icons.arrow_forward_ios,
                        size: 16, color: IsdTheme.bottleGreen),
                onTap: () => _selectStudent(stu),
              ),
            );
          }),
        ] else ...[
          // Step 2: Student profile + Authorised parents
          Card(
            color: IsdTheme.bottleGreenLight,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      StudentAvatar(student: _selectedStudent!, radius: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _selectedStudent!.name,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                                color: IsdTheme.bottleGreenDark,
                              ),
                            ),
                            Text(
                              'Roll: ${_selectedStudent!.hostelRollNo} • ${_selectedStudent!.classSection} • ${_selectedStudent!.hostelCategory.label}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              'Father: ${_selectedStudent!.fatherName} | Mother: ${_selectedStudent!.motherName}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () =>
                            setState(() => _selectedStudent = null),
                        child: const Text('Change'),
                      ),
                    ],
                  ),
                  if (_selectedStudent!.specialInstructions.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: IsdTheme.goldenYellowLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Special Note: ${_selectedStudent!.specialInstructions}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                  const Divider(height: 18),
                  const Text(
                    'AUTHORISED PARENTS / GUARDIANS (Tap to autofill):',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                      color: IsdTheme.bottleGreenDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: _selectedStudent!.activeGuardians.map((g) {
                      return ActionChip(
                        avatar: const Icon(Icons.verified,
                            size: 16, color: IsdTheme.statusInsideGreen),
                        label: Text('${g.name} (${g.relationship}) • ${g.mobile}'),
                        onPressed: () {
                          setState(() {
                            _goingHomeAlone = false;
                            _accompanyingRelation =
                                _relations.contains(g.relationship)
                                    ? g.relationship
                                    : 'Authorised Guardian';
                            _personNameCtrl.text = g.name;
                            _mobileCtrl.text = g.mobile;
                          });
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),
          // Step 3: Checkout Purpose
          const Text(
            'Step 3: Purpose of Leaving Campus',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: widget.store.purposes.map((p) {
              final selected = _selectedPurpose?.id == p.id;
              return ChoiceChip(
                label: Text(s.isHindi ? p.nameHi : p.nameEn),
                selected: selected,
                selectedColor: IsdTheme.goldenYellow,
                onSelected: (_) => setState(() => _selectedPurpose = p),
              );
            }).toList(),
          ),
          if (_selectedPurpose != null) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(
                  _selectedPurpose!.requiresReturnReminder && !_goingHomeAlone
                      ? Icons.alarm_on
                      : Icons.alarm_off,
                  size: 16,
                  color: _selectedPurpose!.requiresReturnReminder && !_goingHomeAlone
                      ? IsdTheme.statusOverdueOrange
                      : IsdTheme.statusInsideGreen,
                ),
                const SizedBox(width: 6),
                Text(
                  (_selectedPurpose!.requiresReturnReminder && !_goingHomeAlone)
                      ? '${s.t("reminder_required")} (${widget.store.settings.reminderTimeFormatted})'
                      : s.t('reminder_off'),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: (_selectedPurpose!.requiresReturnReminder &&
                            !_goingHomeAlone)
                        ? IsdTheme.statusOverdueOrange
                        : IsdTheme.statusInsideGreen,
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 12),
          // Special Option: Student Going Home Alone
          Card(
            color: _goingHomeAlone ? IsdTheme.goldenYellowLight : Colors.white,
            child: CheckboxListTile(
              value: _goingHomeAlone,
              activeColor: IsdTheme.bottleGreen,
              title: Text(
                s.t('going_home_alone'),
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 13.5,
                ),
              ),
              subtitle: const Text(
                'No parent photo required. Requires prior parental consent & management approval.',
                style: TextStyle(fontSize: 12),
              ),
              onChanged: (v) {
                setState(() {
                  _goingHomeAlone = v ?? false;
                  if (_goingHomeAlone) {
                    _accompanyingRelation = 'Going Alone';
                    final homePurpose = widget.store.purposes.firstWhere(
                      (p) => p.isHomePurpose,
                      orElse: () => _selectedPurpose!,
                    );
                    _selectedPurpose = homePurpose;
                  }
                });
              },
            ),
          ),

          if (_goingHomeAlone) ...[
            CheckboxListTile(
              value: _priorConsentVerified,
              title: const Text(
                'Prior Parental Consent / Approved School Permission Verified',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              onChanged: (v) =>
                  setState(() => _priorConsentVerified = v ?? false),
            ),
            if (!_managementApproved)
              OutlinedButton.icon(
                onPressed: _requestManagementApproval,
                icon: const Icon(Icons.verified_user),
                label: const Text('Get Management Approval (Required)'),
              )
            else
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: IsdTheme.bottleGreenLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle,
                        color: IsdTheme.statusInsideGreen),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Approved by $_approvedBy',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
          ] else ...[
            const SizedBox(height: 10),
            // Step 4 & 5: Accompanying person + Authorisation verification
            const Text(
              'Step 4 & 5: Accompanying Person & Verification',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _accompanyingRelation,
              decoration: const InputDecoration(labelText: 'Relationship'),
              items: _relations
                  .where((r) => r != 'Going Alone')
                  .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _accompanyingRelation = v);
              },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _personNameCtrl,
              decoration: const InputDecoration(
                labelText: 'Collecting Person Name',
                prefixIcon: Icon(Icons.person),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _mobileCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Mobile Number',
                prefixIcon: Icon(Icons.phone),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 10),

            // Live Guardian Verification Banner
            if (_personNameCtrl.text.trim().isNotEmpty ||
                _mobileCtrl.text.trim().isNotEmpty)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _isCurrentPersonAuthorised
                      ? const Color(0xFFECFDF5)
                      : const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _isCurrentPersonAuthorised
                        ? IsdTheme.statusInsideGreen
                        : IsdTheme.statusOutsideRed,
                    width: 1.8,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          _isCurrentPersonAuthorised
                              ? Icons.verified_user
                              : Icons.gpp_bad,
                          color: _isCurrentPersonAuthorised
                              ? IsdTheme.statusInsideGreen
                              : IsdTheme.statusOutsideRed,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _isCurrentPersonAuthorised
                                ? 'VERIFIED AUTHORISED GUARDIAN'
                                : s.t('unauthorised_warning'),
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 12.5,
                              color: _isCurrentPersonAuthorised
                                  ? IsdTheme.statusInsideGreen
                                  : IsdTheme.statusOutsideRed,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (!_isCurrentPersonAuthorised) ...[
                      const SizedBox(height: 8),
                      if (_managementApproved)
                        Text(
                          'Exception Approved by: $_approvedBy',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: IsdTheme.bottleGreen,
                          ),
                        )
                      else
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: IsdTheme.statusOverdueOrange,
                            minimumSize: const Size(double.infinity, 42),
                          ),
                          onPressed: _requestManagementApproval,
                          icon: const Icon(Icons.lock_open, size: 18),
                          label: const Text('Request Management Approval'),
                        ),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      setState(() => _photoCaptured = true);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content:
                                Text('Collecting person photo verification recorded.')),
                      );
                    },
                    icon: Icon(
                      _photoCaptured ? Icons.check_circle : Icons.camera_alt,
                    ),
                    label: Text(
                      _photoCaptured
                          ? 'Photo Captured'
                          : 'Capture Guardian Photo',
                    ),
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 10),
          TextField(
            controller: _expectedReturnCtrl,
            decoration: const InputDecoration(
              labelText: 'Expected Return Time (Optional, e.g. 5:30 PM)',
              prefixIcon: Icon(Icons.schedule),
            ),
          ),
          const SizedBox(height: 6),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Emergency Checkout (Mandatory Reason)',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
            ),
            value: _isEmergency,
            onChanged: (v) => setState(() => _isEmergency = v),
          ),
          if (_isEmergency)
            TextField(
              controller: _emergencyReasonCtrl,
              decoration: const InputDecoration(
                labelText: 'Emergency Reason (Required)',
                prefixIcon: Icon(Icons.emergency, color: Colors.red),
              ),
            ),

          const SizedBox(height: 10),
          Text(
            s.t('digital_signature'),
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
          const SizedBox(height: 6),
          SignaturePad(
            key: _sigKey,
            onChanged: (has) => setState(() => _hasSignature = has),
          ),
          const SizedBox(height: 10),

          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: IsdTheme.bottleGreen,
              minimumSize: const Size(double.infinity, 54),
            ),
            onPressed: _submitCheckout,
            icon: const Icon(Icons.qr_code_2),
            label: Text(s.t('confirm_checkout')),
          ),
          const SizedBox(height: 24),
        ],
      ],
    );
  }
}
