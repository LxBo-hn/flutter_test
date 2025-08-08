// lib/home_page.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class Place {
  final String name;
  final String imageUrl; // fully qualified URL
  final double rating;

  Place({required this.name, required this.imageUrl, required this.rating});

  // Tạo từ object Strapi item, baseUrl ví dụ "http://10.0.2.2:1337"
  factory Place.fromStrapi(Map<String, dynamic> item, String baseUrl) {
    final attrs = item['attributes'] ?? {};
    final name = attrs['name'] ?? '';
    final ratingRaw = attrs['rating'];
    double rating = 0;
    if (ratingRaw is int) rating = ratingRaw.toDouble();
    else if (ratingRaw is double) rating = ratingRaw;
    else if (ratingRaw is String) rating = double.tryParse(ratingRaw) ?? 0;

    String imageUrl = '';
    try {
      final imageData = attrs['image']?['data'];
      if (imageData != null && imageData is List && imageData.isNotEmpty) {
        final imgAttrs = imageData[0]['attributes'];
        final url = imgAttrs['url'] as String? ?? '';
        if (url.startsWith('http')) {
          imageUrl = url;
        } else {
          imageUrl = baseUrl + url; // nối baseUrl + url tương đối
        }
      }
    } catch (e) {
      imageUrl = '';
    }

    return Place(name: name, imageUrl: imageUrl, rating: rating);
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final String baseUrl = 'http://10.0.2.2:1337'; // **Android emulator**. Thay bằng IP máy dev khi test trên device thật.
  List<Place> places = [];
  bool isLoading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    fetchPlaces();
  }

  Future<void> fetchPlaces() async {
    setState(() {
      isLoading = true;
      error = null;
    });

    try {
      final url = Uri.parse('$baseUrl/api/places?populate=*');
      final res = await http.get(url);

      if (res.statusCode == 200) {
        final Map<String, dynamic> jsonData = jsonDecode(res.body);
        final List data = jsonData['data'] ?? [];
        final list = data.map<Place>((e) => Place.fromStrapi(e, baseUrl)).toList();
        setState(() {
          places = list;
        });
      } else {
        setState(() {
          error = 'Server trả về status ${res.statusCode}';
        });
      }
    } catch (e) {
      setState(() {
        error = 'Lỗi: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Widget buildCategoryButton(IconData icon, String label, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        margin: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, size: 28),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget buildDestinationCard(Place place) {
    return Container(
      width: 160,
      margin: const EdgeInsets.only(right: 12),
      child: GestureDetector(
        onTap: () {
          // TODO: mở chi tiết
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            children: [
              Container(
                width: 160,
                height: 180,
                color: Colors.grey.shade200,
                child: place.imageUrl.isNotEmpty
                    ? Image.network(
                        place.imageUrl,
                        fit: BoxFit.cover,
                        width: 160,
                        height: 180,
                        errorBuilder: (c, e, s) => Center(child: Icon(Icons.broken_image)),
                        loadingBuilder: (c, widget, progress) {
                          if (progress == null) return widget;
                          return Center(child: CircularProgressIndicator(value: progress.expectedTotalBytes != null ? progress.cumulativeBytesLoaded / (progress.expectedTotalBytes ?? 1) : null));
                        },
                      )
                    : const Center(child: Icon(Icons.image, size: 40)),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(color: Colors.white70, borderRadius: BorderRadius.circular(30)),
                  child: const Icon(Icons.favorite_border, size: 20, color: Colors.red),
                ),
              ),
              Positioned(
                bottom: 8,
                left: 8,
                right: 8,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        place.name,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, shadows: [Shadow(color: Colors.black45, blurRadius: 4)]),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(8)),
                      child: Row(
                        children: [
                          const Icon(Icons.star, size: 14, color: Colors.yellow),
                          const SizedBox(width: 4),
                          Text(place.rating.toStringAsFixed(1), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    )
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF6A11CB), Color(0xFF2575FC)]),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text("Hi Guy!", style: TextStyle(fontSize: 22, color: Colors.white, fontWeight: FontWeight.bold)),
                    SizedBox(height: 6),
                    Text("Where are you going next?", style: TextStyle(color: Colors.white70)),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Search bar
              TextField(
                decoration: InputDecoration(
                  hintText: "Search your destination",
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Colors.grey.shade200,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 12),

              // Category buttons
              Row(
                children: [
                  buildCategoryButton(Icons.hotel, "Hotels", Colors.orange.shade100),
                  buildCategoryButton(Icons.flight, "Flights", Colors.pink.shade100),
                  buildCategoryButton(Icons.explore, "All", Colors.green.shade100),
                ],
              ),
              const SizedBox(height: 16),

              const Text("Popular Destinations", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),

              // Content area: loading / error / list
              if (isLoading)
                const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
              else if (error != null)
                Center(child: Text(error!, style: const TextStyle(color: Colors.red)))
              else if (places.isEmpty)
                const Center(child: Text("No places found"))
              else
                SizedBox(
                  height: 190,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: places.length,
                    itemBuilder: (context, index) {
                      return buildDestinationCard(places[index]);
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
