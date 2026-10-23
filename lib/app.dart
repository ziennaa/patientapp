import 'package:flutter/material.dart';
import 'screens/study_access_screen.dart';

class PatientStudyApp extends StatelessWidget {
  const PatientStudyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Hearing / Speech Study',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF8FAFB),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF176B87),
        ),
      ),
      home: const StudyAccessScreen(),
    );
  }
}