import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/index_service.dart';

class PYQScreen extends StatefulWidget {
  const PYQScreen({super.key});

  @override
  State<PYQScreen> createState() => _PYQScreenState();
}

class _PYQScreenState extends State<PYQScreen> {
  late Future<Map<String, dynamic>> indexFuture;

  @override
  void initState() {
    super.initState();
    indexFuture = IndexService.fetchIndex();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: indexFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Error loading PYQs\n${snapshot.error}',
              textAlign: TextAlign.center,
            ),
          );
        }

        final data = snapshot.data!;
        final years = data.keys.toList();

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: years.length,
          itemBuilder: (context, i) {
            final year = years[i];
            return ExpansionTile(
              title: Text(
                year,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              children: [
                _ExamTypeView(exams: data[year]),
              ],
            );
          },
        );
      },
    );
  }
}

class _ExamTypeView extends StatelessWidget {
  final Map<String, dynamic> exams;
  const _ExamTypeView({required this.exams});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: exams.keys.map((exam) {
        return ExpansionTile(
          title: Text(exam),
          children: [
            _DepartmentView(departments: exams[exam]),
          ],
        );
      }).toList(),
    );
  }
}

class _DepartmentView extends StatelessWidget {
  final Map<String, dynamic> departments;
  const _DepartmentView({required this.departments});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: departments.keys.map((dept) {
        return ExpansionTile(
          title: Text(dept),
          children: [
            _SubjectList(subjects: departments[dept]),
          ],
        );
      }).toList(),
    );
  }
}

class _SubjectList extends StatelessWidget {
  final Map<String, dynamic> subjects;
  const _SubjectList({required this.subjects});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: subjects.entries.map((entry) {
        final subject = entry.value;
        return ListTile(
          leading: const Icon(Icons.picture_as_pdf_outlined),
          title: Text(subject['name'] ?? entry.key),
          trailing: const Icon(Icons.open_in_new_rounded),
          onTap: () => _openPdf(subject['pdf']),
        );
      }).toList(),
    );
  }
}

Future<void> _openPdf(String url) async {
  final uri = Uri.parse(url);
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
