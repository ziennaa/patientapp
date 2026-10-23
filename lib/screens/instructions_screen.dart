import 'package:flutter/material.dart';
import 'record_screen.dart';

class InstructionsScreen extends StatelessWidget {
  final String studyId;
  final String language;

  const InstructionsScreen({
    super.key,
    required this.studyId,
    required this.language,
  });

  @override
  Widget build(BuildContext context) {
    final bool isHindi = language == 'Hindi';

    final List<String> instructions = isHindi
        ? [
            'कृपया शांत जगह पर बैठें।',
            'फोन को बोलने के लिए आरामदायक दूरी पर रखें।',
            'जब आप तैयार हों, रिकॉर्डिंग शुरू करें दबाएँ।',
            'सामान्य रूप से बोलें।',
          ]
        : [
            'Please sit in a quiet place.',
            'Keep the phone at a comfortable speaking distance.',
            'Tap Start Recording when you are ready.',
            'Speak normally.',
          ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isHindi ? 'निर्देश' : 'Instructions',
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
                isHindi ? 'शुरू करने से पहले' : 'Before you begin',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 16),

              Text(
                isHindi
                    ? 'अध्ययन आईडी: $studyId'
                    : 'Study ID: $studyId',
                style: const TextStyle(fontSize: 16),
              ),

              Text(
                isHindi
                    ? 'भाषा: हिन्दी'
                    : 'Language: English',
                style: const TextStyle(fontSize: 16),
              ),

              const SizedBox(height: 32),

              for (int i = 0; i < instructions.length; i++)
                _InstructionItem(
                  number: '${i + 1}',
                  text: instructions[i],
                ),

              const Spacer(),

              SizedBox(
                height: 56,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => RecordScreen(
                          studyId: studyId,
                          language: language,
                        ),
                      ),
                    );
                  },
                  child: Text(
                    isHindi ? 'मैं तैयार हूँ' : "I'm Ready",
                    style: const TextStyle(fontSize: 18),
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

class _InstructionItem extends StatelessWidget {
  final String number;
  final String text;

  const _InstructionItem({
    required this.number,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$number.',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 18,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}