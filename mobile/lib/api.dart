import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'app_state.dart';
import 'data.dart';

class Mistake {
  Mistake(this.wrong, this.right, this.explanation);
  final String wrong;
  final String right;
  final String explanation;
}

/// The AI's answer to one learner sentence.
class CoachResult {
  CoachResult({
    required this.reply,
    required this.isCorrect,
    required this.corrected,
    required this.mistakes,
    required this.tip,
    required this.demo,
  });

  final String reply;
  final bool isCorrect;
  final String corrected;
  final List<Mistake> mistakes;
  final String tip;

  /// True when the server has no AI key and answered with its built-in coach.
  final bool demo;

  factory CoachResult.fromJson(Map<String, dynamic> j) => CoachResult(
        reply: '${j['reply'] ?? ''}',
        isCorrect: j['is_correct'] == true,
        corrected: '${j['corrected'] ?? ''}',
        tip: '${j['tip'] ?? ''}',
        demo: j['demo'] == true,
        mistakes: [
          for (final m in (j['mistakes'] as List? ?? []))
            Mistake('${m['wrong'] ?? ''}', '${m['right'] ?? ''}', '${m['explanation'] ?? ''}'),
        ],
      );
}

/// A problem worth showing to the learner as-is.
class ApiException implements Exception {
  ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

class ChatTurn {
  ChatTurn(this.role, this.content);
  final String role; // 'user' or 'assistant'
  final String content;
  Map<String, String> toJson() => {'role': role, 'content': content};
}

Future<CoachResult> askCoach(List<ChatTurn> history, Practice? practice) async {
  final http.Response response;
  try {
    response = await http
        .post(
          Uri.parse('${appState.serverUrl}/api/chat'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'messages': [for (final t in history) t.toJson()],
            'scenario': practice?.scenarioJson,
            'level': appState.level,
            'userName': appState.name,
          }),
        )
        .timeout(const Duration(seconds: 45));
  } on TimeoutException {
    throw ApiException('The server took too long to answer. Please try again.');
  } catch (_) {
    throw ApiException("Can't reach the server at ${appState.serverUrl}. Check the address in Profile.");
  }

  Map<String, dynamic> body;
  try {
    body = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  } catch (_) {
    throw ApiException('The server sent an unexpected response.');
  }
  if (response.statusCode != 200) {
    throw ApiException('${body['error'] ?? 'Something went wrong. Please try again.'}');
  }
  return CoachResult.fromJson(body);
}

/// Whether the server at [AppState.serverUrl] answers; used by the Profile screen.
Future<bool> pingServer() async {
  try {
    final r = await http.get(Uri.parse('${appState.serverUrl}/api/status')).timeout(const Duration(seconds: 5));
    return r.statusCode == 200;
  } catch (_) {
    return false;
  }
}
