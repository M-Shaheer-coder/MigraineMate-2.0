import '../../features/steps/steps.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:local_auth/local_auth.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../widgets/aurora_background.dart';
import '../../studio/style.dart';
import '../dashboard/dashboard_screen.dart';
import '../ai/ai_screen.dart';
import '../calendar/calendar_screen.dart';
import '../emergency/emergency_contact_screen.dart';
import '../more/more_screen.dart';
import '../auth/auth_gate.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _Home();
}

class _Home extends State<HomeShell> {
  StepTracker? steps;
  @override
  void dispose() {
    steps?.dispose();
    super.dispose();
  }

  int index = 0;
  bool? locked;
  bool working = false;
  late final key = 'lock-${FirebaseAuth.instance.currentUser!.uid}';
  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => locked = p.getBool(key) ?? false);
    });
  }

  Future<void> unlock() async {
    if (working) return;
    setState(() => working = true);
    try {
      final ok = await LocalAuthentication()
          .authenticate(localizedReason: 'Open your private diary');
      if (ok && mounted) setState(() => locked = false);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Device authentication unavailable.')));
      }
    }
    if (mounted) setState(() => working = false);
  }

  @override
  Widget build(BuildContext context) {
    if (locked != false) {
      return Scaffold(
          body: Center(
              child: locked == null
                  ? const CircularProgressIndicator()
                  : Wrap(children: [
                      FilledButton(
                          onPressed: unlock, child: const Text('Unlock diary')),
                      TextButton(
                          onPressed: () async {
                            await FirebaseAuth.instance.signOut();
                            if (context.mounted) {
                              Navigator.pushAndRemoveUntil(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => const AuthGate()),
                                  (_) => false);
                            }
                          },
                          child: const Text('Sign out'))
                    ])));
    }
    steps ??= StepTracker(FirebaseAuth.instance.currentUser!.uid)..init();
    final pages = [
      DashboardScreen(onAssistant: () => setState(() => index = 1)),
      const AiScreen(),
      const CalendarScreen(),
      const EmergencyContactScreen(),
      const MoreScreen()
    ];
    final compact = studio.i('Nav') == 1 ||
        MediaQuery.sizeOf(context).width < 370 ||
        MediaQuery.textScalerOf(context).scale(14) > 17;
    return Scaffold(
        body: AuroraBackground(
            child: SafeArea(
                child: Center(
                    child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 820),
                        child: StepScope(
                            tracker: steps!,
                            child: KeyedSubtree(
                                key: ValueKey(index), child: pages[index])))))),
        bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom > 0
            ? null
            : NavigationBar(
                selectedIndex: index,
                onDestinationSelected: (v) => setState(() => index = v),
                labelBehavior: compact
                    ? NavigationDestinationLabelBehavior.onlyShowSelected
                    : NavigationDestinationLabelBehavior.alwaysShow,
                destinations: const [
                    NavigationDestination(
                        icon: Icon(Icons.home_outlined), label: 'Home'),
                    NavigationDestination(
                        icon: Icon(Icons.graphic_eq), label: 'AI'),
                    NavigationDestination(
                        icon: Icon(Icons.calendar_month), label: 'Dates'),
                    NavigationDestination(
                        icon: Icon(Icons.phone_outlined), label: 'SOS'),
                    NavigationDestination(
                        icon: Icon(Icons.grid_view), label: 'More')
                  ]));
  }
}
