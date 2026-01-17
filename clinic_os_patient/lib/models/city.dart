class City {
  final String name;
  final String state;
  final double? latitude;
  final double? longitude;

  const City({
    required this.name,
    required this.state,
    this.latitude,
    this.longitude,
  });

  factory City.fromMap(Map<String, dynamic> map) {
    String normalizeCity(String input) {
      return input
          .trim()
          .split(' ')
          .map(
            (word) => word.isNotEmpty
                ? word[0].toUpperCase() + word.substring(1).toLowerCase()
                : '',
          )
          .join(' ');
    }

    return City(
      name: normalizeCity(map['name'] as String),
      state: map['state'] as String,
      latitude: map['latitude'] as double?,
      longitude: map['longitude'] as double?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'state': state,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
    };
  }

  @override
  String toString() => '$name, $state';
}
