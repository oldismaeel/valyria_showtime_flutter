import 'package:aptabase_flutter/aptabase_flutter.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:lottie/lottie.dart';
import 'package:share_plus/share_plus.dart';

import 'Functions.dart';
import 'Loader.dart';
import 'Player.dart';
import 'main.dart';

class Episode extends StatefulWidget {
  final String id;
  final String sid;
  final String eid;
  final String name;

  Episode(
      {super.key,
      required this.id,
      required this.sid,
      required this.eid,
      required this.name});

  @override
  State<Episode> createState() => _EpisodeState();
}

class _EpisodeState extends State<Episode> {
  var _results = {};

  var _season = {};

  // Holds the TV SHOW's own IMDb ID (from /tv/$id?append_to_response=external_ids),
  // as opposed to `_results['external_ids']['imdb_id']` which is the episode's
  // own (different) IMDb ID. Used when navigating to Player so it gets the
  // show-level IMDb ID instead of the episode-level one.
  var _show = {};

  var _isLoaded = false;

  var _img = "";
  late Future<void> _future;

  var _isAsset = false;

  List<List<Color>> _maincolor = [];

  List<Future<List<Color>>> _colors = [];

  Color _color = Colors.white;

  var _name = "";

  var dio = Dio();

  Future getEpisode() async {
    _name = this.widget.name.toString();
    var id = this.widget.id;
    var sid = this.widget.sid;
    var eid = this.widget.eid;
    var isloaded = false;
    List<List<Color>> maincolors = [];
    try {
      var req = await dio.get(PREAPI +
          "/tv/$id/season/$sid/episode/$eid?api_key=57a8578601f52f3ab3457fb2545693b1&language=en-US&append_to_response=external_ids");
      if (req.statusCode == 200) {
        print(req.realUri);
        print(PREAPI +
            "/tv/$id/season/$sid/episode/$eid?api_key=57a8578601f52f3ab3457fb2545693b1&language=en-US&append_to_response=external_ids");
        HapticFeedback.lightImpact();
        _results = req.data;
        var DeviceData = await getDeviceInfo();
        Aptabase.instance.trackEvent("episode_visit", {
          "id": this.widget.id,
          "name": this.widget.name,
          "season": this.widget.sid,
          'episode': this.widget.eid,
          'data': DeviceData
        });
        if (_results['still_path'] != null &&
            _results['still_path'].toString().isNotEmpty) {
          _colors.add(colorExtractor(_results['still_path']));
          maincolors = await Future.wait(_colors);
          _color = maincolors[0][0];
          _img = posterOriginal + _results['still_path'];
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
        var reqs = await dio.get(PREAPI +
            "/tv/$id/season/$sid?api_key=57a8578601f52f3ab3457fb2545693b1&language=en-US");
        if (reqs.statusCode == 200) {
          _season = reqs.data;
          isloaded = true;
        } else {
          _isAsset = true;
          _img = "";
        }
        // Fetch the show's own IMDb ID via append_to_response=external_ids
        // on the bare /tv/$id endpoint (not the episode or season endpoint),
        // since TMDB attaches external_ids to whatever object the base
        // endpoint returns.
        var reqShow = await dio.get(PREAPI +
            "/tv/$id/external_ids?api_key=57a8578601f52f3ab3457fb2545693b1");
        print(PREAPI +
            "/tv/$id/external_ids?api_key=57a8578601f52f3ab3457fb2545693b1");
        if (reqShow.statusCode == 200) {
          _show = reqShow.data;
        }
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
      _season = _season;
      _maincolor = maincolors;
    });
  }

  @override
  void initState() {
    super.initState();
    _future = getEpisode();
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
                  /// 🎬 HEADER
                  SliverAppBar(
                    actions: [
                      /// First trailing icon
                      IconButton(
                        icon: const Icon(
                          Icons.share,
                          color: Colors.white,
                          blendMode: BlendMode.exclusion,
                        ),
                        onPressed: () async {
                          var res = await SharePlus.instance.share(ShareParams(
                            uri: Uri.parse(EPISODE_URL +
                                this.widget.id +
                                "/" +
                                this.widget.sid +
                                "/" +
                                this.widget.eid),
                          ));
                          if (res.status == ShareResultStatus.success) {
                            ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text("Thanks for Sharing")));
                          }
                        },
                      ),
                      IconButton(
                          onPressed: () {
                            Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) => Player(
                                        sts: "tv",
                                        id: this.widget.id,
                                        season: this.widget.sid,
                                        episode: this.widget.eid,
                                        ImdbID: _show['imdb_id'])));
                          },
                          icon: Icon(
                            Icons.play_circle,
                            blendMode: BlendMode.exclusion,
                          ))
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
                              _results['name'] ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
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
                              begin: Alignment.bottomCenter,
                              // start point
                              end: Alignment.topCenter,
                              tileMode: TileMode.mirror,
                              // end point
                              colors: [
                                _maincolor[0][0], // start color

                                Colors.transparent, // end color
                              ],
                            ),
                          ),
                        )
                      ],
                    ),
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
                          const SizedBox(width: 12),
                          Container(
                            margin: EdgeInsets.all(8),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                                color: Colors.white54,
                                borderRadius:
                                    BorderRadius.all(Radius.circular(20))),
                            child: Text(
                              "S${_results['season_number'].toString().padLeft(2, '0')}E${_results['episode_number'].toString().padLeft(2, '0')}",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: _maincolor[0][1],
                              ),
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
                              _results['air_date'],
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: _maincolor[0][1],
                              ),
                            ),
                          ),
                          if (_results['runtime'] != null)
                            Container(
                              margin: EdgeInsets.all(8),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                  color: Colors.white54,
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(20))),
                              child: Text(
                                inttominute(_results['runtime']),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: _maincolor[0][1],
                                ),
                              ),
                            ),
                          if (_results['vote_count'] != null)
                            Container(
                              margin: EdgeInsets.all(8),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                  color: Colors.white54,
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(20))),
                              child: Text(
                                _results['vote_count'] > 1
                                    ? formatNumbers(_results['vote_count']) +
                                        " Voters"
                                    : _results['vote_count'].toString() +
                                        " Voter",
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

                  /// 👥 CREW
                  if ((_results['crew'] as List?)?.isNotEmpty ?? false)
                    SliverToBoxAdapter(
                      child: sectionTitle("Crew (" +
                          List.from(_results['crew']).length.toString() +
                          ")"),
                    ),

                  if ((_results['crew'] as List?)?.isNotEmpty ?? false)
                    SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final crew = _results['crew'][index];
                          return personTile(
                              name: crew['name'],
                              role: crew['job'],
                              image: crew['profile_path'] != null
                                  ? PREPOSTER92 + crew['profile_path']
                                  : "https://i.ibb.co/tDjzPmz/male.png",
                              context: context,
                              id: crew['id'].toString());
                        },
                        childCount: _results['crew'].length,
                      ),
                    ),

                  /// 🌟 GUEST STARS
                  if ((_results['guest_stars'] as List?)?.isNotEmpty ?? false)
                    SliverToBoxAdapter(
                      child: sectionTitle("Guest Stars (" +
                          List.from(_results['guest_stars']).length.toString() +
                          ")"),
                    ),

                  if ((_results['guest_stars'] as List?)?.isNotEmpty ?? false)
                    SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final guest = _results['guest_stars'][index];
                          return personTile(
                              name: guest['name'],
                              role: guest['character'],
                              image: guest['profile_path'] != null
                                  ? PREPOSTER92 + guest['profile_path']
                                  : "https://i.ibb.co/tDjzPmz/male.png",
                              context: context,
                              id: guest['id'].toString(),
                              department: guest['known_for_department']);
                        },
                        childCount: _results['guest_stars'].length,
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
