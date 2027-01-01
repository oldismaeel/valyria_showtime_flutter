import 'dart:async';
import 'dart:convert';

import 'package:aptabase_flutter/aptabase_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'DownloadPopup.dart';
import 'Functions.dart';

const _serversAsset = 'assets/servers.json';
const _favoritesKey = 'VST_favorite_servers';

const _badgeGradients = <List<Color>>[
  [Color(0xFFF093FB), Color(0xFFF5576C)],
  [Color(0xFF667EEA), Color(0xFF764BA2)],
  [Color(0xFF43E97B), Color(0xFF38F9D7)],
  [Color(0xFFF7971E), Color(0xFFFFD200)],
  [Color(0xFF4FACFE), Color(0xFF00F2FE)],
  [Color(0xFFFA709A), Color(0xFFFEE140)],
  [Color(0xFF30CFD0), Color(0xFF330867)],
  [Color(0xFFFF512F), Color(0xFFDD2476)],
];

// ─── Server model ────────────────────────────────────────────────────────────
class _Server {
  /// Position in servers.json (starting at 1), so it matches the website.
  final int number;
  final String id;
  final String description;
  final String movieUrl;
  final String tvUrl;

  /// The embed only plays inside an <iframe> ("iframeWrapper" in servers.json).
  final bool iframeWrapper;

  _Server.fromJson(Map<String, dynamic> json, this.number)
      : id = json['id'] as String,
        description = json['description'] as String? ?? '',
        movieUrl = json['movie'] as String? ?? '',
        tvUrl = json['tv'] as String? ?? '',
        iframeWrapper = json['iframeWrapper'] == true;

  String get label => 'Server $number';

  String template(String sts) => sts == 'tv' ? tvUrl : movieUrl;

  /// Registrable domains of this server's URLs, e.g. "videasy.net".
  Iterable<String> get domains =>
      [movieUrl, tvUrl].where((url) => url.isNotEmpty).map((url) {
        // the host is the third part of "https://host/path"
        final parts = url.split('/')[2].split('.');
        return parts.sublist(parts.length - 2).join('.');
      });
}

Future<List<_Server>> _loadServers() async {
  final list =
      jsonDecode(await rootBundle.loadString(_serversAsset)) as List<dynamic>;
  return [
    for (var i = 0; i < list.length; i++)
      _Server.fromJson(list[i] as Map<String, dynamic>, i + 1),
  ];
}

// ─── Server picker bottom sheet ──────────────────────────────────────────────
class _ServerPickerSheet extends StatefulWidget {
  final List<_Server> servers;
  final SharedPreferences preferences;
  final _Server? activeServer;
  final ValueChanged<_Server> onSelected;
  final VoidCallback onDownload;

  const _ServerPickerSheet({
    required this.servers,
    required this.preferences,
    required this.activeServer,
    required this.onSelected,
    required this.onDownload,
  });

  @override
  State<_ServerPickerSheet> createState() => _ServerPickerSheetState();
}

class _ServerPickerSheetState extends State<_ServerPickerSheet> {
  late final Set<String> _favorites =
      (widget.preferences.getStringList(_favoritesKey) ?? []).toSet();

  void _toggleFavorite(String id) {
    setState(() {
      if (!_favorites.remove(id)) _favorites.add(id);
    });
    widget.preferences.setStringList(_favoritesKey, _favorites.toList());
  }

  Widget _tile(_Server server) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: _ServerTile(
        server: server,
        isActive: server.id == widget.activeServer?.id,
        isFavorite: _favorites.contains(server.id),
        onToggleFavorite: () => _toggleFavorite(server.id),
        onTap: () {
          Navigator.pop(context);
          widget.onSelected(server);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final favorites =
        widget.servers.where((s) => _favorites.contains(s.id)).toList();
    final others =
        widget.servers.where((s) => !_favorites.contains(s.id)).toList();
    final active = widget.activeServer;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFF16213E),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const Text(
              '🎬  Choose a Server',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              active == null
                  ? 'Select a streaming server to watch'
                  : 'Now playing: ${active.label}',
              style: const TextStyle(color: Colors.white38, fontSize: 13),
            ),
            const SizedBox(height: 20),
            // Download stays put while the server list scrolls
            _DownloadTile(
              onTap: () {
                Navigator.pop(context);
                widget.onDownload();
              },
            ),
            const Divider(height: 29, color: Colors.white10),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  ...favorites.map(_tile),
                  if (favorites.isNotEmpty && others.isNotEmpty)
                    const Divider(height: 14, color: Colors.white24),
                  if (favorites.isNotEmpty && others.isNotEmpty)
                    const SizedBox(height: 10),
                  ...others.map(_tile),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Rounded card shared by the server tiles and the download tile.
class _Card extends StatelessWidget {
  final Widget badge;
  final List<Color> badgeColors;
  final String title;
  final String subtitle;
  final Widget trailing;
  final bool highlighted;
  final VoidCallback onTap;

  const _Card({
    required this.badge,
    required this.badgeColors,
    required this.title,
    required this.trailing,
    required this.onTap,
    this.subtitle = '',
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: highlighted ? const Color(0x26FFFFFF) : const Color(0x0DFFFFFF),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: highlighted ? Colors.white54 : Colors.white12),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        splashColor: Colors.white12,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: badgeColors,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: badge,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (subtitle.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          subtitle,
                          style: const TextStyle(
                            color: Colors.white38,
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              trailing,
            ],
          ),
        ),
      ),
    );
  }
}

