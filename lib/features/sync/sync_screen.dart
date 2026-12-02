import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_services.dart';
import '../../app/app_state.dart';
import '../../data/services/screen_awake.dart';
import '../../data/sync/secure_link.dart';
import '../../data/sync/sync_link.dart';
import '../../data/sync/sync_network.dart';
import '../../data/sync/sync_session.dart';
import '../../domain/sync/sync_data.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/formatting.dart';
import '../../shared/theme/app_theme.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shared/widgets/panel_card.dart';
import '../../state/auto_backup_controller.dart';

enum _Step {
  start,
  waiting,
  searching,
  connecting,
  compare,
  confirming,
  syncing,
  done,
  failed,
}

/// Abgleich mit einem anderen Handy im selben WLAN: eines wartet, das andere
/// verbindet sich, beide vergleichen eine Zahl.
class SyncScreen extends StatefulWidget {
  const SyncScreen({super.key});

  @override
  State<SyncScreen> createState() => _SyncScreenState();
}

class _SyncScreenState extends State<SyncScreen> {
  late final AppServices _services = context.read<AppServices>();
  late final ScreenAwake _awake = _services.screenAwake;
  final TextEditingController _name = TextEditingController();
  final TextEditingController _address = TextEditingController();

  _Step _step = _Step.start;

  /// Zählt die Anläufe: Ergebnisse abgebrochener Anläufe verfallen.
  int _attempt = 0;
  SyncServer? _server;
  StreamSubscription<SyncLink>? _connections;
  StreamSubscription<List<SyncAddress>>? _discovery;
  List<SyncAddress> _found = const <SyncAddress>[];
  SyncSession? _session;
  SyncResult? _result;
  SyncError _error = SyncError.failed;
  String? _addressError;

  @override
  void initState() {
    super.initState();
    unawaited(_loadName());
  }

  Future<void> _loadName() async {
    final identity = await _services.syncStore.identity();
    if (mounted) _name.text = identity.name;
  }

  @override
  void dispose() {
    _attempt++;
    unawaited(_release());
    unawaited(_awake.disable());
    _name.dispose();
    _address.dispose();
    super.dispose();
  }

  /// Schließt Verbindungen und Suche des laufenden Anlaufs.
  Future<void> _release({bool cancel = true}) async {
    final server = _server;
    final session = _session;
    unawaited(_discovery?.cancel());
    unawaited(_connections?.cancel());
    _discovery = null;
    _connections = null;
    _server = null;
    _session = null;
    if (session != null) {
      await (cancel ? session.cancel() : session.close());
    }
    await server?.close();
  }

  void _show(_Step step) {
    if (!mounted) return;
    final busy = switch (step) {
      _Step.start || _Step.done || _Step.failed => false,
      _ => true,
    };
    unawaited(busy ? _awake.enable() : _awake.disable());
    setState(() => _step = step);
  }

  Future<void> _fail(int attempt, Object error) async {
    if (attempt != _attempt) return;
    _attempt++;
    await _release(cancel: false);
    _error = error is SyncException ? error.error : SyncError.failed;
    _show(_Step.failed);
  }

  Future<void> _back() async {
    _attempt++;
    await _release();
    _show(_Step.start);
  }

  Future<void> _saveName() async {
    final name = _name.text.trim();
    if (name.isNotEmpty) await _services.syncStore.rename(name);
  }

  // --- Wartendes Handy ------------------------------------------------

  Future<void> _wait() async {
    final attempt = ++_attempt;
    await _saveName();
    _show(_Step.waiting);
    try {
      final identity = await _services.syncStore.identity();
      final server = await _services.syncNetwork.serve(identity.name);
      if (attempt != _attempt) {
        await server.close();
        return;
      }
      _server = server;
      _connections = server.connections.listen(
        (link) => unawaited(_accept(attempt, link)),
      );
      setState(() {});
    } on Object catch (e) {
      await _fail(attempt, e);
    }
  }

