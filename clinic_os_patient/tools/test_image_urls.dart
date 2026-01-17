import 'package:http/http.dart' as http;

/// Simple script to test if image URLs are accessible
void main() async {
  print('🧪 Testing image URLs...');

  final urls = [
    'https://picsum.photos/200/200?random=1',
    'https://images.unsplash.com/photo-1612349317150-e413f6a5b16d?w=200&h=200&fit=crop&crop=face',
    'https://via.placeholder.com/200x200/0062FF/FFFFFF?text=Dr+U',
  ];

  for (final url in urls) {
    print('\n🔗 Testing: $url');
    try {
      final response = await http.head(Uri.parse(url));
      print('✅ Status: ${response.statusCode}');
      print('✅ Content-Type: ${response.headers['content-type']}');
      if (response.statusCode == 200) {
        print('✅ URL is accessible!');
      } else {
        print('❌ URL not accessible');
      }
    } catch (e) {
      print('❌ Error: $e');
    }
  }
}
