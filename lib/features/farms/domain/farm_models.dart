final class FarmId {
  const FarmId(this.value);

  final String value;

  @override
  bool operator ==(Object other) => other is FarmId && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

/// Whether the farm site is owned or rented. [unspecified] only exists for
/// farms created by the v2 -> v3 migration; new farms must pick one of the
/// other two.
enum FarmKind {
  owned,
  rented,
  unspecified;

  static FarmKind parse(String value) {
    return switch (value) {
      'owned' => FarmKind.owned,
      'rented' => FarmKind.rented,
      'unspecified' => FarmKind.unspecified,
      _ => throw FormatException('Unsupported farm kind: $value'),
    };
  }

  String get storageValue => name;
}

enum FarmStatus {
  active,
  archived;

  static FarmStatus parse(String value) {
    return switch (value) {
      'active' => FarmStatus.active,
      'archived' => FarmStatus.archived,
      _ => throw FormatException('Unsupported farm status: $value'),
    };
  }

  String get storageValue => name;
}

final class Farm {
  const Farm({
    required this.id,
    required this.name,
    required this.kind,
    required this.status,
  });

  final FarmId id;
  final String name;
  final FarmKind kind;
  final FarmStatus status;

  bool get isActive => status == FarmStatus.active;

  @override
  bool operator ==(Object other) =>
      other is Farm &&
      other.id == id &&
      other.name == name &&
      other.kind == kind &&
      other.status == status;

  @override
  int get hashCode => Object.hash(id, name, kind, status);
}

final class FarmDraft {
  const FarmDraft({required this.name, required this.kind});

  final String name;
  final FarmKind kind;
}

/// Trims [value] and collapses every inner whitespace run to one space, so
/// `'  شمال   یک '` and `'شمال یک'` count as the same farm name.
String normalizeFarmName(String value) =>
    value.trim().replaceAll(RegExp(r'\s+'), ' ');
