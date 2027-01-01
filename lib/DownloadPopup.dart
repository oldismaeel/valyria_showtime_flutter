import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show FontFeature, ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

// ─── Config ──────────────────────────────────────────────────────────────────
// movie → GET  $_kApiBase/movie/{id}
// tv    → GET  $_kApiBase/tv/{id}/{season}/{episode}
// Change [_downloadsUri] below if your TV endpoint has a different shape.
const String _kApiBase = 'https://downloads2.wing.st';

const Color _kAccent = Color(0xFF9AB6FF);
const Color _kAccentInk = Color(0xFF0C1226);
const Color _kInk = Color(0xFFEEF1FF);
const Color _kInkDim = Color(0xA3E2E7FF);
const Color _kInkFaint = Color(0x6BE2E7FF);
const Color _kLine = Color(0x1CFFFFFF);
const Cubic _kEase = Cubic(0.22, 1, 0.36, 1);

/// Opens the glass download popup.
///
/// [type] is the media type the player already has: `'tv'` or `'movie'`.
/// [season] / [episode] are only used for `'tv'`.
Future<void> showDownloadPopup(
  BuildContext context, {
  required String type,
  required String id,
  String season = '',
  String episode = '',
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close downloads',
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 420),
    pageBuilder: (_, __, ___) => DownloadPopup(
      type: type,
      id: id,
      season: season,
      episode: episode,
    ),
    transitionBuilder: (ctx, animation, _, child) {
      final t = _eased(animation);
      return Stack(
        children: [
          // Backdrop: blur + dim animate in and out together.
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(ctx).maybePop(),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 14 * t, sigmaY: 14 * t),
                child: Container(color: Color.fromRGBO(6, 8, 18, 0.46 * t)),
              ),
            ),
          ),
          // Panel: slide + scale only. Its own fade lives inside the panel
          // (see DownloadPopup.build) because wrapping a BackdropFilter in an
          // Opacity/FadeTransition would stop the glass from blurring.
          Transform.translate(
            offset: Offset(0, 28 * (1 - t)),
            child: Transform.scale(scale: 0.96 + 0.04 * t, child: child),
          ),
        ],
      );
    },
  );
}

/// Eased 0..1 progress of a route animation (ease-out in, ease-in out).
double _eased(Animation<double> a) {
  final curve =
      a.status == AnimationStatus.reverse ? Curves.easeInCubic : _kEase;
  return curve.transform(a.value.clamp(0.0, 1.0).toDouble());
}

// ─── Data ────────────────────────────────────────────────────────────────────
enum _Status { loading, ready, error }

final List<MapEntry<RegExp, String>> _tagRules = [
  MapEntry(
      RegExp(r'dolby.?vision|\bDV\b', caseSensitive: false), 'Dolby Vision'),
  MapEntry(RegExp(r'hdr10\+', caseSensitive: false), 'HDR10+'),
  MapEntry(RegExp(r'\bHDR(?!10\+)', caseSensitive: false), 'HDR'),
  MapEntry(RegExp('atmos', caseSensitive: false), 'Atmos'),
  MapEntry(RegExp('remux', caseSensitive: false), 'Remux'),
  MapEntry(RegExp(r'web-?dl', caseSensitive: false), 'WEB-DL'),
  MapEntry(RegExp(r'blu-?ray', caseSensitive: false), 'Blu-ray'),
  MapEntry(RegExp(r'\b(x265|hevc|h\.?265)\b', caseSensitive: false), 'HEVC'),
  MapEntry(RegExp(r'\b(x264|avc|h\.?264)\b', caseSensitive: false), 'H.264'),
];

class _DownloadLink {
  final String source;
  final String name;
  final String filename;
  final String provider;
  final String size;
  final String url;
  final int quality;

  const _DownloadLink({
    required this.source,
    required this.name,
    required this.filename,
    required this.provider,
    required this.size,
    required this.url,
    required this.quality,
  });

  factory _DownloadLink.fromJson(Map<String, dynamic> j) => _DownloadLink(
        source: '${j['source'] ?? j['provider'] ?? 'Download'}',
        name: '${j['name'] ?? ''}',
        filename: '${j['filename'] ?? ''}',
        provider: '${j['provider'] ?? ''}',
        size: '${j['size'] ?? ''}',
        url: '${j['url'] ?? ''}'.trim(),
        quality: int.tryParse('${j['quality'] ?? ''}') ?? 0,
      );

