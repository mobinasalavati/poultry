import '../../../core/validation.dart';
import 'flock_models.dart';

ValidationResult validateActiveFlockCount(int activeFlockCount) {
  if (activeFlockCount == 0) {
    return const ValidationResult.valid();
  }
  return const ValidationResult.invalid(<String>[
    'فقط یک گله فعال مجاز است',
  ]);
}

ValidationResult validateFlockDraft(FlockDraft draft) {
  final errors = <String>[];
  if (draft.name.trim().isEmpty) {
    errors.add('نام گله الزامی است');
  }
  if (draft.initialBirds <= 0) {
    errors.add('تعداد اولیه جوجه‌ها باید بیشتر از صفر باشد');
  }
  return errors.isEmpty
      ? const ValidationResult.valid()
      : ValidationResult.invalid(errors);
}
