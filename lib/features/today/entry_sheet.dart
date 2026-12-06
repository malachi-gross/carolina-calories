import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/user.dart';
import '../../data/providers.dart';
import '../../design/components.dart';
import '../../design/components/cap_scale.dart';
import '../../design/tokens.dart';
import '../../design/type.dart';
import '../../domain/food/meals.dart';
import '../../domain/time/day_key.dart';
import '../dining/item_sheet.dart' show ServingStepper;
import 'entry_actions.dart';

Future<void> showEntrySheet(BuildContext context, Entry entry) {
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => EntrySheet(entry: entry),
  );
}

/// Edit one entry: servings, meal, time; delete; mark a planned one eaten.
class EntrySheet extends ConsumerStatefulWidget {
  const EntrySheet({super.key, required this.entry});
  final Entry entry;

  @override
  ConsumerState<EntrySheet> createState() => _EntrySheetState();
}

class _EntrySheetState extends ConsumerState<EntrySheet> {
  late double _servings = widget.entry.servings;
  late MealSlot _meal = MealSlot.fromName(widget.entry.meal);
  late DateTime _at = widget.entry.loggedAt ?? DateTime.now();

  Entry get _edited => widget.entry.copyWith(
    servings: _servings,
    meal: _meal.label,
    loggedAt: _at,
  );

  bool get _changed {
    final e = widget.entry;
    return _servings != e.servings ||
        _meal != MealSlot.fromName(e.meal) ||
        _at != (e.loggedAt ?? _at);
  }

  Future<void> _pickTime() async {
    final local = CampusTime.local(_at);
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: local.hour, minute: local.minute),
    );
    if (t == null || !mounted) return;
    setState(() {
      _at = widget.entry.day.start.add(
        Duration(hours: t.hour, minutes: t.minute),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    final e = widget.entry;
    final hide = ref.watch(prefsProvider).hideCalories;
    double? per(String k) => e.nutrients[k];
    double? scaled(double? v) => v == null ? null : v * _servings;
    final nav = Navigator.of(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        Space.gutter,
        0,
        Space.gutter,
        Space.lg + MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (e.planned)
            Text('PLANNED', style: CcType.label.copyWith(color: c.accentText)),
          CapScale(
            max: CapScale.headline,
            child: Text(e.name, style: CcType.headline.copyWith(color: c.ink)),
          ),
          if (e.servingSize != null) ...[
            const SizedBox(height: Space.xs),
            Text(
              'Serving: ${e.servingSize}',
              style: CcType.callout.copyWith(color: c.inkMuted),
            ),
          ],
          const SizedBox(height: Space.lg),
          ServingStepper(
            servings: _servings,
            onMinus: () =>
                setState(() => _servings = (_servings - 0.5).clamp(0.5, 10)),
            onPlus: () =>
                setState(() => _servings = (_servings + 0.5).clamp(0.5, 10)),
          ),
          const SizedBox(height: Space.lg),
          MacroChips(
            calories: e.calories * _servings,
            proteinG: scaled(per('protein_g')),
            carbsG: scaled(per('carbs_g')),
            fatG: scaled(per('fat_g')),
            hideCalories: hide,
          ),
          const SectionLabel('Meal'),
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.sm,
            children: [
              for (final s in MealSlot.values)
                FilterPill(
                  label: s.label,
                  selected: _meal == s,
                  onTap: () => setState(() => _meal = s),
                ),
            ],
          ),
          const SizedBox(height: Space.md),
          CcCard(
            children: [
              ListTile(
                key: const Key('entry-time'),
                title: Text(
                  e.planned ? 'Planned at' : 'Eaten at',
                  style: CcType.subtitle.copyWith(color: c.ink),
                ),
                trailing: Text(
                  formatClock(CampusTime.local(_at)),
                  style: CcType.number.copyWith(color: c.ink),
                ),
                onTap: _pickTime,
              ),
            ],
          ),
          const SizedBox(height: Space.xl),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  key: const Key('entry-delete'),
                  onPressed: () {
                    nav.pop();
                    deleteWithUndo(context, ref, e);
                  },
                  child: Text('Delete', style: TextStyle(color: c.warning)),
                ),
              ),
              const SizedBox(width: Space.md),
              Expanded(
                flex: 2,
                child: FilledButton(
                  key: const Key('entry-save'),
                  onPressed: () {
                    final edited = _edited;
                    nav.pop();
                    if (e.planned) {
                      // Save edits and mark eaten in one write.
                      saveEntry(
                        context,
                        ref,
                        edited.copyWith(
                          planned: false,
                          loggedAt: DateTime.now(),
                        ),
                      );
                    } else if (_changed) {
                      saveEntry(context, ref, edited);
                    }
                  },
                  child: Text(
                    e.planned ? 'Mark eaten' : (_changed ? 'Save' : 'Done'),
                  ),
                ),
              ),
            ],
          ),
          if (e.planned && _changed) ...[
            const SizedBox(height: Space.sm),
            TextButton(
              key: const Key('entry-save-plan'),
              onPressed: () {
                final edited = _edited;
                nav.pop();
                saveEntry(context, ref, edited);
              },
              child: const Text('Save, still planned'),
            ),
          ],
        ],
      ),
    );
  }
}
