import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:life_game/core/data/repositories/achievement_repository.dart';
import 'package:life_game/core/data/repositories/inventory_repository.dart';
import 'package:life_game/core/data/repositories/points_repository.dart';
import 'package:life_game/core/domain/character_curve.dart';
import 'package:life_game/core/domain/inventory_catalog.dart';
import 'package:life_game/core/mixins/safe_notify_mixin.dart';

class InventoryItemState {
  const InventoryItemState({
    required this.item,
    required this.isUnlocked,
    required this.isSelected,
    required this.canSelect,
  });

  final InventoryCatalogItem item;
  final bool isUnlocked;
  final bool isSelected;

  /// An item can be unlocked by progression but still not equippable until
  /// its required artwork is shipped (for example Platinum/Ebony/Royal).
  final bool canSelect;
}

class InventoryController extends ChangeNotifier with SafeNotifyMixin {
  InventoryController({
    required this._inventoryRepository,
    required this._achievementRepository,
    required this._pointsRepository,
  }) {
    _subscriptions = [
      _inventoryRepository.watchChanges().listen((_) {
        if (isDisposed) return;
        _reload();
      }),
      _achievementRepository.watchChanges().listen((_) {
        if (isDisposed) return;
        _reload();
      }),
      _pointsRepository.watchChanges().listen((_) {
        if (isDisposed) return;
        unawaited(
          _serialize(_initializeDefaultsAndReload)
              .catchError((Object error, StackTrace stackTrace) {
                if (!isDisposed) {
                  _error = error;
                  notifyListeners();
                }
                FlutterError.reportError(
                  FlutterErrorDetails(
                    exception: error,
                    stack: stackTrace,
                    library: 'life game inventory',
                    context: ErrorDescription(
                      'while reconciling inventory after points changed',
                    ),
                  ),
                );
              }),
        );
      }),
    ];
    _ready = _initializeDefaultsAndReload();
    // User selections and level-triggered defaults must never race the initial
    // Hive read/write sequence. Every subsequent mutation joins this queue.
    _mutationTail = _ready;
  }

  final InventoryRepository _inventoryRepository;
  final AchievementRepository _achievementRepository;
  final PointsRepository _pointsRepository;

  late final List<StreamSubscription<void>> _subscriptions;
  late final Future<void> _ready;
  Future<void> _mutationTail = Future<void>.value();
  String? _selectedSkin;
  String? _selectedTitle;
  bool _hasUserSelectedTitle = false;
  int _level = 1;
  Object? _error;
  Set<String> _unlockedAchievementKeys = const {};

  Future<void> get ready => _ready;
  Object? get error => _error;
  int get level => _level;
  String? get selectedSkin => _selectedSkin;
  String? get selectedTitle => _selectedTitle;
  bool get hasUserSelectedTitle => _hasUserSelectedTitle;

  int get unlockedCount => InventoryCatalog.all.where(_isUnlocked).length;
  int get totalCount => InventoryCatalog.totalCount;

  List<InventoryItemState> get skinItems => _states(InventoryCatalog.skins);
  List<InventoryItemState> get titleItems => _states(InventoryCatalog.titles);
  List<InventoryItemState> get badgeItems => _states(InventoryCatalog.badges);

  bool _isUnlocked(InventoryCatalogItem item) {
    switch (item.kind) {
      case InventoryItemKind.skin:
      case InventoryItemKind.title:
        return level >= item.unlockLevel;
      case InventoryItemKind.badge:
        final key = item.achievementKey;
        return key != null && _unlockedAchievementKeys.contains(key);
    }
  }

  List<InventoryItemState> _states(
    List<InventoryCatalogItem> items,
  ) => List.unmodifiable(
    items.map((item) {
      final isUnlocked = _isUnlocked(item);
      final artworkReady =
          item.kind != InventoryItemKind.skin || _skinArtworkReady(item.key);
      return InventoryItemState(
        item: item,
        isUnlocked: isUnlocked,
        isSelected: switch (item.kind) {
          InventoryItemKind.skin => _selectedSkin == item.key,
          InventoryItemKind.title => _selectedTitle == item.key,
          InventoryItemKind.badge => false,
        },
        canSelect:
            isUnlocked && artworkReady && item.kind != InventoryItemKind.badge,
      );
    }),
  );

