import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:html/parser.dart' show parse;
import 'package:html/dom.dart' as dom;
import 'package:studentsyncsa/core/theme/app_theme.dart';
import 'package:studentsyncsa/presentation/widgets/common_widgets.dart';

/// Renders a bundled HTML guide as native Flutter widgets, inside the app.
/// No browser tab and no internet are needed — the HTML comes from assets.
class InAppGuideScreen extends StatefulWidget {
  final String assetPath;
  final String title;

  const InAppGuideScreen({
    super.key,
    required this.assetPath,
    required this.title,
  });

  @override
  State<InAppGuideScreen> createState() => _InAppGuideScreenState();
}

class _InAppGuideScreenState extends State<InAppGuideScreen> {
  List<dom.Element> _sections = [];
  String _sub = '';
  String _line = '';
  List<String> _badges = [];
  String _footer = '';
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final raw = await rootBundle.loadString(widget.assetPath);
      final doc = parse(raw);

      final header = doc.querySelector('.header');
      if (header != null) {
        final sub = header.querySelector('.sub');
        if (sub != null) _sub = sub.text.trim();
        final divs = header.querySelectorAll('div');
        for (final d in divs) {
          final txt = d.text.trim();
          if (txt.isEmpty || txt == _sub) continue;
          final badges = d.querySelectorAll('.badge');
          if (badges.isNotEmpty) {
            _badges = badges.map((b) => b.text.trim()).where((t) => t.isNotEmpty).toList();
          } else if (_line.isEmpty && txt.isNotEmpty && !txt.contains('FUNDING') && !txt.contains('OFFLINE')) {
            _line = txt;
          }
        }
      }

      _sections = doc.querySelectorAll('.section').toList();
      final footer = doc.querySelector('footer');
      if (footer != null) _footer = footer.text.trim();
    } catch (_) {}
    if (mounted) setState(() => _loaded = true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(widget.title)),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const StarAvatar(size: 56, pulse: true),
                  const SizedBox(height: 10),
                  Text(widget.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: AppColors.starGold,
                          fontSize: 22,
                          fontWeight: FontWeight.w800)),
                  if (_sub.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(_sub,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: AppColors.textPrimary, fontSize: 13)),
                  ],
                  if (_line.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(_line,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: AppColors.textSecondary, fontSize: 11)),
                  ],
                  if (_badges.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 6,
                      children: _badges
                          .map((b) => Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                    border: Border.all(color: AppColors.starGold),
                                    borderRadius: BorderRadius.circular(20)),
                                child: Text(b,
                                    style: const TextStyle(
                                        color: AppColors.starGold, fontSize: 10)),
                              ))
                          .toList(),
                    ),
                  ],
                  const SizedBox(height: 12),
                  ..._sections.map(_buildSection),
                  if (_footer.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(_footer,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: AppColors.textMuted, fontSize: 9)),
                  ],
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }

  Widget _buildSection(dom.Element section) {
    final h2 = section.querySelector('h2');
    final heading = h2?.text.trim() ?? '';
    final blocks = <Widget>[];

    for (final child in section.children) {
      if (child.localName == 'h2') continue;
      if (child.localName == 'p') {
        final text = child.text.trim();
        if (text.isEmpty) continue;
        final isNote = child.classes.contains('note');
        blocks.add(Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(text,
              style: TextStyle(
                  color: isNote ? AppColors.starGold : AppColors.textPrimary,
                  fontSize: 11,
                  height: 1.6)),
        ));
      } else if (child.localName == 'ul' || child.localName == 'ol') {
        final ordered = child.localName == 'ol';
        final items = child.querySelectorAll('li');
        for (var i = 0; i < items.length; i++) {
          final prefix = ordered ? '${i + 1}. ' : '• ';
          blocks.add(Padding(
            padding: const EdgeInsets.only(top: 5, left: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(prefix,
                    style: const TextStyle(
                        color: AppColors.starGold,
                        fontSize: 11,
                        fontWeight: FontWeight.w700)),
                Expanded(
                  child: Text(items[i].text.trim(),
                      style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                          height: 1.5)),
                ),
              ],
            ),
          ));
        }
      }
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.starGold.withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(heading,
              style: const TextStyle(
                  color: AppColors.starGold,
                  fontSize: 13,
                  fontWeight: FontWeight.w800)),
          ...blocks,
        ],
      ),
    );
  }
}
