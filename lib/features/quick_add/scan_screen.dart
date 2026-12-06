import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/models/user.dart';
import '../../data/providers.dart';
import '../../data/repositories/user_repositories.dart';
import '../../design/components.dart';
import '../../design/components/cap_scale.dart';
import '../../design/tokens.dart';
import '../../design/type.dart';
import '../../domain/food/meals.dart';
import '../../domain/nutrition/totals.dart';
import '../../domain/time/day_key.dart';
import '../log/log_actions.dart';
import 'custom_food_screen.dart';
import 'quick_add_widgets.dart';

/// Takes or picks a photo. Overridden in tests.
abstract class PhotoSource {
  Future<({Uint8List bytes, String mimeType})?> pick({required bool camera});
}

class ImagePickerPhotoSource implements PhotoSource {
  @override
  Future<({Uint8List bytes, String mimeType})?> pick({
    required bool camera,
  }) async {
    final file = await ImagePicker().pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      // Plenty for a plate, and well under the function's 5 MB cap.
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 80,
    );
    if (file == null) return null;
    final ext = file.path.split('.').last.toLowerCase();
    final mime = switch (ext) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'heic' => 'image/heic',
      'heif' => 'image/heif',
      _ => 'image/jpeg',
    };
    return (bytes: await file.readAsBytes(), mimeType: mime);
  }
}

final photoSourceProvider = Provider<PhotoSource>(
  (_) => ImagePickerPhotoSource(),
);

/// Scans left today.
final scanUsageProvider = StreamProvider<ScanUsage>((ref) {
  if (ref.watch(uidProvider) == null) {
    return Stream.value(
      const ScanUsage(used: 0, limit: ScanUsage.defaultLimit),
    );
  }
  final day = ref.watch(todayProvider).valueOrNull ?? DayKey.today();
  return ref.watch(scanRepositoryProvider).watchUsage(day);
});

/// One food on a scanned plate. [scale] multiplies the estimated portion.
class PlateItem implements NutritionSource {
  PlateItem({
    required this.name,
    required this.portion,
    required this.baseCalories,
    required this.baseNutrients,
    this.note,
    this.scale = 1,
  });

  factory PlateItem.fromJson(Map<String, dynamic> j) => PlateItem(
    name: j['name'] as String? ?? 'Food',
    portion: j['portion'] as String?,
    baseCalories: (j['calories'] as num?)?.toDouble() ?? 0,
    baseNutrients: {
      for (final MapEntry(:key, :value)
          in ((j['nutrients'] as Map?) ?? const {}).entries)
        if (value is num) key as String: value.toDouble(),
    },
    note: j['note'] as String?,
  );

  final String name;
  final String? portion;
  final double baseCalories;
  final Map<String, double> baseNutrients;
  final String? note;
  double scale;

  @override
  double get calories => baseCalories;
  @override
  Map<String, double> get nutrients => baseNutrients;
  @override
  double get servings => scale;
}

enum ScanStage { capture, estimating, result, noScans, unreadable, offline }

