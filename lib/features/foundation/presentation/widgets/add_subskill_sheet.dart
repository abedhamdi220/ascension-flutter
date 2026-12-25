import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/models/skill_model.dart';
import 'package:life_game/core/widgets/app_button_loading_indicator.dart';
import 'package:life_game/core/widgets/skill_operation_feedback.dart';
import 'package:life_game/features/foundation/presentation/controllers/foundation_controller.dart';

class AddSubskillSheet extends StatefulWidget {
  const AddSubskillSheet({super.key, required this.roots, this.initialRootId});

  final List<SkillModel> roots;
  final String? initialRootId;

  @override
  State<AddSubskillSheet> createState() => _AddSubskillSheetState();
}

class _AddSubskillSheetState extends State<AddSubskillSheet> {
  late final TextEditingController _nameController;
  late String _selectedRootId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    final candidate = widget.initialRootId;
    final hasCandidate =
        candidate != null && widget.roots.any((root) => root.id == candidate);
    _selectedRootId = hasCandidate ? candidate : widget.roots.first.id;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    setState(() => _saving = true);
    var saveCompleted = false;

    try {
      await context.read<FoundationController>().addSubskill(
        rootSkillId: _selectedRootId,
        name: name,
      );
      if (!mounted) return;

      saveCompleted = true;
      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      SkillOperationFeedback.show(context, error);
    } finally {
      // Do not schedule a rebuild while the sheet is already being popped.
      if (mounted && !saveCompleted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final viewportHeight = MediaQuery.sizeOf(context).height;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final availableHeight = (viewportHeight - bottomInset)
        .clamp(0.0, viewportHeight)
        .toDouble();

    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: availableHeight * 0.85),
          child: SingleChildScrollView(
            padding: EdgeInsetsDirectional.fromSTEB(
              AppSizes.s16,
              AppSizes.s16,
              AppSizes.s16,
              AppSizes.s28,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  strings.professionAddSkill,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                AppSizes.gapH16,
                TextField(
                  controller: _nameController,
                  enabled: !_saving,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: strings.foundationSubskillName,
                  ),
                ),
                AppSizes.gapH16,
                FilledButton(
                  onPressed: _saving ? null : _save,
                  style: _saving
                      ? FilledButton.styleFrom(
                          backgroundColor: Theme.of(context)
                              .colorScheme
                              .primary,
                          foregroundColor: Theme.of(context)
                              .colorScheme
                              .onPrimary,
                          disabledBackgroundColor: Theme.of(context)
                              .colorScheme
                              .primary,
                          disabledForegroundColor: Theme.of(context)
                              .colorScheme
                              .onPrimary,
                        )
                      : null,
                  child: _saving
                      ? AppButtonLoadingIndicator(
                          color: Theme.of(context).colorScheme.onPrimary,
                          size: AppSizes.scale(18),
                        )
                      : Text(strings.commonSave),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
