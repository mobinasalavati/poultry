import 'package:flutter/material.dart';

import '../../../core/format/persian_numerals.dart';
import '../data/flock_repository.dart';
import '../domain/flock_models.dart';

final class FlockHistoryScreen extends StatelessWidget {
  const FlockHistoryScreen({required this.repository, super.key});

  final FlockRepository repository;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تاریخچه گله‌ها')),
      body: FutureBuilder<List<Flock>>(
        future: repository.history(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('خطا در دریافت تاریخچه'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final flocks = snapshot.data!;
          if (flocks.isEmpty) {
            return const Center(child: Text('هنوز گله‌ای ثبت نشده است'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: flocks.length,
            itemBuilder: (context, index) {
              final flock = flocks[index];
              return Card(
                child: ListTile(
                  title: Text(flock.name),
                  subtitle: Text('${toPersianDigits('${flock.initialBirds}')} قطعه'),
                  trailing: Text(
                    flock.status == FlockStatus.active ? 'فعال' : 'تکمیل‌شده',
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
