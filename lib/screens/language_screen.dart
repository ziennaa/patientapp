import 'package:flutter/material.dart';
import 'test_mode_screen.dart';

class LanguageScreen extends StatelessWidget {
  final String studyId;

  const LanguageScreen({
    super.key,
    required this.studyId,
  });

  void selectLanguage(
    BuildContext context,
    String language,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TestModeScreen(
        studyId: studyId,
        language: language,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 32),

              const Text(
                  'Choose the language you will speak\nआप किस भाषा में बोलेंगे?',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),

              const SizedBox(height: 12),

              Text(
                'Study ID: $studyId',
                style: const TextStyle(
                  fontSize: 16,
                ),
              ),

              const SizedBox(height: 48),

              SizedBox(
                height: 60,
                child: OutlinedButton(
                  onPressed: () {
                    selectLanguage(
                      context,
                      'English',
                    );
                  },
                  child: const Text(
                    'English',
                    style: TextStyle(fontSize: 18),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              SizedBox(
                height: 60,
                child: OutlinedButton(
                  onPressed: () {
                    selectLanguage(
                      context,
                      'Hindi',
                    );
                  },
                  child: const Text(
                    'हिन्दी / Hindi',
                    style: TextStyle(fontSize: 18),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}