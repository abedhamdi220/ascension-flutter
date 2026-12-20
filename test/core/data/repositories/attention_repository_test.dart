import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:life_game/core/constants/constants.dart';
import 'package:life_game/core/data/repositories/attention_repository.dart';
import 'package:life_game/core/enums/attention_event_enum.dart';
import 'package:life_game/core/models/attention_record_model.dart';

void main() {
  late Directory tempDirectory;
  late Box<AttentionRecordModel> attentionBox;
  late AttentionRepository repository;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp(
      'life-game-attention-repository-',
    );
    Hive.init(tempDirectory.path);

    if (!Hive.isAdapterRegistered(HiveTypeIds.attentionRecord)) {
      Hive.registerAdapter(AttentionRecordModelAdapter());
    }

    attentionBox = await Hive.openBox<AttentionRecordModel>(
      BoxNames.attentionLog,
    );
    repository = AttentionRepository(attentionBox);
  });

  tearDown(() async {
    await Hive.close();
    await tempDirectory.delete(recursive: true);
  });

  AttentionRecordModel record({
    required String id,
    required int at,
  }) {
    return AttentionRecordModel(
      id: id,
      at: at,
      dayKey: '2026-12-18',
      eventKey: AttentionEventEnum.spend.name,
      before: 100,
      after: 90,
      delta: -10,
      detail: 'Repository test',
      operationKey: 'test:$id',
    );
  }

  test('getLatest returns null when the log is empty', () {
    expect(repository.getLatest(), isNull);
  });

  test(
    'getLatest returns the greatest timestamp without sorting the log',
    () async {
      final older = record(id: 'older', at: 100);
      final latest = record(id: 'latest', at: 300);
      final middle = record(id: 'middle', at: 200);

      await attentionBox.put(older.id, older);
      await attentionBox.put(latest.id, latest);
      await attentionBox.put(middle.id, middle);

      expect(repository.getLatest()?.id, 'latest');
    },
  );

  test(
    'getLatest preserves getAll tie behavior for equal timestamps',
    () async {
      final first = record(id: 'first', at: 300);
      final last = record(id: 'last', at: 300);

      await attentionBox.put(first.id, first);
      await attentionBox.put(last.id, last);

      expect(repository.getAll().last.id, 'last');
      expect(repository.getLatest()?.id, 'last');
    },
  );
}
