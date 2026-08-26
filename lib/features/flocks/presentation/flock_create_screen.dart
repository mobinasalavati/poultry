import 'package:flutter/material.dart';

import '../../../core/format/persian_numerals.dart';
import '../application/flock_controller.dart';
import '../domain/flock_models.dart';

final class FlockCreateScreen extends StatefulWidget {
  const FlockCreateScreen({required this.controller, super.key});

  final FlockController controller;

  @override
  State<FlockCreateScreen> createState() => _FlockCreateScreenState();
}

final class _FlockCreateScreenState extends State<FlockCreateScreen> {
  final _nameController = TextEditingController();
  final _birdsController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _birdsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ایجاد گله')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(labelText: 'نام گله'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _birdsController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'تعداد جوجه (قطعه)'),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _create,
            child: const Text('ایجاد گله'),
          ),
        ],
      ),
    );
  }

  Future<void> _create() async {
    final initialBirds = tryParsePersianInt(_birdsController.text);
    if (initialBirds == null) {
      setState(() => _error = 'تعداد جوجه معتبر نیست');
      return;
    }
    try {
      await widget.controller.createActiveFlock(
        FlockDraft(
          name: _nameController.text,
          initialBirds: initialBirds,
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } on ArgumentError catch (error) {
      if (mounted) setState(() => _error = error.message?.toString());
    } on StateError catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }
}
