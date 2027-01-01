import 'dart:async';
import 'dart:math' as math;

import 'package:aptabase_flutter/aptabase_flutter.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:circular_progress_stack/circular_progress_stack.dart';
import 'package:color_shade/color_shade.dart';
import 'package:dio/dio.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_shake_animated/flutter_shake_animated.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:glass_kit/glass_kit.dart';
import 'package:hive/hive.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shimmer/shimmer.dart';
import 'package:slide_countdown/slide_countdown.dart';
import 'package:typewritertext/typewritertext.dart';
import 'package:url_launcher/url_launcher_string.dart';
import 'package:valyriashowtimes/Rater.dart';

import 'DataModel.dart';
import 'Functions.dart';
import 'Loader.dart';
import 'cart.dart';
import 'main.dart';

// ═════════════════════════════ MODELS ═════════════════════════════

class _TvImages {
  _TvImages({
    required this.backdrops,
    required this.posters,
    required this.logos,
  })  : backdropUrls = backdrops.map((el) => el['file_path']).toList(),
        posterUrls = posters.map((el) => el['file_path']).toList();

  final List<dynamic> backdrops;
  final List<dynamic> posters;
  final List<dynamic> logos;
  final List<dynamic> backdropUrls;
  final List<dynamic> posterUrls;

  bool get isNotEmpty =>
      backdrops.isNotEmpty || posters.isNotEmpty || logos.isNotEmpty;
}

/// Chart values are computed once here, not on every build.
class _Popularity {
  _Popularity._(this.dates, this.spots, this.minY, this.maxY);

  factory _Popularity(List<Map<String, dynamic>> data) {
    final values = data.map((e) => (e['value'] as num).toDouble()).toList();
    return _Popularity._(
      data.map((e) => e['date'].toString()).toList(),
      List<FlSpot>.generate(
          values.length, (i) => FlSpot(i.toDouble(), values[i])),
      values.reduce(math.min) - 2,
      values.reduce(math.max) + 2,
    );
  }

  final List<String> dates;
  final List<FlSpot> spots;
  final double minY;
  final double maxY;
}

void _copyToClipboard(String text) {
  Clipboard.setData(ClipboardData(text: text));
  Fluttertoast.showToast(msg: "Copied to Clipbourd");
  HapticFeedback.heavyImpact();
}

// ═════════════════════════════ PAGE ═════════════════════════════

class DTV extends StatefulWidget {
  final String ID;
  final String media_type;

  const DTV({
    Key? key,
    required this.ID,
    required this.media_type,
  }) : super(key: key);

  @override
  State<DTV> createState() => _DTVState();
}

class _DTVState extends State<DTV> {
  final _dio = Dio();

  // Set once, right before the single setState that shows the page.
  bool _isLoaded = false;
  Map<String, dynamic> _results = {};
  final List<dynamic> _datas = [];
  Color _color = const Color(0xffdedede);
  String _img = "";
  bool _isAsset = false;
  String _overview = "";
  String _name = "";
  Duration _remaining = Duration.zero;

  // Data that changes later: only the widgets listening to it rebuild.
  final _inWatchLater = ValueNotifier<bool>(false);
  final _images = ValueNotifier<_TvImages?>(null);
  final _popularity = ValueNotifier<_Popularity?>(null);
  final _tilt = ValueNotifier<Offset>(Offset.zero);

  StreamSubscription<AccelerometerEvent>? _accelSub;

  @override
  void initState() {
    super.initState();
    _checkWatchLater();
    _getData();
    _accelSub = accelerometerEvents.listen((AccelerometerEvent event) {
      _tilt.value = Offset(event.x, event.y);
    });
  }

  @override
  void dispose() {
    _accelSub?.cancel();
    _inWatchLater.dispose();
    _images.dispose();
    _popularity.dispose();
    _tilt.dispose();
    super.dispose();
  }

  // ───────────── data ─────────────

