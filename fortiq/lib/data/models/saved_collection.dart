import 'package:flutter/foundation.dart';

/// A user-created collection folder inside the Collections tab.
///
/// Folders reference base IDs independently of the global favourites set, so a
/// player can organize layouts into War, CWL, Legend Push, or custom sets.
@immutable
class SavedCollection {
  const SavedCollection({
    required this.id,
    required this.name,
    this.iconKey = 'folder',
    this.baseIds = const [],
    required this.createdAt,
  });

  final String id;
  final String name;
  final String iconKey;
  final List<String> baseIds;
  final DateTime createdAt;

  SavedCollection copyWith({
    String? name,
    String? iconKey,
    List<String>? baseIds,
  }) =>
      SavedCollection(
        id: id,
        name: name ?? this.name,
        iconKey: iconKey ?? this.iconKey,
        baseIds: baseIds ?? this.baseIds,
        createdAt: createdAt,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'iconKey': iconKey,
        'baseIds': baseIds,
        'createdAt': createdAt.toUtc().toIso8601String(),
      };

  static SavedCollection? fromMap(Map<String, Object?> map) {
    final id = map['id'];
    final name = map['name'];
    if (id is! String || id.trim().isEmpty) return null;
    if (name is! String || name.trim().isEmpty) return null;
    final rawIds = map['baseIds'];
    final baseIds = rawIds is List
        ? rawIds.whereType<String>().where((v) => v.isNotEmpty).toList()
        : <String>[];
    final iconKey = map['iconKey'] is String ? map['iconKey'] as String : 'folder';
    final createdRaw = map['createdAt'];
    final createdAt = createdRaw is String
        ? (DateTime.tryParse(createdRaw) ?? DateTime.now().toUtc())
        : DateTime.now().toUtc();
    return SavedCollection(
      id: id.trim(),
      name: name.trim(),
      iconKey: iconKey,
      baseIds: List<String>.unmodifiable(baseIds),
      createdAt: createdAt,
    );
  }
}

/// Supported icon presets for custom collection folders.
const List<String> collectionIconKeys = [
  'folder',
  'war',
  'cwl',
  'trophy',
  'farming',
  'hybrid',
  'legend',
  'star',
];
