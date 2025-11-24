import 'package:flutter/material.dart';
import 'home.dart';
import 'database/food_database.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FoodDatabase.loadCSV(); // Load CSV at app start
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CareCompanion',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: HomePage(),
    );
  }
}