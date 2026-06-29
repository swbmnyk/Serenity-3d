import 'dart:convert';
import 'package:flutter/services.dart';

class RankEntry {
  final String branch;
  final String degree;
  final String category;
  final String gender;
  final String open;
  final String close;

  RankEntry({
    required this.branch,
    required this.degree,
    required this.category,
    required this.gender,
    required this.open,
    required this.close,
  });

  factory RankEntry.fromJson(Map<String, dynamic> json) {
    return RankEntry(
      branch: json['branch'] ?? '',
      degree: json['degree'] ?? '',
      category: json['category'] ?? '',
      gender: json['gender'] ?? '',
      open: json['open'] ?? '',
      close: json['close'] ?? '',
    );
  }
}

class RankDataManager {
  static List<RankEntry> _ranks2024 = [];
  static List<RankEntry> _ranks2025 = [];
  static bool _isLoaded = false;

  static Future<void> loadRanks() async {
    if (_isLoaded) return;
    try {
      final String json2024 = await rootBundle.loadString('assets/data/2024_rank.json');
      final String json2025 = await rootBundle.loadString('assets/data/2025_rank.json');

      final List<dynamic> data2024 = json.decode(json2024);
      final List<dynamic> data2025 = json.decode(json2025);

      _ranks2024 = data2024.map((e) => RankEntry.fromJson(e)).toList();
      _ranks2025 = data2025.map((e) => RankEntry.fromJson(e)).toList();
      _isLoaded = true;
    } catch (e) {
      print('Error loading ranks: $e');
    }
  }

  static List<RankEntry> getRanksForDepartment(String departmentName, String year) {

    final mapping = {
      'Agriculture & Food Engineering': 'Agricultural and Food Engineering',
      'Architecture & Regional Planning': 'Architecture',
      'Computer Science & Engineering': 'Computer Science and Engineering',
      'Electronics & Electrical Communication Engineering': 'Electronics and Electrical Communication Engineering',
      'Humanities & Social Sciences': 'Economics', 
      'Industrial & Systems Engineering': 'Industrial and Systems Engineering',
      'Mathematics': 'Mathematics and Computing',
      'Metallurgical & Materials Engineering': 'Metallurgical and Materials Engineering',
      'Ocean Engineering & Naval Architecture': 'Ocean Engineering and Naval Architecture',
      'Geology & Geophysics': 'Applied Geology',
    };

    String targetBranch = mapping[departmentName] ?? departmentName;

    if (targetBranch == departmentName && departmentName.contains('&')) {
      targetBranch = departmentName.replaceAll('&', 'and');
    }

    final sourceList = (year == '2025') ? _ranks2025 : _ranks2024;

    return sourceList.where((r) => r.branch.toLowerCase().trim() == targetBranch.toLowerCase().trim()).toList();
  }

  static List<RankEntry> getAllRanks(String year) {
    return (year == '2025') ? _ranks2025 : _ranks2024;
  }

  static List<String> getUniqueCategories(String year) {
    final list = (year == '2025') ? _ranks2025 : _ranks2024;
    return list.map((e) => e.category).toSet().toList()..sort();
  }

  static List<String> getUniqueDepartments(String year) {
    final list = (year == '2025') ? _ranks2025 : _ranks2024;
    return list.map((e) => e.branch).toSet().toList()..sort();
  }
}
