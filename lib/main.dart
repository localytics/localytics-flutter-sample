import 'package:flutter/material.dart';
import 'package:localytics_flutter_sdk/localytics_flutter_sdk.dart';

void main() {
  runApp(const LocalyticsSampleApp());
}

/// A customer-facing sample app that exercises the public API of the
/// [`localytics_flutter_sdk`](https://pub.dev/packages/localytics_flutter_sdk)
/// plugin against a real host application on iOS and Android.
///
/// The native SDK is initialized in:
///   - `ios/Runner/AppDelegate.swift` — reads the app key from `Info.plist`
///     (`LocalyticsAppKey`), injected at build time from `.env` via
///     `ios/Flutter/LocalyticsEnv.xcconfig`.
///   - `android/.../MainApplication.kt` — auto-integrates with
///     `ll_app_key` provided by `android/app/build.gradle.kts` `resValue`
///     reading `.env` at configuration time.
///
/// Configure both keys in a local, gitignored `.env` file at the project
/// root (see `.env.example`).
ThemeData _appTheme(Brightness brightness) {
  return ThemeData(
    useMaterial3: true,
    colorSchemeSeed: Colors.indigo,
    brightness: brightness,
  );
}

class LocalyticsSampleApp extends StatefulWidget {
  const LocalyticsSampleApp({super.key});

  @override
  State<LocalyticsSampleApp> createState() => _LocalyticsSampleAppState();
}

class _LocalyticsSampleAppState extends State<LocalyticsSampleApp> {
  ThemeMode _themeMode = ThemeMode.light;

  void _toggleThemeMode() {
    setState(() {
      _themeMode =
          _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Localytics Flutter Sample',
      theme: _appTheme(Brightness.light),
      darkTheme: _appTheme(Brightness.dark),
      themeMode: _themeMode,
      home: _HomePage(
        isDarkMode: _themeMode == ThemeMode.dark,
        onToggleThemeMode: _toggleThemeMode,
      ),
    );
  }
}

class _HomePage extends StatefulWidget {
  const _HomePage({
    required this.isDarkMode,
    required this.onToggleThemeMode,
  });

  final bool isDarkMode;
  final VoidCallback onToggleThemeMode;

  @override
  State<_HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<_HomePage> {
  String _lastResult = 'No call yet';
  String _libraryVersion = '…';
  String _appKey = '…';
  String _installId = '…';
  List<InboxCampaign> _inbox = const <InboxCampaign>[];
  bool _refreshingInbox = false;
  bool _darkModeEnabled = false;
  bool _locationMonitoringEnabled = false;
  bool _persistLocationMonitoring = false;

  @override
  void initState() {
    super.initState();
    _loadDiagnostics();
  }

  Future<void> _loadDiagnostics() async {
    final results = await Future.wait<String?>(<Future<String?>>[
      _safe(Localytics.getLibraryVersion),
      _safe(Localytics.getAppKey),
      _safe(Localytics.getInstallId),
    ]);
    if (!mounted) return;
    setState(() {
      _libraryVersion = results[0] ?? 'unknown';
      _appKey = results[1] ?? 'unknown';
      _installId = results[2] ?? 'unknown';
    });
  }

  Future<String?> _safe(Future<String?> Function() call) async {
    try {
      return await call();
    } on Object catch (e) {
      return 'error: $e';
    }
  }

  bool get _appKeyLooksUnconfigured {
    final k = _appKey;
    return k.isEmpty ||
        k == '…' ||
        k == 'unknown' ||
        k == 'YOUR_IOS_APP_KEY' ||
        k == 'YOUR_ANDROID_APP_KEY' ||
        k.startsWith('error:');
  }

  Future<void> _run(String label, Future<void> Function() action) async {
    try {
      await action();
      if (!mounted) return;
      setState(() => _lastResult = '$label OK');
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _lastResult = '$label FAILED: $error');
    }
  }

