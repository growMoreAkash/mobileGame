import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class LearningService {
  static const String _baseUrl = 'http://localhost:5000/api';

  static Future<LearningResult<List<LearningModuleData>>> getModules() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/learning/modules'),
        headers: const {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data is List) {
        final modules = data
            .map((item) =>
                LearningModuleData.fromJson(item as Map<String, dynamic>))
            .toList();
        return LearningResult.success(modules);
      }

      if (data is Map<String, dynamic>) {
        return LearningResult.failure(
            data['message'] ?? 'Failed to load learning modules');
      }

      return LearningResult.failure('Failed to load learning modules');
    } catch (_) {
      return LearningResult.failure('Connection error. Please try again.');
    }
  }
}

class LearningResult<T> {
  final bool success;
  final T? data;
  final String message;

  LearningResult._({
    required this.success,
    this.data,
    required this.message,
  });

  factory LearningResult.success(T data) =>
      LearningResult._(success: true, data: data, message: '');

  factory LearningResult.failure(String message) =>
      LearningResult._(success: false, message: message);
}

class LearningModuleData {
  final String id;
  final String title;
  final String slug;
  final String type;
  final String lessonMode;
  final String description;
  final List<String> tokenRules;
  final bool isActive;
  final int order;
  final List<LearningSubModuleData> subModules;

  LearningModuleData({
    required this.id,
    required this.title,
    required this.slug,
    required this.type,
    required this.lessonMode,
    required this.description,
    required this.tokenRules,
    required this.isActive,
    required this.order,
    required this.subModules,
  });

