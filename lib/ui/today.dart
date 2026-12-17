import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../visits/providers.dart';
import '../visits/visit.dart';
import 'log_visit.dart';
import 'summary_card.dart';
import 'theme.dart';

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(repositoryProvider);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: db.when(
          data: (_) => const _JournalView(),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => _Problem(
            'Can’t open the journal on this device.',
            () => ref.invalidate(repositoryProvider),
          ),
        ),
      ),
      bottomNavigationBar: db.hasValue
          ? Footer(
              child: FilledButton.icon(
                icon: const Icon(Icons.add_rounded, size: 24),
                label: const Text('Log a visit'),
                onPressed: () async {
                  if (ModalRoute.of(context)?.isCurrent != true) return;
                  final saved = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(builder: (_) => const LogVisitScreen()),
                  );
                  if (saved == true && context.mounted) {
                    final scroll = PrimaryScrollController.maybeOf(context);
                    if (scroll != null && scroll.hasClients) scroll.jumpTo(0);
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        const SnackBar(
                          content: Text('Visit saved on this device.'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                  }
                },
              ),
            )
          : null,
    );
  }
}

class _Problem extends StatelessWidget {
  const _Problem(this.message, this.retry);
  final String message;
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message),
          TextButton(onPressed: retry, child: const Text('Try again')),
        ],
      ),
    ),
  );
}

class _JournalView extends ConsumerWidget {
  const _JournalView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sync = ref.watch(syncProvider);
    final journal = ref.watch(todayProvider);
    final transport = ref.watch(transportProvider);
    final demo = ref.watch(offlineDemoProvider);
    final offline = demo || transport.asData?.value == false;
    final text = Theme.of(context).textTheme;
    return journal.when(
      error: (_, _) => _Problem(
        'Couldn’t read your visits.',
        () => ref.invalidate(todayProvider),
      ),
      loading: () => const Center(child: CircularProgressIndicator()),
      data: (data) => CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            sliver: SliverList.list(
              children: [
                Row(
                  children: [
                    SvgPicture.asset('assets/mark.svg', height: 30),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Fieldbook',
                        style: text.titleLarge?.copyWith(
                          fontSize: 21,
                          letterSpacing: -.85,
                        ),
                      ),
                    ),
                    const _DemoMenu(),
                  ],
                ),
                const SizedBox(height: 18),
                Text("Today’s visits", style: text.headlineLarge),
                const SizedBox(height: 6),
                Text(
                  MaterialLocalizations.of(context).formatFullDate(data.day),
                ),
                const SizedBox(height: 20),
                SummaryCard(data),
                if (offline)
                  const _Notice(
                    Icons.cloud_off_outlined,
                    "You're offline. Visits are saved on this device.",
                  ),
                if (transport.hasError && !demo)
                  _Notice(
                    Icons.signal_wifi_off_rounded,
                    'Connection status unavailable. Sync paused.',
                    retry: () => ref.invalidate(transportProvider),
                  ),
                if (sync.storageError)
                  const _Notice(
                    Icons.info_outline,
                    'Couldn’t update sync status. We’ll try again.',
                  ),
                if (data.pending > data.waiting)
                  _Notice(
                    Icons.history_rounded,
                    '${data.pending} waiting across all days, including earlier visits.',
                  ),
                if (data.visits.isNotEmpty || data.pending > 0) ...[
                  const SizedBox(height: 20),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (data.visits.isNotEmpty)
                        Text('Visit log', style: text.titleLarge),
                      if (data.pending > 0)
                        TextButton.icon(
                          icon: const Icon(Icons.refresh_rounded, size: 20),
                          label: const Text('Retry sync'),
                          onPressed:
                              !ref.watch(onlineProvider) ||
                                  sync.activeId != null
                              ? null
                              : () => sync.trigger(force: true),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
          if (data.visits.isEmpty)
            const SliverFillRemaining(hasScrollBody: false, child: _Empty())
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              sliver: SliverList.separated(
                itemCount: data.visits.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final visit = data.visits[index];
                  return _VisitCard(
                    key: ValueKey(visit.id),
                    visit: visit,
                    active: sync.activeId == visit.id,
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

enum _Demo { fail, offline, reset }

class _DemoMenu extends ConsumerWidget {
  const _DemoMenu();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final demo = ref.watch(offlineDemoProvider);
    PopupMenuItem<_Demo> action(_Demo value, String label, {bool? checked}) {
      return PopupMenuItem<_Demo>(
        value: value,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Semantics(
          checked: checked,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(color: ink, fontSize: 15),
                ),
              ),
              const SizedBox(width: 12),
              Icon(
                switch (checked) {
                  true => Icons.check_box_rounded,
                  false => Icons.check_box_outline_blank_rounded,
                  null => Icons.restart_alt_rounded,
                },
                size: 21,
                color: checked == true ? forest : muted,
              ),
            ],
          ),
        ),
      );
    }

    return PopupMenuButton<_Demo>(
      tooltip: 'Sync demo controls',
      icon: Icon(
        demo ? Icons.cloud_off_outlined : Icons.more_horiz_rounded,
        color: forest,
      ),
      position: PopupMenuPosition.under,
      offset: const Offset(0, 8),
      elevation: 3,
      shadowColor: const Color(0x40173D32),
      color: paper,
      surfaceTintColor: Colors.transparent,
      constraints: const BoxConstraints(minWidth: 224, maxWidth: 288),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: outline),
      ),
      itemBuilder: (_) => [
        PopupMenuItem<_Demo>(
          enabled: false,
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'Sync demo',
            style: Theme.of(context).textTheme.labelMedium,
          ),
        ),
        action(
          _Demo.fail,
          'Fail next request',
          checked: ref.read(endpointProvider).failNext,
        ),
        action(_Demo.offline, 'Simulate offline', checked: demo),
        const PopupMenuDivider(height: 8),
        action(_Demo.reset, 'Restore normal'),
      ],
      onSelected: (value) {
        final api = ref.read(endpointProvider);
        switch (value) {
          case _Demo.fail:
            api.failNext = !api.failNext;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  api.failNext
                      ? 'The next request will fail once.'
                      : 'Failure cancelled.',
                ),
                duration: const Duration(seconds: 2),
              ),
            );
          case _Demo.offline:
            ref.read(offlineDemoProvider.notifier).state = !demo;
          case _Demo.reset:
            api.failNext = false;
            ref.read(offlineDemoProvider.notifier).state = false;
        }
      },
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice(this.icon, this.message, {this.retry});
  final IconData icon;
  final String message;
  final VoidCallback? retry;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 12),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFFFEBCF),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        Icon(icon, color: warning, size: 22),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            message,
            style: const TextStyle(fontSize: 14, color: warning),
          ),
        ),
        if (retry != null)
          IconButton(
            onPressed: retry,
            tooltip: 'Check connection',
            icon: const Icon(Icons.refresh_rounded),
          ),
      ],
    ),
  );
}

