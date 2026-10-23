import 'package:flutter/material.dart';

import 'instructions_screen.dart';
import 'word_session_screen.dart';

class TestModeScreen extends StatelessWidget {
  final String studyId;
  final String language;

  const TestModeScreen({
    super.key,
    required this.studyId,
    required this.language,
  });

  @override
  Widget build(BuildContext context) {
    final bool isHindi = language == 'Hindi';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isHindi ? 'टेस्ट चुनें' : 'Choose Test',
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 24),

              Text(
                isHindi ? 'एक टेस्ट चुनें' : 'Select a test',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 12),

              Text(
                isHindi
                    ? 'अध्ययन आईडी: $studyId'
                    : 'Study ID: $studyId',
                style: const TextStyle(fontSize: 16),
              ),

              const SizedBox(height: 40),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        isHindi
                            ? '5-शब्द सुनने और बोलने का सत्र'
                            : '5-Word Listening & Speaking Session',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      const SizedBox(height: 10),

                      Text(
                        isHindi
                            ? '5 शब्द एक-एक करके सुनें और उन्हें दोहराएँ।'
                            : 'Listen to 5 words one at a time and repeat each word.',
                        style: const TextStyle(fontSize: 16),
                      ),

                      const SizedBox(height: 18),

                      ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => WordSessionScreen(
                                studyId: studyId,
                                language: language,
                              ),
                            ),
                          );
                        },
                        child: Text(
                          isHindi
                              ? 'शब्द सत्र शुरू करें'
                              : 'Start Word Session',
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        isHindi
                            ? 'सामान्य भाषण रिकॉर्डिंग'
                            : 'Standard Speech Recording',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      const SizedBox(height: 10),

                      Text(
                        isHindi
                            ? 'मौजूदा रिकॉर्डिंग और ट्रांसक्रिप्शन टेस्ट।'
                            : 'The existing recording and transcription test.',
                        style: const TextStyle(fontSize: 16),
                      ),

                      const SizedBox(height: 18),

                      OutlinedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => InstructionsScreen(
                                studyId: studyId,
                                language: language,
                              ),
                            ),
                          );
                        },
                        child: Text(
                          isHindi
                              ? 'मौजूदा टेस्ट शुरू करें'
                              : 'Start Existing Test',
                        ),
                      ),
                    ],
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