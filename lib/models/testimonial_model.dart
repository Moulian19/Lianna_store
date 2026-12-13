class TestimonialModel {
  final String id;
  final String imagePath;
  final String imageUrl;

  const TestimonialModel({
    required this.id,
    required this.imagePath,
    required this.imageUrl,
  });

  Map<String, dynamic> toJson() => {'image_path': imagePath};

  factory TestimonialModel.fromJson(Map<String, dynamic> json) {
    return TestimonialModel(
      id: json['id']?.toString() ?? '',
      imagePath: json['image_path']?.toString() ?? '',
      imageUrl: json['image_url']?.toString() ?? '',
    );
  }
}
