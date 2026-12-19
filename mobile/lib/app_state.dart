import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A sentence the learner said, with its correction, kept for review.
class Review {
  Review(this.said, this.corrected, this.note);
  final String said;
  final String corrected;
  final String note;

  Map<String, String> toJson() => {'said': said, 'corrected': corrected, 'note': note};
  factory Review.fromJson(Map<String, dynamic> j) =>
      Review('${j['said'] ?? ''}', '${j['corrected'] ?? ''}', '${j['note'] ?? ''}');
}

/// Settings and progress, saved on the device.
class AppState extends ChangeNotifier {
  late SharedPreferences _prefs;

  String name = '';
  String level = 'intermediate';
  bool autoSpeak = true;
  double rate = 1.0; // 1.0 = normal speaking speed
  String serverUrl = defaultServerUrl;

  int sentences = 0;
  int correct = 0;
  int sessions = 0;
  int _streak = 0;
  String _lastDay = '';
  List<Review> reviews = [];

  /// Where the SpeakSmart server runs. The Android emulator reaches the
  /// computer it runs on at 10.0.2.2; a real phone needs the computer's Wi-Fi
  /// address, which is set on the Profile screen.
  static String get defaultServerUrl =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android ? 'http://10.0.2.2:3000' : 'http://localhost:3000';

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    name = _prefs.getString('name') ?? '';
    level = _prefs.getString('level') ?? 'intermediate';
    autoSpeak = _prefs.getBool('autoSpeak') ?? true;
    rate = _prefs.getDouble('rate') ?? 1.0;
    serverUrl = _prefs.getString('serverUrl') ?? defaultServerUrl;
    sentences = _prefs.getInt('sentences') ?? 0;
    correct = _prefs.getInt('correct') ?? 0;
    sessions = _prefs.getInt('sessions') ?? 0;
    _streak = _prefs.getInt('streak') ?? 0;
    _lastDay = _prefs.getString('lastDay') ?? '';
    try {
      final saved = jsonDecode(_prefs.getString('reviews') ?? '[]') as List;
      reviews = saved.map((r) => Review.fromJson(r as Map<String, dynamic>)).toList();
    } catch (_) {
      reviews = [];
    }
  }

  String get displayName => name.isEmpty ? 'Friend' : name;
  String get accuracy => sentences == 0 ? '–' : '${(correct * 100 / sentences).round()}%';

  static String _day(DateTime d) => '${d.year}-${d.month}-${d.day}';

  /// Days in a row with practice; drops to zero after a missed day.
  int get streak {
    final now = DateTime.now();
    final yesterday = now.subtract(const Duration(days: 1));
    return _lastDay == _day(now) || _lastDay == _day(yesterday) ? _streak : 0;
  }

  void setName(String v) => _update(() => name = v.trim(), () => _prefs.setString('name', name));
  void setLevel(String v) => _update(() => level = v, () => _prefs.setString('level', level));
  void setAutoSpeak(bool v) => _update(() => autoSpeak = v, () => _prefs.setBool('autoSpeak', v));
  void setRate(double v) => _update(() => rate = v, () => _prefs.setDouble('rate', v));
  void setServerUrl(String v) {
    final cleaned = v.trim().replaceAll(RegExp(r'/+$'), '');
    _update(() => serverUrl = cleaned.isEmpty ? defaultServerUrl : cleaned,
        () => _prefs.setString('serverUrl', serverUrl));
  }

  void _update(VoidCallback change, VoidCallback persist) {
    change();
    persist();
    notifyListeners();
  }

  void recordSentence({required bool isCorrect, required bool firstOfSession, Review? review}) {
    final today = _day(DateTime.now());
    if (_lastDay != today) {
      _streak = streak + 1;
      _lastDay = today;
    }
    sentences += 1;
    if (isCorrect) correct += 1;
    if (firstOfSession) sessions += 1;
    if (review != null) {
      reviews.insert(0, review);
      if (reviews.length > 20) reviews = reviews.sublist(0, 20);
    }
    _saveProgress();
    notifyListeners();
  }

  void resetProgress() {
    sentences = correct = sessions = _streak = 0;
    _lastDay = '';
    reviews = [];
    _saveProgress();
    notifyListeners();
  }

  void _saveProgress() {
    _prefs.setInt('sentences', sentences);
    _prefs.setInt('correct', correct);
    _prefs.setInt('sessions', sessions);
    _prefs.setInt('streak', _streak);
    _prefs.setString('lastDay', _lastDay);
    _prefs.setString('reviews', jsonEncode(reviews.map((r) => r.toJson()).toList()));
  }
}

final appState = AppState();