  Future<void> _getData() async {
    try {
      final id = widget.ID.toString();
      final req = await _dio.get(
          "$PREAPI/tv/$id?api_key=57a8578601f52f3ab3457fb2545693b1&language=en-US&append_to_response=external_ids,keywords,alternative_titles,aggregate_credits,videos,combined_credits,credits,recommendations,similar,images,reviews");

      if (req.statusCode != 200) {
        HapticFeedback.lightImpact();
        Fluttertoast.showToast(msg: "No Network Connection");
        return;
      }

      HapticFeedback.lightImpact();
      final results = req.data;
      _datas.add(results['first_air_date']);
      _datas.add(results['last_air_date']);
      _datas.add(results['number_of_episodes']);
      _datas.add(results['vote_average']);
      _datas.add(results['vote_count']);

      _name = results["original_name"] ?? results['original_title'];
      final deviceData = await getDeviceInfo();
      Aptabase.instance.trackEvent(
          "tv_visit", {"id": widget.ID, "name": _name, 'data': deviceData});

      if (results["poster_path"] != null) {
        final colors = await colorExtractor(results['poster_path']);
        _color = colors[0];
        _img = PREPOSTER500 + results['poster_path'];
        _isAsset = false;
      } else {
        _img = "assets/nophoto.png";
        _isAsset = true;
        _color = Colors.blue;
      }
      _overview = results["overview"] ?? "no Overview";
      _remaining = _timeToNextEpisode(results['next_episode_to_air']);

      // The page may have been closed while we were waiting.
      if (!mounted) return;
      setState(() {
        _results = results;
        _isLoaded = true;
      });
      await _getPopularity();
      _saveToHistory();
      _getImages();
    } catch (error) {
      print(error);
      HapticFeedback.lightImpact();
      HapticFeedback.lightImpact();
      HapticFeedback.lightImpact();
      Fluttertoast.showToast(msg: "No Network Connection");
    }
  }

  Duration _timeToNextEpisode(dynamic episode) {
    if (episode == null) return Duration.zero;

    final apiDate = DateTime.parse(episode["air_date"]);
    final isUpcoming = DateTime(apiDate.year, apiDate.month, apiDate.day)
        .toLocal()
        .isAfter(DateTime.now());
    return isUpcoming
        ? apiDate.toUtc().difference(DateTime.now().toLocal())
        : Duration.zero;
  }

  void _saveToHistory() {
    if (X) return;
    final box = Hive.box<DataModel>('history');
    final key = box.keys
        .firstWhere((key) => box.get(key)!.id == widget.ID, orElse: () => null);
    deleteProduct(key);
    addProduct(DataModel(
        name: _name, id: widget.ID, img: _img, overview: _overview, sts: "tv"));
  }

  Future<void> _getImages() async {
    if (!mounted) return;
    final res = await _dio.get(
        "$PREAPI/tv/${widget.ID}/images?api_key=57a8578601f52f3ab3457fb2545693b1");
    if (res.statusCode != 200) {
      Fluttertoast.showToast(msg: "error");
      return;
    }
    if (!mounted) return;

    _images.value = _TvImages(
      backdrops: List.from(res.data['backdrops']),
      posters: List.from(res.data['posters']),
      logos: List.from(res.data['logos']),
    );
  }

  Future<void> _getPopularity() async {
    try {
      final url =
          "https://www.themoviedb.org/tv/${widget.ID}/remote/popularity";
      print(url);
      final req = await _dio.get(url);
      if (req.statusCode != 200 || !mounted) return;

      final data = List<Map<String, dynamic>>.from(req.data);
      if (data.isEmpty) return;
      _popularity.value = _Popularity(data);
    } catch (e) {
      print("error");
      print(e);
    }
  }

  // ───────────── watch later ─────────────

  dynamic _cartKey(Box<cart> box) => box.keys.firstWhere(
        (key) => box.get(key)!.id == widget.ID,
        orElse: () => null,
      );

  Future<void> _checkWatchLater() async {
    final box = Hive.box<cart>('cart');
    final deviceData = await getDeviceInfo();
    final res = await isinboxcart(_cartKey(box));
    print(res.toString());
    if (mounted) _inWatchLater.value = res != null;
    Aptabase.instance.trackEvent(
        res == null ? "remove_bookmark" : "add_bookmark",
        {"id": widget.ID, 'sts': widget.media_type, 'data': deviceData});
  }

