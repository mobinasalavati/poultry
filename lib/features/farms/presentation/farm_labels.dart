import '../../../app/app_strings.dart';
import '../domain/farm_models.dart';

String farmKindLabel(FarmKind kind) => switch (kind) {
  FarmKind.owned => AppStrings.farmKindOwned,
  FarmKind.rented => AppStrings.farmKindRented,
  FarmKind.unspecified => AppStrings.farmKindUnspecified,
};

String farmStatusLabel(FarmStatus status) => switch (status) {
  FarmStatus.active => AppStrings.farmStatusActive,
  FarmStatus.archived => AppStrings.farmStatusArchived,
};