  /// Only http(s) links are ever opened.
  Uri? get uri {
    final u = Uri.tryParse(url);
    if (u != null && (u.scheme == 'http' || u.scheme == 'https')) return u;
    return null;
  }

  List<String> get tags {
    final s = '$name $filename';
    return _tagRules
        .where((r) => r.key.hasMatch(s))
        .map((r) => r.value)
        .take(4)
        .toList();
  }
}

String _qualityLabel(int q) => q <= 0
    ? 'Other'
    : q >= 2160
        ? '4K (2160p)'
        : '${q}p';

String _filterLabel(int q) => q <= 0
    ? 'Other'
    : q >= 2160
        ? '4K'
        : '${q}p';

String _pad2(String v) {
  final n = int.tryParse(v);
  return n == null ? v : n.toString().padLeft(2, '0');
}

// ─── Popup ───────────────────────────────────────────────────────────────────
class DownloadPopup extends StatefulWidget {
  /// `'tv'` or `'movie'`.
  final String type;
  final String id;
  final String season;
  final String episode;

  const DownloadPopup({
    super.key,
    required this.type,
    required this.id,
    this.season = '',
    this.episode = '',
  });

  @override
  State<DownloadPopup> createState() => _DownloadPopupState();
}

class _DownloadPopupState extends State<DownloadPopup> {
  _Status _status = _Status.loading;
  List<_DownloadLink> _items = const [];
  String _filter = 'all';
  int _attempt = 0;
  HttpClient? _client;

  String _toastText = '';
  bool _toastVisible = false;
  Timer? _toastTimer;

  bool get _isTv => widget.type.toLowerCase() == 'tv';

  Uri get _downloadsUri {
    final id = Uri.encodeComponent(widget.id);
    if (_isTv) {
      final s = Uri.encodeComponent(widget.season);
      final e = Uri.encodeComponent(widget.episode);
      return Uri.parse('$_kApiBase/tv/$id/$s/$e');
    }
    return Uri.parse('$_kApiBase/movie/$id');
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    _client?.close(force: true);
    super.dispose();
  }

