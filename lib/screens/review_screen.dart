import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import 'record_screen.dart';
import 'processing_screen.dart';

class ReviewScreen extends StatefulWidget {
  final String studyId;
  final String language;
  final String audioPath;
  final int durationSeconds;

  const ReviewScreen({
    super.key,
    required this.studyId,
    required this.language,
    required this.audioPath,
    required this.durationSeconds,
  });

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  final AudioPlayer _audioPlayer = AudioPlayer();

  bool isPlaying = false;

  @override
  void initState() {
    super.initState();

    _audioPlayer.onPlayerComplete.listen((_) {
      if (!mounted) return;

      setState(() {
        isPlaying = false;
      });
    });
  }

  String formatDuration(int seconds) {
    final int minutes = seconds ~/ 60;
    final int remainingSeconds = seconds % 60;

    return '${minutes.toString().padLeft(2, '0')}:'
        '${remainingSeconds.toString().padLeft(2, '0')}';
  }

  Future<void> togglePlayback() async {
    try {
      if (isPlaying) {
        await _audioPlayer.pause();

        if (!mounted) return;

        setState(() {
          isPlaying = false;
        });
      } else {
        if (_audioPlayer.state == PlayerState.paused) {
          await _audioPlayer.resume();
        } else {
          await _audioPlayer.play(
            DeviceFileSource(widget.audioPath),
          );
        }

        if (!mounted) return;

        setState(() {
          isPlaying = true;
        });
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not play recording'),
        ),
      );
    }
  }

  Future<void> recordAgain() async {
    await _audioPlayer.stop();

    try {
      final File recordingFile = File(widget.audioPath);

      if (await recordingFile.exists()) {
        await recordingFile.delete();
      }
    } catch (_) {
      // If deletion fails, allow the user to record again anyway.
    }

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => RecordScreen(
          studyId: widget.studyId,
          language: widget.language,
        ),
      ),
    );
  }

  Future<void> useRecording() async {
  await _audioPlayer.stop();

  if (!mounted) return;

  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ProcessingScreen(
        studyId: widget.studyId,
        language: widget.language,
        audioPath: widget.audioPath,
        durationSeconds: widget.durationSeconds,
      ),
    ),
  );
}

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isHindi = widget.language == 'Hindi';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isHindi ? 'रिकॉर्डिंग की समीक्षा' : 'Review',
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isHindi
                    ? 'अपनी रिकॉर्डिंग सुनें'
                    : 'Review your recording',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 16),

              Text(
                isHindi
                    ? 'सबमिट करने से पहले अपनी रिकॉर्डिंग सुनें।'
                    : 'Listen to your recording before submitting it.',
                style: const TextStyle(
                  fontSize: 18,
                ),
              ),

              const Spacer(),

              Icon(
                isPlaying
                    ? Icons.pause_circle_outline
                    : Icons.play_circle_outline,
                size: 100,
              ),

              const SizedBox(height: 24),

              SizedBox(
                height: 56,
                child: OutlinedButton.icon(
                  onPressed: togglePlayback,
                  icon: Icon(
                    isPlaying ? Icons.pause : Icons.play_arrow,
                  ),
                  label: Text(
                    isPlaying
                        ? (isHindi
                            ? 'रोकें'
                            : 'Pause Recording')
                        : (isHindi
                            ? 'रिकॉर्डिंग सुनें'
                            : 'Play Recording'),
                    style: const TextStyle(fontSize: 18),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              Text(
                isHindi
                    ? 'अवधि: ${formatDuration(widget.durationSeconds)}'
                    : 'Duration: ${formatDuration(widget.durationSeconds)}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
              ),

              const Spacer(),

              SizedBox(
                height: 56,
                child: OutlinedButton(
                  onPressed: recordAgain,
                  child: Text(
                    isHindi
                        ? 'दोबारा रिकॉर्ड करें'
                        : 'Record Again',
                    style: const TextStyle(fontSize: 18),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              SizedBox(
                height: 56,
                child: ElevatedButton(
                  onPressed: useRecording,
                  child: Text(
                    isHindi
                        ? 'इस रिकॉर्डिंग का उपयोग करें'
                        : 'Use This Recording',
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