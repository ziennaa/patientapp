import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:stt_record/stt_record.dart';

class WordSessionScreen extends StatefulWidget {
  final String studyId;
  final String language;

  const WordSessionScreen({
    super.key,
    required this.studyId,
    required this.language,
  });

  @override
  State<WordSessionScreen> createState() => _WordSessionScreenState();
}

class _WordSessionScreenState extends State<WordSessionScreen> {
  final SttRecord _stt = SttRecord();
  final FlutterTts _tts = FlutterTts();

  StreamSubscription<dynamic>? _transcriptSubscription;

  String _latestTranscript = '';

  // TEMPORARY prototype word lists.
  // Replace these later with professor-approved research word sets.
  final List<String> _englishWords = [
    'house',
    'chair',
    'water',
    'garden',
    'paper',
  ];

  final List<String> _hindiWords = ['घर', 'कुर्सी', 'पानी', 'बगीचा', 'कागज़'];

  final List<Map<String, dynamic>> _trials = [];

  int _currentIndex = 0;
  int _score = 0;

  bool _hasPlayedWord = false;
  bool _isRecording = false;
  bool _isStarting = false;
  bool _isProcessing = false;

  int _replayCount = 0;
  int _durationSeconds = 0;

  Timer? _timer;

  List<String> get _words =>
      widget.language == 'Hindi' ? _hindiWords : _englishWords;

  String get _currentWord => _words[_currentIndex];

  @override
  void initState() {
    super.initState();
    _configureTts();
  }

  Future<void> _configureTts() async {
    if (widget.language == 'Hindi') {
      await _tts.setLanguage('hi-IN');
    } else {
      await _tts.setLanguage('en-IN');
    }

    await _tts.setSpeechRate(0.42);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
  }

  Future<void> _playWord() async {
    if (_hasPlayedWord) {
      _replayCount++;
    }

    await _tts.stop();
    await Future<void>.delayed(const Duration(milliseconds: 500));
    await _tts.speak(_currentWord);

    if (!mounted) return;

    setState(() {
      _hasPlayedWord = true;
    });
  }