class _ServerTile extends StatelessWidget {
  final _Server server;
  final bool isActive;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;

  const _ServerTile({
    required this.server,
    required this.isActive,
    required this.isFavorite,
    required this.onTap,
    required this.onToggleFavorite,
  });

  @override
  Widget build(BuildContext context) {
    return _Card(
      highlighted: isActive,
      badgeColors:
          _badgeGradients[(server.number - 1) % _badgeGradients.length],
      badge: Text(
        '${server.number}',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
      title: server.label,
      subtitle: server.description,
      onTap: onTap,
      trailing: IconButton(
        tooltip: isFavorite ? 'Remove from favorites' : 'Add to favorites',
        icon: Icon(
          isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          color: isFavorite ? const Color(0xFFFF4D6D) : Colors.white38,
        ),
        onPressed: onToggleFavorite,
      ),
    );
  }
}

class _DownloadTile extends StatelessWidget {
  final VoidCallback onTap;

  const _DownloadTile({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return _Card(
      badgeColors: const [Color(0xFF11998E), Color(0xFF38EF7D)],
      badge: const Icon(Icons.download_rounded, color: Colors.white, size: 22),
      title: 'Download',
      onTap: onTap,
      trailing: const Padding(
        padding: EdgeInsets.all(12),
        child: Icon(
          Icons.chevron_right_rounded,
          color: Colors.white24,
          size: 22,
        ),
      ),
    );
  }
}

// ─── Player page ─────────────────────────────────────────────────────────────
class Player extends StatefulWidget {
  final String sts;
  final String id;
  final String season;
  final String episode;
  final String ImdbID;

  const Player({
    super.key,
    required this.sts,
    required this.id,
    required this.season,
    required this.episode,
    required this.ImdbID,
  });

  @override
  State<Player> createState() => _PlayerState();
}

class _PlayerState extends State<Player> with SingleTickerProviderStateMixin {
  static const _hideDelay = Duration(seconds: 3);

  /// Placeholder https origin for the iframe wrapper page. Some embeds refuse
  /// to load inside a page with an opaque origin. It is never fetched.
  static const _wrapperBaseUrl = 'https://localhost/';

  List<_Server> _servers = [];
  _Server? _activeServer;
  WebViewController? _controller;
  bool _openingPicker = false;

  // AppBar visibility
  bool _appBarVisible = true;
  Timer? _hideTimer;
  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
      value: 1.0,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _showServerPicker());
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _fadeController.dispose();
    super.dispose();
  }

  // ── AppBar auto-hide ──────────────────────────────────────────────────────

  void _showAppBar() {
    _hideTimer?.cancel();
    if (!_appBarVisible) setState(() => _appBarVisible = true);
    _fadeController.forward();
  }

  void _scheduleHide() {
    if (!mounted) return;
    _hideTimer?.cancel();
    _hideTimer = Timer(_hideDelay, _hideAppBar);
  }

  void _hideAppBar() {
    if (!mounted) return;
    _hideTimer?.cancel();
    _fadeController.reverse().then((_) {
      if (mounted) setState(() => _appBarVisible = false);
    });
  }

  void _onTap() {
    if (_appBarVisible) {
      _hideAppBar();
    } else {
      _showAppBar();
      _scheduleHide();
    }
  }

  // ── Player ────────────────────────────────────────────────────────────────

  Future<void> _trackVisit(String url) async {
    try {
      final deviceData = await getDeviceInfo();
      await Aptabase.instance.trackEvent('player_visit', {
        'id': widget.id,
        'imdbID': widget.ImdbID,
        'episode': widget.episode,
        'sts': widget.sts,
        'season': widget.season,
        'server': url,
        'data': deviceData,
      });
    } catch (error) {
      debugPrint('Tracking failed: $error');
    }
  }

  String _buildUrl(_Server server) {
    var url = server.template(widget.sts);
    final values = {
      'id': widget.id,
      'imdb_id': widget.ImdbID,
      'season': widget.season,
      'episode': widget.episode,
    };
    values.forEach((key, value) {
      url = url.replaceAll('{$key}', Uri.encodeComponent(value));
    });
    return url;
  }