  Future<void> _initializeDefaultsAndReload() async {
    if (isDisposed) return;
    try {
      _level = CharacterCurve.levelFor(_pointsRepository.totalCharacterXp);
      final skin = _inventoryRepository.selectionFor('skin');
      if (skin == null ||
          !_isKnownUnlocked('skin', skin.itemKey) ||
          !_skinArtworkReady(skin.itemKey)) {
        if (isDisposed) return;
        await _inventoryRepository.saveSelection(
          slot: 'skin',
          itemKey: InventoryCatalog.defaultSkinKey,
          isUserSelected: false,
        );
      }
      if (isDisposed) return;
      final title = _inventoryRepository.selectionFor('title');
      final defaultTitle = CharacterCurve.titleKeyForLevel(level);
      if (title == null || !_isKnownUnlocked('title', title.itemKey)) {
        if (isDisposed) return;
        await _inventoryRepository.saveSelection(
          slot: 'title',
          itemKey: defaultTitle,
          isUserSelected: false,
        );
      } else if (!title.isUserSelected && title.itemKey != defaultTitle) {
        if (isDisposed) return;
        // Advance only an automatic title when a new chess piece is reached.
        // A deliberately selected older title remains untouched.
        await _inventoryRepository.saveSelection(
          slot: 'title',
          itemKey: defaultTitle,
          isUserSelected: false,
        );
      }
      _error = null;
    } catch (error) {
      if (isDisposed) return;
      _error = error;
    }
    if (!isDisposed) _reload(preserveError: _error != null);
  }

  bool _isKnownUnlocked(String slot, String key) {
    final items = slot == 'skin'
        ? InventoryCatalog.skins
        : InventoryCatalog.titles;
    for (final item in items) {
      if (item.key == key) return _isUnlocked(item);
    }
    return false;
  }

  bool _skinArtworkReady(String key) {
    for (final item in InventoryCatalog.skins) {
      if (item.key == key) return item.artworkReady;
    }
    return false;
  }

  /// Reconciles level-dependent defaults after repository changes. The
  /// repository stream also schedules this automatically; the public method
  /// is useful for deterministic lifecycle refreshes and integration tests.
  Future<void> refresh() => _serialize(_initializeDefaultsAndReload);

  Future<void> selectSkin(String itemKey) => _serialize(() async {
    if (!_isKnownUnlocked('skin', itemKey) || !_skinArtworkReady(itemKey)) {
      throw StateError(
        'This appearance is locked or its artwork is not available yet.',
      );
    }
    await _inventoryRepository.saveSelection(
      slot: 'skin',
      itemKey: itemKey,
      isUserSelected: true,
    );
    _reload();
  });

  Future<void> selectTitle(String itemKey) => _serialize(() async {
    if (!_isKnownUnlocked('title', itemKey)) {
      throw StateError('This title is locked or unavailable.');
    }
    await _inventoryRepository.saveSelection(
      slot: 'title',
      itemKey: itemKey,
      isUserSelected: true,
    );
    _reload();
  });

  Future<void> _serialize(Future<void> Function() operation) {
    if (isDisposed) return Future<void>.value();
    final completer = Completer<void>();
    _mutationTail = _mutationTail.then((_) async {
      if (isDisposed) {
        // The owning route disappeared while this mutation was queued. Treat
        // it as a no-op instead of surfacing an unhandled late UI error.
        completer.complete();
        return;
      }
      try {
        await operation();
        completer.complete();
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  void _reload({bool preserveError = false}) {
    if (isDisposed) return;
    try {
      // Build a complete snapshot before publishing any part of it. If one
      // Hive read fails, the UI keeps the previous consistent selection.
      final nextLevel = CharacterCurve.levelFor(
        _pointsRepository.totalCharacterXp,
      );
      final nextUnlockedAchievementKeys = _achievementRepository
          .getAll()
          .map((record) => record.key)
          .toSet();
      final savedSkin = _inventoryRepository.selectionFor('skin');
      final savedTitle = _inventoryRepository.selectionFor('title');

      bool isUnlocked(String slot, String key) {
        final items = slot == 'skin'
            ? InventoryCatalog.skins
            : InventoryCatalog.titles;
        for (final item in items) {
          if (item.key == key) return nextLevel >= item.unlockLevel;
        }
        return false;
      }

      final selectedSkin =
          savedSkin != null &&
              isUnlocked('skin', savedSkin.itemKey) &&
              _skinArtworkReady(savedSkin.itemKey)
          ? savedSkin.itemKey
          : InventoryCatalog.defaultSkinKey;
      final defaultTitle = CharacterCurve.titleKeyForLevel(nextLevel);
      final selectedTitle =
          savedTitle != null && isUnlocked('title', savedTitle.itemKey)
          ? savedTitle.itemKey
          : defaultTitle;
      final hasUserSelectedTitle =
          savedTitle != null &&
          savedTitle.isUserSelected &&
          savedTitle.itemKey == selectedTitle &&
          isUnlocked('title', savedTitle.itemKey);

      _level = nextLevel;
      _unlockedAchievementKeys = nextUnlockedAchievementKeys;
      _selectedSkin = selectedSkin;
      _selectedTitle = selectedTitle;
      _hasUserSelectedTitle = hasUserSelectedTitle;
      if (!preserveError) _error = null;
    } catch (error) {
      // Do not let a Hive read failure escape from a repository stream
      // callback. Retain the last known choices rather than visually resetting
      // an equipped item or badge while storage is temporarily unavailable.
      _error = error;
      _selectedSkin ??= InventoryCatalog.defaultSkinKey;
      _selectedTitle ??= CharacterCurve.titleKeyForLevel(1);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    super.dispose();
  }
}
