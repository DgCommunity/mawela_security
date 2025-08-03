import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SilentPanicToggle extends StatefulWidget {
  const SilentPanicToggle({super.key});

  @override
  State<SilentPanicToggle> createState() => _SilentPanicToggleState();
}

class _SilentPanicToggleState extends State<SilentPanicToggle> {
  bool _silentPanic = false;

  @override
  void initState() {
    super.initState();
    _loadPreference();
  }

  Future<void> _loadPreference() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _silentPanic = prefs.getBool('silentPanic') ?? false;
    });
  }

  Future<void> _updatePreference(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('silentPanic', value);
    setState(() {
      _silentPanic = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.volume_off_outlined),
        title: const Text('Silent Panic Mode'),
        trailing: Switch(
          value: _silentPanic,
          onChanged: (value) => _updatePreference(value),
        ),
      ),
    );
  }
}