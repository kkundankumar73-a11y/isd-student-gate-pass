import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/gate_pass_store.dart';
import '../services/ist_clock.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class VisitorsScreen extends StatefulWidget {
  final GatePassStore store;
  const VisitorsScreen({super.key, required this.store});

  @override
  State<VisitorsScreen> createState() => _VisitorsScreenState();
}

class _VisitorsScreenState extends State<VisitorsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  VisitorType _visitorType = VisitorType.management;
  String _personToMeet = 'Principal';
  final _nameCtrl = TextEditingController();
  final _mobileCtrl = TextEditingController();
  final _relationCtrl = TextEditingController();
  final _purposeCtrl = TextEditingController();
  final _studentSearchCtrl = TextEditingController();
  final _sigKey = GlobalKey<SignaturePadState>();
  Student? _selectedStudent;
  bool _hasSig = false;

  static const _mgmtOptions = [
    'Principal',
    'Director',
    'Management',
    'Teacher',
    'Office Staff',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _nameCtrl.dispose();
    _mobileCtrl.dispose();
    _relationCtrl.dispose();
    _purposeCtrl.dispose();
    _studentSearchCtrl.dispose();
    super.dispose();
  }

  void _registerEntry() {
    if (_visitorType == VisitorType.student && _selectedStudent == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select the student to meet.')),
      );
      return;
    }

    final res = widget.store.registerVisitorEntry(
      visitorType: _visitorType,
      personToMeet: _visitorType == VisitorType.management
          ? _personToMeet
          : _selectedStudent!.name,
      visitorName: _nameCtrl.text,
      mobile: _mobileCtrl.text,
      purpose: _purposeCtrl.text.trim().isEmpty
          ? (_visitorType == VisitorType.student
              ? 'Meet Student inside campus'
              : 'Meeting $_personToMeet')
          : _purposeCtrl.text,
      relationshipWithStudent: _relationCtrl.text,
      student: _visitorType == VisitorType.student ? _selectedStudent : null,
      hasSignature: _hasSig,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor:
            res.ok ? IsdTheme.statusVisitorBlue : IsdTheme.statusOutsideRed,
        content: Text(res.message),
      ),
    );

    if (res.ok) {
      setState(() {
        _nameCtrl.clear();
        _mobileCtrl.clear();
        _relationCtrl.clear();
        _purposeCtrl.clear();
        _studentSearchCtrl.clear();
        _selectedStudent = null;
        _hasSig = false;
      });
      _sigKey.currentState?.clear();
      _tabCtrl.animateTo(1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final insideVisitors = widget.store.visitorsInside;
    final studentMatches =
        widget.store.searchStudents(_studentSearchCtrl.text);

    return Column(
      children: [
        Material(
          color: IsdTheme.bottleGreenDark,
          child: TabBar(
            controller: _tabCtrl,
            indicatorColor: IsdTheme.goldenYellow,
            labelColor: IsdTheme.goldenYellow,
            unselectedLabelColor: Colors.white70,
            tabs: [
              const Tab(icon: Icon(Icons.person_add), text: 'Visitor Entry'),
              Tab(
                icon: const Icon(Icons.exit_to_app),
                text: 'Inside / Exit (${insideVisitors.length})',
              ),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabCtrl,
            children: [
              // TAB 1: VISITOR ENTRY
              ListView(
                padding: const EdgeInsets.all(14),
                children: [
                  const Text(
                    'Select Visitor Purpose:',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<VisitorType>(
                    segments: const [
                      ButtonSegment(
                        value: VisitorType.management,
                        icon: Icon(Icons.business),
                        label: Text('Meet Management'),
                      ),
                      ButtonSegment(
                        value: VisitorType.student,
                        icon: Icon(Icons.school),
                        label: Text('Meet Student'),
                      ),
                    ],
                    selected: {_visitorType},
                    onSelectionChanged: (v) =>
                        setState(() => _visitorType = v.first),
                  ),
                  const SizedBox(height: 12),

                  if (_visitorType == VisitorType.management) ...[
                    DropdownButtonFormField<String>(
                      initialValue: _personToMeet,
                      decoration:
                          const InputDecoration(labelText: 'Person to Meet'),
                      items: _mgmtOptions
                          .map((o) => DropdownMenuItem(value: o, child: Text(o)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _personToMeet = v);
                      },
                    ),
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: IsdTheme.statusVisitorBlue
                                .withValues(alpha: 0.4)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.info_outline,
                              color: IsdTheme.statusVisitorBlue, size: 20),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Meeting a student inside campus records Visitor Entry ONLY. To take a student outside campus, use Student Check-Out.',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1E3A8A),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _studentSearchCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Search Student (Hostel Roll No / Name)',
                        prefixIcon: Icon(Icons.search),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    if (_selectedStudent == null)
                      ...studentMatches.take(4).map((st) => Card(
                            child: ListTile(
                              dense: true,
                              leading: StudentAvatar(student: st, radius: 18),
                              title: Text('${st.name} (${st.hostelRollNo})'),
                              subtitle: Text(st.classSection),
                              onTap: () =>
                                  setState(() => _selectedStudent = st),
                            ),
                          ))
                    else
                      Card(
                        color: IsdTheme.bottleGreenLight,
                        child: ListTile(
                          leading:
                              StudentAvatar(student: _selectedStudent!, radius: 18),
                          title: Text(
                            '${_selectedStudent!.name} (${_selectedStudent!.hostelRollNo})',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(_selectedStudent!.classSection),
                          trailing: TextButton(
                            onPressed: () =>
                                setState(() => _selectedStudent = null),
                            child: const Text('Change'),
                          ),
                        ),
                      ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _relationCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Relationship with Student (e.g. Father, Mother)',
                        prefixIcon: Icon(Icons.family_restroom),
                      ),
                    ),
                  ],

                  const SizedBox(height: 10),
                  TextField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Visitor Name *',
                      prefixIcon: Icon(Icons.person),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _mobileCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Mobile Number *',
                      prefixIcon: Icon(Icons.phone),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _purposeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Purpose of Meeting',
                      prefixIcon: Icon(Icons.notes),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Visitor Digital Signature',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  SignaturePad(
                    key: _sigKey,
                    onChanged: (v) => setState(() => _hasSig = v),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: IsdTheme.statusVisitorBlue,
                    ),
                    onPressed: _registerEntry,
                    icon: const Icon(Icons.badge),
                    label: const Text('Register Visitor Entry'),
                  ),
                ],
              ),

              // TAB 2: VISITORS INSIDE CAMPUS & EXIT
              ListView(
                padding: const EdgeInsets.all(14),
                children: [
                  if (insideVisitors.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(
                          child: Text(
                            'No visitors currently inside the campus.',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    )
                  else
                    ...insideVisitors.map((v) => Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${v.visitorName} (${v.mobile})',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                    const StatusBadge(
                                      label: 'VISITOR INSIDE',
                                      color: IsdTheme.statusVisitorBlue,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  v.visitorType == VisitorType.student
                                      ? 'Meeting Student: ${v.studentName} (${v.hostelRollNo}) • ${v.relationshipWithStudent}'
                                      : 'Meeting: ${v.personToMeet}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600),
                                ),
                                Text('Purpose: ${v.purpose}'),
                                Text(
                                  'Entry: ${IstClock.formatDateTime(v.entryTimeIso)} • Staff: ${v.staffName}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade700,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                OutlinedButton.icon(
                                  onPressed: () {
                                    final res = widget.store
                                        .registerVisitorExit(v.id);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(res.message)),
                                    );
                                  },
                                  icon: const Icon(Icons.exit_to_app),
                                  label: const Text('Record Visitor Exit'),
                                ),
                              ],
                            ),
                          ),
                        )),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
