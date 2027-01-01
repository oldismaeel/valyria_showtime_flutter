import 'dart:async';

import 'package:aptabase_flutter/aptabase_flutter.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:hive/hive.dart';
import 'package:lottie/lottie.dart';
import 'package:share_plus/share_plus.dart';
import 'package:valyriashowtimes/DMovie.dart';
import 'package:valyriashowtimes/DTV.dart';

import 'DataModel.dart';
import 'Functions.dart';
import 'Grids.dart';
import 'Loader.dart';
import 'main.dart';

var INFOS = ["birthday", "known_for_department", "deathday", "place_of_birth"];

class Person extends StatefulWidget {
  final String ID;
  final String media_type;

  Person({
    Key? key,
    required this.ID,
    required this.media_type,
  }) : super(key: key);

  @override
  State<Person> createState() => _PersonState();
}

class _PersonState extends State<Person> {
  var color = Color(0xffdedede);

  var img = "";

  var _results = {};

  var isAsset = false;

  var overview = "";

  var _isLoaded = false;

  var _photoUrls = [];

  var _posters = [];

  Map _datas = {};
  late Future<void> _future;

  List<List<Color>> maincolor = [];

  List<Future<List<Color>>> colors = [];

  var name = "";

  shakeitup(txt, ValueNotifier shaker) {
    Clipboard.setData(ClipboardData(text: txt));
    Fluttertoast.showToast(msg: "Copied to Clipbourd");
    shaker.value = true;
    Timer(
      Duration(seconds: 1),
      () {
        shaker.value = false;
      },
    );
  }

  Future<void> getData() async {
    try {
      var dio = Dio();
      final response = await dio.get(
          "$PREAPI/person/${widget.ID}?api_key=57a8578601f52f3ab3457fb2545693b1&language=en-US&append_to_response=external_ids,keywords,alternative_titles,aggregate_credits,videos,combined_credits,credits,recommendations,similar,images,reviews");

      if (response.statusCode == 200) {
        HapticFeedback.lightImpact();
        var results = response.data;
        _results = results;
        var DeviceData = await getDeviceInfo();
        Aptabase.instance.trackEvent("person_visit", {
          "id": this.widget.ID,
          "name": _results['name'],
          'data': DeviceData
        });

        // Sort cast by vote_average (rating) in descending order
        if (_results['combined_credits'] != null &&
            _results['combined_credits']['cast'] != null) {
          var castList = List.from(_results['combined_credits']['cast']);
          castList.sort((a, b) {
            var ratingA = a['vote_average'] ?? 0;
            var ratingB = b['vote_average'] ?? 0;
            return ratingB.compareTo(ratingA); // Descending order
          });
          _results['combined_credits']['cast'] = castList;
        }

        // Sort crew by vote_average (rating) in descending order
        if (_results['combined_credits'] != null &&
            _results['combined_credits']['crew'] != null) {
          var crewList = List.from(_results['combined_credits']['crew']);
          crewList.sort((a, b) {
            var ratingA = a['vote_average'] ?? 0;
            var ratingB = b['vote_average'] ?? 0;
            return ratingB.compareTo(ratingA); // Descending order
          });
          _results['combined_credits']['crew'] = crewList;
        }

        for (var info in INFOS) {
          if (_results[info] != null) {
            _datas[info] = _results[info];
          }
        }
        overview = _results["biography"] ?? "no Biography";

        if (_results['profile_path'] == null) {
          if (_results["gender"] == 1) {
            img = "assets/female.png";
            isAsset = true;
          } else {
            img = "assets/male.png";
            isAsset = true;
          }
        } else {
          img = PREPOSTER500 + _results['profile_path'];
          isAsset = false;
        }
        name = _results['name'];
        color = Colors.black;

        var posters = List.from(_results['images']['profiles']);
        var photosUrls = posters.map((el) => el['file_path']).toList();
        _posters = posters;
        _photoUrls = photosUrls;
        _isLoaded = true;
      } else {
        HapticFeedback.lightImpact();
        Fluttertoast.showToast(msg: "No Network Connection");
      }

      if (!X) {
        final box = Hive.box<DataModel>('history'); // فتح الصندوق

        var key = box.keys.firstWhere(
            (key) => box.get(key)!.id == this.widget.ID,
            orElse: () => null);

        deleteProduct(key);
        addProduct(DataModel(
            name: name,
            id: this.widget.ID,
            img: img,
            overview: overview,
            sts: "person"));
      }

      // await DatabaseHelper.instance
      //     .deleteItem("history", ID.toString(), 'person');
      // DatabaseHelper.instance
      //     .insertItem("history", ID.toString(), "person", name, overview, img);
    } catch (error) {
      print(error);
      HapticFeedback.lightImpact();
      HapticFeedback.lightImpact();
      HapticFeedback.lightImpact();
      Fluttertoast.showToast(msg: "No Network Connection");
    }
  }

