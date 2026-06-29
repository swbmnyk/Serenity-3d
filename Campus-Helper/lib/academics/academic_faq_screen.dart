import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'academic_faq_data.dart'; 

class AcademicFAQScreen extends StatefulWidget {
  const AcademicFAQScreen({super.key});

  @override
  State<AcademicFAQScreen> createState() => _AcademicFAQScreenState();
}

class _AcademicFAQScreenState extends State<AcademicFAQScreen> {
  String searchQuery = '';
  late TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Map<String, List<Map<String, String>>> get filteredFaqs {
    if (searchQuery.isEmpty) return academicFaqsData;

    Map<String, List<Map<String, String>>> filtered = {};
    final query = searchQuery.toLowerCase();

    academicFaqsData.forEach((sectionTitle, qas) {
      if (sectionTitle.toLowerCase().contains(query)) {
        filtered[sectionTitle] = qas;
      } else {
        final matchingQas = qas.where((qa) {
          final q = qa['q']!.toLowerCase();
          final a = qa['a']!.toLowerCase();
          return q.contains(query) || a.contains(query);
        }).toList();

        if (matchingQas.isNotEmpty) {
          filtered[sectionTitle] = matchingQas;
        }
      }
    });

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final faqsToShow = filteredFaqs;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bgColor = isDark ? const Color(0xFF121212) : Colors.grey.shade50;
    final surfaceColor = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black87;
    final accentColor = isDark ? Colors.indigoAccent.shade100 : Colors.indigo;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: surfaceColor,
        foregroundColor: textColor,
        title: const Text(
          'Academic FAQs',
          style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: -0.5),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [

          Container(
            color: surfaceColor,
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => searchQuery = value),
              style: TextStyle(color: textColor),
              decoration: InputDecoration(
                hintText: 'Search for questions, rules, or keywords...',
                hintStyle: TextStyle(color: isDark ? Colors.grey.shade500 : Colors.grey.shade400),
                prefixIcon: Icon(Icons.search, color: accentColor),
                suffixIcon: searchQuery.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.clear, color: isDark ? Colors.grey.shade400 : Colors.grey),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => searchQuery = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          Expanded(
            child: faqsToShow.isEmpty
                ? _buildEmptyState(isDark)
                : ListView.builder(
                    padding: const EdgeInsets.all(20),
                    itemCount: faqsToShow.length,
                    itemBuilder: (context, index) {
                      String sectionTitle = faqsToShow.keys.elementAt(index);
                      List<Map<String, String>> qas = faqsToShow[sectionTitle]!;

                      return _buildSectionCard(sectionTitle, qas, isDark, surfaceColor, textColor, accentColor);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off_rounded, 
            size: 80, 
            color: isDark ? Colors.grey.shade700 : Colors.grey.shade300
          ),
          const SizedBox(height: 16),
          Text(
            "No matching FAQs found",
            style: TextStyle(
              fontSize: 18, 
              color: isDark ? Colors.grey.shade300 : Colors.grey.shade600, 
              fontWeight: FontWeight.w600
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Try adjusting your search terms.",
            style: TextStyle(color: isDark ? Colors.grey.shade500 : Colors.grey.shade500),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard(String title, List<Map<String, String>> qas, bool isDark, Color surfaceColor, Color textColor, Color accentColor) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: isDark ? [] : [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],

        border: isDark ? Border.all(color: Colors.white10) : null,
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: searchQuery.isNotEmpty,
          tilePadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          iconColor: accentColor,
          collapsedIconColor: isDark ? Colors.grey.shade500 : Colors.grey.shade400,
          title: Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: textColor,
              letterSpacing: -0.3,
            ),
          ),
          children: qas.map((qa) => _buildQuestionItem(qa, isDark, textColor)).toList(),
        ),
      ),
    );
  }

  Widget _buildQuestionItem(Map<String, String> qa, bool isDark, Color textColor) {
    return Container(
      margin: const EdgeInsets.only(left: 16, right: 16, bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2A) : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? Colors.white12 : Colors.grey.shade200),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          title: Text(
            qa['q']!,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: textColor,
              height: 1.3,
            ),
          ),
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: LinkifyText(qa['a']!),
            ),
          ],
        ),
      ),
    );
  }
}

class LinkifyText extends StatelessWidget {
  final String text;
  const LinkifyText(this.text, {super.key});

  static final RegExp _regex = RegExp(
    r'((https?:\/\/[^\s]+)|([\w\.-]+@[\w\.-]+\.\w+)|(\+?\d[\d\s\-]{7,}))',
  );

  @override
  Widget build(BuildContext context) {

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bodyTextColor = isDark ? Colors.grey.shade300 : Colors.blueGrey.shade700;
    final linkColor = isDark ? Colors.lightBlueAccent : Colors.indigo;
    final copyBgColor = isDark ? Colors.white10 : Colors.indigo.withOpacity(0.1);
    final copyIconColor = isDark ? Colors.white70 : Colors.indigo;

    final spans = <InlineSpan>[];
    int start = 0;

    for (final match in _regex.allMatches(text)) {
      if (match.start > start) {
        spans.add(
          TextSpan(
            text: text.substring(start, match.start),
            style: TextStyle(color: bodyTextColor, height: 1.5, fontSize: 14.5),
          ),
        );
      }

      final value = match.group(0)!;

      spans.add(
        TextSpan(
          text: value,
          style: TextStyle(
            color: linkColor,
            decoration: TextDecoration.underline,
            decorationColor: linkColor.withOpacity(0.5),
            fontWeight: FontWeight.w600,
            fontSize: 14.5,
          ),
          recognizer: TapGestureRecognizer()..onTap = () => _launch(value),
        ),
      );

      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 2),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                Clipboard.setData(ClipboardData(text: value));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Copied to clipboard', 
                      style: TextStyle(
                        fontWeight: FontWeight.w600, 
                        color: isDark ? Colors.black : Colors.white
                      )
                    ),
                    backgroundColor: isDark ? Colors.white : Colors.black87,
                    duration: const Duration(milliseconds: 1500),
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: copyBgColor,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(Icons.copy_rounded, size: 14, color: copyIconColor),
              ),
            ),
          ),
        ),
      );

      start = match.end;
    }

    if (start < text.length) {
      spans.add(
        TextSpan(
          text: text.substring(start),
          style: TextStyle(color: bodyTextColor, height: 1.5, fontSize: 14.5),
        ),
      );
    }

    return SelectableText.rich(
      TextSpan(children: spans),
      textAlign: TextAlign.start,
    );
  }

  static Future<void> _launch(String value) async {
    late final Uri uri;

    if (value.startsWith('http')) {
      uri = Uri.parse(value);
    } else if (value.contains('@')) {
      uri = Uri.parse('mailto:$value');
    } else {
      uri = Uri.parse('tel:${value.replaceAll(RegExp(r'\s+'), '')}');
    }

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}