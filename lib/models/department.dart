/// Represents a government department in the authority directory.
class Department {
  final String id;
  final String name;
  final String responsibilityArea;
  final String description;
  final String? phone;
  final String? email;
  final String? website;
  final String? address;
  final List<String> handledCategories;
  final String serviceArea;
  final int issueCount;

  const Department({
    required this.id,
    required this.name,
    required this.responsibilityArea,
    this.description = '',
    this.phone,
    this.email,
    this.website,
    this.address,
    this.handledCategories = const [],
    this.serviceArea = 'Municipal',
    this.issueCount = 0,
  });

  factory Department.fromJson(Map<String, dynamic> json) {
    return Department(
      id: json['_id'] ?? json['id'] ?? '',
      name: json['name'] ?? '',
      responsibilityArea: json['responsibilityArea'] ?? '',
      description: json['description'] ?? '',
      phone: json['contact']?['phone'],
      email: json['contact']?['email'],
      website: json['contact']?['website'],
      address: json['contact']?['address'],
      handledCategories: List<String>.from(json['handledCategories'] ?? []),
      serviceArea: json['serviceArea'] ?? 'Municipal',
      issueCount: json['issueCount'] ?? 0,
    );
  }
}
