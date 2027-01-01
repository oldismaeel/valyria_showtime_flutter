import 'package:animations/animations.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:lottie/lottie.dart';
import 'package:share_plus/share_plus.dart';
import 'package:valyriashowtimes/DMovie.dart';
import 'package:valyriashowtimes/DTV.dart';

import 'Functions.dart';
import 'Loader.dart';
import 'main.dart';

class Network extends StatefulWidget {
  final String id;
  final String name;
  final String type; // "network" or "company"

  const Network(
      {super.key, required this.id, required this.name, this.type = "network"});

  @override
  State<Network> createState() => _NetworkState();
}

class _NetworkState extends State<Network> {
  var _results = {};
  var _movies = [];
  var _tvShows = [];
  var _isLoaded = false;
  var _img = "";
  late Future<void> _future;
  var _isAsset = false;
  List<List<Color>> _maincolor = [];
  List<Future<List<Color>>> _colors = [];
  Color _color = Colors.white;
  var _name = "";
  var dio = Dio();

  Future getNetwork() async {
    _name = widget.name;
    var id = widget.id;
    var isloaded = false;
    List<List<Color>> maincolors = [];

    try {
      // Check if it's a network or company and use appropriate endpoint
      String endpoint = widget.type == "company"
          ? "/company/$id?api_key=57a8578601f52f3ab3457fb2545693b1&language=en-US"
          : "/network/$id?api_key=57a8578601f52f3ab3457fb2545693b1&language=en-US";

      var req = await dio.get(PREAPI + endpoint);
      if (req.statusCode == 200) {
        print(req.realUri);
        HapticFeedback.lightImpact();
        _results = req.data;

        if (_results['logo_path'] != null &&
            _results['logo_path'].toString().isNotEmpty) {
          _colors.add(colorExtractor(_results['logo_path']));
          maincolors = await Future.wait(_colors);
          _color = maincolors[0][0];
          _img = posterOriginal + _results['logo_path'];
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

        // Get TV shows - use appropriate parameter based on type
        String tvDiscoverParam = widget.type == "company"
            ? "with_companies=$id"
            : "with_networks=$id";
        var tvReq = await dio.get(PREAPI +
            "/discover/tv?api_key=57a8578601f52f3ab3457fb2545693b1&language=en-US&$tvDiscoverParam&sort_by=popularity.desc&page=1");
        if (tvReq.statusCode == 200) {
          _tvShows = List.from(tvReq.data['results']);
        }

        // Get movies - both use with_companies
        var movieReq = await dio.get(PREAPI +
            "/discover/movie?api_key=57a8578601f52f3ab3457fb2545693b1&language=en-US&with_companies=$id&sort_by=popularity.desc&page=1");
        if (movieReq.statusCode == 200) {
          _movies = List.from(movieReq.data['results']);
        }

        isloaded = true;
      }
    } catch (error) {
      print(error);
      HapticFeedback.lightImpact();
      HapticFeedback.lightImpact();
      HapticFeedback.lightImpact();
      Fluttertoast.showToast(msg: "No Network Connection");
    }

    setState(() {
      _isLoaded = isloaded;
      _maincolor = maincolors;
    });
  }

  @override
  void initState() {
    super.initState();
    _future = getNetwork();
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
                                "https://www.themoviedb.org/network/${widget.id}"),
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
                    flexibleSpace: Stack(
                      children: [
                        FlexibleSpaceBar(
                            title: Text(
                              _results['name'] ?? _name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            background: !_isAsset
                                ? CachedNetworkImage(
                                    height: 200,
                                    width: MediaQuery.of(context).size.width,
                                    imageUrl: _img,
                                    fit: BoxFit.contain,
                                    placeholder: (context, url) => Container(
                                      child: Lottie.asset(
                                        "assets/loadingb.json",
                                      ),
                                      decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.all(
                                              Radius.circular(20))),
                                    ),
                                    errorWidget: (context, url, error) =>
                                        Image.asset(
                                      "assets/bignophoto.png",
                                      fit: BoxFit.cover,
                                    ),
                                  )
                                : Container(
                                    color: _maincolor[0][0],
                                    child: Center(
                                      child: Icon(
                                        Icons.tv,
                                        size: 100,
                                        color: Colors.white54,
                                      ),
                                    ),
                                  )),
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              tileMode: TileMode.mirror,
                              colors: [
                                _maincolor[0][0],
                                Colors.transparent,
                              ],
                            ),
                          ),
                        )
                      ],
                    ),
                  ),

                  /// ⭐ INFO
                  SliverToBoxAdapter(
                    child: Container(
                      margin: EdgeInsets.all(14),
                      padding: EdgeInsets.only(left: 8, right: 8),
                      decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.all(Radius.circular(30))),
                      child: Wrap(
                        children: [
                          if (_results['origin_country'] != null)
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
                                  Icon(Icons.public,
                                      color: _maincolor[0][0], size: 18),
                                  const SizedBox(width: 5),
                                  Text(
                                    _results['origin_country'],
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: _maincolor[0][0],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          if (_results['headquarters'] != null &&
                              _results['headquarters'].toString().isNotEmpty)
                            Container(
                              margin: EdgeInsets.all(8),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                  color: Colors.white54,
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(20))),
                              child: Text(
                                _results['headquarters'],
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: _maincolor[0][1],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),

                  /// 📺 TV SHOWS
                  if (_tvShows.isNotEmpty)
                    SliverToBoxAdapter(
                      child: sectionTitle(
                          "TV Shows (${_tvShows.length.toString()})"),
                    ),

                  if (_tvShows.isNotEmpty)
                    SliverToBoxAdapter(
                      child: Container(
                        height: 260,
                        margin: EdgeInsets.symmetric(vertical: 8),
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          itemCount: _tvShows.length,
                          itemBuilder: (context, index) {
                            final show = _tvShows[index];
                            return Container(
                              width: 150,
                              margin: EdgeInsets.symmetric(horizontal: 8),
                              child: OpenContainer(
                                closedElevation: 0,
                                openElevation: 0,
                                closedColor: Colors.transparent,
                                openColor: Colors.transparent,
                                middleColor: Colors.transparent,
                                transitionDuration:
                                    const Duration(milliseconds: 500),
                                transitionType: ContainerTransitionType.fade,
                                openBuilder: (context, action) => DTV(
                                    ID: show['id'].toString(),
                                    media_type: 'tv'),
                                closedBuilder: (context, action) => Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: show['poster_path'] != null
                                          ? CachedNetworkImage(
                                              height: 200,
                                              width: 150,
                                              imageUrl:
                                                  '$PREPOSTER300${show['poster_path']}',
                                              fit: BoxFit.cover,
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
                                            )
                                          : Image.asset(
                                              "assets/bignophoto.png",
                                              height: 200,
                                              width: 150,
                                              fit: BoxFit.cover,
                                            ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      show['name'] ?? '',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                                onClosed: (data) {
                                  HapticFeedback.heavyImpact();
                                },
                              ),
                            );
                          },
                        ),
                      ),
                    ),

                  /// 🎬 MOVIES
                  if (_movies.isNotEmpty)
                    SliverToBoxAdapter(
                      child:
                          sectionTitle("Movies (${_movies.length.toString()})"),
                    ),

                  if (_movies.isNotEmpty)
                    SliverToBoxAdapter(
                      child: Container(
                        height: 260,
                        margin: EdgeInsets.symmetric(vertical: 8),
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          itemCount: _movies.length,
                          itemBuilder: (context, index) {
                            final movie = _movies[index];
                            return Container(
                              width: 150,
                              margin: EdgeInsets.symmetric(horizontal: 8),
                              child: OpenContainer(
                                closedElevation: 0,
                                openElevation: 0,
                                closedColor: Colors.transparent,
                                openColor: Colors.transparent,
                                middleColor: Colors.transparent,
                                transitionDuration:
                                    const Duration(milliseconds: 500),
                                transitionType: ContainerTransitionType.fade,
                                openBuilder: (context, action) => DMovie(
                                    ID: movie['id'].toString(),
                                    media_type: 'movie'),
                                closedBuilder: (context, action) => Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: movie['poster_path'] != null
                                          ? CachedNetworkImage(
                                              height: 200,
                                              width: 150,
                                              imageUrl:
                                                  '$PREPOSTER300${movie['poster_path']}',
                                              fit: BoxFit.cover,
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
                                            )
                                          : Image.asset(
                                              "assets/bignophoto.png",
                                              height: 200,
                                              width: 150,
                                              fit: BoxFit.cover,
                                            ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      movie['title'] ?? '',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                                onClosed: (data) {
                                  HapticFeedback.heavyImpact();
                                },
                              ),
                            );
                          },
                        ),
                      ),
                    ),

                  const SliverToBoxAdapter(child: SizedBox(height: 40)),
                ],
              ),
            );
          } else {
            return Loader();
          }
        });
  }
}
