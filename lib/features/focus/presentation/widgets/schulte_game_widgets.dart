import 'package:material_ui/material_ui.dart';

/// App bar used by the Schulte challenge.
///
/// This widget owns presentation only. Navigation, timer formatting, and grid
/// changes remain controlled by the screen.
class SchulteGameAppBar extends StatelessWidget implements PreferredSizeWidget {
  const SchulteGameAppBar({
    required this.title,
    required this.gridSize,
    required this.backgroundColor,
    required this.menuColor,
    required this.timerColor,
    required this.outlineColor,
    required this.onBack,
    required this.onGridSizeSelected,
    super.key,
  });

  static const List<int> gridOptions = [5, 6, 7, 8, 9, 10];

  final Widget title;
  final int gridSize;
  final Color backgroundColor;
  final Color menuColor;
  final Color timerColor;
  final Color outlineColor;
  final VoidCallback onBack;
  final ValueChanged<int> onGridSizeSelected;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: backgroundColor,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      leading: IconButton(
        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        onPressed: onBack,
        icon: Icon(Icons.arrow_back, color: timerColor),
      ),
      title: title,
      actions: [
        PopupMenuButton<int>(
          tooltip: 'Grid size',
          color: menuColor,
          surfaceTintColor: Colors.transparent,
          elevation: 6,
          position: PopupMenuPosition.under,
          offset: const Offset(0, 4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: outlineColor),
          ),
          onSelected: onGridSizeSelected,
          itemBuilder: (context) => gridOptions
              .map(
                (size) => PopupMenuItem<int>(
                  value: size,
                  child: Text(
                    '$size×$size  (1–${size * size})',
                    textDirection: TextDirection.ltr,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: timerColor,
                      fontWeight: size == gridSize
                          ? FontWeight.w700
                          : FontWeight.w400,
                    ),
                  ),
                ),
              )
              .toList(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                border: Border.all(color: outlineColor),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '$gridSize×$gridSize',
                textDirection: TextDirection.ltr,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: timerColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Responsive, presentation-only number board for the Schulte challenge.
class SchulteBoard extends StatelessWidget {
  const SchulteBoard({
    required this.gridSize,
    required this.numbers,
    required this.size,
    required this.cellBackgroundColor,
    required this.borderColor,
    required this.numberColor,
    required this.enabled,
    required this.onNumberSelected,
    super.key,
  });

  final int gridSize;
  final List<int> numbers;
  final double size;
  final Color cellBackgroundColor;
  final Color borderColor;
  final Color numberColor;
  final bool enabled;
  final ValueChanged<int> onNumberSelected;

  @override
  Widget build(BuildContext context) {
    final cellSize = size / gridSize;
    final numberFontSize = (cellSize * 0.34).clamp(11.0, 25.0).toDouble();

    return SizedBox(
      width: size,
      height: size,
      child: Table(
        border: TableBorder.all(color: borderColor, width: 1.0),
        children: List<TableRow>.generate(
          gridSize,
          (row) => TableRow(
            children: List<Widget>.generate(gridSize, (col) {
              final index = row * gridSize + col;
              final number = numbers[index];
              return SizedBox(
                width: cellSize,
                height: cellSize,
                child: Material(
                  color: cellBackgroundColor,
                  child: InkWell(
                    onTap: enabled ? () => onNumberSelected(number) : null,
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Padding(
                          padding: EdgeInsets.all(gridSize >= 8 ? 2 : 6),
                          child: Text(
                            '$number',
                            textDirection: TextDirection.ltr,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: numberColor,
                                  fontSize: numberFontSize,
                                  fontWeight: FontWeight.w400,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
