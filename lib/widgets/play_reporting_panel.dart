import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/providers.dart';

/// Opt-in play reporting to Subsonic/Navidrome servers.
class PlayReportingPanel extends ConsumerStatefulWidget {
  const PlayReportingPanel({super.key});
  @override
  ConsumerState<PlayReportingPanel> createState() => _PlayReportingPanelState();
}

class _PlayReportingPanelState extends ConsumerState<PlayReportingPanel> {
  bool _busy = false;
  String? _error;

  Future<void> _run(Future<void> Function() operation) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await operation();
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not change play reporting.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(() => _run(() => ref.read(playReportingProvider).init()));
  }

  @override
  Widget build(BuildContext context) {
    final reports = ref.watch(playReportingProvider);
    final servers = ref
        .watch(remoteLibraryProvider)
        .connections
        .where((c) => c.kind == 'subsonic')
        .toList();
    if (servers.isEmpty) return const SizedBox.shrink();
    return ExpansionTile(
      title: const Text('Report plays to Navidrome / Subsonic'),
      children: [
        const Padding(
          padding: EdgeInsets.all(12),
          child: Text(
            'Optional: tell the server when you finish a track (half of it '
            'or four minutes heard), for its play counts and any service it '
            'forwards to. Plays made offline are reported later, once.',
          ),
        ),
        for (final connection in servers)
          SwitchListTile(
            title: Text(connection.name),
            value: reports.enabled.contains(connection.id),
            onChanged: _busy
                ? null
                : (v) => _run(() => reports.setEnabled(connection.id, v)),
          ),
        if (reports.pending > 0)
          ListTile(
            title: Text('${reports.pending} play(s) waiting to be reported'),
            trailing: TextButton(
              onPressed: _busy ? null : () => _run(reports.flush),
              child: const Text('Send now'),
            ),
          ),
        for (final issue in reports.issues.values.toSet())
          ListTile(title: Text(issue)),
        if (_error != null) Text(_error!),
      ],
    );
  }
}
