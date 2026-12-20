import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/domain/business_rules.dart';
import 'package:life_game/core/enums/project_txn_type_enum.dart';
import 'package:life_game/core/theme/app_colors.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/features/business/presentation/controllers/business_controller.dart';
import 'package:life_game/features/business/presentation/utils/business_formatters.dart';
import 'package:life_game/features/business/presentation/widgets/business_primary_button.dart';

class TransactionSheet extends StatefulWidget {
  const TransactionSheet({
    required this.projectId,
    required this.type,
    required this.currentBalanceCents,
    super.key,
  });

  final String projectId;
  final ProjectTxnTypeEnum type;
  final int currentBalanceCents;

  @override
  State<TransactionSheet> createState() => _TransactionSheetState();
}

class _TransactionSheetState extends State<TransactionSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  bool _saving = false;

  bool get _isCustomer => widget.type == ProjectTxnTypeEnum.newCustomer;

  int? get _amountCents =>
      _isCustomer ? 0 : BusinessFormatters.parseCents(_amountController.text);

  int? get _previewBalance {
    final amount = _amountCents;
    if (amount == null) return null;
    return BusinessRules.balanceAfter(
      currentBalanceCents: widget.currentBalanceCents,
      type: widget.type,
      amountCents: amount,
    );
  }

  bool get _previewInvalid {
    final preview = _previewBalance;
    return preview != null && preview < 0;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final form = _formKey.currentState;
    if (_saving || form == null || !form.validate()) return;

    final amount = _amountCents;
    if (amount == null) return;

    setState(() => _saving = true);
    try {
      await context.read<BusinessController>().addTransaction(
        projectId: widget.projectId,
        type: widget.type,
        amountCents: amount,
        note: _noteController.text,
      );
      if (mounted) Navigator.of(context).pop();
    } on BusinessRuleException catch (error) {
      _showMessage(BusinessFormatters.errorMessage(error));
    } catch (_) {
      _showMessage(AppStrings.instance.saveFailed);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Color _previewColor(AppPalette palette) {
    if (_previewInvalid) return palette.danger;
    return switch (widget.type) {
      ProjectTxnTypeEnum.sell => palette.gold,
      ProjectTxnTypeEnum.newCustomer => palette.muted,
      ProjectTxnTypeEnum.promote || ProjectTxnTypeEnum.purchase =>
        palette.danger,
    };
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final preview = _previewBalance;
    final previewColor = _previewColor(palette);
    final amountTextStyle = textTheme.titleLarge?.copyWith(
      fontSize: AppSizes.font(28, min: 26, max: 30),
      fontWeight: FontWeight.w700,
      height: 1.15,
    );

    return SafeArea(
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          AppSizes.s16,
          AppSizes.s12,
          AppSizes.s16,
          MediaQuery.viewInsetsOf(context).bottom + AppSizes.s8,
        ),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: AppSizes.s40,
                    height: AppSizes.s4,
                    decoration: BoxDecoration(
                      color: palette.outline,
                      borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                    ),
                  ),
                ),
                AppSizes.gapH12,
                Text(
                  widget.type.label,
                  style: textTheme.titleMedium?.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (!_isCustomer) ...[
                  AppSizes.gapH12,
                  Text(
                    strings.businessAmount,
                    style: textTheme.bodySmall?.copyWith(
                      color: palette.muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  AppSizes.gapH8,
                  TextFormField(
                    controller: _amountController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textDirection: TextDirection.ltr,
                    textInputAction: TextInputAction.next,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                    ],
                    style: amountTextStyle,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      prefixText: '\$ ',
                      prefixStyle: amountTextStyle?.copyWith(
                        color: palette.onSurface,
                      ),
                      hintText: '0.00',
                      hintStyle: amountTextStyle?.copyWith(
                        color: palette.muted.withValues(alpha: 0.65),
                      ),
                    ),
                    validator: (value) {
                      final cents = BusinessFormatters.parseCents(value ?? '');
                      if (cents == null || cents <= 0) {
                        return strings.businessValidMoney;
                      }
                      if (BusinessRules.balanceAfter(
                            currentBalanceCents: widget.currentBalanceCents,
                            type: widget.type,
                            amountCents: cents,
                          ) <
                          0) {
                        return strings.businessInsufficientBudget;
                      }
                      return null;
                    },
                  ),
                ] else ...[
                  AppSizes.gapH8,
                  Text(
                    strings.businessNewCustomerDescription,
                    style: textTheme.bodyMedium?.copyWith(
                      color: palette.muted,
                      height: 1.45,
                    ),
                  ),
                ],
                AppSizes.gapH12,
                TextFormField(
                  controller: _noteController,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.newline,
                  minLines: 1,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: strings.businessNoteOptional,
                    alignLabelWithHint: true,
                  ),
                ),
                AppSizes.gapH12,
                Container(
                  padding: EdgeInsets.all(AppSizes.s16),
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(AppSizes.scale(16)),
                    border: Border.all(color: palette.outline),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        strings.businessBudgetAfterTransaction,
                        textAlign: TextAlign.center,
                        style: textTheme.bodySmall?.copyWith(
                          color: palette.muted,
                        ),
                      ),
                      AppSizes.gapH8,
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: AppSizes.s8,
                          runSpacing: AppSizes.s4,
                          children: [
                            Text(
                              BusinessFormatters.money(
                                widget.currentBalanceCents,
                              ),
                              textDirection: TextDirection.ltr,
                              style: textTheme.titleMedium?.copyWith(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            AppSvgIcon(
                              AppAssets.iconArrowRight,
                              size: AppSizes.iconS,
                              color: palette.muted,
                            ),
                            Text(
                              preview == null
                                  ? '—'
                                  : BusinessFormatters.money(preview),
                              textDirection: TextDirection.ltr,
                              style: textTheme.titleMedium?.copyWith(
                                fontSize: 24,
                                color: previewColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_previewInvalid) ...[
                        AppSizes.gapH4,
                        Text(
                          strings.businessInsufficientBudget,
                          textAlign: TextAlign.center,
                          style: textTheme.bodySmall?.copyWith(
                            color: palette.danger,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                AppSizes.gapH16,
                BusinessPrimaryButton(
                  label: strings.businessRecordTransaction,
                  onPressed: _saving || _previewInvalid ? null : _save,
                  isLoading: _saving,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
