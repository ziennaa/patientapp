import 'package:flutter/material.dart';

class SubmittedScreen extends StatelessWidget {
  final String studyId;
  final String language;
  final String transcript;

  const SubmittedScreen({
    super.key,
    required this.studyId,
    required this.language,
    required this.transcript,
  });

  @override
  Widget build(BuildContext context) {
    final bool isHindi = language == 'Hindi';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isHindi ? 'सबमिट किया गया' : 'Submitted',
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.check_circle_outline,
                size: 90,
              ),
              const SizedBox(height: 24),

              Text(
                isHindi
                    ? 'टेस्ट सफलतापूर्वक सबमिट हुआ'
                    : 'Test submitted successfully',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 32),

              Text(
                isHindi
                    ? 'ट्रांसक्रिप्शन'
                    : 'Transcription',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 12),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Colors.grey,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  transcript,
                  style: const TextStyle(
                    fontSize: 18,
                  ),
                ),
              ),

              const Spacer(),

              Text(
                'Study ID: $studyId',
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 16),

              ElevatedButton(
                onPressed: () {
                  Navigator.popUntil(
                    context,
                    (route) => route.isFirst,
                  );
                },
                child: Text(
                  isHindi
                      ? 'समाप्त करें'
                      : 'Finish',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}