import 'package:flutter/material.dart';
import 'dart:io';
import 'package:provider/provider.dart';

import 'package:noxtune/providers/song_provider.dart';
import 'package:noxtune/views/home_page.dart';

void main() {
  // WARNING: The following HttpOverrides disables SSL certificate validation.
  // This is intended only for debugging in environments with invalid/expired
  // certificates. Remove before production.
  HttpOverrides.global = MyHttpOverrides();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SongProvider()),
      ],
      child: const NoxtuneApp(),
    ),
  );
}

class MyHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final client = super.createHttpClient(context);
    client.badCertificateCallback = (X509Certificate cert, String host, int port) => true;
    return client;
  }
}

class NoxtuneApp extends StatelessWidget {
  const NoxtuneApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Noxtune',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true).copyWith(
        colorScheme: ThemeData.dark(useMaterial3: true).colorScheme.copyWith(
              primary: Colors.deepPurpleAccent,
            ),
      ),
      home: const HomePage(),
    );
  }
}
