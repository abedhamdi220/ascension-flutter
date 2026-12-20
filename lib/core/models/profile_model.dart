import 'package:hive_ce/hive.dart';
import 'package:life_game/core/constants/constants.dart';

part 'profile_model.g.dart';


@HiveType(typeId: HiveTypeIds.profile)
class ProfileModel {
  const ProfileModel({
    required this.name,
    required this.birthDay,
    required this.createdAt,
  });

  @HiveField(0)
  final String name;

  @HiveField(1)
  final String birthDay;

  @HiveField(2)
  final int createdAt;

  ProfileModel copyWith({String? name, String? birthDay, int? createdAt}) {
    return ProfileModel(
      name: name ?? this.name,
      birthDay: birthDay ?? this.birthDay,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
