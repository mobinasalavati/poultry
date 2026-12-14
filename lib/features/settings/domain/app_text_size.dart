enum AppTextSize {
  small(0.9),
  normal(1.0),
  large(1.2);

  const AppTextSize(this.scale);

  final double scale;

  static AppTextSize parse(String? value) => switch (value) {
    'small' => small,
    'large' => large,
    _ => normal,
  };
}
