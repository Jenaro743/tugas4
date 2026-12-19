import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class Meal {
  final String id;
  final String name;
  final String thumbnail;
  final String category;

  Meal({
    required this.id,
    required this.name,
    required this.thumbnail,
    required this.category,
  });

  factory Meal.fromJson(Map<String, dynamic> json) {
    return Meal(
      id: json['idMeal'] ?? '',
      name: json['strMeal'] ?? 'Tanpa Nama',
      thumbnail: json['strMealThumb'] ?? '',
      category: json['strCategory'] ?? 'Makanan',
    );
  }
}

class MealApiService {
  static const String _endpoint =
      'https://www.themealdb.com/api/json/v1/1/search.php?s=';

  Future<List<Meal>> fetchMeals() async {
    final response = await http.get(Uri.parse(_endpoint));
    if (response.statusCode != 200) {
      throw Exception('Gagal memuat data makanan (${response.statusCode})');
    }

    final Map<String, dynamic> body = jsonDecode(response.body);
    final List<dynamic>? mealsJson = body['meals'];
    if (mealsJson == null) return [];

    return mealsJson.map((item) => Meal.fromJson(item)).toList();
  }
}

class MealListPage extends StatefulWidget {
  const MealListPage({super.key});

  @override
  State<MealListPage> createState() => _MealListPageState();
}

class _MealListPageState extends State<MealListPage> {
  final MealApiService _apiService = MealApiService();
  final ScrollController _scrollController = ScrollController();

  List<Meal> _meals = [];
  bool _isLoading = true;
  String? _error;
  bool _showBackToTop = false;

  @override
  void initState() {
    super.initState();
    _loadMeals();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    final shouldShow = _scrollController.offset > 300;
    if (shouldShow != _showBackToTop) {
      setState(() => _showBackToTop = shouldShow);
    }
  }

  Future<void> _loadMeals() async {
    setState(() {
      _error = null;
      if (_meals.isEmpty) _isLoading = true;
    });

    try {
      final meals = await _apiService.fetchMeals();
      if (!mounted) return;
      setState(() {
        _meals = meals;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  void _scrollToTop() {
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Makanan')),
      body: _buildBody(),
      floatingActionButton: _showBackToTop
          ? FloatingActionButton(
              onPressed: _scrollToTop,
              tooltip: 'Kembali ke atas',
              child: const Icon(Icons.arrow_upward),
            )
          : null,
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _loadMeals,
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadMeals,
      child: ListView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: _meals.length,
        itemBuilder: (context, index) {
          final meal = _meals[index];
          return ListTile(
            leading: meal.thumbnail.isNotEmpty
                ? Image.network(
                    meal.thumbnail,
                    width: 56,
                    height: 56,
                    fit: BoxFit.cover,
                  )
                : const Icon(Icons.fastfood),
            title: Text(meal.name),
            subtitle: Text(meal.category),
          );
        },
      ),
    );
  }
}