  Future<void> _startRecording() async {
    if (_isStarting || _isProcessing) return;

    if (!_hasPlayedWord) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please listen to the word first.')),
      );
      return;
    }

    setState(() {
      _isStarting = true;
    });

    try {
      await _tts.stop();

      final bool hasPermission = await _stt.requestPermission();

      if (!hasPermission) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Microphone permission is required')),
        );

        return;
      }

      _latestTranscript = '';

      await _transcriptSubscription?.cancel();

      _transcriptSubscription = _stt.transcripts.listen((event) {
        _latestTranscript = event.text.toString().trim();

        debugPrint('STT: $_latestTranscript');
      });

      await _stt.start(
        localeId: widget.language == 'Hindi' ? 'hi-IN' : 'en-IN',
        partialResults: true,
      );

      _durationSeconds = 0;

      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;

        setState(() {
          _durationSeconds++;
        });
      });

      if (!mounted) return;

      setState(() {
        _isRecording = true;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not start recording: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _isStarting = false;
        });
      }
    }
  }

  Future<void> _stopAndProcessRecording() async {
    try {
      _timer?.cancel();
      _timer = null;

      final int recordedDuration = _durationSeconds;

      // Stops both speech recognition and WAV recording.
      await Future<void>.delayed(const Duration(milliseconds: 800));
      final result = await _stt.stop();

      // Give the final transcript event a moment to arrive.
      await Future<void>.delayed(const Duration(milliseconds: 250));

      await _transcriptSubscription?.cancel();
      _transcriptSubscription = null;

      final String audioPath = result.audioPath.trim();

      final String transcript = _latestTranscript.trim();

      if (!mounted) return;

      setState(() {
        _isRecording = false;
      });

      if (audioPath.isEmpty) {
        throw Exception('Audio recording path is empty');
      }

      final audioFile = File(audioPath);

      if (!await audioFile.exists()) {
        throw Exception('Recorded WAV file was not found');
      }

      final int audioSize = await audioFile.length();

      debugPrint('STT TRANSCRIPT: $transcript');

      debugPrint('WAV PATH: $audioPath');

      debugPrint('WAV SIZE: $audioSize bytes');

      if (transcript.isEmpty) {
        throw Exception('Empty transcription');
      }

      await _processWord(audioPath, recordedDuration, transcript);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isRecording = false;
        _isProcessing = false;
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not process response: $e')));
    }
  }

  Future<void> _processWord(
    String audioPath,
    int durationSeconds,
    String transcript,
  ) async {
    setState(() {
      _isProcessing = true;
    });

    try {
      final bool correct = _normalize(transcript) == _normalize(_currentWord);

      if (correct) {
        _score++;
      }

      final String recordingId = audioPath.split(Platform.pathSeparator).last;

      _trials.add({
        'wordNumber': _currentIndex + 1,
        'targetWord': _currentWord,
        'transcript': transcript,
        'correct': correct,

        // Temporary until we persist WAV files
        // somewhere accessible to researcher.
        'recordingId': recordingId,
        'audioUrl': '',

        'durationSeconds': durationSeconds,
        'replayCount': _replayCount,
      });

      if (_currentIndex == _words.length - 1) {
        await _finishSession();
      } else {
        if (!mounted) return;

        setState(() {
          _currentIndex++;
          _hasPlayedWord = false;
          _replayCount = 0;
          _durationSeconds = 0;
          _isProcessing = false;
          _latestTranscript = '';
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isProcessing = false;
      });

      rethrow;
    }
  }

  String _normalize(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\u0900-\u097F]'), '')
        .trim();
  }

  Future<void> _finishSession() async {
    final docRef = await FirebaseFirestore.instance.collection('sessions').add({
      'studyId': widget.studyId,
      'language': widget.language,

      'score': _score,
      'totalWords': _words.length,

      'status': 'completed',

      'trials': _trials,

      'transcriptionEngine': 'android_speech_recognizer',

      'sttPackage': 'stt_record',

      'scoringMethod': 'exact_normalized_match',

      'createdAt': FieldValue.serverTimestamp(),
    });

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => WordSessionResultScreen(
          studyId: widget.studyId,
          language: widget.language,
          score: _score,
          totalWords: _words.length,
          trials: _trials,
          sessionId: docRef.id,
        ),
      ),
    );
  }

  String _formatDuration(int seconds) {
    final int minutes = seconds ~/ 60;
    final int remaining = seconds % 60;

    return '${minutes.toString().padLeft(2, '0')}:'
        '${remaining.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _timer?.cancel();
    _transcriptSubscription?.cancel();
    _stt.cancel();
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isHindi = widget.language == 'Hindi';

    return Scaffold(
      appBar: AppBar(title: Text(isHindi ? 'शब्द सत्र' : 'Word Session')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isHindi
                    ? 'शब्द ${_currentIndex + 1} / ${_words.length}'
                    : 'Word ${_currentIndex + 1} of ${_words.length}',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 10),

              LinearProgressIndicator(
                value: (_currentIndex + 1) / _words.length,
              ),

              const Spacer(),

              const Icon(Icons.hearing, size: 90),

              const SizedBox(height: 20),

              Text(
                isHindi
                    ? 'शब्द को ध्यान से सुनें'
                    : 'Listen carefully to the word',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 24),

              SizedBox(
                height: 56,
                child: OutlinedButton.icon(
                  onPressed: _isRecording || _isProcessing ? null : _playWord,
                  icon: Icon(_hasPlayedWord ? Icons.replay : Icons.volume_up),
                  label: Text(
                    _hasPlayedWord
                        ? (isHindi ? 'फिर से सुनें' : 'Replay Word')
                        : (isHindi ? 'शब्द सुनें' : 'Play Word'),
                    style: const TextStyle(fontSize: 18),
                  ),
                ),
              ),

              const SizedBox(height: 36),

              Text(
                _isProcessing
                    ? (isHindi
                          ? 'उत्तर प्रोसेस हो रहा है...'
                          : 'Processing response...')
                    : _isRecording
                    ? (isHindi ? 'अब बोलें...' : 'Speak now...')
                    : (isHindi
                          ? 'जो शब्द आपने सुना उसे दोहराएँ'
                          : 'Repeat the word you heard'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20),
              ),

              if (_isRecording) ...[
                const SizedBox(height: 12),

                Text(
                  _formatDuration(_durationSeconds),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 20),
                ),
              ],

              const Spacer(),

              if (_isProcessing)
                const Center(child: CircularProgressIndicator())
              else
                SizedBox(
                  height: 56,
                  child: ElevatedButton.icon(
                    onPressed: _isStarting
                        ? null
                        : _isRecording
                        ? _stopAndProcessRecording
                        : _startRecording,
                    icon: Icon(_isRecording ? Icons.stop : Icons.mic),
                    label: Text(
                      _isRecording
                          ? (isHindi ? 'रिकॉर्डिंग रोकें' : 'Stop Recording')
                          : (isHindi
                                ? 'उत्तर रिकॉर्ड करें'
                                : 'Record Response'),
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

class WordSessionResultScreen extends StatelessWidget {
  final String studyId;
  final String language;
  final int score;
  final int totalWords;
  final List<Map<String, dynamic>> trials;
  final String sessionId;

  const WordSessionResultScreen({
    super.key,
    required this.studyId,
    required this.language,
    required this.score,
    required this.totalWords,
    required this.trials,
    required this.sessionId,
  });

  @override
  Widget build(BuildContext context) {
    final bool isHindi = language == 'Hindi';

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(isHindi ? 'सत्र पूरा हुआ' : 'Session Complete'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.check_circle_outline, size: 80),

              const SizedBox(height: 16),

              Text(
                isHindi ? 'आपका स्कोर' : 'Your Score',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 22),
              ),

              const SizedBox(height: 8),

              Text(
                '$score / $totalWords',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 44,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 16),

              Text(
                isHindi
                    ? 'यह स्वचालित ट्रांसक्रिप्शन पर आधारित प्रारंभिक स्कोर है।'
                    : 'This is a provisional score based on automatic transcription.',
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 24),

              Expanded(
                child: ListView.builder(
                  itemCount: trials.length,
                  itemBuilder: (context, index) {
                    final trial = trials[index];

                    return Card(
                      child: ListTile(
                        leading: Icon(
                          trial['correct'] == true
                              ? Icons.check_circle
                              : Icons.cancel,
                        ),
                        title: Text(
                          '${index + 1}. '
                          '${trial['targetWord']}',
                        ),
                        subtitle: Text(
                          'Transcript: '
                          '${trial['transcript']}',
                        ),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 16),

              Text(
                'Session ID: $sessionId',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12),
              ),

              const SizedBox(height: 12),

              ElevatedButton(
                onPressed: () {
                  Navigator.popUntil(context, (route) => route.isFirst);
                },
                child: Text(isHindi ? 'समाप्त करें' : 'Finish'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