  Future<void> _refreshInbox() async {
    if (_refreshingInbox) return; // guard against double-taps
    setState(() => _refreshingInbox = true);
    try {
      // refreshInboxCampaigns() pulls fresh campaigns from the server and
      // returns them. getInboxCampaigns() only reads the local cache, which
      // is empty until the SDK has successfully fetched at least once.
      final List<InboxCampaign> campaigns =
          await Localytics.refreshInboxCampaigns();
      if (!mounted) return;
      setState(() {
        _inbox = campaigns;
        _lastResult = 'Inbox refreshed (${campaigns.length})';
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _lastResult = 'Inbox FAILED: $error');
    } finally {
      if (mounted) setState(() => _refreshingInbox = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Localytics Flutter Sample'),
        actions: <Widget>[
          IconButton(
            tooltip: widget.isDarkMode
                ? 'Switch to light mode'
                : 'Switch to dark mode',
            onPressed: widget.onToggleThemeMode,
            icon: Icon(
              widget.isDarkMode ? Icons.light_mode : Icons.dark_mode,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          if (_appKeyLooksUnconfigured) ...<Widget>[
            _MissingKeyBanner(onRefresh: _loadDiagnostics),
            const SizedBox(height: 12),
          ],
          _DiagnosticsCard(
            libraryVersion: _libraryVersion,
            appKey: _appKey,
            installId: _installId,
            onRefresh: _loadDiagnostics,
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: <Widget>[
                const Icon(Icons.history, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text('Last call: $_lastResult')),
              ],
            ),
          ),
          const Divider(height: 32),
          _Section(
            title: 'Privacy',
            children: <Widget>[
              FilledButton(
                onPressed: () => _run(
                  'setLoggingEnabled(true)',
                  () => Localytics.setLoggingEnabled(true),
                ),
                child: const Text('Enable verbose logging'),
              ),
              FilledButton.tonal(
                onPressed: () => _run(
                  'setOptedOut(false)',
                  () => Localytics.setOptedOut(false),
                ),
                child: const Text('Opt user IN'),
              ),
              FilledButton.tonal(
                onPressed: () => _run(
                  'setOptedOut(true)',
                  () => Localytics.setOptedOut(true),
                ),
                child: const Text('Opt user OUT'),
              ),
            ],
          ),
          _Section(
            title: 'Customer',
            children: <Widget>[
              FilledButton(
                onPressed: () => _run('setCustomer*', () async {
                  await Localytics.setCustomerId('demo-user-123');
                  await Localytics.setCustomerEmail('demo@example.com');
                  await Localytics.setCustomerFullName('Demo User');
                }),
                child: const Text('Identify demo user'),
              ),
            ],
          ),
          _Section(
            title: 'Events',
            children: <Widget>[
              FilledButton(
                onPressed: () => _run(
                  'tagEvent',
                  () => Localytics.tagEvent('Sample Event'),
                ),
                child: const Text("tagEvent('Sample Event')"),
              ),
              FilledButton(
                onPressed: () => _run(
                  'tagScreen',
                  () => Localytics.tagScreen('Home'),
                ),
                child: const Text("tagScreen('Home')"),
              ),
              FilledButton(
                onPressed: () => _run(
                  'tagPurchased',
                  () => Localytics.tagPurchased(
                    itemName: 'Shirt',
                    itemId: 'sku-123',
                    itemType: 'Apparel',
                    itemPriceCents: 1500,
                    attributes: <String, String>{'color': 'blue'},
                  ),
                ),
                child: const Text('tagPurchased Shirt \$15'),
              ),
            ],
          ),
          _Section(
            title: 'Profile',
            children: <Widget>[
              FilledButton(
                onPressed: () => _run(
                  'setProfileAttribute(Age=45)',
                  () => Localytics.setProfileAttribute(
                    'Age',
                    45,
                    scope: ProfileScope.organization,
                  ),
                ),
                child: const Text('setProfileAttribute Age=45'),
              ),
              FilledButton(
                onPressed: () => _run(
                  'incrementProfileAttribute(Age, +1)',
                  () => Localytics.incrementProfileAttribute(
                    'Age',
                    scope: ProfileScope.organization,
                  ),
                ),
                child: const Text('Increment Age by 1'),
              ),
            ],
          ),
          _Section(
            title: 'Appearance',
            children: <Widget>[
              SwitchListTile(
                title: const Text('Force dark mode for in-apps & inbox'),
                subtitle: Text(
                  _darkModeEnabled
                      ? 'Currently forced ON'
                      : 'Currently following system / light',
                ),
                value: _darkModeEnabled,
                onChanged: (bool value) async {
                  await _run(
                    'enableDarkMode($value)',
                    () => Localytics.enableDarkMode(value),
                  );
                  if (!mounted) return;
                  setState(() => _darkModeEnabled = value);
                },
              ),
            ],
          ),
          _Section(
            title: 'Location',
            children: <Widget>[
              SwitchListTile(
                title: const Text('Location monitoring enabled'),
                subtitle: const Text(
                  'Request location permission in your app first, '
                  'then toggle. Does not show the system dialog.',
                ),
                value: _locationMonitoringEnabled,
                onChanged: (bool value) async {
                  await _run(
                    'setLocationMonitoringEnabled($value)',
                    () => Localytics.setLocationMonitoringEnabled(value),
                  );
                  if (!mounted) return;
                  setState(() => _locationMonitoringEnabled = value);
                },
              ),
              SwitchListTile(
                title: const Text('Persist location monitoring'),
                subtitle: const Text(
                  'Re-enable monitoring when permission becomes available.',
                ),
                value: _persistLocationMonitoring,
                onChanged: (bool value) async {
                  await _run(
                    'persistLocationMonitoring($value)',
                    () => Localytics.persistLocationMonitoring(value),
                  );
                  if (!mounted) return;
                  setState(() => _persistLocationMonitoring = value);
                },
              ),
            ],
          ),
          _Section(
            title: 'Inbox',
            children: <Widget>[
              FilledButton(
                onPressed: _refreshingInbox ? null : _refreshInbox,
                child: Text(
                  _refreshingInbox ? 'Refreshing…' : 'Refresh inbox',
                ),
              ),
              if (_refreshingInbox)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: LinearProgressIndicator(minHeight: 4),
                ),
              for (final InboxCampaign campaign in _inbox)
                ListTile(
                  title: Text(campaign.title ?? campaign.name),
                  subtitle: Text(campaign.summary ?? ''),
                  trailing: Text(campaign.read ? 'read' : 'unread'),
                ),
            ],
          ),
          _Section(
            title: 'Lifecycle',
            children: <Widget>[
              FilledButton(
                onPressed: () => _run('upload', Localytics.upload),
                child: const Text('Force upload'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MissingKeyBanner extends StatelessWidget {
  const _MissingKeyBanner({required this.onRefresh});

  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.warning_amber_rounded,
              color: theme.colorScheme.onErrorContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Localytics app key is not configured',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.onErrorContainer,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Events will not reach the dashboard until you set '
                  '`LOCALYTICS_IOS_APP_KEY` and `LOCALYTICS_ANDROID_APP_KEY` '
                  'in `.env` at the project root, run `dart run tool/sync_env.dart`, '
                  'then rebuild.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onErrorContainer,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Re-check',
            onPressed: onRefresh,
            icon: Icon(Icons.refresh, color: theme.colorScheme.onErrorContainer),
          ),
        ],
      ),
    );
  }
}

class _DiagnosticsCard extends StatelessWidget {
  const _DiagnosticsCard({
    required this.libraryVersion,
    required this.appKey,
    required this.installId,
    required this.onRefresh,
  });

  final String libraryVersion;
  final String appKey;
  final String installId;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(Icons.info_outline, size: 18),
                const SizedBox(width: 8),
                Text('Diagnostics', style: theme.textTheme.titleSmall),
                const Spacer(),
                IconButton(
                  tooltip: 'Reload',
                  icon: const Icon(Icons.refresh, size: 18),
                  onPressed: onRefresh,
                ),
              ],
            ),
            const SizedBox(height: 4),
            _DiagRow(label: 'Native SDK', value: libraryVersion),
            _DiagRow(label: 'App key', value: appKey),
            _DiagRow(label: 'Install ID', value: installId),
          ],
        ),
      ),
    );
  }
}

class _DiagRow extends StatelessWidget {
  const _DiagRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 88,
            child: Text(
              '$label:',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const SizedBox(height: 16),
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        ...children.map(
          (Widget c) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: c,
          ),
        ),
      ],
    );
  }
}
