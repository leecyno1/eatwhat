import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../controllers/multi_requirement_composer.dart';

/// 多人忌口/想吃面板：每个人各自填写忌口与想吃的，合成一份共餐约束。
/// 任何一人的忌口都会整桌避开；想吃作为正向信号。确认后回填首页输入槽，
/// 并把忌口词与人数下发到结构化约束。
class MultiRequirementSheet extends StatefulWidget {
  const MultiRequirementSheet({
    super.key,
    required this.onConfirm,
    this.initialEntries = const [],
  });

  final ValueChanged<MultiRequirementResult> onConfirm;
  final List<MultiRequirementEntry> initialEntries;

  @override
  State<MultiRequirementSheet> createState() => _MultiRequirementSheetState();
}

class _MultiRequirementSheetState extends State<MultiRequirementSheet> {
  late final List<_PersonRow> _rows;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialEntries;
    // 首次打开默认给两行，呼应“几个人一起吃”；再次编辑时按原条目回填。
    final seed = initial.isEmpty
        ? const [MultiRequirementEntry(), MultiRequirementEntry()]
        : initial;
    _rows = [for (final entry in seed) _PersonRow(entry)];
  }

  @override
  void dispose() {
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  void _addPerson() {
    setState(() => _rows.add(_PersonRow(const MultiRequirementEntry())));
  }

  void _removePerson(int index) {
    if (_rows.length <= 1) return;
    final removed = _rows.removeAt(index);
    setState(() {});
    // 先让旧 TextField 随重建卸载，再释放控制器，避免 dispose 时仍被引用。
    WidgetsBinding.instance.addPostFrameCallback((_) => removed.dispose());
  }

  void _confirm() {
    final entries = [
      for (final row in _rows)
        MultiRequirementEntry(
          dislikes: row.dislikes.text,
          wants: row.wants.text,
        ),
    ];
    final result = composeMultiRequirement(entries);
    Navigator.of(context).pop();
    widget.onConfirm(result);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text('几个人一起吃', style: AppType.section)),
                IconButton(
                  tooltip: '关闭',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(
                    Icons.close_rounded,
                    color: AppPalette.inkSoft,
                    size: 20,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '每个人各自写下忌口和想吃的，任何一人忌口都会整桌避开。',
              style: TextStyle(color: AppPalette.inkSoft, fontSize: 12.5),
            ),
            const SizedBox(height: AppSpacing.md),
            for (var i = 0; i < _rows.length; i++) ...[
              _PersonCard(
                index: i,
                row: _rows[i],
                canRemove: _rows.length > 1,
                onRemove: () => _removePerson(i),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: const ValueKey('multi-req-add-person'),
                onPressed: _addPerson,
                icon: const Icon(Icons.person_add_alt_rounded, size: 18),
                label: const Text('加一个人'),
                style: TextButton.styleFrom(foregroundColor: AppPalette.leaf),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton.icon(
              key: const ValueKey('multi-req-confirm'),
              onPressed: _confirm,
              style: FilledButton.styleFrom(
                backgroundColor: AppPalette.leaf,
                foregroundColor: AppPalette.night,
              ),
              icon: const Icon(Icons.check_rounded, size: 18),
              label: const Text('就按这些来'),
            ),
          ],
        ),
      ),
    );
  }
}

/// 一行对应一个人的两个输入控制器，随行增删一起创建/释放。
class _PersonRow {
  _PersonRow(MultiRequirementEntry entry)
      : dislikes = TextEditingController(text: entry.dislikes),
        wants = TextEditingController(text: entry.wants);

  final TextEditingController dislikes;
  final TextEditingController wants;

  void dispose() {
    dislikes.dispose();
    wants.dispose();
  }
}

class _PersonCard extends StatelessWidget {
  const _PersonCard({
    required this.index,
    required this.row,
    required this.canRemove,
    required this.onRemove,
  });

  final int index;
  final _PersonRow row;
  final bool canRemove;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 10, 12),
      decoration: BoxDecoration(
        color: AppPalette.surfaceMuted,
        borderRadius: AppRadii.card,
        border: Border.all(color: AppPalette.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.person_rounded, size: 16, color: AppPalette.leaf),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '第 ${index + 1} 位',
                  style: TextStyle(
                    color: AppPalette.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (canRemove)
                IconButton(
                  key: ValueKey('multi-req-remove-$index'),
                  tooltip: '移除这位',
                  visualDensity: VisualDensity.compact,
                  onPressed: onRemove,
                  icon: Icon(
                    Icons.remove_circle_outline_rounded,
                    size: 18,
                    color: AppPalette.inkSoft,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          _LabeledField(
            fieldKey: ValueKey('multi-req-dislikes-$index'),
            label: '忌口',
            hint: '如：牛肉、香菜',
            controller: row.dislikes,
          ),
          const SizedBox(height: 8),
          _LabeledField(
            fieldKey: ValueKey('multi-req-wants-$index'),
            label: '想吃',
            hint: '如：面条、米饭',
            controller: row.wants,
          ),
        ],
      ),
    );
  }
}

class _LabeledField extends StatelessWidget {
  const _LabeledField({
    required this.fieldKey,
    required this.label,
    required this.hint,
    required this.controller,
  });

  final Key fieldKey;
  final String label;
  final String hint;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 34,
          child: Text(
            label,
            style: TextStyle(
              color: AppPalette.inkSoft,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              letterSpacing: .6,
            ),
          ),
        ),
        Expanded(
          child: TextField(
            key: fieldKey,
            controller: controller,
            textInputAction: TextInputAction.next,
            style: TextStyle(
              color: AppPalette.ink,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
            decoration: InputDecoration(
              isDense: true,
              hintText: hint,
              hintStyle: TextStyle(
                color: AppPalette.inkSoft.withValues(alpha: .8),
                fontSize: 12.5,
              ),
              border: const OutlineInputBorder(),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 8,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
