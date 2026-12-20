import 'package:life_game/core/clock.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/constants/foundation_skills.dart';
import 'package:life_game/core/data/repositories/characteristic_repository.dart';
import 'package:life_game/core/data/repositories/points_repository.dart';
import 'package:life_game/core/data/repositories/profession_repository.dart';
import 'package:life_game/core/data/repositories/progress_repository.dart';
import 'package:life_game/core/data/repositories/skill_repository.dart';
import 'package:life_game/core/enums/points_source_enum.dart';
import 'package:life_game/core/enums/skill_kind_enum.dart';
import 'package:life_game/core/id_generator.dart';
import 'package:life_game/core/models/characteristic_model.dart';
import 'package:life_game/core/models/progress_model.dart';
import 'package:life_game/core/models/skill_model.dart';
import 'package:life_game/core/services/points_service.dart';

class SeedService {
  SeedService({
    required this._progressRepository,
    required this._skillRepository,
    required this._professionRepository,
    required this._characteristicRepository,
    required this._pointsRepository,
    required this._pointsService,
    required this._clock,
    required this._idGenerator,
  });

  final ProgressRepository _progressRepository;
  final SkillRepository _skillRepository;
  final ProfessionRepository _professionRepository;
  final CharacteristicRepository _characteristicRepository;
  final PointsRepository _pointsRepository;
  final PointsService _pointsService;
  final GuardedClock _clock;
  final IdGenerator _idGenerator;

  static const String _initialXpSeedKey = 'initial_seed_6000_xp';
  static const String _initialSpanishXpSeedKey = 'initial_seed_spanish_224_xp';
  static const String _languageCharacteristicName = 'Language';
  static const String _spanishSkillName = 'Spanish';

  /// Level 2 starts at 100 XP (100 * 1 * 2 / 2); 100 + 124 = 224 XP -> Lv 2 (124 / 200).
  static const int _spanishSeedSkillXp = 224;

  Future<void> run() async {
    if (_progressRepository.getCurrent() == null) {
      await _progressRepository.save(
        ProgressModel(
          totalCharacterXp: 0,
          attention: EconomyConfig.initialAttention,
          lastKnownAt: _clock.now().toUtc().millisecondsSinceEpoch,
        ),
      );
    }

    if (_pointsRepository.getByIdempotencyKey(_initialXpSeedKey) == null) {
      await _pointsService.award(
        skillXp: 0,
        characterXp: 6000,
        source: PointsSourceEnum.skillSession,
        weight: 1,
        idempotencyKey: _initialXpSeedKey,
      );
    }

    await _pointsService.rebuild();
    await _seedFoundationSkills();
    await _seedSpanishLanguageSkill();
  }

  Future<void> _seedFoundationSkills() async {
    for (var index = 0; index < FoundationSkills.all.length; index++) {
      final preset = FoundationSkills.all[index];
      if (_skillRepository.getBySystemKey(preset.systemKey) != null) continue;

      final now = _clock.stamp().toUtc().millisecondsSinceEpoch;
      await _skillRepository.save(
        SkillModel.fromKind(
          id: _idGenerator.next(),
          kind: SkillKindEnum.foundation,
          systemKey: preset.systemKey,
          name: preset.defaultName,
          order: index,
          remainderSeconds: 0,
          customActivities: const [],
          createdAt: now,
        ),
      );
    }
  }

  Future<void> _seedSpanishLanguageSkill() async {
    // Guard prevents recreating the skill or throwing StateError if Spanish is later renamed or deleted.
    if (_pointsRepository.getByIdempotencyKey(_initialSpanishXpSeedKey) !=
        null) {
      return;
    }

    final profession = _professionRepository.getCurrent();
    if (profession == null) return;

    final characteristics = _characteristicRepository.getByProfession(
      profession.id,
    );

    CharacteristicModel? languageChar;
    for (final item in characteristics) {
      final normalized = item.name.trim().toLowerCase();
      if (normalized == 'language' || normalized == 'languages') {
        languageChar = item;
        break;
      }
    }

    if (languageChar == null) {
      final nextOrder = characteristics.isEmpty
          ? 0
          : characteristics.last.order + 1;
      languageChar = CharacteristicModel(
        id: _idGenerator.next(),
        professionId: profession.id,
        name: _languageCharacteristicName,
        order: nextOrder,
      );
      await _characteristicRepository.save(languageChar);
    }

    final skillsInLanguage = _skillRepository.getByCharacteristic(
      languageChar.id,
    );

    SkillModel? spanishSkill;
    for (final skill in skillsInLanguage) {
      if (skill.parentSkillId == null &&
          skill.name.trim().toLowerCase() == 'spanish') {
        spanishSkill = skill;
        break;
      }
    }

    if (spanishSkill == null) {
      final nextOrder = skillsInLanguage.isEmpty
          ? 0
          : skillsInLanguage.last.order + 1;
      final now = _clock.stamp().toUtc().millisecondsSinceEpoch;
      spanishSkill = SkillModel.fromKind(
        id: _idGenerator.next(),
        kind: SkillKindEnum.profession,
        name: _spanishSkillName,
        order: nextOrder,
        remainderSeconds: 0,
        customActivities: const [],
        createdAt: now,
        characteristicId: languageChar.id,
      );
      await _skillRepository.save(spanishSkill);
    }

    // characterXp is 0 so the 6,000 XP seed is not inflated.
    await _pointsService.award(
      skillXp: _spanishSeedSkillXp,
      characterXp: 0,
      source: PointsSourceEnum.skillSession,
      weight: 1,
      idempotencyKey: _initialSpanishXpSeedKey,
      skillId: spanishSkill.id,
      skillKindKey: SkillKindEnum.profession.name,
    );
  }
}