  @override
  void initState() {
    super.initState();
    _future = getData(); // ✅ تنفذ مرة وحدة فقط
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _future,
      builder: (context, snapshot) {
        if (_isLoaded) {
          return Scaffold(
            backgroundColor: Colors.black,
            body: CustomScrollView(
              physics: BouncingScrollPhysics(),
              slivers: [
                SliverAppBar(
                  pinned: true,
                  stretch: true,
                  backgroundColor: Colors.black,
                  expandedHeight: 300,
                  actions: [
                    IconButton(
                      icon: const Icon(
                        Icons.share,
                        color: Colors.white,
                        blendMode: BlendMode.exclusion,
                      ),
                      onPressed: () async {
                        var res = await SharePlus.instance.share(ShareParams(
                          uri: Uri.parse(PERSON_URL + this.widget.ID),
                        ));
                        if (res.status == ShareResultStatus.success) {
                          ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text("Thanks for Sharing")));
                        }
                      },
                    ),
                  ],
                  iconTheme: const IconThemeData(
                    color: Colors.white,
                  ),
                  flexibleSpace: FlexibleSpaceBar(
                    title: Text(
                      _results['name'],
                      style: TextStyle(
                        foreground: Paint()
                          ..blendMode = BlendMode.exclusion
                          ..color = Colors.white,
                      ),
                    ),
                    background: GestureDetector(
                      onTap: () {
                        HapticFeedback.heavyImpact();
                        Navigator.push(
                          context,
                          PageRouteBuilder(
                            transitionDuration:
                                const Duration(milliseconds: 500),
                            pageBuilder:
                                (context, animation, secondaryAnimation) =>
                                    Grids(
                              name: _results['name'],
                              data: _photoUrls,
                            ),
                            transitionsBuilder: (context, animation,
                                secondaryAnimation, child) {
                              const begin =
                                  Offset(1.0, 0.0); // start off-screen right
                              const end = Offset.zero;
                              final tween = Tween(
                                begin: begin,
                                end: end,
                              ).chain(CurveTween(curve: Curves.easeInOut));

                              return SlideTransition(
                                position: animation.drive(tween),
                                child: child,
                              );
                            },
                          ),
                        );
                      },
                      child: PageView.builder(
                        padEnds: true,
                        itemCount: _photoUrls.length,
                        itemBuilder: (context, index) {
                          final imageUrl =
                              'https://wsrv.nl/?url=https://image.tmdb.org/t/p/w500${_posters[index]['file_path']}';
                          return CachedNetworkImage(
                            imageUrl: imageUrl,
                            fit: BoxFit.cover,
                          );
                        },
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: MediaQuery.of(context).size.width,
                          margin: EdgeInsets.all(2),
                          padding: EdgeInsets.only(left: 4, right: 4),
                          decoration: BoxDecoration(
                              color: Colors.white24,
                              borderRadius:
                                  BorderRadius.all(Radius.circular(30))),
                          child: Wrap(children: [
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
                                  Icon(Icons.theater_comedy,
                                      color: Colors.white, size: 18),
                                  const SizedBox(width: 5),
                                  Text(
                                    _results['known_for_department'],
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (_results['birthday'] != null)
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
                                    Icon(Icons.cake,
                                        color: Colors.white, size: 18),
                                    const SizedBox(width: 5),
                                    Text(
                                      _results['birthday'],
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            if (_results['place_of_birth'] != null)
                              Container(
                                margin: EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                    color: Colors.white54,
                                    borderRadius:
                                        BorderRadius.all(Radius.circular(20))),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                child: FittedBox(
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.location_on,
                                          color: Colors.white, size: 18),
                                      const SizedBox(width: 5),
                                      Text(
                                        _results['place_of_birth'],
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(width: 5),
                                    ],
                                  ),
                                ),
                              ),
                            const SizedBox(width: 12),
                            if (_results['deathday'] != null)
                              Container(
                                margin: EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                    color: Colors.white54,
                                    borderRadius:
                                        BorderRadius.all(Radius.circular(20))),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                child: Text(
                                  "Died in " + _results['deathday'],
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            const SizedBox(width: 12),
                          ]),
                        ),
                        SizedBox(
                          height: 10,
                        ),
                        // Biography
                        if (_results['biography'] != null &&
                            _results['biography'].isNotEmpty)
                          Container(
                            margin: EdgeInsets.all(2),
                            padding: EdgeInsets.all(8),
                            decoration: BoxDecoration(
                                color: Colors.white24,
                                borderRadius:
                                    BorderRadius.all(Radius.circular(20))),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Biography',
                                    style: TextStyle(
                                        fontSize: 18,
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold)),
                                SizedBox(
                                  height: 10,
                                ),
                                Text(
                                  _results['biography'],
                                  style: TextStyle(color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 16),

                        SizedBox(
                          height: 8,
                        ),
                        // External IDs
                        if (_results['external_ids'] != null)
                          Center(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ExternalIds(_results['external_ids']),
                                const SizedBox(height: 16),
                              ],
                            ),
                          ),

                        // Known For / Credits
                        if (_results['combined_credits']['cast'] != null)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              sectionTitle("Cast (" +
                                  List.from(
                                          _results['combined_credits']['cast'])
                                      .length
                                      .toString() +
                                  ")"),
                              Container(
                                decoration: BoxDecoration(
                                    color: Colors.white24,
                                    borderRadius:
                                        BorderRadius.all(Radius.circular(20))),
                                height: 550,
                                child: PageView.builder(
                                  physics: BouncingScrollPhysics(),
                                  pageSnapping: true,
                                  itemCount: List.from(
                                          _results['combined_credits']['cast'])
                                      .length,
                                  itemBuilder: (context, index) {
                                    final ep = _results['combined_credits']
                                        ['cast'][index];
                                    return SingleChildScrollView(
                                      child: GestureDetector(
                                        onTap: () {
                                          HapticFeedback.heavyImpact();
                                          Navigator.push(
                                            context,
                                            PageRouteBuilder(
                                              transitionDuration:
                                                  const Duration(
                                                      milliseconds: 500),
                                              pageBuilder: (context, animation,
                                                      secondaryAnimation) =>
                                                  ep['media_type'] == "tv"
                                                      ? DTV(
                                                          ID: ep['id']
                                                              .toString(),
                                                          media_type: 'tv')
                                                      : DMovie(
                                                          ID: ep['id']
                                                              .toString(),
                                                          media_type: 'movie'),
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
                                                  position:
                                                      animation.drive(tween),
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
                                              ep["backdrop_path"]
                                                          .toString()
                                                          .isNotEmpty &&
                                                      ep['backdrop_path'] !=
                                                          null
                                                  ? Container(
                                                      clipBehavior:
                                                          Clip.hardEdge,
                                                      decoration: BoxDecoration(
                                                          borderRadius:
                                                              BorderRadius.all(
                                                                  Radius
                                                                      .circular(
                                                                          20))),
                                                      child: CachedNetworkImage(
                                                        height: 200,
                                                        width: MediaQuery.of(
                                                                context)
                                                            .size
                                                            .width,
                                                        imageUrl:
                                                            'https://wsrv.nl/?url=https://image.tmdb.org/t/p/w780${ep["backdrop_path"]}',
                                                        fit: BoxFit.cover,
                                                        placeholder:
                                                            (context, url) =>
                                                                Container(
                                                          child: Lottie.asset(
                                                            "assets/loadingb.json",
                                                          ),
                                                          decoration: BoxDecoration(
                                                              color:
                                                                  Colors.white,
                                                              borderRadius: BorderRadius
                                                                  .all(Radius
                                                                      .circular(
                                                                          20))),
                                                        ),
                                                        errorWidget: (context,
                                                                url, error) =>
                                                            ClipRRect(
                                                          borderRadius:
                                                              BorderRadiusGeometry
                                                                  .all(Radius
                                                                      .circular(
                                                                          20)),
                                                          child: Image.asset(
                                                            "assets/bignophoto.png",
                                                            fit: BoxFit.cover,
                                                          ),
                                                        ),
                                                      ),
                                                    )
                                                  : ClipRRect(
                                                      borderRadius:
                                                          BorderRadiusGeometry
                                                              .all(Radius
                                                                  .circular(
                                                                      20)),
                                                      child: Image.asset(
                                                        "assets/bignophoto.png",
                                                        fit: BoxFit.cover,
                                                      ),
                                                    ),
                                              const SizedBox(height: 4),
                                              Wrap(
                                                alignment: WrapAlignment.start,
                                                direction: Axis.horizontal,
                                                children: [
                                                  Container(
                                                    margin: EdgeInsets.all(2),
                                                    decoration: BoxDecoration(
                                                        color: Colors.white24,
                                                        borderRadius:
                                                            BorderRadius.all(
                                                                Radius.circular(
                                                                    20))),
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 12,
                                                        vertical: 6),
                                                    child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        Icon(Icons.star,
                                                            color: Colors.white,
                                                            size: 18),
                                                        const SizedBox(
                                                            width: 5),
                                                        Text(
                                                          ep['vote_average']
                                                              .toStringAsFixed(
                                                                  1)
                                                              .toString(),
                                                          style: TextStyle(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                              color:
                                                                  Colors.white,
                                                              fontSize: 10),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  if (ep['media_type'] ==
                                                      "movie")
                                                    if (ep['release_date']
                                                            .toString()
                                                            .length >
                                                        0)
                                                      Container(
                                                        margin:
                                                            EdgeInsets.all(2),
                                                        decoration: BoxDecoration(
                                                            color:
                                                                Colors.white24,
                                                            borderRadius:
                                                                BorderRadius
                                                                    .all(Radius
                                                                        .circular(
                                                                            20))),
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                                horizontal: 12,
                                                                vertical: 6),
                                                        child: Row(
                                                          mainAxisSize:
                                                              MainAxisSize.min,
                                                          children: [
                                                            Icon(
                                                                Icons
                                                                    .date_range,
                                                                color: Colors
                                                                    .white,
                                                                size: 18),
                                                            const SizedBox(
                                                                width: 5),
                                                            Text(
                                                              ep['release_date'],
                                                              style: TextStyle(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold,
                                                                  color: Colors
                                                                      .white,
                                                                  fontSize: 10),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                  if (ep['character']
                                                          .toString()
                                                          .length >
                                                      0)
                                                    Container(
                                                      margin: EdgeInsets.all(2),
                                                      decoration: BoxDecoration(
                                                          color: Colors.white24,
                                                          borderRadius:
                                                              BorderRadius.all(
                                                                  Radius
                                                                      .circular(
                                                                          20))),
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 12,
                                                          vertical: 6),
                                                      child: Row(
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          Icon(
                                                              Icons
                                                                  .theater_comedy,
                                                              color:
                                                                  Colors.white,
                                                              size: 18),
                                                          const SizedBox(
                                                              width: 5),
                                                          Text(
                                                            "as " +
                                                                ep['character'],
                                                            style: TextStyle(
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                                color: Colors
                                                                    .white,
                                                                fontSize: 10),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  if (ep['media_type'] == "tv")
                                                    if (ep['first_air_date']
                                                            .toString()
                                                            .length >
                                                        0)
                                                      Container(
                                                        margin:
                                                            EdgeInsets.all(2),
                                                        decoration: BoxDecoration(
                                                            color:
                                                                Colors.white24,
                                                            borderRadius:
                                                                BorderRadius
                                                                    .all(Radius
                                                                        .circular(
                                                                            20))),
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                                horizontal: 12,
                                                                vertical: 6),
                                                        child: Row(
                                                          mainAxisSize:
                                                              MainAxisSize.min,
                                                          children: [
                                                            Icon(
                                                                Icons
                                                                    .date_range,
                                                                color: Colors
                                                                    .white,
                                                                size: 18),
                                                            const SizedBox(
                                                                width: 5),
                                                            Text(
                                                              ep['first_air_date'],
                                                              style: TextStyle(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold,
                                                                  color: Colors
                                                                      .white,
                                                                  fontSize: 10),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                  if (ep['media_type'] == "tv")
                                                    Container(
                                                      margin: EdgeInsets.all(2),
                                                      decoration: BoxDecoration(
                                                          color: Colors.white24,
                                                          borderRadius:
                                                              BorderRadius.all(
                                                                  Radius
                                                                      .circular(
                                                                          20))),
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 12,
                                                          vertical: 6),
                                                      child: Row(
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          Icon(Icons.tv,
                                                              color:
                                                                  Colors.white,
                                                              size: 18),
                                                          const SizedBox(
                                                              width: 5),
                                                          Text(
                                                            ep['episode_count'] >
                                                                    1
                                                                ? ep['episode_count']
                                                                        .toString() +
                                                                    " Episodes"
                                                                : ep['episode_count']
                                                                        .toString() +
                                                                    " Episode",
                                                            style: TextStyle(
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                                color: Colors
                                                                    .white,
                                                                fontSize: 10),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  if (ep['vote_count'] !=
                                                          null &&
                                                      ep['vote_count'] > 0)
                                                    Container(
                                                      margin: EdgeInsets.all(2),
                                                      decoration: BoxDecoration(
                                                          color: Colors.white24,
                                                          borderRadius:
                                                              BorderRadius.all(
                                                                  Radius
                                                                      .circular(
                                                                          20))),
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 12,
                                                          vertical: 6),
                                                      child: Text(
                                                        ep['vote_count'] > 1
                                                            ? formatNumbers(ep[
                                                                    'vote_count']) +
                                                                " Voters"
                                                            : ep['vote_count']
                                                                    .toString() +
                                                                " Voter",
                                                        style: TextStyle(
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            color: Colors.white,
                                                            fontSize: 10),
                                                      ),
                                                    ),
                                                  if (ep['original_language'] !=
                                                          null &&
                                                      ep['original_language']
                                                          .toString()
                                                          .isNotEmpty)
                                                    Container(
                                                      margin: EdgeInsets.all(2),
                                                      decoration: BoxDecoration(
                                                          color: Colors.white24,
                                                          borderRadius:
                                                              BorderRadius.all(
                                                                  Radius
                                                                      .circular(
                                                                          20))),
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 12,
                                                          vertical: 6),
                                                      child: Row(
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          Icon(Icons.language,
                                                              color:
                                                                  Colors.white,
                                                              size: 18),
                                                          const SizedBox(
                                                              width: 5),
                                                          Text(
                                                            ep['original_language'],
                                                            style: TextStyle(
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                                color: Colors
                                                                    .white,
                                                                fontSize: 10),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                ],
                                              ),
                                              SizedBox(
                                                height: 5,
                                              ),
                                              Text(
                                                textAlign: TextAlign.left,
                                                maxLines: 1,
                                                (ep['media_type'] == "tv"
                                                    ? ep["original_name"]
                                                    : ep['original_title']),
                                                style: const TextStyle(
                                                  fontSize: 14,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.white,
                                                ),
                                              ),
                                              SizedBox(
                                                height: 5,
                                              ),
                                              if (ep['overview']
                                                      .toString()
                                                      .isNotEmpty &&
                                                  ep['overview'] != null)
                                                Container(
                                                  margin: EdgeInsets.all(2),
                                                  padding: EdgeInsets.all(8),
                                                  decoration: BoxDecoration(
                                                      color: Colors.white24,
                                                      borderRadius:
                                                          BorderRadius.all(
                                                              Radius.circular(
                                                                  20))),
                                                  child: Text(
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    maxLines: 6,
                                                    ep['overview'],
                                                    style: TextStyle(
                                                        color: Colors.white),
                                                  ),
                                                )
                                            ],
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),

                        SizedBox(
                          height: 12,
                        ),
                        if (_results['combined_credits']['crew'] != null &&
                            List.from(_results['combined_credits']['crew'])
                                .isNotEmpty)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              sectionTitle("Crew (" +
                                  List.from(
                                          _results['combined_credits']['crew'])
                                      .length
                                      .toString() +
                                  ")"),
                              Container(
                                decoration: BoxDecoration(
                                    color: Colors.white24,
                                    borderRadius:
                                        BorderRadius.all(Radius.circular(20))),
                                height: 550,
                                child: PageView.builder(
                                  physics: BouncingScrollPhysics(),
                                  pageSnapping: true,
                                  itemCount: List.from(
                                          _results['combined_credits']['crew'])
                                      .length,
                                  itemBuilder: (context, index) {
                                    final ep = _results['combined_credits']
                                        ['crew'][index];
                                    return SingleChildScrollView(
                                      child: GestureDetector(
                                        onTap: () {
                                          HapticFeedback.heavyImpact();
                                          Navigator.push(
                                            context,
                                            PageRouteBuilder(
                                              transitionDuration:
                                                  const Duration(
                                                      milliseconds: 500),
                                              pageBuilder: (context, animation,
                                                      secondaryAnimation) =>
                                                  ep['media_type'] == "tv"
                                                      ? DTV(
                                                          ID: ep['id']
                                                              .toString(),
                                                          media_type: 'tv')
                                                      : DMovie(
                                                          ID: ep['id']
                                                              .toString(),
                                                          media_type: 'movie'),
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
                                                  position:
                                                      animation.drive(tween),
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
                                              ep['backdrop_path']
                                                          .toString()
                                                          .isNotEmpty &&
                                                      ep['backdrop_path'] !=
                                                          null
                                                  ? Container(
                                                      clipBehavior:
                                                          Clip.hardEdge,
                                                      decoration: BoxDecoration(
                                                          borderRadius:
                                                              BorderRadius.all(
                                                                  Radius
                                                                      .circular(
                                                                          20))),
                                                      child: CachedNetworkImage(
                                                        height: 200,
                                                        width: MediaQuery.of(
                                                                context)
                                                            .size
                                                            .width,
                                                        imageUrl:
                                                            'https://wsrv.nl/?url=https://image.tmdb.org/t/p/w780${ep["backdrop_path"]}',
                                                        fit: BoxFit.cover,
                                                        placeholder:
                                                            (context, url) =>
                                                                Container(
                                                          child: Lottie.asset(
                                                              "assets/loadingb.json",
                                                              fit:
                                                                  BoxFit.cover),
                                                          decoration: BoxDecoration(
                                                              color:
                                                                  Colors.white,
                                                              borderRadius: BorderRadius
                                                                  .all(Radius
                                                                      .circular(
                                                                          20))),
                                                        ),
                                                        errorWidget: (context,
                                                                url, error) =>
                                                            ClipRRect(
                                                          borderRadius:
                                                              BorderRadiusGeometry
                                                                  .all(Radius
                                                                      .circular(
                                                                          20)),
                                                          child: Image.asset(
                                                            "assets/bignophoto.png",
                                                            fit: BoxFit.cover,
                                                          ),
                                                        ),
                                                      ),
                                                    )
                                                  : ClipRRect(
                                                      borderRadius:
                                                          BorderRadiusGeometry
                                                              .all(Radius
                                                                  .circular(
                                                                      20)),
                                                      child: Image.asset(
                                                        "assets/bignophoto.png",
                                                        fit: BoxFit.cover,
                                                      ),
                                                    ),
                                              const SizedBox(height: 4),
                                              Wrap(
                                                alignment: WrapAlignment.start,
                                                direction: Axis.horizontal,
                                                children: [
                                                  Container(
                                                    margin: EdgeInsets.all(2),
                                                    decoration: BoxDecoration(
                                                        color: Colors.white24,
                                                        borderRadius:
                                                            BorderRadius.all(
                                                                Radius.circular(
                                                                    20))),
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 12,
                                                        vertical: 6),
                                                    child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        Icon(Icons.star,
                                                            color: Colors.white,
                                                            size: 18),
                                                        const SizedBox(
                                                            width: 5),
                                                        Text(
                                                          ep['vote_average']
                                                              .toStringAsFixed(
                                                                  1)
                                                              .toString(),
                                                          style: TextStyle(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                              color:
                                                                  Colors.white,
                                                              fontSize: 10),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  if (ep['media_type'] ==
                                                      "movie")
                                                    if (ep['release_date']
                                                            .toString()
                                                            .length >
                                                        0)
                                                      Container(
                                                        margin:
                                                            EdgeInsets.all(2),
                                                        decoration: BoxDecoration(
                                                            color:
                                                                Colors.white24,
                                                            borderRadius:
                                                                BorderRadius
                                                                    .all(Radius
                                                                        .circular(
                                                                            20))),
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                                horizontal: 12,
                                                                vertical: 6),
                                                        child: Row(
                                                          mainAxisSize:
                                                              MainAxisSize.min,
                                                          children: [
                                                            Icon(
                                                                Icons
                                                                    .date_range,
                                                                color: Colors
                                                                    .white,
                                                                size: 18),
                                                            const SizedBox(
                                                                width: 5),
                                                            Text(
                                                              ep['release_date'],
                                                              style: TextStyle(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold,
                                                                  color: Colors
                                                                      .white,
                                                                  fontSize: 10),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                  if (ep['job']
                                                          .toString()
                                                          .length >
                                                      0)
                                                    Container(
                                                      margin: EdgeInsets.all(2),
                                                      decoration: BoxDecoration(
                                                          color: Colors.white24,
                                                          borderRadius:
                                                              BorderRadius.all(
                                                                  Radius
                                                                      .circular(
                                                                          20))),
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 12,
                                                          vertical: 6),
                                                      child: Row(
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          Icon(Icons.work,
                                                              color:
                                                                  Colors.white,
                                                              size: 18),
                                                          const SizedBox(
                                                              width: 5),
                                                          Text(
                                                            "as " + ep['job'],
                                                            style: TextStyle(
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                                color: Colors
                                                                    .white,
                                                                fontSize: 10),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  if (ep['media_type'] == "tv")
                                                    if (ep['first_air_date']
                                                            .toString()
                                                            .length >
                                                        0)
                                                      Container(
                                                        margin:
                                                            EdgeInsets.all(2),
                                                        decoration: BoxDecoration(
                                                            color:
                                                                Colors.white24,
                                                            borderRadius:
                                                                BorderRadius
                                                                    .all(Radius
                                                                        .circular(
                                                                            20))),
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                                horizontal: 12,
                                                                vertical: 6),
                                                        child: Row(
                                                          mainAxisSize:
                                                              MainAxisSize.min,
                                                          children: [
                                                            Icon(
                                                                Icons
                                                                    .date_range,
                                                                color: Colors
                                                                    .white,
                                                                size: 18),
                                                            const SizedBox(
                                                                width: 5),
                                                            Text(
                                                              ep['first_air_date'],
                                                              style: TextStyle(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold,
                                                                  color: Colors
                                                                      .white,
                                                                  fontSize: 10),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                  if (ep['media_type'] == "tv")
                                                    Container(
                                                      margin: EdgeInsets.all(2),
                                                      decoration: BoxDecoration(
                                                          color: Colors.white24,
                                                          borderRadius:
                                                              BorderRadius.all(
                                                                  Radius
                                                                      .circular(
                                                                          20))),
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 12,
                                                          vertical: 6),
                                                      child: Row(
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          Icon(Icons.tv,
                                                              color:
                                                                  Colors.white,
                                                              size: 18),
                                                          const SizedBox(
                                                              width: 5),
                                                          Text(
                                                            (ep['episode_count'] ??
                                                                        0) >
                                                                    1
                                                                ? "${ep['episode_count']} Episodes"
                                                                : "${ep['episode_count'] ?? 0} Episode",
                                                            style: TextStyle(
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                                color: Colors
                                                                    .white,
                                                                fontSize: 10),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  if (ep['vote_count'] !=
                                                          null &&
                                                      ep['vote_count'] > 0)
                                                    Container(
                                                      margin: EdgeInsets.all(2),
                                                      decoration: BoxDecoration(
                                                          color: Colors.white24,
                                                          borderRadius:
                                                              BorderRadius.all(
                                                                  Radius
                                                                      .circular(
                                                                          20))),
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 12,
                                                          vertical: 6),
                                                      child: Text(
                                                        (ep['vote_count'] ??
                                                                    0) >
                                                                1
                                                            ? formatNumbers(ep[
                                                                    'vote_count']) +
                                                                " Voters"
                                                            : ep['vote_count']
                                                                    .toString() +
                                                                " Voter",
                                                        style: TextStyle(
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            color: Colors.white,
                                                            fontSize: 10),
                                                      ),
                                                    ),
                                                  if (ep['original_language'] !=
                                                          null &&
                                                      ep['original_language']
                                                          .toString()
                                                          .isNotEmpty)
                                                    Container(
                                                      margin: EdgeInsets.all(2),
                                                      decoration: BoxDecoration(
                                                          color: Colors.white24,
                                                          borderRadius:
                                                              BorderRadius.all(
                                                                  Radius
                                                                      .circular(
                                                                          20))),
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 12,
                                                          vertical: 6),
                                                      child: Row(
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          Icon(Icons.language,
                                                              color:
                                                                  Colors.white,
                                                              size: 18),
                                                          const SizedBox(
                                                              width: 5),
                                                          Text(
                                                            ep['original_language'],
                                                            style: TextStyle(
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                                color: Colors
                                                                    .white,
                                                                fontSize: 10),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                ],
                                              ),
                                              SizedBox(
                                                height: 5,
                                              ),
                                              Text(
                                                textAlign: TextAlign.left,
                                                maxLines: 1,
                                                (ep['media_type'] == "tv"
                                                    ? ep["original_name"]
                                                    : ep['original_title']),
                                                style: const TextStyle(
                                                  fontSize: 14,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.white,
                                                ),
                                              ),
                                              SizedBox(
                                                height: 5,
                                              ),
                                              Container(
                                                margin: EdgeInsets.all(2),
                                                padding: EdgeInsets.all(8),
                                                decoration: BoxDecoration(
                                                    color: Colors.white24,
                                                    borderRadius:
                                                        BorderRadius.all(
                                                            Radius.circular(
                                                                20))),
                                                child: Text(
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  maxLines: 6,
                                                  ep['overview'],
                                                  style: TextStyle(
                                                      color: Colors.white),
                                                ),
                                              )
                                            ],
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              )
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        } else {
          return Loader();
        }
      },
    );
  }
}