  Future<void> _accept(int attempt, SyncLink link) async {
    if (attempt != _attempt || _step != _Step.waiting) {
      await link.close();
      return;
    }
    _show(_Step.connecting);
    try {
      _begin(attempt, await SecureSyncLink.accept(link), host: true);
    } on Object catch (e) {
      await link.close();
      await _fail(attempt, e);
    }
  }

  // --- Verbindendes Handy ------------------------------------------------

  Future<void> _search() async {
    final attempt = ++_attempt;
    await _saveName();
    setState(() {
      _found = const <SyncAddress>[];
      _addressError = null;
    });
    _show(_Step.searching);
    _discovery = _services.syncNetwork.discover().listen((found) {
      if (mounted && attempt == _attempt) setState(() => _found = found);
    });
  }

  void _connectTyped() {
    final address = SyncAddress.tryParse(_address.text);
    if (address == null) {
      setState(() => _addressError = context.l10n.syncAddressError);
      return;
    }
    unawaited(_connect(address));
  }

  Future<void> _connect(SyncAddress address) async {
    final attempt = _attempt;
    unawaited(_discovery?.cancel());
    _discovery = null;
    _show(_Step.connecting);
    try {
      final link = await _services.syncNetwork.connect(address);
      if (attempt != _attempt) {
        await link.close();
        return;
      }
      _begin(attempt, await SecureSyncLink.connect(link), host: false);
    } on Object catch (e) {
      await _fail(attempt, e);
    }
  }

  // --- Gemeinsam -----------------------------------------------------------

  void _begin(int attempt, SecureSyncLink link, {required bool host}) {
    if (attempt != _attempt) {
      unawaited(link.close());
      return;
    }
    _session = SyncSession(
      link: link,
      isHost: host,
      store: _services.repositories.data,
      images: _services.images,
      backup: _services.backup,
      syncStore: _services.syncStore,
    );
    _show(_Step.compare);
  }

  Future<void> _confirm() async {
    final attempt = _attempt;
    final session = _session;
    if (session == null) return;
    final appState = context.read<AppState>();
    final autoBackup = context.read<AutoBackupController>();
    _show(_Step.confirming);
    try {
      await session.confirm();
      if (attempt != _attempt) return;
      _show(_Step.syncing);
      // Läuft die automatische Sicherung, hält sie vorher den jetzigen Stand
      // fest.
      if (autoBackup.state.enabled) {
        await autoBackup.runNow(onlyIfChanged: true);
      }
      final SyncResult result;
      try {
        result = await session.run();
      } finally {
        // Auch nach einem Abbruch zeigt die App den gespeicherten Stand.
        await appState.reloadAll();
      }
      if (attempt != _attempt) return;
      _attempt++;
      await _release(cancel: false);
      _result = result;
      _show(_Step.done);
    } on Object catch (e) {
      await _fail(attempt, e);
    }
  }

