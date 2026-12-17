import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ui/theme.dart';
import 'ui/today.dart';
import 'visits/providers.dart';

void main() => runApp(const ProviderScope(child: Fieldbook()));

class Fieldbook extends ConsumerStatefulWidget {
  const Fieldbook({super.key});

  @override
  ConsumerState<Fieldbook> createState() => _FieldbookState();
}

class _FieldbookState extends ConsumerState<Fieldbook>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(todayProvider);
      ref.invalidate(transportProvider);
      ref.read(activeProvider.notifier).state = true;
    } else if (state != AppLifecycleState.inactive) {
      ref.read(activeProvider.notifier).state = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Fieldbook',
    debugShowCheckedModeBanner: false,
    theme: fieldTheme(),
    home: const TodayScreen(),
  );
}
