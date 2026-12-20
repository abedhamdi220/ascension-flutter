import 'package:hive_ce/hive.dart';
import 'package:life_game/core/models/project_model.dart';


class ProjectRepository {
  ProjectRepository(this._box);

  final Box<ProjectModel> _box;

  List<ProjectModel> getAll() {
    final projects = _box.values.toList();
    projects.sort((a, b) {
      final byDate = b.createdAt.compareTo(a.createdAt);
      return byDate != 0 ? byDate : a.id.compareTo(b.id);
    });
    return List.unmodifiable(projects);
  }

  ProjectModel? getById(String id) => _box.get(id);


  Future<void> save(ProjectModel project) {
    if (project.id.trim().isEmpty) {
      throw ArgumentError.value(project.id, 'project.id', 'must not be empty');
    }
    if (_box.containsKey(project.id)) {
      throw StateError('Project ${project.id} already exists.');
    }
    return _box.put(project.id, project);
  }

  Future<void> delete(String id) async {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'must not be empty');
    }
    if (!_box.containsKey(id)) return;
    await _box.delete(id);
  }

  Future<void> update(ProjectModel project) {
    if (project.id.trim().isEmpty) {
      throw ArgumentError.value(project.id, 'project.id', 'must not be empty');
    }
    if (!_box.containsKey(project.id)) {
      throw StateError('Project ${project.id} does not exist.');
    }
    return _box.put(project.id, project);
  }


  Stream<void> watchChanges() => _box.watch().map<void>((_) {});
}
