import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../visits/providers.dart';
import '../visits/visit.dart';
import 'theme.dart';

class LogVisitScreen extends ConsumerStatefulWidget {
  const LogVisitScreen({super.key});
  @override
  ConsumerState<LogVisitScreen> createState() => _LogVisitScreenState();
}

class _LogVisitScreenState extends ConsumerState<LogVisitScreen> {
  final _form = GlobalKey<FormState>();
  final _shop = TextEditingController();
  final _note = TextEditingController();
  final _shopField = GlobalKey();
  final _outcomeField = GlobalKey();
  Outcome? _outcome;
  bool _saving = false;
  bool _submitted = false;
  bool _failed = false;

  @override
  void dispose() {
    _shop.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _submitted = true;
      _failed = false;
    });
    final validName = _form.currentState!.validate();
    if (!validName || _outcome == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final field = validName ? _outcomeField : _shopField;
        Scrollable.ensureVisible(
          field.currentContext!,
          alignment: .15,
          duration: motion(context),
        );
      });
      return;
    }
    setState(() => _saving = true);
    final db = ref.read(repositoryProvider).requireValue;
    final sync = ref.read(syncProvider);
    try {
      await db.add(_shop.text, _outcome!, _note.text);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _failed = true;
        });
      }
      return;
    }
    sync.trigger();
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Expanded(
                child: Form(
                  key: _form,
                  autovalidateMode: _submitted
                      ? AutovalidateMode.onUserInteraction
                      : AutovalidateMode.disabled,
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: IconButton.outlined(
                            onPressed: _saving
                                ? null
                                : () => Navigator.maybePop(context),
                            tooltip: 'Back',
                            icon: const Icon(Icons.arrow_back_rounded),
                            style: IconButton.styleFrom(
                              backgroundColor: paper,
                              foregroundColor: forest,
                              minimumSize: const Size.square(48),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text('Log a visit', style: text.headlineLarge),
                        const SizedBox(height: 6),
                        const Text("Capture the details while they're fresh."),
                        const SizedBox(height: 28),
                        Text(
                          'Shop name',
                          key: _shopField,
                          style: text.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Semantics(
                          label: 'Shop name, required',
                          child: TextFormField(
                            controller: _shop,
                            readOnly: _saving,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.next,
                            maxLength: 100,
                            decoration: const InputDecoration(
                              prefixIcon: Icon(Icons.storefront_outlined),
                              hintText: 'e.g. Green Leaf Market',
                              counterText: '',
                            ),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                ? 'Enter a shop name.'
                                : null,
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'Outcome',
                          key: _outcomeField,
                          style: text.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        for (final option in Outcome.values)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: _Choice(
                              option: option,
                              selected: _outcome == option,
                              onTap: _saving
                                  ? null
                                  : () => setState(() => _outcome = option),
                            ),
                          ),
                        if (_submitted && _outcome == null)
                          Semantics(
                            liveRegion: true,
                            child: const Text(
                              'Choose an outcome.',
                              style: TextStyle(color: error),
                            ),
                          ),
                        const SizedBox(height: 16),
                        Text.rich(
                          TextSpan(
                            text: 'Note',
                            children: [
                              TextSpan(
                                text: '  (optional)',
                                style: text.bodyMedium,
                              ),
                            ],
                          ),
                          style: text.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Semantics(
                          label: 'Note, optional',
                          child: TextFormField(
                            controller: _note,
                            readOnly: _saving,
                            maxLength: 500,
                            minLines: 3,
                            maxLines: 5,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              hintText: 'Anything to remember?',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Footer(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_failed)
                      Semantics(
                        liveRegion: true,
                        child: const Padding(
                          padding: EdgeInsets.only(bottom: 12),
                          child: Text(
                            'Couldn’t save on this device. Check storage and try again.',
                            style: TextStyle(color: error),
                          ),
                        ),
                      ),
                    FilledButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: _saving
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.check_rounded, size: 22),
                      label: Text(_saving ? 'Saving…' : 'Save visit'),
                    ),
                    if (MediaQuery.viewInsetsOf(context).bottom == 0) ...[
                      const SizedBox(height: 10),
                      Text(
                        'Saved on this device first.',
                        style: text.labelMedium,
                      ),
                    ],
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

class _Choice extends StatelessWidget {
  const _Choice({
    required this.option,
    required this.selected,
    required this.onTap,
  });
  final Outcome option;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    return Semantics(
      checked: selected,
      inMutuallyExclusiveGroup: true,
      child: AnimatedContainer(
        duration: motion(context),
        decoration: BoxDecoration(
          borderRadius: radius,
          color: selected ? mist : paper,
          border: Border.all(
            color: selected ? forest : outline,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              child: Row(
                children: [
                  Icon(option.icon, color: forest, size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      option.label,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: selected ? forest : const Color(0xFF839389),
                    size: 21,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
