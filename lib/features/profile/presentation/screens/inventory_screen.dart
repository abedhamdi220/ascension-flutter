import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:life_game/core/assets/app_assets.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/constants/app_strings.dart';
import 'package:life_game/core/domain/inventory_catalog.dart';
import 'package:life_game/core/theme/app_text_theme.dart';
import 'package:life_game/core/theme/app_theme.dart';
import 'package:life_game/core/widgets/app_card.dart';
import 'package:life_game/core/widgets/app_content_width.dart';
import 'package:life_game/core/widgets/app_svg_icon.dart';
import 'package:life_game/features/profile/presentation/controllers/inventory_controller.dart';
import 'package:life_game/features/profile/presentation/widgets/inventory_widgets.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  int _tab = 0;

  String _skinArtwork(InventoryCatalogItem item) => switch (item.key) {
    'classic_gold' => AppAssets.inventorySkinClassicGold,
    'platinum' => AppAssets.inventorySkinPlatinum,
    'ebony' => AppAssets.inventorySkinEbony,
    'royal' => AppAssets.inventorySkinRoyal,
    _ => AppAssets.inventorySkinClassicGold,
  };

  String _name(AppStrings strings, InventoryCatalogItem item) =>
      switch (item.key) {
        'classic_gold' => strings.skinClassicGold,
        'platinum' => strings.skinPlatinum,
        'ebony' => strings.skinEbony,
        'royal' => strings.skinRoyal,
        'apprentice' => strings.titleApprentice,
        'rising_knight' => strings.titleRisingKnight,
        'strategist' => strings.titleStrategist,
        'fortress' => strings.titleFortress,
        'sovereign' => strings.titleSovereign,
        'grandmaster' => strings.titleGrandmaster,
        'badge_first_step' => strings.achievementFirstStep,
        'badge_focus_master' => strings.achievementFocusMaster,
        'badge_skill_builder' => strings.achievementSkillBuilder,
        'badge_entrepreneur' => strings.achievementEntrepreneur,
        'badge_consistency' => strings.achievementConsistency,
        'badge_goal_master' => strings.achievementGoalMaster,
        _ => item.name,
      };

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.instance;
    final controller = context.watch<InventoryController>();
    final palette = context.palette;
    final scaffoldBg = palette.background;
    final panelBackground = context.palette.cardBackground;
    final panelBorder = context.palette.cardBorder;
    final selectedBorder = context.palette.chipSelectedBorder;
    final accentGold = context.palette.moneyAccent;
    final textPrimary = palette.textPrimary;
    final textMuted = palette.textMuted;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final compactViewport = MediaQuery.sizeOf(context).width < 380;
    // Grid childAspectRatio is width / height. Inventory cards contain a
    // visual, two independently wrapping text blocks, and AppCard padding;
    // reserve a taller baseline so accessibility text has room to lay out.
    final baseAspectRatio = compactViewport ? 0.70 : 0.96;
    final inventoryAspectRatio = (baseAspectRatio / textScale.clamp(1.0, 1.5))
        .clamp(0.48, 1.08)
        .toDouble();
    final items = switch (_tab) {
      0 => controller.skinItems,
      1 => controller.titleItems,
      _ => controller.badgeItems,
    };

    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: AppBar(
        backgroundColor: scaffoldBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          strings.inventoryTitle,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontFamily: AppFontFamilies.brand,
            fontWeight: FontWeight.w700,
            fontSize: AppSizes.font(21, min: 19, max: 22),
            color: palette.appBarTitle,
          ),
        ),
      ),
      body: AppContentWidth(
        maxWidth: 480,
        child: ListView(
          padding: EdgeInsetsDirectional.fromSTEB(
            AppSizes.s16,
            AppSizes.s12,
            AppSizes.s16,
            AppSizes.s32,
          ),
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Wrap(
                spacing: AppSizes.s8,
                runSpacing: AppSizes.s8,
                alignment: WrapAlignment.start,
                children: [
                  InventoryTabButton(
                    label: strings.inventoryPieces,
                    selected: _tab == 0,
                    onTap: () => setState(() => _tab = 0),
                  ),
                  InventoryTabButton(
                    label: strings.inventoryTitles,
                    selected: _tab == 1,
                    onTap: () => setState(() => _tab = 1),
                  ),
                  InventoryTabButton(
                    label: strings.inventoryBadges,
                    selected: _tab == 2,
                    onTap: () => setState(() => _tab = 2),
                  ),
                ],
              ),
            ),
            AppSizes.gapH8,
            Wrap(
              spacing: AppSizes.s6,
              runSpacing: AppSizes.s6,
              alignment: WrapAlignment.start,
              children: [
                DeferredInventoryTab(
                  label: strings.inventoryBackgrounds,
                  status: strings.inventoryComingSoon,
                ),
                DeferredInventoryTab(
                  label: strings.inventoryEffects,
                  status: strings.inventoryComingSoon,
                ),
              ],
            ),
            if (controller.error != null) ...[
              AppSizes.gapH12,
              AppCard(
                flat: true,
                backgroundColor: panelBackground,
                borderColor: palette.danger,
                radius: AppSizes.scale(16),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        strings.async_errorBody,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: palette.danger),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => controller.refresh(),
                      icon: const Icon(Icons.refresh),
                      label: Text(strings.async_retry),
                    ),
                  ],
                ),
              ),
            ],
            AppSizes.gapH16,
            if (_tab == 0 || _tab == 1)
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: items.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: AppSizes.scale(10),
                  mainAxisSpacing: AppSizes.scale(10),
                  childAspectRatio: inventoryAspectRatio,
                ),
                itemBuilder: (context, index) {
                  final state = items[index];
                  final item = state.item;
                  return AppCard(
                    flat: true,
                    selected: state.isSelected,
                    backgroundColor: panelBackground,
                    borderColor: state.isSelected
                        ? selectedBorder
                        : panelBorder,
                    radius: AppSizes.scale(16),
                    onTap: state.canSelect
                        ? () async {
                            try {
                              if (_tab == 0) {
                                await controller.selectSkin(item.key);
                              } else {
                                await controller.selectTitle(item.key);
                              }
                            } catch (_) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(strings.saveFailed)),
                                );
                              }
                            }
                          }
                        : null,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (_tab == 0)
                          Opacity(
                            opacity: state.isUnlocked ? 1 : 0.36,
                            child: AppSvgIcon(
                              _skinArtwork(item),
                              size: AppSizes.scale(64),
                              semanticsLabel: _name(strings, item),
                            ),
                          )
                        else
                          InventoryEmblem(
                            selected: state.isSelected,
                            unlocked: state.isUnlocked,
                            child: Icon(
                              Icons.workspace_premium_outlined,
                              size: AppSizes.scale(30),
                              color: state.isUnlocked ? accentGold : textMuted,
                            ),
                          ),
                        AppSizes.gapH10,
                        Text(
                          _name(strings, item),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                color: state.isUnlocked
                                    ? textPrimary
                                    : textMuted,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        AppSizes.gapH4,
                        Text(
                          state.isSelected
                              ? strings.inventorySelected
                              : !state.isUnlocked
                              ? strings.inventoryUnlockAt(item.unlockLevel)
                              : (_tab == 0 && !item.artworkReady)
                              ? strings.inventoryArtworkPending
                              : strings.inventoryChoose,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: state.isUnlocked
                                    ? accentGold
                                    : textMuted,
                              ),
                        ),
                      ],
                    ),
                  );
                },
              )
            else if (_tab == 2)
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: items.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: AppSizes.scale(10),
                  mainAxisSpacing: AppSizes.scale(10),
                  childAspectRatio: inventoryAspectRatio,
                ),
                itemBuilder: (context, index) {
                  final state = items[index];
                  final item = state.item;
                  final medal = switch (item.key) {
                    'badge_first_step' => AppAssets.medalGold,
                    'badge_focus_master' => AppAssets.medalSilver,
                    'badge_skill_builder' => AppAssets.medalBronze,
                    'badge_entrepreneur' => AppAssets.medalEmerald,
                    'badge_consistency' => AppAssets.medalAmethyst,
                    _ => AppAssets.medalEbony,
                  };
                  return AppCard(
                    flat: true,
                    backgroundColor: panelBackground,
                    borderColor: panelBorder,
                    radius: AppSizes.scale(16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Opacity(
                          opacity: state.isUnlocked ? 1 : 0.28,
                          child: AppSvgIcon(medal, size: AppSizes.scale(58)),
                        ),
                        AppSizes.gapH10,
                        Text(
                          _name(strings, item),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                color: state.isUnlocked
                                    ? textPrimary
                                    : textMuted,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        AppSizes.gapH4,
                        Text(
                          state.isUnlocked
                              ? strings.achievementsUnlocked
                              : strings.inventoryLocked,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: state.isUnlocked
                                    ? accentGold
                                    : textMuted,
                              ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            if (_tab > 2) ...[
              AppSizes.gapH16,
              Center(
                child: Text(
                  strings.inventoryComingSoon,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: textMuted),
                ),
              ),
            ],
            AppSizes.gapH12,
            Text(
              '${controller.unlockedCount} / ${controller.totalCount} ${strings.profileItems}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