  // --- Oberfläche --------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final syncing = _step == _Step.syncing;
    return PopScope(
      // Während des Speicherns bleibt die Seite offen.
      canPop: !syncing,
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.syncTitle)),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: switch (_step) {
              _Step.start => _start(context),
              _Step.waiting => _waiting(context),
              _Step.searching => _searching(context),
              _Step.connecting => _progress(l10n.syncConnecting, true),
              _Step.compare => _compare(context),
              _Step.confirming => _progress(l10n.syncWaitingConfirm, true),
              _Step.syncing => _progress(l10n.syncRunning, false),
              _Step.done => _done(context),
              _Step.failed => _failed(context),
            },
          ),
        ),
      ),
    );
  }

  TextStyle? _muted(BuildContext context) {
    final theme = Theme.of(context);
    return theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      height: 1.35,
    );
  }

  List<Widget> _start(BuildContext context) {
    final l10n = context.l10n;
    return <Widget>[
      NoticeBox(message: l10n.syncIntro, icon: Icons.wifi),
      const SizedBox(height: 16),
      TextField(
        key: const ValueKey<String>('sync-name'),
        controller: _name,
        maxLength: 40,
        decoration: InputDecoration(
          labelText: l10n.syncDeviceName,
          counterText: '',
        ),
        onSubmitted: (_) => unawaited(_saveName()),
      ),
      const SizedBox(height: 16),
      FilledButton.icon(
        key: const ValueKey<String>('sync-wait'),
        onPressed: () => unawaited(_wait()),
        icon: const Icon(Icons.wifi_tethering),
        label: Text(l10n.syncWait),
      ),
      const SizedBox(height: 4),
      Text(l10n.syncWaitHint, style: _muted(context)),
      const SizedBox(height: 16),
      FilledButton.tonalIcon(
        key: const ValueKey<String>('sync-join'),
        onPressed: () => unawaited(_search()),
        icon: const Icon(Icons.search),
        label: Text(l10n.syncJoin),
      ),
      const SizedBox(height: 4),
      Text(l10n.syncJoinHint, style: _muted(context)),
      const SizedBox(height: 20),
      Text(l10n.syncRules, style: _muted(context)),
    ];
  }

  List<Widget> _cancel(BuildContext context) => <Widget>[
    const SizedBox(height: 20),
    OutlinedButton(
      key: const ValueKey<String>('sync-cancel'),
      onPressed: () => unawaited(_back()),
      child: Text(context.l10n.actionCancel),
    ),
  ];

  List<Widget> _waiting(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final server = _server;
    return <Widget>[
      const LinearProgressIndicator(),
      const SizedBox(height: 16),
      Text(l10n.syncWaiting, style: theme.textTheme.titleMedium),
      const SizedBox(height: 8),
      Text(l10n.syncWaitingHint, style: _muted(context)),
      if (server != null) ...<Widget>[
        const SizedBox(height: 16),
        if (server.addresses.isEmpty)
          Text(l10n.syncNoAddress, style: _muted(context))
        else
          for (final host in server.addresses)
            SelectableText(
              SyncAddress(host: host, port: server.port).label,
              key: const ValueKey<String>('sync-address'),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontFamily: AppTheme.monoFamily,
              ),
            ),
      ],
      ..._cancel(context),
    ];
  }

  List<Widget> _searching(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return <Widget>[
      const LinearProgressIndicator(),
      const SizedBox(height: 16),
      Text(l10n.syncSearching, style: theme.textTheme.titleMedium),
      const SizedBox(height: 8),
      for (final address in _found)
        PanelCard(
          key: ValueKey<String>('sync-found-${address.label}'),
          margin: const EdgeInsets.only(bottom: 8),
          onTap: () => unawaited(_connect(address)),
          child: Row(
            children: <Widget>[
              const Icon(Icons.smartphone),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      address.name ?? l10n.syncUnnamed,
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(address.label, style: context.metaStyle),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      const SizedBox(height: 12),
      TextField(
        key: const ValueKey<String>('sync-manual'),
        controller: _address,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: l10n.syncManualLabel,
          hintText: '192.168.1.23',
          errorText: _addressError,
          errorMaxLines: 3,
        ),
        onChanged: (_) {
          if (_addressError != null) setState(() => _addressError = null);
        },
        onSubmitted: (_) => _connectTyped(),
      ),
      const SizedBox(height: 8),
      FilledButton(
        key: const ValueKey<String>('sync-manual-connect'),
        onPressed: _connectTyped,
        child: Text(l10n.syncConnect),
      ),
      ..._cancel(context),
    ];
  }

  List<Widget> _progress(String message, bool cancellable) => <Widget>[
    const LinearProgressIndicator(),
    const SizedBox(height: 16),
    Semantics(
      liveRegion: true,
      child: Text(message, style: Theme.of(context).textTheme.titleMedium),
    ),
    if (cancellable) ..._cancel(context),
  ];

  List<Widget> _compare(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final code = _session?.code ?? '';
    final grouped = code.length == 6
        ? '${code.substring(0, 3)} ${code.substring(3)}'
        : code;
    return <Widget>[
      Text(l10n.syncCompare, style: theme.textTheme.titleMedium),
      const SizedBox(height: 20),
      Center(
        child: Text(
          grouped,
          key: const ValueKey<String>('sync-code'),
          style: theme.textTheme.displayMedium?.copyWith(
            fontFamily: AppTheme.monoFamily,
          ),
        ),
      ),
      const SizedBox(height: 20),
      Text(l10n.syncCompareHint, style: _muted(context)),
      const SizedBox(height: 20),
      FilledButton.icon(
        key: const ValueKey<String>('sync-confirm'),
        onPressed: () => unawaited(_confirm()),
        icon: const Icon(Icons.check),
        label: Text(l10n.syncCompareYes),
      ),
      const SizedBox(height: 8),
      OutlinedButton(
        key: const ValueKey<String>('sync-reject'),
        onPressed: () => unawaited(_back()),
        child: Text(l10n.syncCompareNo),
      ),
    ];
  }

  List<Widget> _done(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final result = _result!;
    final changes = result.changes;
    return <Widget>[
      PanelCard(
        key: const ValueKey<String>('sync-done'),
        tone: PanelTone.ok,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.syncDone(result.partner.name),
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            if (changes.isEmpty)
              Text(l10n.syncNoChanges)
            else ...<Widget>[
              Text(l10n.syncChangesHere, style: _muted(context)),
              for (final kind in SyncKind.values)
                if (changes.count(kind) > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(_changeLine(l10n, changes, kind)),
                  ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 20),
      FilledButton(
        key: const ValueKey<String>('sync-finish'),
        onPressed: () => Navigator.pop(context),
        child: Text(l10n.actionDone),
      ),
    ];
  }

  static String _changeLine(
    AppLocalizations l10n,
    SyncChanges changes,
    SyncKind kind,
  ) {
    final name = switch (kind) {
      SyncKind.categories => l10n.syncKindCategories,
      SyncKind.persons => l10n.syncKindPersons,
      SyncKind.recipes => l10n.syncKindRecipes,
      SyncKind.meals => l10n.syncKindMeals,
      SyncKind.manualItems => l10n.syncKindShopping,
      SyncKind.checks => l10n.syncKindChecks,
      SyncKind.pantry => l10n.syncKindPantry,
    };
    final added = changes.added[kind] ?? 0;
    final changed = changes.changed[kind] ?? 0;
    final removed = changes.removed[kind] ?? 0;
    return '$name: ${<String>[if (added > 0) l10n.syncAdded(added), if (changed > 0) l10n.syncChanged(changed), if (removed > 0) l10n.syncRemoved(removed)].join(', ')}';
  }

  List<Widget> _failed(BuildContext context) {
    final l10n = context.l10n;
    final message = switch (_error) {
      SyncError.unreachable => l10n.syncErrorUnreachable,
      SyncError.connectionLost => l10n.syncErrorLost,
      SyncError.cancelled => l10n.syncErrorCancelled,
      SyncError.timeout => l10n.syncErrorTimeout,
      SyncError.protocol => l10n.syncErrorProtocol,
      SyncError.invalidData => l10n.syncErrorData,
      SyncError.failed => l10n.syncErrorFailed,
    };
    return <Widget>[
      PanelCard(
        key: const ValueKey<String>('sync-failed'),
        tone: PanelTone.danger,
        child: Text(message),
      ),
      const SizedBox(height: 20),
      FilledButton.icon(
        key: const ValueKey<String>('sync-retry'),
        onPressed: () => _show(_Step.start),
        icon: const Icon(Icons.refresh),
        label: Text(l10n.actionRetry),
      ),
    ];
  }
}
