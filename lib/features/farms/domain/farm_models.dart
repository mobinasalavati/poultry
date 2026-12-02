final class FarmId {
  const FarmId(this.value);

  final String value;

  @override
  bool operator ==(Object other) => other is FarmId && other.value == value;

  @override
  int get hashCode => value.hashCode;
}
