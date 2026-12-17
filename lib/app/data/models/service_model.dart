class ServiceModel {
  final String id;
  final String name;
  final double price;
  final String duration;
  final String category;
  final String description;
  final String? image;
  final List<String> requiredProductIds;
  final Map<String, String>? nameI18n;
  final Map<String, String>? categoryI18n;

  ServiceModel({
    required this.id,
    required this.name,
    required this.price,
    required this.duration,
    required this.category,
    required this.description,
    this.image,
    this.requiredProductIds = const [],
    this.nameI18n,
    this.categoryI18n,
  });

  ServiceModel copyWith({
    String? id,
    String? name,
    double? price,
    String? duration,
    String? category,
    String? description,
    String? image,
    List<String>? requiredProductIds,
    Map<String, String>? nameI18n,
    Map<String, String>? categoryI18n,
  }) {
    return ServiceModel(
      id: id ?? this.id,
      name: name ?? this.name,
      price: price ?? this.price,
      duration: duration ?? this.duration,
      category: category ?? this.category,
      description: description ?? this.description,
      image: image ?? this.image,
      requiredProductIds: requiredProductIds ?? this.requiredProductIds,
      nameI18n: nameI18n ?? this.nameI18n,
      categoryI18n: categoryI18n ?? this.categoryI18n,
    );
  }
}
