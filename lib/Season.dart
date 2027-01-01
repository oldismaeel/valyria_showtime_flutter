import 'package:aptabase_flutter/aptabase_flutter.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:lottie/lottie.dart';
import 'package:share_plus/share_plus.dart';
import 'package:valyriashowtimes/Episode.dart';
import 'package:valyriashowtimes/Functions.dart';
import 'package:valyriashowtimes/Network.dart';
import 'package:valyriashowtimes/main.dart';

import 'Loader.dart';

class Season extends StatefulWidget {
  final String id;
  final String sid;
  final String name;

  Season({super.key, required this.id, required this.sid, required this.name});

  @override
  State<Season> createState() => _SeasonState();
}

class _SeasonState extends State<Season> {
  var _results = {};
  late Future<void> _future;

  var _isLoaded = false;

  var _img = "";

  var _isAsset = false;

  List<List<Color>> _maincolor = [];

  List<Future<List<Color>>> _colors = [];

  Color _color = Colors.white;

  var _name = "";

  var _datas = [];

  var dio = Dio();

  Future getDataseason() async {
    _name = this.widget.name.toString();
    var id = this.widget.id;
    var sid = this.widget.sid;
    var datas = [];
    var isloaded = false;
    List<List<Color>> maincolors = [];

    var req = await dio.get(PREAPI +
        "/tv/$id/season/$sid?api_key=57a8578601f52f3ab3457fb2545693b1&language=en-US");
    if (req.statusCode == 200) {
      HapticFeedback.lightImpact();
      _results = req.data;
      var DeviceData = await getDeviceInfo();
      Aptabase.instance.trackEvent("season_visit", {
        "id": this.widget.id,
        "sid": this.widget.sid,
        'name': this.widget.name,
        'data': DeviceData
      });

      if (_results['poster_path'] != null &&
          _results['poster_path'].toString().length > 0) {
        _colors.add(colorExtractor(_results['poster_path']));
        maincolors = await Future.wait(_colors);
        _color = maincolors[0][0];
        _img = posterOriginal + _results['poster_path'];
        _isAsset = false;
      } else {
        maincolors = [
          [Colors.black, Colors.black],
          [Colors.black, Colors.black]
        ];
        _color = maincolors[0][0];

        _isAsset = true;
        _img = "";
      }
      datas.add(_results['air_date']);
      datas.add(_results['episodes'].length.toString());
      datas.add(_results['season_number'].toString());
      datas.add(_results['vote_average'].toString());
    } else {
      HapticFeedback.lightImpact();
      HapticFeedback.lightImpact();
      HapticFeedback.lightImpact();
      Fluttertoast.showToast(msg: "No Network Connection");
    }
    setState(() {
      _datas = datas;
      _isLoaded = true;
      _maincolor = maincolors;
    });
  }

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    _future = getDataseason();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
        future: _future,
        builder: (context, snapshot) {
          if (_isLoaded) {
            return Scaffold(
              backgroundColor: _maincolor[0][0],
              body: CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  SliverAppBar(
                    actions: [
                      IconButton(
                        icon: const Icon(
                          Icons.share,
                          color: Colors.white,
                          blendMode: BlendMode.exclusion,
                        ),
                        onPressed: () async {
                          var res = await SharePlus.instance.share(ShareParams(
                            uri: Uri.parse(
                                "$SEASON_URL${this.widget.id}/${this.widget.sid}"),
                          ));
                          if (res.status == ShareResultStatus.success) {
                            ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text("Thanks for Sharing")));
                          }
                        },
                      ),
                    ],
                    expandedHeight: 300,
                    pinned: true,
                    stretch: true,
                    iconTheme: const IconThemeData(
                      color: Colors.white,
                    ),
                    backgroundColor: _maincolor[0][0],
                    flexibleSpace: Stack(children: [
                      FlexibleSpaceBar(
                          title: Text(
                            textScaler: TextScaler.linear(1.5),
                            _results['name'] ?? '',
                            maxLines: 1,
                            style: TextStyle(
                              foreground: Paint()
                                ..blendMode = BlendMode.exclusion
                                ..color = Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          background: CachedNetworkImage(
                            height: 200,
                            width: MediaQuery.of(context).size.width,
                            imageUrl: _img,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              child: Lottie.asset(
                                "assets/loadingb.json",
                              ),
                              decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(20))),
                            ),
                            errorWidget: (context, url, error) => Image.asset(
                              "assets/bignophoto.png",
                              fit: BoxFit.cover,
                            ),
                          )),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter, // start point
                            end: Alignment.topCenter, // end point
                            colors: [
                              _maincolor[0][0], // start color
                              Colors.transparent, // end color
                            ],
                          ),
                        ),
                      )
                    ]),
                  ),

                  /// ⭐ RATING + INFO
                  SliverToBoxAdapter(
                    child: Container(
                      margin: EdgeInsets.all(14),
                      padding: EdgeInsets.only(left: 8, right: 8),
                      decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.all(Radius.circular(30))),
                      child: Wrap(
                        children: [
                          Container(
                            margin: EdgeInsets.all(8),
                            decoration: BoxDecoration(
                                color: Colors.white54,
                                borderRadius:
                                    BorderRadius.all(Radius.circular(20))),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.star,
                                    color: _maincolor[0][0], size: 18),
                                const SizedBox(width: 5),
                                Text(
                                  _results['vote_average']
                                      .toStringAsFixed(1)
                                      .toString(),
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: _maincolor[0][0],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            margin: EdgeInsets.all(8),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                                color: Colors.white54,
                                borderRadius:
                                    BorderRadius.all(Radius.circular(20))),
                            child: Text(
                              List.from(_results['episodes']).length > 1
                                  ? List.from(_results['episodes'])
                                          .length
                                          .toString() +
                                      " Episodes"
                                  : List.from(_results['episodes'])
                                          .length
                                          .toString() +
                                      " Episode",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: _maincolor[0][1],
                              ),
                            ),
                          ),
                          _results['air_date'] != null &&
                                  _results['air_date'].toString().isNotEmpty
                              ? Container(
                                  margin: EdgeInsets.all(8),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                      color: Colors.white54,
                                      borderRadius: BorderRadius.all(
                                          Radius.circular(20))),
                                  child: Text(
                                    _results['air_date'],
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: _maincolor[0][1],
                                    ),
                                  ))
                              : SizedBox.shrink(),
                        ],
                      ),
                    ),
                  ),

                  /// 📝 OVERVIEW
                  SliverToBoxAdapter(
                    child: _results['overview'].isNotEmpty &&
                            _results['overview'] != null
                        ? Container(
                            margin: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white24,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  "Overview",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  _results['overview'] ?? '',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      height: 1.6,
                                      shadows: [
                                        Shadow(
                                            color: Colors.black45,
                                            blurRadius: 5,
                                            offset: Offset(0, 0))
                                      ]),
                                ),
                              ],
                            ),
                          )
                        : SizedBox.shrink(),
                  ),
                  SliverToBoxAdapter(
                    child: List.from(_results['episodes']).length > 0
                        ? Container(
                            margin: EdgeInsets.all(14),
                            decoration: BoxDecoration(
                                color: Colors.white24,
                                borderRadius:
                                    BorderRadius.all(Radius.circular(20))),
                            height: 420,
                            child: PageView.builder(
                              itemCount: List.from(_results['episodes']).length,
                              itemBuilder: (context, index) {
                                final ep = _results['episodes'][index];
                                return SingleChildScrollView(
                                  child: GestureDetector(
                                    onTap: () {
                                      HapticFeedback.heavyImpact();
                                      Navigator.push(
                                        context,
                                        PageRouteBuilder(
                                          transitionDuration:
                                              const Duration(milliseconds: 500),
                                          pageBuilder: (context, animation,
                                                  secondaryAnimation) =>
                                              Episode(
                                                  id: this.widget.id,
                                                  sid: this.widget.sid,
                                                  eid: (index + 1).toString(),
                                                  name: widget.name),
                                          transitionsBuilder: (context,
                                              animation,
                                              secondaryAnimation,
                                              child) {
                                            const begin = Offset(1.0,
                                                0.0); // start off-screen right
                                            const end = Offset.zero;
                                            final tween = Tween(
                                              begin: begin,
                                              end: end,
                                            ).chain(CurveTween(
                                                curve: Curves.easeInOut));

                                            return SlideTransition(
                                              position: animation.drive(tween),
                                              child: child,
                                            );
                                          },
                                        ),
                                      );
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          ep["still_path"] != null &&
                                                  ep['still_path'] != ""
                                              ? ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(20),
                                                  child: CachedNetworkImage(
                                                    height: 200,
                                                    width:
                                                        MediaQuery.of(context)
                                                            .size
                                                            .width,
                                                    imageUrl:
                                                        'https://wsrv.nl/?url=https://image.tmdb.org/t/p/w780${ep["still_path"]}',
                                                    fit: BoxFit.cover,
                                                    placeholder:
                                                        (context, url) =>
                                                            Container(
                                                      child: Lottie.asset(
                                                        "assets/loadingb.json",
                                                      ),
                                                      decoration: BoxDecoration(
                                                          color: Colors.white,
                                                          borderRadius:
                                                              BorderRadius.all(
                                                                  Radius
                                                                      .circular(
                                                                          20))),
                                                    ),
                                                    errorWidget:
                                                        (context, url, error) =>
                                                            Image.asset(
                                                      "assets/bignophoto.png",
                                                      fit: BoxFit.cover,
                                                    ),
                                                  ),
                                                )
                                              : ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(20),
                                                  child: Image.asset(
                                                    "assets/bignophoto.png",
                                                    fit: BoxFit.cover,
                                                  ),
                                                ),
                                          const SizedBox(height: 12),
                                          Text(
                                            "S" +
                                                this
                                                    .widget
                                                    .sid
                                                    .toString()
                                                    .padLeft(2, '0') +
                                                "E" +
                                                (index + 1)
                                                    .toString()
                                                    .padLeft(2, '0') +
                                                " • " +
                                                ep["name"] +
                                                " • ⭐️ " +
                                                ep['vote_average']
                                                    .toStringAsFixed(1)
                                                    .toString(),
                                            style: const TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            ep["overview"] ?? '',
                                            maxLines: 4,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white70,
                                              height: 1.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          )
                        : SizedBox.shrink(),
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 40)),
                  SliverToBoxAdapter(
                    child: List.from(_results['networks']).length > 0
                        ? Container(
                            margin: EdgeInsets.all(14),
                            decoration: BoxDecoration(
                                color: Colors.white24,
                                borderRadius:
                                    BorderRadius.all(Radius.circular(20))),
                            height: 300,
                            child: PageView.builder(
                              itemCount: List.from(_results['networks']).length,
                              itemBuilder: (context, index) {
                                final ep = _results['networks'][index];
                                return GestureDetector(
                                  onTap: () {
                                    HapticFeedback.heavyImpact();
                                    Navigator.push(
                                      context,
                                      PageRouteBuilder(
                                        transitionDuration:
                                            const Duration(milliseconds: 500),
                                        pageBuilder: (context, animation,
                                                secondaryAnimation) =>
                                            Network(
                                                id: ep['id'].toString(),
                                                name: ep['name']),
                                        transitionsBuilder: (context, animation,
                                            secondaryAnimation, child) {
                                          const begin = Offset(1.0, 0.0);
                                          const end = Offset.zero;
                                          final tween = Tween(
                                            begin: begin,
                                            end: end,
                                          ).chain(CurveTween(
                                              curve: Curves.easeInOut));

                                          return SlideTransition(
                                            position: animation.drive(tween),
                                            child: child,
                                          );
                                        },
                                      ),
                                    );
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        if (ep["logo_path"] != null)
                                          ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(20),
                                            child: CachedNetworkImage(
                                              height: 200,
                                              width: MediaQuery.of(context)
                                                  .size
                                                  .width,
                                              imageUrl:
                                                  'https://wsrv.nl/?url=https://image.tmdb.org/t/p/w780${ep["logo_path"]}',
                                              fit: BoxFit.contain,
                                              placeholder: (context, url) =>
                                                  Container(
                                                child: Lottie.asset(
                                                  "assets/loadingb.json",
                                                ),
                                                decoration: BoxDecoration(
                                                    color: Colors.white,
                                                    borderRadius:
                                                        BorderRadius.all(
                                                            Radius.circular(
                                                                20))),
                                              ),
                                              errorWidget:
                                                  (context, url, error) =>
                                                      Image.asset(
                                                "assets/bignophoto.png",
                                                fit: BoxFit.cover,
                                              ),
                                            ),
                                          ),
                                        const SizedBox(height: 12),
                                        Center(
                                          child: Text(
                                            ep["name"] +
                                                "•" +
                                                ep['origin_country'],
                                            style: const TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          )
                        : SizedBox.shrink(),
                  )
                ],
              ),
            );
          } else {
            return Loader();
          }
        });
  }
}
