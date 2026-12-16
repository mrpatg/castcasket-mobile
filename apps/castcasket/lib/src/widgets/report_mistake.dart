import 'package:app_core/app_core.dart';
import 'package:castcasket_api/castcasket_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers.dart';
import '../theme.dart';

/// App bar overflow menu with "Report a mistake".
class ReportMenu extends StatelessWidget {
  const ReportMenu({
    super.key,
    required this.kind,
    required this.id,
    required this.name,
  });

  final ReportKind kind;
  final int id;
  final String name;

  @override
  Widget build(BuildContext context) => PopupMenuButton<void>(
    tooltip: 'More',
    itemBuilder: (_) => [
      PopupMenuItem(
        onTap: () => showReportMistake(context, kind: kind, id: id, name: name),
        child: const ListTile(
          leading: Icon(Icons.flag_outlined),
          title: Text('Report a mistake'),
          contentPadding: EdgeInsets.zero,
        ),
      ),
    ],
  );
}

/// Sheet to report a wrong status, dates, photo or links. No account
/// needed; the site keeps no IP, email or account with the report.
Future<void> showReportMistake(
  BuildContext context, {
  required ReportKind kind,
  required int id,
  required String name,
}) async {
  final sent = await showModalBottomSheet<ReportResult>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _ReportSheet(kind: kind, id: id, name: name),
  );
  if (sent != null && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          sent.count > 1
              ? 'Thanks. Others reported this too, so it will be looked at.'
              : 'Thanks, we will take a look.',
        ),
      ),
    );
  }
}

class _ReportSheet extends ConsumerStatefulWidget {
  const _ReportSheet({
    required this.kind,
    required this.id,
    required this.name,
  });

  final ReportKind kind;
  final int id;
  final String name;

  @override
  ConsumerState<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends ConsumerState<_ReportSheet> {
  ReportProblem? _problem;
  final _note = TextEditingController();
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final problem = _problem;
    if (problem == null) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final r = await guardApi(
        () => ref
            .read(apiProvider)
            .reportMistake(
              kind: widget.kind,
              id: widget.id,
              problem: problem,
              note: _note.text,
            ),
      );
      if (mounted) Navigator.pop(context, r);
    } on ApiException catch (e) {
      setState(() {
        _sending = false;
        _error = e.statusCode == 429
            ? 'Too many reports from this network. Try again in a minute.'
            : e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = SiteColors.of(context);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Report a mistake',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                'About ${widget.name}. No account needed.',
                style: TextStyle(color: c.muted, fontSize: 14),
              ),
              const SizedBox(height: 12),
              RadioGroup<ReportProblem>(
                groupValue: _problem,
                onChanged: (v) => setState(() => _problem = v),
                child: Column(
                  children: [
                    for (final p in ReportProblem.values)
                      RadioListTile<ReportProblem>(
                        value: p,
                        title: Text(p.label),
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _note,
                maxLength: 500,
                maxLines: 3,
                minLines: 2,
                decoration: const InputDecoration(
                  labelText: 'What is wrong? (optional)',
                  hintText: 'e.g. Died last week, per the news.',
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed: _problem == null || _sending ? null : _send,
                  child: Text(_sending ? 'Sending…' : 'Send report'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
