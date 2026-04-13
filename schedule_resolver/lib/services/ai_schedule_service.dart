import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../models/task_model.dart';
import '../models/schedule_analysis.dart';
import '';

class AiScheduleService extends ChangeNotifier {
  ScheduleAnalysis? _currentAnalysis;
  bool _isLoading = false;
  String? _errorMessage;

  // Note: Keep your API key safe!
  final String _apikey = '';

  ScheduleAnalysis? get currentAnalysis => _currentAnalysis;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> analyzeSchedule(List<TaskModel> tasks) async {
    if (_apikey.isEmpty || tasks.isEmpty) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // FIX LINE 26: Changed 2.5 to 1.5
      final model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: _apikey);

      final taskJson = jsonEncode(tasks.map((t) => t.toJson()).toList());
      final prompt = '''
      You are an Expert Student scheduling assistant. The user has provided the following tasks for their day in JSON format:
      $taskJson
      
      Your job is to analyze these tasks, identifying any overlaps or conflicts in their start and end times, and suggest a better balanced schedule.
      Consider their urgency, importance, and required energy level.
      
      Please provide exactly 4 sections of markdown text:
      ### Detected Conflicts
      ### Ranked Tasks
      ### Recommended Schedule
      ### Explanation

      Ensure the markdown is well-formatted. Do not include extra text outside of these headers.
      ''';

      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);

      if (response.text != null) {
        _currentAnalysis = _parseResponse(response.text!);
      }

    } catch (e) {
      // FIX LINE 51: Removed the backslash before $e
      _errorMessage = 'Failed: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  ScheduleAnalysis _parseResponse (String fullText) {
    String conflicts = "", rankedTasks = "", recommendedSchedule = "", explanation = "";

    // Split by the markdown header symbol
    final sections = fullText.split('###');

    for (var section in sections) {
      final trimmed = section.trim();
      if (trimmed.startsWith('Detected Conflicts')) {
        conflicts = trimmed.replaceFirst('Detected Conflicts', '').trim();
      } else if (trimmed.startsWith('Ranked Tasks')) {
        rankedTasks = trimmed.replaceFirst('Ranked Tasks', '').trim();
      } else if (trimmed.startsWith('Recommended Schedule')) {
        recommendedSchedule = trimmed.replaceFirst('Recommended Schedule', '').trim();
      } else if (trimmed.startsWith('Explanation')) {
        explanation = trimmed.replaceFirst('Explanation', '').trim();
      }
    }

    return ScheduleAnalysis(
        conflicts: conflicts,
        rankedTasks: rankedTasks,
        recommendedSchedule: recommendedSchedule,
        explanation: explanation);
  }
}