  Future<void> _toggleWatchLater() async {
    HapticFeedback.heavyImpact();
    final key = _cartKey(Hive.box<cart>('cart'));
    final res = await isinboxcart(key);
    print(res.toString());
    if (res != null) {
      deleteProductcart(key);
    } else {
      addProductcart(cart(
        name: _name,
        id: widget.ID,
        img: _img,
        overview: _overview,
        sts: "tv",
      ));
    }
    if (mounted) _inWatchLater.value = res == null;
  }

  // ───────────── actions ─────────────

  Future<void> _share() async {
    HapticFeedback.heavyImpact();
    final res = await SharePlus.instance.share(ShareParams(
      uri: Uri.parse("${MEDIA_URL}tv/${widget.ID}/"),
    ));
    if (res.status == ShareResultStatus.success && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Thanks for Sharing")));
    }
  }

  // ───────────── build ─────────────

  @override
  Widget build(BuildContext context) {
    if (!_isLoaded) return Loader();

    return Scaffold(
      floatingActionButton: _TvActions(
        remaining: _remaining,
        inWatchLater: _inWatchLater,
        onToggleWatchLater: _toggleWatchLater,
      ),
      appBar: _appBar(),
      body: Stack(
        fit: StackFit.expand,
        children: [
          _Background(img: _img, isAsset: _isAsset),
          _GlassBody(
            children: [
              _PosterHeader(
                tilt: _tilt,
                img: _img,
                isAsset: _isAsset,
                name: _name,
                color: _color,
                id: widget.ID,
                results: _results,
              ),
              _TvTitle(
                name: _name,
                homepage: _results['homepage'],
                color: _color,
              ),
              _Tagline(
                tagline: _results['tagline'],
                id: widget.ID,
                mediaType: widget.media_type,
                color: _color,
              ),
              _Overview(overview: _overview),
              _results['external_ids'] != null
                  ? ExternalIds(_results['external_ids'])
                  : const Text(""),
              const SizedBox(height: 40),
              _PopularityChart(popularity: _popularity, color: _color),
              _Facts(results: _results, datas: _datas, color: _color),
              _Keywords(
                  keywords: _results['keywords']['results'], color: _color),
              _AlternativeTitles(
                  titles: _results['alternative_titles']['results'],
                  color: _color),
              _Languages(
                  languages: _results['spoken_languages'], color: _color),
              _Credits(results: _results),
              _Production(results: _results, id: widget.ID, name: _name),
              _Gallery(
                images: _images,
                id: widget.ID,
                name: _name,
                seasons: _results['number_of_seasons'],
              ),
              _Related(results: _results, id: widget.ID),
              _Reviews(reviews: _results['reviews']['results']),
            ],
          ),
        ],
      ),
    );
  }

  AppBar _appBar() {
    return AppBar(
      actions: [
        IconButton(
            onPressed: _share,
            icon: Icon(
              Icons.share,
              blendMode: BlendMode.exclusion,
            ))
      ],
      backgroundColor: _color.withOpacity(0.9),
      title: FittedBox(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisSize: MainAxisSize.max,
          children: [
            Text(
              _name,
              style: TextStyle(fontSize: 18, color: _color.shade200),
            ),
            const Padding(
              padding: EdgeInsets.only(left: 8.0),
              child: Icon(Icons.tv_rounded),
            )
          ],
        ),
      ),
      centerTitle: true,
      automaticallyImplyLeading: true,
      iconTheme: IconThemeData(color: _color.shade200),
    );
  }
}

// ═════════════════════════ FLOATING BUTTONS ═════════════════════════

class _TvActions extends StatelessWidget {
  const _TvActions({
    required this.remaining,
    required this.inWatchLater,
    required this.onToggleWatchLater,
  });

  final Duration remaining;
  final ValueNotifier<bool> inWatchLater;
  final VoidCallback onToggleWatchLater;

