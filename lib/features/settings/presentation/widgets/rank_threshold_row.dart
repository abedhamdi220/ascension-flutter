import 'package:material_ui/material_ui.dart';

class RankThresholdRow extends StatelessWidget {
  const RankThresholdRow({
    required this.label,
    required this.value,
    required this.textPrimary,
    required this.onChanged,
    super.key,
  });

  final String label;
  final int value;
  final Color textPrimary;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: textPrimary),
          ),
        ),
        IconButton(
          onPressed: value > 0 ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove_circle_outline),
        ),
        SizedBox(
          width: 36,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(color: textPrimary, fontWeight: FontWeight.w600),
          ),
        ),
        IconButton(
          onPressed: () => onChanged(value + 1),
          icon: const Icon(Icons.add_circle_outline),
        ),
      ],
    );
  }
}
