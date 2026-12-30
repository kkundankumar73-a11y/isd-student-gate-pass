import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/gate_pass_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'checkin_screen.dart';
import 'checkout_screen.dart';
import 'dashboard_screen.dart';
import 'management_screens.dart';
import 'reports_screen.dart';
import 'students_screen.dart';
import 'visitors_screen.dart';

class HomeShell extends StatefulWidget {
  final GatePassStore store;
  const HomeShell({super.key, required this.store});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  // Primary bottom tabs: 0=Dashboard, 1=Check-Out, 2=Check-In, 3=Visitors, 4=Students
  int _tabIndex = 0;
  String? _subSection; // outside, not_returned, history, reports, notifications, staff, settings

  void _goTab(int index) {
    setState(() {
      _subSection = null;
      _tabIndex = index;
    });
  }

  void _openSection(String section) {
    setState(() {
      if (section == 'students') {
        _subSection = null;
        _tabIndex = 4;
      } else {
        _subSection = section;
      }
    });
  }

  String _currentTitle() {
    final s = widget.store.strings;
    if (_subSection != null) {
      switch (_subSection) {
        case 'outside':
          return s.t('students_outside');
        case 'not_returned':
          return s.t('not_returned');
        case 'history':
          return s.t('movement_history');
        case 'reports':
          return s.t('daily_reports');
        case 'notifications':
          return s.t('notifications');
        case 'staff':
          return s.t('staff_mgmt');
        case 'settings':
          return s.t('settings');
      }
    }
    switch (_tabIndex) {
      case 0:
        return s.t('app_name');
      case 1:
        return s.t('student_checkout');
      case 2:
        return s.t('student_checkin');
      case 3:
        return s.t('visitors');
      case 4:
        return s.t('student_db');
      default:
        return s.t('app_name');
    }
  }

  Widget _buildBody() {
    if (_subSection != null) {
      switch (_subSection) {
        case 'outside':
          return OutsideStudentsScreen(store: widget.store, overdueOnly: false);
        case 'not_returned':
          return OutsideStudentsScreen(store: widget.store, overdueOnly: true);
        case 'history':
          return MovementHistoryScreen(store: widget.store);
        case 'reports':
          return ReportsScreen(store: widget.store);
        case 'notifications':
          return NotificationsScreen(store: widget.store);
        case 'staff':
          return StaffAuditScreen(store: widget.store);
        case 'settings':
          return SettingsScreen(store: widget.store);
      }
    }

    switch (_tabIndex) {
      case 0:
        return DashboardScreen(
          store: widget.store,
          onNavigateTab: _goTab,
          onOpenSection: _openSection,
        );
      case 1:
        return CheckoutScreen(store: widget.store);
      case 2:
        return CheckinScreen(store: widget.store);
      case 3:
        return VisitorsScreen(store: widget.store);
      case 4:
        return StudentsScreen(store: widget.store);
      default:
        return DashboardScreen(
          store: widget.store,
          onNavigateTab: _goTab,
          onOpenSection: _openSection,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store.strings;
    final unread = widget.store.unreadNotificationCount;
    final user = widget.store.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _currentTitle(),
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        actions: [
          IconButton(
            tooltip: 'Switch English / Hindi',
            icon: const Icon(Icons.translate),
            onPressed: widget.store.toggleLanguage,
          ),
          Stack(
            children: [
              IconButton(
                tooltip: s.t('notifications'),
                icon: const Icon(Icons.notifications_outlined),
                onPressed: () => _openSection('notifications'),
              ),
              if (unread > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: IsdTheme.goldenYellow,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$unread',
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(color: IsdTheme.bottleGreen),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const IsdLogoWidget(height: 50),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.t('app_name'),
                              style: const TextStyle(
                                color: IsdTheme.goldenYellow,
                                fontWeight: FontWeight.w900,
                                fontSize: 15,
                              ),
                            ),
                            Text(
                              s.t('org_name'),
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    user?.name ?? '',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    user?.role.labelEn ?? '',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
            _drawerItem(Icons.dashboard, s.t('dashboard'), () => _goTab(0)),
            _drawerItem(Icons.logout, s.t('student_checkout'), () => _goTab(1)),
            _drawerItem(Icons.login, s.t('student_checkin'), () => _goTab(2)),
            _drawerItem(Icons.badge, '${s.t("visitor_entry")} & ${s.t("visitor_exit")}',
                () => _goTab(3)),
            const Divider(),
            _drawerItem(
              Icons.directions_walk,
              '${s.t("students_outside")} (${widget.store.studentsOutsideCount})',
              () => _openSection('outside'),
            ),
            _drawerItem(
              Icons.alarm_on,
              '${s.t("not_returned")} (${widget.store.studentsNotReturnedCount})',
              () => _openSection('not_returned'),
              iconColor: IsdTheme.statusOverdueOrange,
            ),
            _drawerItem(Icons.school, '${s.t("student_db")} & ${s.t("authorised_parents")}',
                () => _goTab(4)),
            _drawerItem(Icons.history, s.t('movement_history'),
                () => _openSection('history')),
            _drawerItem(Icons.assessment, s.t('daily_reports'),
                () => _openSection('reports')),
            const Divider(),
            _drawerItem(Icons.notifications, '${s.t("notifications")} ($unread)',
                () => _openSection('notifications')),
            _drawerItem(Icons.admin_panel_settings, s.t('staff_mgmt'),
                () => _openSection('staff')),
            _drawerItem(
                Icons.settings, s.t('settings'), () => _openSection('settings')),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.exit_to_app, color: IsdTheme.statusOutsideRed),
              title: Text(s.t('logout')),
              onTap: () {
                Navigator.of(context).pop();
                widget.store.logout();
              },
            ),
          ],
        ),
      ),
      body: _buildBody(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: _goTab,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.dashboard_outlined),
            selectedIcon: const Icon(Icons.dashboard),
            label: s.t('dashboard'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.logout_outlined),
            selectedIcon: const Icon(Icons.logout),
            label: s.t('checkout'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.login_outlined),
            selectedIcon: const Icon(Icons.login),
            label: s.t('checkin'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.badge_outlined),
            selectedIcon: const Icon(Icons.badge),
            label: s.t('visitors'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.people_outline),
            selectedIcon: const Icon(Icons.people),
            label: 'Students',
          ),
        ],
      ),
    );
  }

  Widget _drawerItem(
    IconData icon,
    String title,
    VoidCallback onTap, {
    Color? iconColor,
  }) {
    return ListTile(
      leading: Icon(icon, color: iconColor ?? IsdTheme.bottleGreen),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      onTap: () {
        Navigator.of(context).pop();
        onTap();
      },
    );
  }
}