  factory LearningModuleData.fromJson(Map<String, dynamic> json) {
    return LearningModuleData(
      id: json['_id'] ?? '',
      title: json['title'] ?? '',
      slug: json['slug'] ?? '',
      type: json['type'] ?? '',
      lessonMode: json['lessonMode'] ?? '',
      description: json['description'] ?? '',
      tokenRules: ((json['tokenRules'] as List?) ?? [])
          .map((item) => item.toString())
          .toList(),
      isActive: json['isActive'] ?? true,
      order: json['order'] ?? 0,
      subModules: ((json['subModules'] as List?) ?? [])
          .map((item) =>
              LearningSubModuleData.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  LearningModuleMeta get meta => LearningModuleMeta.forSlug(slug, title);
}

class LearningSubModuleData {
  final String id;
  final String title;
  final String description;
  final int tokenCost;
  final bool isFree;
  final int order;

  LearningSubModuleData({
    required this.id,
    required this.title,
    required this.description,
    required this.tokenCost,
    required this.isFree,
    required this.order,
  });

  factory LearningSubModuleData.fromJson(Map<String, dynamic> json) {
    return LearningSubModuleData(
      id: json['_id'] ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      tokenCost: json['tokenCost'] ?? 0,
      isFree: json['isFree'] ?? false,
      order: json['order'] ?? 0,
    );
  }
}

class LearningModuleMeta {
  final String shortBadge;
  final String longDescription;
  final List<String> aiChecks;
  final List<String> flowSteps;
  final String? exampleTitle;
  final String? exampleBody;
  final Color accent;
  final IconData icon;

  const LearningModuleMeta({
    required this.shortBadge,
    required this.longDescription,
    required this.aiChecks,
    required this.flowSteps,
    required this.accent,
    required this.icon,
    this.exampleTitle,
    this.exampleBody,
  });

  static LearningModuleMeta forSlug(String slug, String title) {
    switch (slug) {
      case 'pronunciation-basics':
        return const LearningModuleMeta(
          shortBadge: 'Foundational sound training',
          longDescription:
              'This module introduces the user to the building blocks of spoken English. It focuses on sounds, stress, and intonation patterns that directly affect confidence and clarity when speaking.',
          aiChecks: [],
          flowSteps: [
            'Start with free lesson content and guided examples.',
            'Practice one sound family or stress concept at a time.',
            'Use AI practice when the user wants live speaking feedback.',
            'Unlock a full report for deeper breakdown and improvement tips.',
          ],
          accent: Color(0xFF8B5CF6),
          icon: Icons.record_voice_over_rounded,
        );
      case 'word-practice':
        return const LearningModuleMeta(
          shortBadge: 'Word-level speech training',
          longDescription:
              'This module is designed for targeted word correction. It helps the user break difficult words into syllables and identify the right stress position before moving to sentence-level speaking.',
          aiChecks: [
            'Correct pronunciation',
            'Syllable clarity',
            'Stress position',
            'Confidence',
          ],
          flowSteps: [
            'Pick a short or extended word set.',
            'Practice each word aloud with speaking prompts.',
            'Receive quick AI checks on clarity and stress placement.',
            'Open a detailed report for coaching-style suggestions.',
          ],
          exampleTitle: 'Example feedback',
          exampleBody:
              'Word: Communication\nScore: 82/100\nIssue: Stress should be on "ca"\nSuggestion: Break it like com-mu-ni-CA-tion',
          accent: Color(0xFF22D3EE),
          icon: Icons.spellcheck_rounded,
        );
      case 'sentence-reading':
        return const LearningModuleMeta(
          shortBadge: 'Core pre-game activity',
          longDescription:
              'This is the most important learning activity before users enter competitive play. It moves the user from isolated word practice into full sentence delivery with realistic pacing, pauses, and fluency checks.',
          aiChecks: [
            'Accuracy',
            'Pronunciation',
            'Fluency',
            'Pace',
            'Pauses',
            'Clarity',
          ],
          flowSteps: [
            'Choose easy, medium, hard, or paragraph mode.',
            'Read the displayed sentence clearly into the microphone.',
            'Review feedback on fluency, pace, pauses, and accuracy.',
            'Repeat until the user is ready for Play Now.',
          ],
          exampleTitle: 'Example sentence',
          exampleBody:
              'The development of communication skills requires daily practice.',
          accent: Color(0xFFEC4899),
          icon: Icons.menu_book_rounded,
        );
      case 'ai-speaking-test':
        return const LearningModuleMeta(
          shortBadge: 'Exam-style speaking assessment',
          longDescription:
              'This module works like a structured speaking exam. It combines multiple lines of reading into one test session and returns a full-score breakdown the user can track over time.',
          aiChecks: [
            'Overall score',
            'Pronunciation',
            'Fluency',
            'Pace',
            'Accuracy',
            'Confidence',
          ],
          flowSteps: [
            'Choose the test depth: mini, full, or advanced.',
            'Read all provided lines in one continuous session.',
            'Get a performance report across multiple speaking dimensions.',
            'Use the report to move into correction and retry modules.',
          ],
          exampleTitle: 'Sample report',
          exampleBody:
              'Overall score: 78/100\nPronunciation: 74\nFluency: 80\nPace: 76\nAccuracy: 82\nConfidence: 70\n\nImprovement:\nYou are speaking too fast.\nYou missed some ending sounds.\nWork on words with "tion" sound.\nPractice longer sentences.',
          accent: Color(0xFF10B981),
          icon: Icons.assignment_turned_in_rounded,
        );
      case 'mistake-correction':
        return const LearningModuleMeta(
          shortBadge: 'Personalized retry sessions',
          longDescription:
              'This module turns mistakes into a guided revision path. Instead of generic practice, the user revisits exactly the words and phrases where the AI noticed trouble.',
          aiChecks: [],
          flowSteps: [
            'Show a mistake list generated from earlier AI sessions.',
            'Let the user retry only the weak words or phrases.',
            'Recheck improvement with the AI once the user is ready.',
            'Feed the result back into the learning journey.',
          ],
          exampleTitle: 'Example mistake list',
          exampleBody:
              'You made mistakes in:\n- communication\n- properly\n- development\n- sentence\n\nThen the app creates a custom practice session.',
          accent: Color(0xFFF59E0B),
          icon: Icons.build_circle_rounded,
        );
      case 'daily-challenge':
        return const LearningModuleMeta(
          shortBadge: 'Habit-building daily routine',
          longDescription:
              'This module is designed for retention and consistency. It gives users a guided sequence of small tasks across the week so practice feels structured instead of random.',
          aiChecks: [],
          flowSteps: [
            'Present the current daily task clearly on top.',
            'Let the user complete a quick free or AI-based task.',
            'Reward consistency by building toward the weekly report.',
            'Use progress data to keep the user returning every day.',
          ],
          accent: Color(0xFF6EE7B7),
          icon: Icons.today_rounded,
        );
      case 'progress-report':
        return const LearningModuleMeta(
          shortBadge: 'Track growth and weak areas',
          longDescription:
              'This module gives users a visual sense of growth. It helps them understand what improved, what still needs work, and which module to revisit next.',
          aiChecks: [
            'Improvement trend',
            'Strength areas',
            'Weak areas',
            'Next step guidance',
          ],
          flowSteps: [
            'Show overall speaking trends over time.',
            'Highlight strong and weak pronunciation areas.',
            'Recommend the next module to revisit.',
            'Summarize weekly milestones and readiness.',
          ],
          accent: Color(0xFFF59E0B),
          icon: Icons.insights_rounded,
        );
      default:
        return LearningModuleMeta(
          shortBadge: title.isEmpty ? 'Learning module' : title,
          longDescription:
              'This module is connected from the backend and ready for future AI automation, progress tracking, and token-based actions.',
          aiChecks: const [],
          flowSteps: const [
            'Open the lesson and review the module content.',
            'Practice the listed sub-modules in sequence.',
            'Connect AI evaluation and progress tracking later.',
          ],
          accent: const Color(0xFF22D3EE),
          icon: Icons.school_rounded,
        );
    }
  }
}
