import 'dart:async';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import 'review_screen.dart';

class RecordScreen extends StatefulWidget {
  final String studyId;
  final String language;

  const RecordScreen({
    super.key,
    required this.studyId,
    required this.language,
  });

  @override
  State<RecordScreen> createState() => _RecordScreenState();
}

class _RecordScreenState extends State<RecordScreen> {
  final AudioRecorder _recorder = AudioRecorder();

  bool isRecording = false;
  bool isStarting = false;

  int durationSeconds = 0;
  Timer? _timer;

  Future<void> startRecording() async {
    if (isStarting) return;

    setState(() {
      isStarting = true;
    });

    try {
      final bool hasPermission = await _recorder.hasPermission();

      if (!hasPermission) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.language == 'Hindi'
                  ? 'माइक्रोफ़ोन की अनुमति आवश्यक है'
                  : 'Microphone permission is required',
            ),
          ),
        );

        return;
      }

      final directory = await getApplicationDocumentsDirectory();

      final String filePath =
          '${directory.path}/recording_${DateTime.now().millisecondsSinceEpoch}.m4a';

      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          sampleRate: 16000,
          numChannels: 1,
        ),
        path: filePath,
      );

      durationSeconds = 0;

      _timer = Timer.periodic(
        const Duration(seconds: 1),
        (_) {
          if (!mounted) return;

          setState(() {
            durationSeconds++;
          });
        },
      );

      if (!mounted) return;

      setState(() {
        isRecording = true;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.language == 'Hindi'
                ? 'रिकॉर्डिंग शुरू नहीं हो सकी'
                : 'Could not start recording',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isStarting = false;
        });
      }
    }
  }

  Future<void> stopRecording() async {
    try {
      _timer?.cancel();
      _timer = null;

      final String? audioPath = await _recorder.stop();

      if (!mounted) return;

      setState(() {
        isRecording = false;
      });

      if (audioPath == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Recording could not be saved'),
          ),
        );
        return;
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ReviewScreen(
            studyId: widget.studyId,
            language: widget.language,
            audioPath: audioPath,
            durationSeconds: durationSeconds,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isRecording = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not stop recording'),
        ),
      );
    }
  }

  String formatDuration(int seconds) {
    final int minutes = seconds ~/ 60;
    final int remainingSeconds = seconds % 60;

    return '${minutes.toString().padLeft(2, '0')}:'
        '${remainingSeconds.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _timer?.cancel();
    _recorder.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isHindi = widget.language == 'Hindi';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isHindi ? 'रिकॉर्डिंग' : 'Record',
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isHindi ? 'टेस्ट 01' : 'Test 01',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                isHindi ? 'भाषा: हिन्दी' : 'Language: English',
                style: const TextStyle(fontSize: 18),
              ),

              const Spacer(),

              Icon(
                isRecording
                    ? Icons.stop_circle_outlined
                    : Icons.mic_none,
                size: 100,
              ),

              const SizedBox(height: 24),

              Text(
                isRecording
                    ? (isHindi
                        ? 'रिकॉर्डिंग हो रही है...'
                        : 'Recording...')
                    : (isHindi
                        ? 'रिकॉर्ड करने के लिए तैयार'
                        : 'Ready to record'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 12),

              if (isRecording)
                Text(
                  formatDuration(durationSeconds),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 22),
                ),

              const Spacer(),

              SizedBox(
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: isStarting
                      ? null
                      : isRecording
                          ? stopRecording
                          : startRecording,
                  icon: Icon(
                    isRecording ? Icons.stop : Icons.mic,
                  ),
                  label: Text(
                    isStarting
                        ? (isHindi ? 'शुरू हो रहा है...' : 'Starting...')
                        : isRecording
                            ? (isHindi
                                ? 'रिकॉर्डिंग रोकें'
                                : 'Stop Recording')
                            : (isHindi
                                ? 'रिकॉर्डिंग शुरू करें'
                                : 'Start Recording'),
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