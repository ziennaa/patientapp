import 'language_screen.dart';
import 'package:flutter/material.dart';

class StudyAccessScreen extends StatefulWidget {
  const StudyAccessScreen({super.key});

  @override
  State<StudyAccessScreen> createState() => _StudyAccessScreenState();
}

class _StudyAccessScreenState extends State<StudyAccessScreen> {
  final TextEditingController studyIdController = TextEditingController();

  @override
  void dispose() {
    studyIdController.dispose();
    super.dispose();
  }

  void continuePressed() {
    final studyId = studyIdController.text.trim();

    if (studyId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your Study ID'),
        ),
      );
      return;
    }

    Navigator.push(
  context,
  MaterialPageRoute(
    builder: (_) => LanguageScreen(
      studyId: studyId,
    ),
  ),
);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hearing / Speech Study'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 32),

              const Text(
                'Study Access',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 16),

              const Text(
                'Enter the Study ID provided by the clinic.',
                style: TextStyle(
                  fontSize: 18,
                ),
              ),

              const SizedBox(height: 32),

              TextField(
                controller: studyIdController,
                decoration: const InputDecoration(
                  labelText: 'Study ID / Patient ID',
                  hintText: 'Example: P-1024',
                  border: OutlineInputBorder(),
                ),
              ),

              const Spacer(),

              SizedBox(
                height: 56,
                child: ElevatedButton(
                  onPressed: continuePressed,
                  child: const Text(
                    'Continue',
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