import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/gate_pass_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class LoginScreen extends StatefulWidget {
  final GatePassStore store;
  const LoginScreen({super.key, required this.store});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _pinCtrl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _pinCtrl.dispose();
    super.dispose();
  }

  void _submitPin() {
    final user = widget.store.loginWithPin(_pinCtrl.text);
    if (user == null) {
      setState(() => _error = 'Invalid PIN. Try one of the staff accounts below.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store.strings;
    return Scaffold(
      backgroundColor: IsdTheme.bottleGreen,
      body: SafeArea(
        child: Column(
          children: [
            // Language toggle row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ActionChip(
                    backgroundColor: IsdTheme.goldenYellow,
                    label: Text(
                      s.isHindi ? 'English' : 'हिंदी',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1F2937),
                      ),
                    ),
                    avatar: const Icon(Icons.translate, size: 16),
                    onPressed: widget.store.toggleLanguage,
                  ),
                ],
              ),
            ),
            // School branding header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              child: Column(
                children: [
                  const IsdLogoWidget(height: 82),
                  const SizedBox(height: 10),
                  Text(
                    s.t('app_name'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    s.t('org_name'),
                    style: const TextStyle(
                      color: IsdTheme.goldenYellow,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    s.t('motto'),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // Login panel
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: IsdTheme.surfaceBg,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
                ),
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Text(
                      s.t('login_title'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: IsdTheme.bottleGreenDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.t('login_subtitle'),
                      style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _pinCtrl,
                            keyboardType: TextInputType.number,
                            obscureText: true,
                            maxLength: 6,
                            decoration: InputDecoration(
                              labelText: s.t('enter_pin'),
                              counterText: '',
                              prefixIcon: const Icon(Icons.lock_outline),
                            ),
                            onSubmitted: (_) => _submitPin(),
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          height: 52,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(100, 52),
                            ),
                            onPressed: _submitPin,
                            child: Text(s.t('sign_in')),
                          ),
                        ),
                      ],
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _error!,
                        style: const TextStyle(
                          color: IsdTheme.statusOutsideRed,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    Text(
                      s.t('quick_login'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: Color(0xFF374151),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...widget.store.staff
                        .where((a) => a.isActive)
                        .map((acc) => Card(
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: _roleColor(acc.role),
                                  child: Icon(
                                    _roleIcon(acc.role),
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                                title: Text(
                                  acc.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                                subtitle: Text(
                                  '${acc.role.shortLabel}  •  PIN: ${acc.pin}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                trailing: const Icon(
                                  Icons.arrow_forward_ios,
                                  size: 15,
                                  color: IsdTheme.bottleGreen,
                                ),
                                onTap: () => widget.store.loginAs(acc),
                              ),
                            )),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _roleColor(StaffRole r) {
    switch (r) {
      case StaffRole.superAdmin:
        return IsdTheme.bottleGreen;
      case StaffRole.securityGuard:
        return IsdTheme.statusOutsideRed;
      case StaffRole.hostelWarden:
        return IsdTheme.statusOverdueOrange;
      case StaffRole.reception:
        return IsdTheme.statusVisitorBlue;
      case StaffRole.management:
        return IsdTheme.shieldTeal;
    }
  }

  IconData _roleIcon(StaffRole r) {
    switch (r) {
      case StaffRole.superAdmin:
        return Icons.admin_panel_settings;
      case StaffRole.securityGuard:
        return Icons.shield;
      case StaffRole.hostelWarden:
        return Icons.home_work;
      case StaffRole.reception:
        return Icons.desk;
      case StaffRole.management:
        return Icons.verified_user;
    }
  }
}
