import 'package:flutter/material.dart';

class AddDependent extends StatelessWidget {
  const AddDependent({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Dependent'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: const Center(
        child: Text(
          'Add Dependent Screen - It Works!',
          style: TextStyle(fontSize: 20),
        ),
      ),
    );
  }
}