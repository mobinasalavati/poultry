final class ValidationResult {
  const ValidationResult._({required this.isValid, required this.errors});

  const ValidationResult.valid()
      : this._(isValid: true, errors: const <String>[]);

  const ValidationResult.invalid(List<String> errors)
      : this._(isValid: false, errors: errors);

  final bool isValid;
  final List<String> errors;
}