class _Empty extends StatelessWidget {
  const _Empty();
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SvgPicture.asset('assets/store.svg', width: 226, height: 155),
        const SizedBox(height: 8),
        Text(
          'Your day starts here',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        const Text(
          'Log your first shop visit to start\ntoday’s field journal.',
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}

class _VisitCard extends StatelessWidget {
  const _VisitCard({super.key, required this.visit, required this.active});
  final Visit visit;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final (status, icon, color) = visit.synced
        ? ('Synced', Icons.cloud_done_outlined, success)
        : active
        ? ('Syncing', Icons.sync_rounded, forest)
        : visit.retryAt != null
        ? ('Retry pending', Icons.update_rounded, warning)
        : ('Pending', Icons.schedule_rounded, warning);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: paper,
        border: Border.all(color: outline),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: mist,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.storefront_outlined,
                    color: forest,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        visit.shop,
                        style: text.titleMedium?.copyWith(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        TimeOfDay.fromDateTime(visit.createdAt).format(context),
                        style: text.labelMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (visit.note.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(visit.note),
            ],
            const Divider(height: 28, color: outline),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                spacing: 8,
                runSpacing: 8,
                children: [
                  _Label(visit.outcome.icon, visit.outcome.label, muted),
                  AnimatedSwitcher(
                    duration: motion(context),
                    child: DecoratedBox(
                      key: ValueKey(status),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: color == warning
                            ? const Color(0xFFFFF0DA)
                            : const Color(0xFFE8F3E7),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        child: _Label(icon, status, color),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.icon, this.label, this.color);
  final IconData icon;
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 17, color: color),
      const SizedBox(width: 5),
      Flexible(
        child: Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.labelMedium?.copyWith(color: color),
        ),
      ),
    ],
  );
}