  /// Only the servers' own sites may be opened; ads and pop-ups are blocked.
  NavigationDecision _onNavigation(NavigationRequest request) {
    final host = Uri.tryParse(request.url)?.host ?? '';
    final allowed = host == 'localhost' ||
        _servers
            .expand((server) => server.domains)
            .any((domain) => host == domain || host.endsWith('.$domain'));
    if (allowed) return NavigationDecision.navigate;
    HapticFeedback.heavyImpact();
    return NavigationDecision.prevent;
  }

  WebViewController _createController() => WebViewController()
    ..setJavaScriptMode(JavaScriptMode.unrestricted)
    ..setBackgroundColor(Colors.black)
    ..setNavigationDelegate(
      NavigationDelegate(onNavigationRequest: _onNavigation),
    );

  String _wrapperHtml(String url) => '''
<!DOCTYPE html>
<html>
  <head>
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <style>
      html, body { margin: 0; padding: 0; background: #000; height: 100%; }
      iframe { border: 0; width: 100%; height: 100%; display: block; }
    </style>
  </head>
  <body>
    <iframe
      src="${url.replaceAll('"', '&quot;')}"
      allow="autoplay; fullscreen; encrypted-media; picture-in-picture"
      allowfullscreen
    ></iframe>
  </body>
</html>
''';

  void _load(_Server server) {
    final url = _buildUrl(server);
    if (server.iframeWrapper) {
      _controller!.loadHtmlString(_wrapperHtml(url), baseUrl: _wrapperBaseUrl);
    } else {
      _controller!.loadRequest(Uri.parse(url));
    }
  }

  void _selectServer(_Server server) {
    setState(() {
      _activeServer = server;
      _controller ??= _createController();
    });
    _load(server);
    _trackVisit(_buildUrl(server));

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(server.label, textAlign: TextAlign.center),
          behavior: SnackBarBehavior.floating,
          width: 160,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  Future<void> _showServerPicker() async {
    if (_openingPicker || !mounted) return;
    _openingPicker = true;
    _showAppBar();

    try {
      if (_servers.isEmpty) _servers = await _loadServers();
      final preferences = await SharedPreferences.getInstance();
      if (!mounted) return;

      // only servers that have a URL for this title
      final available = _servers.where((server) {
        final url = server.template(widget.sts);
        return url.isNotEmpty &&
            (widget.ImdbID.isNotEmpty || !url.contains('{imdb_id}'));
      }).toList();

      await showModalBottomSheet<void>(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        builder: (_) => _ServerPickerSheet(
          servers: available,
          preferences: preferences,
          activeServer: _activeServer,
          onSelected: _selectServer,
          onDownload: _showDownloadPopup,
        ),
      );
    } catch (error) {
      debugPrint('Could not open the server list: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not load the servers')),
        );
      }
    } finally {
      _openingPicker = false;
      _scheduleHide();
    }
  }

  void _showDownloadPopup() {
    _showAppBar();
    showDownloadPopup(
      context,
      type: widget.sts,
      id: widget.id,
      season: widget.season,
      episode: widget.episode,
    ).whenComplete(_scheduleHide);
  }

  Future<void> _goBack() async {
    final controller = _controller;
    if (controller != null && await controller.canGoBack()) {
      await controller.goBack();
    } else if (mounted) {
      Navigator.pop(context);
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final server = _activeServer;
    final controller = _controller;

    return Scaffold(
      backgroundColor: Colors.black,
      // the WebView fills the whole screen, behind the AppBar
      extendBodyBehindAppBar: true,
      appBar: _appBarVisible
          ? PreferredSize(
              preferredSize: const Size.fromHeight(kToolbarHeight),
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: AppBar(
                  backgroundColor: const Color(0xB3000000),
                  elevation: 0,
                  leading: IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: _goBack,
                  ),
                  title: Text(
                    server?.label ?? '',
                    style: const TextStyle(color: Colors.white54, fontSize: 13),
                  ),
                  actions: [
                    IconButton(
                      tooltip: 'Switch server',
                      icon: const Icon(
                        Icons.dns_rounded,
                        color: Colors.white70,
                      ),
                      onPressed: _showServerPicker,
                    ),
                    IconButton(
                      tooltip: 'Reload',
                      icon: const Icon(Icons.refresh, color: Colors.white70),
                      onPressed: server == null ? null : () => _load(server),
                    ),
                  ],
                ),
              ),
            )
          : null,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _onTap,
        child: controller == null
            ? _EmptyState(onPick: _showServerPicker)
            : WebViewWidget(controller: controller),
      ),
    );
  }
}

// ─── Empty state (before a server is picked) ─────────────────────────────────
class _EmptyState extends StatelessWidget {
  final VoidCallback onPick;

  const _EmptyState({required this.onPick});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFF093FB), Color(0xFF4FACFE)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Icon(
              Icons.play_circle_rounded,
              color: Colors.white,
              size: 44,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Pick a server to start watching',
            style: TextStyle(color: Colors.white70, fontSize: 15),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onPick,
            icon: const Icon(Icons.dns_rounded),
            label: const Text('Choose Server'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF0F3460),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
