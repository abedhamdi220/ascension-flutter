import 'package:material_ui/material_ui.dart';


class AppTextEntryDialog extends StatefulWidget {
  const AppTextEntryDialog({
    required this.title,
    required this.decoration,
    required this.cancelLabel,
    required this.saveLabel,
    super.key,
    this.initialValue = '',
    this.textCapitalization = TextCapitalization.none,
    this.autofocus = true,
  });

  final String title;
  final InputDecoration decoration;
  final String cancelLabel;
  final String saveLabel;
  final String initialValue;
  final TextCapitalization textCapitalization;
  final bool autofocus;

  static Future<String?> show(
    BuildContext context, {
    required String title,
    required InputDecoration decoration,
    required String cancelLabel,
    required String saveLabel,
    String initialValue = '',
    TextCapitalization textCapitalization = TextCapitalization.none,
    bool autofocus = true,
  }) {
    return showDialog<String>(
      context: context,
      useRootNavigator: false,
      builder: (_) => AppTextEntryDialog(
        title: title,
        decoration: decoration,
        cancelLabel: cancelLabel,
        saveLabel: saveLabel,
        initialValue: initialValue,
        textCapitalization: textCapitalization,
        autofocus: autofocus,
      ),
    );
  }

  @override
  State<AppTextEntryDialog> createState() => _AppTextEntryDialogState();
}

class _AppTextEntryDialogState extends State<AppTextEntryDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: widget.autofocus,
        textCapitalization: widget.textCapitalization,
        decoration: widget.decoration,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(widget.cancelLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: Text(widget.saveLabel),
        ),
      ],
    );
  }
}