  Future<void> _load() async {
    final attempt = ++_attempt;
    setState(() {
      _status = _Status.loading;
      _filter = 'all';
      _items = const [];
    });

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    _client?.close(force: true);
    _client = client;

    try {
      final req = await client.getUrl(_downloadsUri);
      req.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final res = await req.close().timeout(const Duration(seconds: 25));
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw HttpException('HTTP ${res.statusCode}');
      }
      final body = await res
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 25));

      final data = jsonDecode(body);
      final raw = data is List ? data : (data is Map ? data['links'] : null);
      final list = <_DownloadLink>[];
      if (raw is List) {
        for (final e in raw) {
          if (e is Map) {
            final link = _DownloadLink.fromJson(Map<String, dynamic>.from(e));
            if (link.url.isNotEmpty) list.add(link);
          }
        }
      }

      if (!mounted || attempt != _attempt) return;
      setState(() {
        _items = list;
        _status = _Status.ready;
      });
    } catch (_) {
      if (!mounted || attempt != _attempt) return;
      setState(() => _status = _Status.error);
    } finally {
      client.close(force: true);
    }
  }

  void _showToast(String text) {
    _toastTimer?.cancel();
    setState(() {
      _toastText = text;
      _toastVisible = true;
    });
    _toastTimer = Timer(const Duration(milliseconds: 2200), () {
      if (mounted) setState(() => _toastVisible = false);
    });
  }

  Future<void> _open(_DownloadLink l) async {
    final uri = l.uri;
    if (uri == null) {
      _showToast('This link isn’t valid');
      return;
    }
    HapticFeedback.selectionClick();
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) throw Exception('launch failed');
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: l.url));
      _showToast('Couldn’t open it, link copied instead');
    }
  }

  Future<void> _copy(_DownloadLink l) async {
    HapticFeedback.mediumImpact();
    await Clipboard.setData(ClipboardData(text: l.url));
    _showToast('Link copied');
  }

  // ── UI ────────────────────────────────────────────────────────────────────

  String get _title => _isTv ? 'Episode downloads' : 'Movie downloads';

  String get _subtitle {
    switch (_status) {
      case _Status.loading:
        return 'Finding available files…';
      case _Status.error:
        return 'Couldn’t load the list';
      case _Status.ready:
        final n = _items.length;
        final files = '$n ${n == 1 ? 'file' : 'files'} available';
        return _isTv
            ? 'S${_pad2(widget.season)}E${_pad2(widget.episode)} · $files'
            : files;
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final Animation<double> anim =
        ModalRoute.of(context)?.animation ?? kAlwaysCompleteAnimation;
    final maxH =
        math.min(720.0, media.size.height - media.padding.vertical - 32);

    final qualities = _items.map((e) => e.quality).toSet().toList()
      ..sort((a, b) => b.compareTo(a));

    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 580, maxHeight: maxH),
              child: AnimatedBuilder(
                animation: anim,
                child: _buildPanelContent(qualities),
                builder: (context, content) {
                  final t = _eased(anim);
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 28 * t, sigmaY: 28 * t),
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF14182E).withOpacity(0.55 * t),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                              color: Colors.white.withOpacity(0.11 * t)),
                        ),
                        child: Opacity(opacity: t, child: content),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPanelContent(List<int> qualities) {
    return Stack(
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(),
            if (_status == _Status.ready && qualities.length > 1)
              _buildFilters(qualities),
            Container(height: 1, color: _kLine),
            Flexible(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                switchInCurve: _kEase,
                layoutBuilder: (current, previous) => Stack(
                  alignment: Alignment.topCenter,
                  children: [
                    ...previous,
                    if (current != null) current,
                  ],
                ),
                child: KeyedSubtree(
                  key: ValueKey('${_status.name}-${_items.isEmpty}'),
                  child: _buildBody(qualities),
                ),
              ),
            ),
          ],
        ),
        _buildToast(),
      ],
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 20, 14, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _title,
                  style: const TextStyle(
                    color: _kInk,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 4),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: Text(
                    _subtitle,
                    key: ValueKey(_subtitle),
                    style: const TextStyle(color: _kInkDim, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Material(
            color: Colors.white.withOpacity(0.05),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: _kLine),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => Navigator.of(context).maybePop(),
              child: const SizedBox(
                width: 36,
                height: 36,
                child: Icon(Icons.close_rounded, size: 18, color: _kInkDim),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters(List<int> qualities) {
    final values = ['all', ...qualities.map((q) => '$q')];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(22, 0, 22, 14),
      child: Row(
        children: [
          for (final f in values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _FilterChip(
                label: f == 'all' ? 'All' : _filterLabel(int.parse(f)),
                selected: _filter == f,
                onTap: () => setState(() => _filter = f),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBody(List<int> qualities) {
    switch (_status) {
      case _Status.loading:
        return const _SkeletonList();
      case _Status.error:
        return _StateMessage(
          message: 'Something went wrong while loading the files.',
          actionLabel: 'Try again',
          onAction: _load,
        );
      case _Status.ready:
        if (_items.isEmpty) {
          return const _StateMessage(
            message: 'No files are available for this title yet.',
          );
        }
        final shown = qualities
            .where((q) => _filter == 'all' || '$q' == _filter)
            .toList();
        var idx = 0;
        final children = <Widget>[];
        for (final q in shown) {
          children.add(Padding(
            padding: const EdgeInsets.fromLTRB(10, 14, 10, 6),
            child: Text(
              _qualityLabel(q),
              style: const TextStyle(
                color: _kInkFaint,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ));
          for (final l in _items.where((e) => e.quality == q)) {
            children.add(_Reveal(
              index: idx++,
              child: _LinkRow(
                link: l,
                onDownload: () => _open(l),
                onCopy: () => _copy(l),
              ),
            ));
          }
        }
        // Keyed by filter so the rows replay their entrance when it changes.
        return ListView(
          key: ValueKey('list-$_filter'),
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
          children: children,
        );
    }
  }

  Widget _buildToast() {
    return Positioned(
      left: 16,
      right: 16,
      bottom: 16,
      child: IgnorePointer(
        child: AnimatedSlide(
          offset: _toastVisible ? Offset.zero : const Offset(0, 0.6),
          duration: const Duration(milliseconds: 300),
          curve: _kEase,
          child: AnimatedOpacity(
            opacity: _toastVisible ? 1 : 0,
            duration: const Duration(milliseconds: 250),
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xE60C1226),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: _kLine),
                ),
                child: Text(
                  _toastText,
                  style: const TextStyle(color: _kInk, fontSize: 13),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Rows & controls ─────────────────────────────────────────────────────────
class _LinkRow extends StatelessWidget {
  final _DownloadLink link;
  final VoidCallback onDownload;
  final VoidCallback onCopy;

  const _LinkRow({
    required this.link,
    required this.onDownload,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    final tags = link.tags;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          splashColor: Colors.white12,
          highlightColor: Colors.white10,
          onLongPress: onCopy,
          // long-press a row to copy its link
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Flexible(
                            child: Text(
                              link.source,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _kInk,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (link.size.isNotEmpty) ...[
                            const SizedBox(width: 10),
                            Text(
                              link.size,
                              maxLines: 1,
                              style: const TextStyle(
                                color: _kInkDim,
                                fontSize: 13,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (tags.isNotEmpty) ...[
                        const SizedBox(height: 7),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [for (final t in tags) _TagPill(t)],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                _DownloadButton(
                  enabled: link.uri != null,
                  onTap: onDownload,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TagPill extends StatelessWidget {
  final String text;

  const _TagPill(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.07),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: _kInkDim,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _DownloadButton extends StatefulWidget {
  final bool enabled;
  final VoidCallback onTap;

  const _DownloadButton({required this.enabled, required this.onTap});

  @override
  State<_DownloadButton> createState() => _DownloadButtonState();
}

class _DownloadButtonState extends State<_DownloadButton> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: 'Download',
      child: AnimatedScale(
        scale: _down ? 0.95 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: GestureDetector(
          onTapDown: widget.enabled ? (_) => _set(true) : null,
          onTapUp: (_) => _set(false),
          onTapCancel: () => _set(false),
          onTap: widget.enabled ? widget.onTap : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: widget.enabled ? _kAccent : Colors.white24,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(Icons.download_rounded, size: 18, color: _kAccentInk),
                SizedBox(width: 6),
                Text(
                  'Download',
                  style: TextStyle(
                    color: _kAccentInk,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: _kEase,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? _kAccent : Colors.white.withOpacity(0.04),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? _kAccent : _kLine),
        ),
        child: AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 250),
          style: TextStyle(
            color: selected ? _kAccentInk : _kInkDim,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
          child: Text(label),
        ),
      ),
    );
  }
}

class _StateMessage extends StatelessWidget {
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _StateMessage({required this.message, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 44),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: _kInkDim, fontSize: 14),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 16),
            _DownloadButtonLike(label: actionLabel!, onTap: onAction),
          ],
        ],
      ),
    );
  }
}

class _DownloadButtonLike extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  const _DownloadButtonLike({required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _kAccent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          child: Text(
            label,
            style: const TextStyle(
              color: _kAccentInk,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Entrance animation (staggered rows) ─────────────────────────────────────
class _Reveal extends StatefulWidget {
  final int index;
  final Widget child;

  const _Reveal({required this.index, required this.child});

  @override
  State<_Reveal> createState() => _RevealState();
}

class _RevealState extends State<_Reveal> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 550),
  );
  late final Animation<double> _a = CurvedAnimation(parent: _c, curve: _kEase);
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer(
      Duration(milliseconds: 60 + math.min(widget.index, 12) * 45),
      () {
        if (mounted) _c.forward();
      },
    );
  }

  @override
  void dispose() {
    _t?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _a,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.22),
          end: Offset.zero,
        ).animate(_a),
        child: widget.child,
      ),
    );
  }
}

// ─── Skeleton loading ────────────────────────────────────────────────────────
class _SkeletonList extends StatelessWidget {
  const _SkeletonList();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
      child: _Shimmer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _Bone(width: 84, height: 12),
            const SizedBox(height: 18),
            for (var n = 0; n < 5; n++)
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FractionallySizedBox(
                            widthFactor: (46 + ((n * 13) % 24)) / 100,
                            child: const _Bone(height: 14),
                          ),
                          const SizedBox(height: 10),
                          FractionallySizedBox(
                            widthFactor: (30 + ((n * 7) % 20)) / 100,
                            child: const _Bone(height: 12),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    const _Bone(width: 112, height: 38, radius: 12),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Bone extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;

  const _Bone({this.width, required this.height, this.radius = 8});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class _Shimmer extends StatefulWidget {
  final Widget child;

  const _Shimmer({required this.child});

  @override
  State<_Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<_Shimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) => ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (rect) => LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: const [
            Color(0x00FFFFFF),
            Color(0x2EFFFFFF),
            Color(0x00FFFFFF),
          ],
          stops: const [0.25, 0.5, 0.75],
          transform: _SlideGradient(_c.value * 2 - 1),
        ).createShader(rect),
        child: child,
      ),
    );
  }
}

class _SlideGradient extends GradientTransform {
  final double t;

  const _SlideGradient(this.t);

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * t, 0, 0);
}
