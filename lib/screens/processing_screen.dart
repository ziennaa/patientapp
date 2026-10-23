import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'submitted_screen.dart';

class ProcessingScreen extends StatefulWidget {
  final String studyId;
  final String language;
  final String audioPath;
  final int durationSeconds;

  const ProcessingScreen({
    super.key,
    required this.studyId,
    required this.language,
    required this.audioPath,
    required this.durationSeconds,
  });

  @override
  State<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends State<ProcessingScreen> {
  bool hasError = false;
  String errorMessage = '';

  @override
  void initState() {
    super.initState();
    processRecording();
  }

  Future<void> processRecording() async {
    setState(() {
      hasError = false;
      errorMessage = '';
    });

    try {
      // 10.0.2.2 means "this computer" from the Android emulator.
      final uri = Uri.parse(
        'http://127.0.0.1:8000/transcribe',
      );

      final request = http.MultipartRequest(
        'POST',
        uri,
      );

      request.fields['language'] = widget.language;

      request.files.add(
        await http.MultipartFile.fromPath(
          'file',
          widget.audioPath,
        ),
      );

      final streamedResponse = await request.send();

      final response = await http.Response.fromStream(
        streamedResponse,
      );

      if (response.statusCode != 200) {
        throw Exception(
          'Server returned ${response.statusCode}',
        );
      }

      final data = jsonDecode(response.body);

final String transcript =
    data['transcript']?.toString().trim() ?? '';

final String recordingId =
    data['recordingId']?.toString().trim() ?? '';

final String audioUrl =
    data['audioUrl']?.toString().trim() ?? '';

if (transcript.isEmpty) {
  throw Exception('Empty transcription');
}

if (recordingId.isEmpty || audioUrl.isEmpty) {
  throw Exception('Audio information missing from server');
}
      debugPrint('ABOUT TO SAVE TO FIRESTORE');

final docRef = await FirebaseFirestore.instance
    .collection('submissions')
    .add({
  'studyId': widget.studyId,
  'language': widget.language,
  'transcript': transcript,
  'durationSeconds': widget.durationSeconds,
  'recordingId': recordingId,
  'audioUrl': audioUrl,
  'status': 'transcribed',
  'createdAt': FieldValue.serverTimestamp(),
});

debugPrint('FIRESTORE SAVED: ${docRef.id}');
debugPrint(
  'FIREBASE PROJECT: ${FirebaseFirestore.instance.app.options.projectId}',
);

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => SubmittedScreen(
            studyId: widget.studyId,
            language: widget.language,
            transcript: transcript,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        hasError = true;
        errorMessage = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isHindi = widget.language == 'Hindi';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isHindi ? 'प्रोसेसिंग' : 'Processing',
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: hasError
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        size: 70,
                      ),
                      const SizedBox(height: 24),
                      Text(
                        isHindi
                            ? 'रिकॉर्डिंग प्रोसेस नहीं हो सकी'
                            : 'Could not process recording',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        errorMessage,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: processRecording,
                        child: Text(
                          isHindi
                              ? 'फिर से प्रयास करें'
                              : 'Try Again',
                        ),
                      ),
                    ],
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const CircularProgressIndicator(),
                      const SizedBox(height: 32),
                      Text(
                        isHindi
                            ? 'आपकी रिकॉर्डिंग प्रोसेस हो रही है...'
                            : 'Processing your recording...',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        isHindi
                            ? 'कृपया प्रतीक्षा करें।'
                            : 'Please wait.',
                        style: const TextStyle(
                          fontSize: 17,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}