/// Scan a meal: photo and note → an AI estimate per food → fix portions →
/// log. Pops with true once something was logged or planned.
class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key, required this.slot});
  final MealSlot slot;

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen> {
  ScanStage _stage = ScanStage.capture;
  ({Uint8List bytes, String mimeType})? _photo;
  final _note = TextEditingController();
  String _plateName = 'Your plate';
  List<PlateItem> _items = [];
  bool _saveCustom = false;
  bool _busy = false;

  /// Bumped on Cancel, so a late answer is ignored.
  int _attempt = 0;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _pick({required bool camera}) async {
    try {
      final p = await ref.read(photoSourceProvider).pick(camera: camera);
      if (p != null && mounted) setState(() => _photo = p);
    } on Object catch (e) {
      debugPrint('pick photo: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            camera
                ? 'Couldn’t open the camera. Check camera access in Settings.'
                : 'Couldn’t open your photos. Check photo access in Settings.',
          ),
        ),
      );
    }
  }

  Future<void> _estimate() async {
    final photo = _photo;
    if (photo == null) return;
    final attempt = ++_attempt;
    setState(() => _stage = ScanStage.estimating);
    try {
      final res = await ref
          .read(scanRepositoryProvider)
          .estimate(
            imageBase64: base64Encode(photo.bytes),
            mimeType: photo.mimeType,
            note: _note.text,
          );
      if (!mounted || attempt != _attempt) return;
      setState(() {
        _plateName = res['name'] as String? ?? 'Your plate';
        _items = [
          for (final i in (res['items'] as List? ?? const []))
            PlateItem.fromJson(Map<String, dynamic>.from(i as Map)),
        ];
        _stage = _items.isEmpty ? ScanStage.unreadable : ScanStage.result;
      });
    } on FirebaseFunctionsException catch (e) {
      if (!mounted || attempt != _attempt) return;
      debugPrint('estimate: ${e.code} ${e.message}');
      setState(
        () => _stage = switch (e.code) {
          'resource-exhausted' => ScanStage.noScans,
          'unavailable' || 'deadline-exceeded' => ScanStage.offline,
          _ => ScanStage.unreadable,
        },
      );
    } on Object catch (e) {
      if (!mounted || attempt != _attempt) return;
      debugPrint('estimate: $e');
      setState(
        () => _stage = isOfflineError(e)
            ? ScanStage.offline
            : ScanStage.unreadable,
      );
    }
  }

  void _cancel() => setState(() {
    _attempt++;
    _stage = ScanStage.capture;
  });

  Future<void> _addMissing() async {
    final food = await Navigator.of(context).push<CustomFood>(
      MaterialPageRoute(
        builder: (_) => CustomFoodScreen(slot: widget.slot, returnOnly: true),
      ),
    );
    if (food == null || !mounted) return;
    setState(
      () => _items.add(
        PlateItem(
          name: food.name,
          portion: food.servingSize,
          baseCalories: food.calories,
          baseNutrients: food.nutrients,
        ),
      ),
    );
  }

  void _log({MealSlot? plan}) {
    if (_items.isEmpty) return;
    setState(() => _busy = true);
    final day = ref.read(todayProvider).valueOrNull ?? DayKey.today();
    final meal = (plan ?? widget.slot).label;
    if (_saveCustom) {
      final t = sumTotals(_items);
      unawaited(
        ref
            .read(customFoodsRepositoryProvider)
            .add(
              CustomFood(
                name: _plateName,
                calories: t.calories,
                servingSize: '1 plate',
                // A nutrient some item didn't report is unknown for the plate.
                nutrients: {
                  for (final MapEntry(:key, :value) in t.nutrients.entries)
                    if (!t.partial.contains(key)) key: value,
                },
              ),
            )
            .catchError((Object e) => debugPrint('save plate: $e')),
      );
    }
    final nav = Navigator.of(context);
    final done = logEntriesWithUndo(context, ref, [
      for (final i in _items)
        Entry(
          date: day.id,
          meal: meal,
          name: i.name,
          servings: i.scale,
          calories: i.baseCalories,
          nutrients: i.baseNutrients,
          servingSize: i.portion,
          planned: plan != null,
          source: 'ai',
        ),
    ]);
    nav.pop(true);
    unawaited(done);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    final result = _stage == ScanStage.result;
    final title = result ? 'Your plate' : 'Scan a meal';
    return PopScope(
      canPop: !result,
      onPopInvokedWithResult: (didPop, _) {
        // Back from the result returns to the photo, not out of the scan.
        if (!didPop) setState(() => _stage = ScanStage.capture);
      },
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 72,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CapScale(
                max: CapScale.headline,
                child: Text(
                  title,
                  style: CcType.headline.copyWith(fontSize: 26, color: c.ink),
                ),
              ),
              Text(
                'Adding to ${widget.slot.label}',
                style: CcType.caption.copyWith(color: c.inkMuted),
              ),
            ],
          ),
        ),
        bottomNavigationBar: switch (_stage) {
          ScanStage.capture => LogBar(
            label: 'Estimate nutrition',
            onLog: _photo == null ? null : _estimate,
          ),
          ScanStage.result => LogBar(
            label: _items.length == 1
                ? 'Log to ${widget.slot.label}'
                : 'Log ${_items.length} items to ${widget.slot.label}',
            busy: _busy,
            onLog: _items.isEmpty ? null : _log,
            onPlan: (s) => _log(plan: s),
          ),
          _ => null,
        },
        body: switch (_stage) {
          ScanStage.capture => _capture(context),
          ScanStage.estimating => _Estimating(onCancel: _cancel),
          ScanStage.result => _result(context),
          ScanStage.noScans => _Problem(
            key: const Key('scan-no-scans'),
            icon: Icons.schedule,
            title: 'That’s today’s scans',
            body:
                'They reset at midnight. You can still search or enter it '
                'yourself.',
            primary: ('Custom food', _customInstead),
          ),
          ScanStage.unreadable => _Problem(
            key: const Key('scan-unreadable'),
            icon: Icons.no_photography_outlined,
            title: 'Couldn’t read that photo',
            body:
                'Try again closer, with the whole plate in frame and good '
                'light. This one didn’t use a scan.',
            primary: ('Retake', _cancel),
            secondary: ('Custom food', _customInstead),
          ),
          ScanStage.offline => _Problem(
            key: const Key('scan-offline'),
            icon: Icons.wifi_off,
            title: 'Scanning needs a connection',
            body:
                'Your foods, favorites and custom entries still work '
                'offline and sync later.',
            primary: ('Try again', _estimate),
            secondary: ('Custom food', _customInstead),
          ),
        },
      ),
    );
  }

  Future<void> _customInstead() async {
    final nav = Navigator.of(context);
    final logged = await nav.push<bool>(
      MaterialPageRoute(builder: (_) => CustomFoodScreen(slot: widget.slot)),
    );
    if (logged == true && mounted) nav.pop(true);
  }

  Widget _capture(BuildContext context) {
    final c = context.cc;
    final usage = ref.watch(scanUsageProvider).valueOrNull;
    final photo = _photo;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        Space.lg,
        Space.sm,
        Space.lg,
        Space.xxl,
      ),
      children: [
        ClipRRect(
          borderRadius: Corners.lgAll,
          child: Container(
            height: 300,
            color: c.heroGround,
            child: photo == null
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.restaurant, size: 48, color: c.heroMuted),
                        const SizedBox(height: Space.md),
                        Text(
                          'Get the whole plate in frame',
                          style: CcType.callout.copyWith(color: c.heroInk),
                        ),
                      ],
                    ),
                  )
                : Semantics(
                    image: true,
                    label: 'Your photo',
                    child: Image.memory(
                      photo.bytes,
                      key: const Key('scan-photo'),
                      fit: BoxFit.cover,
                      width: double.infinity,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: Space.md),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('scan-camera'),
                onPressed: () => _pick(camera: true),
                icon: const Icon(Icons.photo_camera_outlined),
                label: Text(photo == null ? 'Take photo' : 'Retake'),
              ),
            ),
            const SizedBox(width: Space.md),
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('scan-library'),
                onPressed: () => _pick(camera: false),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('From library'),
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.md),
        CcCard(
          dividers: false,
          padding: const EdgeInsets.fromLTRB(14, Space.md, 14, 0),
          children: [
            Text.rich(
              TextSpan(
                text: 'ANYTHING THE PHOTO WON’T SHOW?',
                children: [
                  TextSpan(
                    text: '  optional',
                    style: CcType.caption.copyWith(letterSpacing: 0),
                  ),
                ],
              ),
              style: CcType.label.copyWith(color: c.inkMuted),
            ),
            TextField(
              key: const Key('scan-note'),
              controller: _note,
              maxLength: 300,
              textCapitalization: TextCapitalization.sentences,
              style: CcType.subtitle.copyWith(fontSize: 16, color: c.ink),
              decoration: bareInput(
                hint: 'Ate about half the rice',
                counter: false,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.md),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text:
                      'Uses 1 of today’s ${usage?.limit ?? ScanUsage.defaultLimit} scans',
                ),
                if (usage != null)
                  TextSpan(
                    text: ' · ${usage.left} left',
                    style: TextStyle(color: c.ink, fontWeight: FontWeight.w700),
                  ),
                const TextSpan(
                  text:
                      '. The photo is sent to Google’s Gemini to make the '
                      'estimate.',
                ),
              ],
            ),
            style: CcType.caption.copyWith(color: c.inkMuted),
          ),
        ),
      ],
    );
  }

  Widget _result(BuildContext context) {
    final c = context.cc;
    final hideCalories = ref.watch(prefsProvider).hideCalories;
    final t = sumTotals(_items);
    String grams(String key) {
      final v = t.nutrients[key];
      if (v == null) return '—';
      return '${formatGrams(v)}${t.partial.contains(key) ? '+' : ''}';
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        Space.lg,
        Space.sm,
        Space.lg,
        Space.xxl,
      ),
      children: [
        Container(
          padding: const EdgeInsets.all(Space.md),
          decoration: BoxDecoration(
            color: c.closingSoon.withValues(alpha: 0.14),
            borderRadius: Corners.mdAll,
            border: Border.all(color: c.closingSoon.withValues(alpha: 0.5)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: ShapeDecoration(
                  color: c.ink,
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  'AI ESTIMATE',
                  style: CcType.label.copyWith(color: c.surface, fontSize: 11),
                ),
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: Text(
                  'Photo estimates are rough. Check each portion before you log.',
                  style: CcType.caption.copyWith(color: c.ink),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.md),
        CcCard(
          children: [
            for (final (n, i) in _items.indexed)
              _PlateRow(
                key: Key('plate-$n'),
                item: i,
                hideCalories: hideCalories,
                onScale: (s) => setState(() => i.scale = s),
                onRemove: () => setState(() => _items.removeAt(n)),
              ),
            InkWell(
              key: const Key('plate-add'),
              onTap: _addMissing,
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    Icon(Icons.add, color: c.accentText, size: 20),
                    const SizedBox(width: Space.sm),
                    Flexible(
                      child: Text(
                        'Add something it missed',
                        style: CcType.button.copyWith(
                          fontSize: 14,
                          color: c.accentText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.md),
        Row(
          children: [
            if (!hideCalories) ...[
              _Total(formatKcal(t.calories), 'kcal', c.kcal, Brand.navy),
              const SizedBox(width: Space.sm),
            ],
            _Total(grams('protein_g'), 'Protein', Brand.brick, Colors.white),
            const SizedBox(width: Space.sm),
            _Total(grams('carbs_g'), 'Carbs', Brand.pine, Colors.white),
            const SizedBox(width: Space.sm),
            _Total(
              grams('fat_g'),
              'Fat',
              Brand.dogwood,
              const Color(0xFF3A0F1E),
            ),
          ],
        ),
        const SizedBox(height: Space.md),
        CcCard(
          children: [
            SwitchListTile(
              key: const Key('plate-save'),
              value: _saveCustom,
              onChanged: (v) => setState(() => _saveCustom = v),
              title: Text(
                'Save as a custom food',
                style: CcType.subtitle.copyWith(fontSize: 16, color: c.ink),
              ),
              subtitle: Text(
                'Log this plate again without a scan',
                style: CcType.caption.copyWith(color: c.inkMuted),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Portion multipliers a plate row offers.
const _scales = [0.5, 0.75, 1.0, 1.5, 2.0];

class _PlateRow extends StatelessWidget {
  const _PlateRow({
    super.key,
    required this.item,
    required this.hideCalories,
    required this.onScale,
    required this.onRemove,
  });

  final PlateItem item;
  final bool hideCalories;
  final ValueChanged<double> onScale;
  final VoidCallback onRemove;

  static String _times(double s) => formatServings(s).split(' ').first;

  String get _portionLabel {
    final p = item.portion ?? 'estimated portion';
    return item.scale == 1 ? p : '${_times(item.scale)} × $p';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    final p = item.baseNutrients['protein_g'];
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: CcType.subtitle.copyWith(fontSize: 16, color: c.ink),
                ),
                const SizedBox(height: 4),
                PopupMenuButton<double>(
                  tooltip: 'Change portion',
                  initialValue: item.scale,
                  onSelected: onScale,
                  itemBuilder: (_) => [
                    for (final s in _scales)
                      PopupMenuItem(
                        value: s,
                        child: Text(
                          s == 1
                              ? 'As estimated (${item.portion ?? '1 portion'})'
                              : '${_times(s)} × the estimate',
                        ),
                      ),
                  ],
                  child: Semantics(
                    button: true,
                    label: 'Portion $_portionLabel. Change',
                    excludeSemantics: true,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 32),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: ShapeDecoration(
                        color: c.raised,
                        shape: StadiumBorder(side: BorderSide(color: c.line)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              _portionLabel,
                              style: CcType.caption.copyWith(
                                color: c.ink,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Icon(Icons.expand_more, size: 16, color: c.ink),
                        ],
                      ),
                    ),
                  ),
                ),
                if (item.note != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    item.note!,
                    style: CcType.caption.copyWith(color: c.inkMuted),
                  ),
                ],
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (!hideCalories)
                Text(
                  formatKcal(item.baseCalories * item.scale),
                  style: CcType.number.copyWith(fontSize: 16, color: c.ink),
                ),
              Text(
                p == null ? '— P' : '${formatGrams(p * item.scale)} P',
                style: CcType.caption.copyWith(
                  color: c.protein,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          IconButton(
            tooltip: 'Remove ${item.name}',
            onPressed: onRemove,
            icon: Icon(Icons.close, color: c.inkMuted, size: 20),
          ),
        ],
      ),
    );
  }
}

class _Total extends StatelessWidget {
  const _Total(this.value, this.label, this.bg, this.fg);
  final String value;
  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Semantics(
      label: '$label $value',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(color: bg, borderRadius: Corners.mdAll),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: CcType.title.copyWith(color: fg, fontSize: 22),
              ),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label.toUpperCase(),
                style: CcType.label.copyWith(color: fg, fontSize: 11),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Estimating extends StatelessWidget {
  const _Estimating({required this.onCancel});
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Space.xxl),
        child: Column(
          key: const Key('scan-estimating'),
          mainAxisSize: MainAxisSize.min,
          children: [
            const DiamondLoader(),
            const SizedBox(height: Space.lg),
            Semantics(
              liveRegion: true,
              child: Text(
                'Looking at your plate…',
                style: CcType.title.copyWith(color: c.ink),
              ),
            ),
            const SizedBox(height: Space.lg),
            OutlinedButton(onPressed: onCancel, child: const Text('Cancel')),
          ],
        ),
      ),
    );
  }
}

class _Problem extends StatelessWidget {
  const _Problem({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    required this.primary,
    this.secondary,
  });

  final IconData icon;
  final String title;
  final String body;
  final (String, VoidCallback) primary;
  final (String, VoidCallback)? secondary;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    return ListView(
      padding: const EdgeInsets.all(Space.lg),
      children: [
        CcCard(
          padding: const EdgeInsets.all(Space.lg),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: c.ink, size: 28),
                const SizedBox(width: Space.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          title,
                          style: CcType.title.copyWith(color: c.ink),
                        ),
                      ),
                      const SizedBox(height: Space.xs),
                      Text(
                        body,
                        style: CcType.callout.copyWith(color: c.inkMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.lg),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: primary.$2,
                    child: Text(primary.$1),
                  ),
                ),
                if (secondary case final s?) ...[
                  const SizedBox(width: Space.md),
                  Expanded(
                    child: OutlinedButton(onPressed: s.$2, child: Text(s.$1)),
                  ),
                ],
              ],
            ),
          ],
        ),
      ],
    );
  }
}
