import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/router/app_router.dart';
import '../../app/app.dart';
import '../../app/bootstrap/providers.dart';
import '../admin/data/slot_closures.dart';
import '../admin/presentation/khadim_page.dart' show khadimAccountsProvider;
import '../assignments/assignment_repository.dart';
import '../nikah/application/nikah_providers.dart';
import 'demo_nikah.dart';
import 'demo_store.dart' hide Row;

class DemoControls extends InheritedWidget {
  const DemoControls({
    super.key,
    required this.store,
    required this.selectRole,
    required this.exit,
    required super.child,
  });
  final DemoStore? store;
  final ValueChanged<String> selectRole;
  final VoidCallback exit;
  static DemoControls? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DemoControls>();
  @override
  bool updateShouldNotify(DemoControls old) => true;
}

class AppSessionHost extends StatefulWidget {
  const AppSessionHost({super.key, this.unavailable});
  final Widget? unavailable;
  @override
  State<AppSessionHost> createState() => _AppSessionHostState();
}

class _AppSessionHostState extends State<AppSessionHost> {
  DemoStore? store;
  DemoNikah? profiles;
  int session = 0;
  void select(String role) {
    setState(() {
      store ??= DemoStore();
      profiles ??= DemoNikah();
      store!.role = role;
      session++;
    });
  }

  void exit() {
    final old = store;
    setState(() {
      store = null;
      profiles = null;
      session++;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      old?.dispose();
    });
  }

  @override
  void dispose() {
    store?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final local = store;
    return DemoControls(
      store: local,
      selectRole: select,
      exit: exit,
      child: ProviderScope(
        key: ValueKey(session),
        overrides: local == null
            ? []
            : [
                initialRouteProvider.overrideWithValue(
                  local.role == "Visitor"
                      ? "/"
                      : local.role == "Khadim"
                      ? "/khadim"
                      : "/admin",
                ),
                authRepositoryProvider.overrideWithValue(DemoAuth(local, exit)),
                bookingRepositoryProvider.overrideWithValue(local),
                adminRepositoryProvider.overrideWithValue(local),
                notificationRepositoryProvider.overrideWithValue(local),
                assignmentsRepositoryProvider.overrideWithValue(
                  DemoAssignments(local),
                ),
                nikahRepositoryProvider.overrideWithValue(profiles!),
                publicPassProvider.overrideWith((ref, id) => local.booking(id)),
                adminSlotBlocksProvider.overrideWith(
                  (ref, day) =>
                      local.watch(() => Map.of(local.blocks[day] ?? {})),
                ),
                khadimAccountsProvider.overrideWith(
                  (ref) => local.watch(() => List.of(local.staff)),
                ),
                appCallableProvider.overrideWithValue(local.action),
                firebaseBookingProvider.overrideWith(
                  (ref) => throw StateError(
                    'Live data is unavailable in a sample session.',
                  ),
                ),
              ],
        child: local == null && widget.unavailable != null
            ? widget.unavailable!
            : const KeekotApp(),
      ),
    );
  }
}

class DemoBar extends StatefulWidget {
  const DemoBar({super.key});
  @override
  State<DemoBar> createState() => _DemoBarState();
}

class _DemoBarState extends State<DemoBar> {
  bool choosing = false;
  @override
  Widget build(BuildContext context) {
    final controls = DemoControls.of(context)!;
    final store = controls.store!;
    return Material(
      color: Theme.of(context).colorScheme.secondaryContainer,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Demo · sample data only\nBooking code: ${store.passcode}',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => choosing = !choosing),
                    child: Text('${store.role} ▾'),
                  ),
                  TextButton(
                    onPressed: controls.exit,
                    child: const Text('Exit demo'),
                  ),
                ],
              ),
              if (choosing)
                Wrap(
                  children: [
                    for (final role in ['Visitor', 'Khadim', 'Administrator'])
                      TextButton(
                        onPressed: () {
                          setState(() => choosing = false);
                          controls.selectRole(role);
                        },
                        child: Text(role),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class DemoEntry extends StatelessWidget {
  const DemoEntry({super.key});
  @override
  Widget build(BuildContext context) {
    final controls = DemoControls.of(context);
    if (controls == null || controls.store != null) {
      return const SizedBox.shrink();
    }
    return ListTile(
      leading: const Icon(Icons.visibility_outlined),
      title: const Text('Explore demo'),
      onTap: () => controls.selectRole('Visitor'),
    );
  }
}