  @override
  Widget build(BuildContext context) {
    return LiquidGlassLayer(
      child: LiquidGlassBlendGroup(
        blend: 24,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: 0,
          children: [
            remaining.inSeconds > 0
                ? _NextEpisodeCountdown(remaining: remaining)
                : const SizedBox.shrink(),
            _GlassButton(
              onTap: onToggleWatchLater,
              child: ValueListenableBuilder<bool>(
                valueListenable: inWatchLater,
                builder: (context, added, _) => _ButtonContent(
                  icon: added ? Icons.remove_circle : Icons.add_circle_outlined,
                  label:
                      added ? "Remove from Watch Later" : "Add to Watch Later",
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NextEpisodeCountdown extends StatelessWidget {
  const _NextEpisodeCountdown({required this.remaining});

  final Duration remaining;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: "Next Episode In:",
      child: LiquidStretch(
        interactionScale: 1.1,
        stretch: 0.8,
        child: LiquidGlass.grouped(
          shape: const LiquidRoundedSuperellipse(borderRadius: 28),
          child: GlassGlowLayer(
            child: GlassGlow(
              glowColor: const Color(0x59FFFFFF),
              glowRadius: 1.2,
              child: SlideCountdown(
                duration: remaining,
                padding: EdgeInsets.all(10),
                style: TextStyle(
                  debugLabel: "Next Episode in:",
                  color: Colors.white70,
                  fontSize: 20,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.all(Radius.circular(40)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassButton extends StatelessWidget {
  const _GlassButton({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LiquidStretch(
      interactionScale: 1.1,
      stretch: 0.8,
      child: LiquidGlass.grouped(
        shape: const LiquidRoundedSuperellipse(borderRadius: 28),
        child: GlassGlowLayer(
          child: GlassGlow(
            glowColor: const Color(0x59FFFFFF),
            glowRadius: 1.2,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _ButtonContent extends StatelessWidget {
  const _ButtonContent({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: const Color(0xF2FFFFFF)),
          const SizedBox(width: 10),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xF2FFFFFF),
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════ LAYOUT ═════════════════════════════

class _Background extends StatelessWidget {
  const _Background({required this.img, required this.isAsset});

  final String img;
  final bool isAsset;

  @override
  Widget build(BuildContext context) {
    if (isAsset) return Image.asset("assets/loading.png");

    return RepaintBoundary(
      child: CachedNetworkImage(
        imageUrl: img,
        placeholder: (context, url) => Container(color: Colors.black),
        errorWidget: (context, url, error) => Icon(Icons.error),
        fit: BoxFit.fill,
      ),
    );
  }
}

class _GlassBody extends StatelessWidget {
  const _GlassBody({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);

    return GlassContainer(
      width: size.width,
      height: size.height,
      padding: const EdgeInsets.all(10),
      borderWidth: 0,
      borderColor: Colors.transparent,
      color: const Color(0xb3777777),
      gradient: const LinearGradient(
        colors: [Color(0xff000000), Color(0xff333333)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      blur: 15.0,
      isFrostedGlass: false,
      alignment: Alignment.center,
      frostedOpacity: 0.5,
      margin: const EdgeInsets.all(0),
      child: ListView.builder(
        physics: const BouncingScrollPhysics(),
        itemCount: 1,
        itemBuilder: (context, index) => Column(
          mainAxisSize: MainAxisSize.max,
          mainAxisAlignment: MainAxisAlignment.center,
          children: children,
        ),
      ),
    );
  }
}

// ═════════════════════════════ HEADER ═════════════════════════════

class _PosterHeader extends StatelessWidget {
  const _PosterHeader({
    required this.tilt,
    required this.img,
    required this.isAsset,
    required this.name,
    required this.color,
    required this.id,
    required this.results,
  });

  final ValueNotifier<Offset> tilt;
  final String img;
  final bool isAsset;
  final String name;
  final Color color;
  final String id;
  final Map<String, dynamic> results;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: const Alignment(1, -1),
      children: [
        GestureDetector(
          onLongPress: () {
            SaveImage(img.replaceFirst("w500", "original"), "$name-poster");
          },
          child: _TiltedPoster(
            tilt: tilt,
            child: _Poster(img: img, isAsset: isAsset),
          ),
        ),
        _Rating(
          color: color,
          voteAverage: results['vote_average'] ?? 0,
          onTap: () {
            Navigator.of(context).push(MaterialPageRoute(
                builder: (context) => Rater(
                      id: id,
                      ns: results['number_of_seasons'],
                      img: results['backdrop_path'],
                    )));
          },
        ),
      ],
    );
  }
}

/// The only widget that reacts to the accelerometer.
class _TiltedPoster extends StatelessWidget {
  const _TiltedPoster({required this.tilt, required this.child});

  final ValueNotifier<Offset> tilt;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ValueListenableBuilder<Offset>(
        valueListenable: tilt,
        child: RepaintBoundary(child: child),
        builder: (context, value, poster) => TweenAnimationBuilder<Offset>(
          // Glides between sensor readings instead of jumping.
          tween: Tween<Offset>(end: Offset(value.dx * 3, value.dy * 5)),
          duration: const Duration(milliseconds: 200),
          child: poster,
          builder: (context, offset, poster) =>
              Transform.translate(offset: offset, child: poster),
        ),
      ),
    );
  }
}

class _Poster extends StatelessWidget {
  const _Poster({required this.img, required this.isAsset});

  final String img;
  final bool isAsset;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 60),
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.all(Radius.circular(20)),
      ),
      clipBehavior: Clip.hardEdge,
      width: (MediaQuery.sizeOf(context).width / 2) + 50,
      height: 350,
      child: isAsset
          ? Image.asset(img)
          : Animate(
              effects: [
                ScaleEffect(
                    begin: Offset(0, 0),
                    end: Offset(1, 1),
                    curve: Curves.linear,
                    duration: Duration(milliseconds: 500)),
                FadeEffect(
                    duration: Duration(milliseconds: 500),
                    curve: Curves.linear,
                    begin: 0,
                    end: 1)
              ],
              child: CachedNetworkImage(
                width: (MediaQuery.sizeOf(context).width / 2) + 50,
                height: 350,
                fadeInDuration: const Duration(seconds: 1),
                imageUrl: img,
                placeholder: (context, url) => Image.asset(
                  "assets/loading.png",
                  fit: BoxFit.fill,
                ),
                errorWidget: (context, url, error) => Icon(Icons.error),
                fit: BoxFit.fill,
              ),
            ),
    );
  }
}

class _Rating extends StatelessWidget {
  const _Rating({
    required this.color,
    required this.voteAverage,
    required this.onTap,
  });

  final Color color;
  final dynamic voteAverage;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            margin:
                const EdgeInsets.only(bottom: 10, left: 10, right: 10, top: 60),
            child: GradientStackCircularProgressBar(
              animationDuration: const Duration(seconds: 0),
              size: 35,
              progressStrokeWidth: 4,
              backStrokeWidth: 10,
              startAngle: 0,
              mergeMode: true,
              maxValue: 10,
              backColor: const Color(0x80dedede),
              bars: [
                GradientBarValue(
                  barColores: [
                    color.shade200,
                    color.shade400,
                    color.shade600,
                    color,
                  ],
                  barValues: voteAverage,
                  fullProgressColors: Colors.deepPurple,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TvTitle extends StatefulWidget {
  const _TvTitle({
    required this.name,
    required this.homepage,
    required this.color,
  });

  final String name;
  final dynamic homepage;
  final Color color;

  @override
  State<_TvTitle> createState() => _TvTitleState();
}

class _TvTitleState extends State<_TvTitle> {
  final _shaking = ValueNotifier<bool>(false);
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _shaking.dispose();
    super.dispose();
  }

  void _openHomepage() {
    final homepage = widget.homepage;
    if (homepage != null && homepage.toString().isNotEmpty) {
      launchUrlString(homepage);
    }
  }

  void _copyAndShake() {
    _copyToClipboard(widget.name);
    _shaking.value = true;
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 1), () => _shaking.value = false);
  }

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 20,
        children: [
          GestureDetector(
            onTap: _openHomepage,
            onLongPress: _copyAndShake,
            // Keeps the endless shimmer from repainting the whole page.
            child: RepaintBoundary(
              child: SizedBox(
                width: 350,
                child: ValueListenableBuilder<bool>(
                  valueListenable: _shaking,
                  child: Shimmer.fromColors(
                    baseColor: widget.color.shade200,
                    highlightColor: const Color(0xfffefefe),
                    child: TypeWriter.text(
                      widget.name,
                      softWrap: true,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: widget.color.shade200,
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                          fontFamily: "sam700"),
                      duration: const Duration(milliseconds: 50),
                    ),
                  ),
                  builder: (context, shaking, child) => ShakeWidget(
                    autoPlay: shaking,
                    shakeConstant: ShakeHorizontalConstant1(),
                    child: child!,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tapping shows a random quote; only this widget rebuilds.
class _Tagline extends StatefulWidget {
  const _Tagline({
    required this.tagline,
    required this.id,
    required this.mediaType,
    required this.color,
  });

  final dynamic tagline;
  final String id;
  final String mediaType;
  final Color color;

  @override
  State<_Tagline> createState() => _TaglineState();
}

class _TaglineState extends State<_Tagline> {
  late String _text = widget.tagline?.toString() ?? "";

  @override
  Widget build(BuildContext context) {
    if (widget.tagline == null || widget.tagline.toString().isEmpty) {
      return const Text("");
    }
    final color = widget.color;

    return GestureDetector(
      onTap: () =>
          setState(() => _text = randomQuote(widget.id, widget.mediaType)),
      child: FittedBox(
        child: Container(
          margin: const EdgeInsets.all(20),
          child: Row(
            spacing: 20,
            mainAxisSize: MainAxisSize.max,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Icon(
                      Icons.format_quote,
                      color: color.shade200,
                      blendMode: BlendMode.exclusion,
                      size: 20,
                    ),
                  ),
                  Text(
                    _text,
                    softWrap: true,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: TextStyle(
                        foreground: Paint()
                          ..blendMode = BlendMode.exclusion
                          ..color = Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        fontFamily: "sam700"),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 20.0),
                    child: Icon(
                      Icons.format_quote,
                      color: color.shade200,
                      blendMode: BlendMode.exclusion,
                      size: 20,
                      applyTextScaling: true,
                    ),
                  )
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═════════════════════════════ CONTENT ═════════════════════════════

class _Overview extends StatelessWidget {
  const _Overview({required this.overview});

  final String overview;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
          borderRadius: BorderRadius.all(Radius.circular(20))),
      child: FakeGlass(
        shape: const LiquidRoundedSuperellipse(borderRadius: 20),
        settings: const LiquidGlassSettings(saturation: 3, ambientStrength: 20),
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Text(
            "$overview\n",
            textAlign: TextAlign.center,
            style: TextStyle(
                foreground: Paint()
                  ..blendMode = BlendMode.exclusion
                  ..color = Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
                fontFamily: "sam700"),
          ),
        ),
      ),
    );
  }
}

class _PopularityChart extends StatelessWidget {
  const _PopularityChart({required this.popularity, required this.color});

  final ValueNotifier<_Popularity?> popularity;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<_Popularity?>(
      valueListenable: popularity,
      builder: (context, data, _) {
        if (data == null) return const Text("");

        return RepaintBoundary(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: LineChart(_chartData(data)),
            ),
          ),
        );
      },
    );
  }

  LineChartData _chartData(_Popularity data) {
    const hidden = AxisTitles(sideTitles: SideTitles(showTitles: false));
    const noBorder = BorderSide(color: Colors.transparent);

    return LineChartData(
      lineTouchData: LineTouchData(enabled: true),
      gridData: const FlGridData(show: false),
      titlesData: FlTitlesData(
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: 1,
            reservedSize: 30,
            getTitlesWidget: (value, meta) =>
                _bottomTitle(data.dates, value, meta),
          ),
        ),
        rightTitles: hidden,
        topTitles: hidden,
      ),
      borderData: FlBorderData(
        show: true,
        border: Border(
          bottom: BorderSide(color: color, width: 4),
          left: BorderSide(color: color, width: 4),
          right: noBorder,
          top: noBorder,
        ),
      ),
      lineBarsData: [
        LineChartBarData(
          isCurved: true,
          color: color,
          barWidth: 8,
          isStrokeCapRound: true,
          dotData: const FlDotData(show: true),
          belowBarData: BarAreaData(show: true, color: color.shade400),
          spots: data.spots,
        ),
      ],
      minX: 0,
      maxX: (data.spots.length - 1).toDouble(),
      minY: data.minY,
      maxY: data.maxY,
    );
  }

  Widget _bottomTitle(List<String> dates, double value, TitleMeta meta) {
    final index = value.toInt();
    if (index < 0 || index >= dates.length) return const SizedBox.shrink();

    return SideTitleWidget(
      space: 8,
      meta: meta,
      child: Text(
        formatDateShort(dates[index]),
        style: TextStyle(
            fontSize: 12,
            foreground: Paint()
              ..blendMode = BlendMode.exclusion
              ..color = Colors.white),
      ),
    );
  }
}

class _Facts extends StatelessWidget {
  const _Facts({
    required this.results,
    required this.datas,
    required this.color,
  });

  final Map<String, dynamic> results;
  final List<dynamic> datas;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        genresGenerator(datas, color, context, type: "dtv"),
        genresGenerator(List.from(results['genres']), color, context),
      ],
    );
  }
}

/// A "Hide / Show ..." button. Tapping it rebuilds this section only, and the
/// hidden content is not built until it is opened.
class _Expandable extends StatefulWidget {
  const _Expandable({
    required this.label,
    required this.builder,
    this.doubleHaptic = false,
    this.gap = 0,
  });

  final String label;
  final WidgetBuilder builder;
  final bool doubleHaptic;
  final double gap;

  @override
  State<_Expandable> createState() => _ExpandableState();
}

class _ExpandableState extends State<_Expandable> {
  bool _open = false;

  void _toggle() {
    HapticFeedback.heavyImpact();
    if (widget.doubleHaptic) HapticFeedback.heavyImpact();
    setState(() => _open = !_open);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 20),
        GestureDetector(
          onTap: _toggle,
          child: FakeGlass(
            shape: const LiquidRoundedSuperellipse(borderRadius: 20),
            settings:
                const LiquidGlassSettings(saturation: 3, ambientStrength: 20),
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Text(
                widget.label,
                style: TextStyle(
                    foreground: Paint()
                      ..blendMode = BlendMode.exclusion
                      ..color = Colors.white),
              ),
            ),
          ),
        ),
        if (widget.gap > 0) SizedBox(height: widget.gap),
        if (_open) widget.builder(context) else const SizedBox.shrink(),
      ],
    );
  }
}

class _Keywords extends StatelessWidget {
  const _Keywords({required this.keywords, required this.color});

  final List<dynamic> keywords;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (keywords.isEmpty) return const Text("");

    return _Expandable(
      label: "Hide / Show Keywords",
      builder: (context) => genresGenerator(keywords, color, context),
    );
  }
}

class _AlternativeTitles extends StatelessWidget {
  const _AlternativeTitles({required this.titles, required this.color});

  final List<dynamic> titles;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (titles.isEmpty) return const Text("");

    return _Expandable(
      label: "Hide / Show Alternative Titles",
      builder: (context) =>
          genresGenerator(titles, color, context, type: "alter"),
    );
  }
}

class _Languages extends StatelessWidget {
  const _Languages({required this.languages, required this.color});

  final List<dynamic> languages;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        titleContainer("Spoken Languages", context, media_type: "prc"),
        genresGenerator(languages, color, context),
      ],
    );
  }
}

class _Credits extends StatelessWidget {
  const _Credits({required this.results});

  final Map<String, dynamic> results;

  @override
  Widget build(BuildContext context) {
    final List<dynamic> creators = results['created_by'];
    final List<dynamic> cast = results['aggregate_credits']['cast'];
    final List<dynamic> crew = results['aggregate_credits']['crew'];

    return RepaintBoundary(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          creators.isNotEmpty
              ? titleContainer("Created By (${creators.length})", context,
                  media_type: "prc")
              : const Text(""),
          creators.isNotEmpty
              ? SimpleList(creators, context, <dynamic>[null], type: "person")
              : const Text(""),
          cast.isNotEmpty
              ? titleContainer("Cast (${cast.length})", context,
                  data: cast, media_type: "person")
              : const Text(""),
          cast.isNotEmpty
              ? SimpleList(cast, context, <dynamic>[null], type: "person")
              : const Text(""),
          crew.isNotEmpty
              ? titleContainer("Crew (${crew.length})", context,
                  data: crew, media_type: "person")
              : const Text(""),
          crew.isNotEmpty
              ? SimpleList(crew, context, <dynamic>[null], type: "person")
              : const Text(""),
        ],
      ),
    );
  }
}

class _Production extends StatelessWidget {
  const _Production({
    required this.results,
    required this.id,
    required this.name,
  });

  final Map<String, dynamic> results;
  final String id;
  final String name;

  @override
  Widget build(BuildContext context) {
    final List<dynamic> companies = results["production_companies"];
    final List<dynamic> videos = results["videos"]['results'];
    final List<dynamic> seasons = results["seasons"];

    return RepaintBoundary(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          titleContainer("Production Companies (${companies.length})", context,
              media_type: "prc"),
          bigImageList(companies, context),
          seasons.isNotEmpty
              ? titleContainer(
                  "Seasons ${seasons.last['season_number']}", context,
                  media_type: "seasons")
              : const Text(""),
          SimpleList(seasons, context, <dynamic>[null],
              type: "season", id: id, name: name),
          videos.isNotEmpty
              ? titleContainer("Videos (${videos.length})", context,
                  media_type: "videos")
              : const Text(""),
          videos.isNotEmpty
              ? bigImageList(videos, context,
                  poster: results["backdrop_path"], type: "videos")
              : const Text(""),
        ],
      ),
    );
  }
}

class _Gallery extends StatelessWidget {
  const _Gallery({
    required this.images,
    required this.id,
    required this.name,
    required this.seasons,
  });

  final ValueNotifier<_TvImages?> images;
  final String id;
  final String name;
  final dynamic seasons;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<_TvImages?>(
      valueListenable: images,
      builder: (context, data, _) {
        if (data == null || !data.isNotEmpty) return const Text("");

        return _Expandable(
          label: "Hide / Show Images",
          builder: (context) => _content(context, data),
        );
      },
    );
  }

  Widget _content(BuildContext context, _TvImages data) {
    final backdrops = data.backdrops;
    final posters = data.posters;
    final logos = data.logos;

    return Column(
      children: [
        backdrops.isNotEmpty
            ? titleContainer("Backdrops (${backdrops.length})", context,
                media_type: "backdrops",
                id: "Backdrops  (${backdrops.length})",
                data: data.backdropUrls)
            : const Text(""),
        backdrops.isNotEmpty
            ? ImageSlider(backdrops, context, name)
            : const Text(""),
        posters.isNotEmpty
            ? titleContainer("posters (${posters.length})", context,
                media_type: "posters",
                id: "Posters (${posters.length})",
                data: data.posterUrls)
            : const Text(""),
        posters.isNotEmpty
            ? ImageSliderNAV(id, "tv", name, posters, context, ns: seasons)
            : const Text(""),
        logos.isNotEmpty
            ? titleContainer("Logos (${logos.length})", context)
            : const Text(""),
        logos.isNotEmpty ? ImageSlider(logos, context, name) : const Text(""),
      ],
    );
  }
}

class _Related extends StatelessWidget {
  const _Related({required this.results, required this.id});

  final Map<String, dynamic> results;
  final String id;

  @override
  Widget build(BuildContext context) {
    final List<dynamic> recommendations = results['recommendations']['results'];
    final List<dynamic> similar = results['similar']['results'];

    return RepaintBoundary(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          recommendations.isNotEmpty
              ? titleContainer("Recommendations", context,
                  media_type: "tv", data: results['recommendations'], id: id)
              : const Text(""),
          recommendations.isNotEmpty
              ? SimpleList(recommendations, context, <dynamic>[null],
                  type: 'tv')
              : const Text(""),
          similar.isNotEmpty
              ? titleContainer("Similar", context,
                  media_type: "tv", data: results['similar'], id: id)
              : const Text(""),
          similar.isNotEmpty
              ? SimpleList(similar, context, <dynamic>[null], type: 'tv')
              : const Text(""),
        ],
      ),
    );
  }
}

class _Reviews extends StatelessWidget {
  const _Reviews({required this.reviews});

  final List<dynamic> reviews;

  @override
  Widget build(BuildContext context) {
    if (reviews.isEmpty) return const Text("");

    return _Expandable(
      label: "Hide / Show Comments",
      gap: 70,
      builder: (context) => Column(
        children: [
          titleContainer("Reviews (${reviews.length})", context,
              media_type: "prc"),
          getReviews(reviews, context),
        ],
      ),
    );
  }
}
