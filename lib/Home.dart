import 'package:animations/animations.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:glass_kit/glass_kit.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:palette_generator/palette_generator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:showcaseview/showcaseview.dart';
import 'package:valyriashowtimes/Functions.dart';
import 'package:valyriashowtimes/WidgetDataService.dart';
import 'package:valyriashowtimes/updater.dart';

import 'FullLister.dart';
import 'Loader.dart';
import 'main.dart';

class HomeL extends StatefulWidget {
  static String WELCOME = """Welcome.
Millions of Movies, TV Shows and Actors to Discover, Explore Now.""";

  @override
  State<HomeL> createState() => _HomeLState();
}

class WidgetItem {
  final String text;
  final String imageUrl;
  final String desc;

  WidgetItem({required this.text, required this.imageUrl, required this.desc});

  Map<String, dynamic> toJson() {
    return {
      'text': text,
      'imageUrl': imageUrl,
      'desc': desc,
    };
  }

  factory WidgetItem.fromJson(Map<String, dynamic> json) {
    return WidgetItem(
      text: json['text'] ?? '',
      imageUrl: json['imageUrl'] ?? '',
      desc: json['desc'] ?? '',
    );
  }
}

class _HomeLState extends State<HomeL> with AutomaticKeepAliveClientMixin {
  var _background = BACKHOLDER;

  // Default to BACKHOLDER initially
  var _mainColor = Color(0xff111111);

  var _ActResults = [];

  var _TrendResults = [];

  var _isLoadingMain = true;
  final actCont = ScrollController();
  var results = [];
  GlobalKey _two = GlobalKey();
  GlobalKey _three = GlobalKey();
  var isfirsttime = false;
  final CarouselSliderController _controller = CarouselSliderController();

  Future<List<Color>> colorExtractor(String url) async {
    final PaletteGenerator paletteGenerator =
        await PaletteGenerator.fromImageProvider(
      NetworkImage(PREPOSTER45 + url),
      maximumColorCount: 10,
    );

    return [
      paletteGenerator.dominantColor!.color,
      paletteGenerator.dominantColor!.bodyTextColor
    ];
  }

  var dio = Dio();

  var TRresults = {};

  final ValueNotifier<List<dynamic>> Quotes = ValueNotifier<List<dynamic>>([]);

  Future getTrend() async {
    var quoteReq = await dio.get("https://quotes.alakhpc.com/quotes/1");
    if (quoteReq.statusCode == 200 && quoteReq.data.length > 0) {
      var Quote = quoteReq.data;
      Quotes.value = [
        Quote[0]['text'].toString(),
        Quote[0]['show'].toString(),
        Quote[0]['character'].toString()
      ];
    }
    var res = await dio.get(
        '$PREAPI/trending/all/day?api_key=57a8578601f52f3ab3457fb2545693b1&page=$PAGE&include_adult=false');
    if (res.statusCode == 200) {
      var jsonRes = res.data;
      var TRresults = jsonRes['results'];
      var backdrop = TRresults[0]['poster_path'];
      var backGround = "$PREPOSTER45$backdrop";
      if (backdrop == null) {
        backGround =
            "https://i.ibb.co/5h6pQxbX/full-frame-shot-wall-1605434-42666.avif";
      }

      List<WidgetItem> widgetItems = [];

      for (int i = 0; i < 7; i++) {
        var item = TRresults[i];
        widgetItems.add(WidgetItem(
            text: item['original_name'] ??
                item['original_title'] ??
                item['name'] ??
                'Unknown Title',
            imageUrl: item['poster_path'] != null
                ? PREPOSTER92 + item['poster_path']
                : DEF_POSTER,
            desc: item['overview'] ?? "no Description"));
      }
      // Use the static method
      await WidgetDataService.addWidgetItem(widgetItems);

      // Show success message
      print("✅ ${widgetItems.length} items added to widget!");
      setState(() {
        _TrendResults = TRresults;
        _isLoadingMain = false;
        _background = backGround;
      });

      final PaletteGenerator paletteGenerator =
          await PaletteGenerator.fromImageProvider(
        NetworkImage(backGround),
        maximumColorCount: 10,
      );
    }
  }

  Future<bool> isFirstTimeUser() async {
    final prefs = await SharedPreferences.getInstance();
    final isFirstTime = prefs.getBool("isFirstTime") ?? true;
    setState(() {
      isfirsttime = isFirstTime;
    });
    if (isFirstTime) {
      // await prefs.setBool("isFirstTime", false);
    }
    return isFirstTime;
  }

  void trendActors() async {
    var res = await dio.get(
        "$PREAPI/person/popular?api_key=57a8578601f52f3ab3457fb2545693b1&language=en-US");

    if (res.statusCode == 200) {
      var jsonRes = res.data;

      setState(() {
        results = jsonRes['results'];
        _ActResults = results;
      });
    }
  }

  @override
  void initState() {
    super.initState();

    getTrend();
    trendActors();

// load();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => checkForUpdates(context));
  }

  Container titleContainer(txt, context,
      {data = "", media_type = "", id = ""}) {
    return Container(
      margin: EdgeInsets.all(20),
      child: GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => Fulllister(
                        type: txt,
                        data: data,
                        media_type: media_type,
                        id: id,
                        isHome: true,
                      )),
            );
          },
          child: FakeGlass(
            shape: LiquidRoundedSuperellipse(
              borderRadius: 20,
            ),
            settings:
                const LiquidGlassSettings(saturation: 3, ambientStrength: 20),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    txt,
                    textAlign: TextAlign.center,
                    style: mainTitleStyle,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Icon(
                      Icons.open_in_new_rounded,
                      color: Color(0xffdedede),
                      blendMode: BlendMode.exclusion,
                      size: 18,
                    ),
                  )
                ],
              ),
            ),
          )),
    );
  }

  Tritems() {
    late List<Widget> items = [];
    for (var i = 0; i < TRresults.length; i++) {
      items.add(Container(
        child: CachedNetworkImage(
            imageUrl: PREPOSTER300 + TRresults[i]['poster_path']),
      ));
    }
    return items;
  }

  Widget pageList(type, BuildContext context) {
    Future<List> listerFuture = pageListF(type, context);
    switch (type) {
      case "mostpopulartvshows":
      case "airing":
        type = "tv";
        break;
      case "mostpopularmovies":
      case "upcomingmovies":
        type = "movie";
        break;
    }
    return FutureBuilder<List>(
      future: listerFuture,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final list = snapshot.data!;
        return Container(
          margin: contentMargin,
          child: FakeGlass(
            shape: LiquidRoundedSuperellipse(
              borderRadius: 20,
            ),
            settings:
                const LiquidGlassSettings(saturation: 3, ambientStrength: 20),
            child: SizedBox(
              width: MediaQuery.of(context).size.width,
              height: 370,
              child: ListView.builder(
                controller: actCont,
                physics: const BouncingScrollPhysics(),
                itemCount: list.length,
                itemBuilder: (context, i) {
                  return OpenContainer(
                    openBuilder: (context, action) {
                      return ROUTER(list[i]['id'].toString(), type);
                    },
                    closedColor: Colors.transparent,
                    closedBuilder: (context, action) {
                      return FittedBox(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 70,
                              height: 100,
                              margin: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: CachedNetworkImage(
                                width: 70,
                                height: 100,
                                fadeInDuration:
                                    const Duration(milliseconds: 500),
                                placeholder: (context, url) =>
                                    Image.asset("assets/loading.png"),
                                imageUrl: list[i]['profile_path'] != null
                                    ? PREPOSTER154 + list[i]['profile_path']
                                    : list[i]['poster_path'] != null
                                        ? PREPOSTER154 + list[i]['poster_path']
                                        : "",
                                errorWidget: (context, url, error) =>
                                    Image.asset("assets/nonetwork.png"),
                                fit: BoxFit.fill,
                              ),
                            ),
                            Container(
                              width: 230,
                              margin: const EdgeInsets.only(top: 10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    list[i]['original_name'] ??
                                        list[i]['original_title'] ??
                                        list[i]['name'],
                                    overflow: TextOverflow.ellipsis,
                                    style: titleTextStyle(),
                                    maxLines: 1,
                                  ),
                                  Text(
                                    list[i]['known_for'] != null
                                        ? KnowIn(list[i]["known_for"])
                                        : list[i]['overview'] ?? '',
                                    maxLines: 3,
                                    softWrap: true,
                                    overflow: TextOverflow.ellipsis,
                                    style: subtitleStyleList(),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Future<List> pageListF(type, context) async {
    var url = "";
    switch (type) {
      case "airing":
        url = PREAPI +
            "/tv/airing_today?api_key=57a8578601f52f3ab3457fb2545693b1&language=en-US";

        break;
      case "upcomingmovies":
        url = PREAPI +
            "/movie/upcoming?api_key=57a8578601f52f3ab3457fb2545693b1&language=en-US";

        break;
      case "mostpopularmovies":
        url = PREAPI +
            "/discover/movie?api_key=57a8578601f52f3ab3457fb2545693b1&language=en-US&sort_by=popularity.desc&include_video=false&with_watch_monetization_types=flatrate";
        break;
      case "mostpopulartvshows":
        url = PREAPI +
            "/discover/tv?api_key=57a8578601f52f3ab3457fb2545693b1&language=en-US&sort_by=popularity.desc&include_video=false&with_watch_monetization_types=flatrate";
        break;
    }
    var httpReq = await dio.get(url);

    if (httpReq.statusCode == 200) {
      var jsonRes = httpReq.data;
      var results = jsonRes['results'];
      return results;
    } else {
      return [0];
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    isFirstTimeUser();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return !_isLoadingMain
        ? ShowCaseWidget(builder: (BuildContext context) {
            if (isfirsttime) {
              WidgetsBinding.instance.addPostFrameCallback(
                  (_) => ShowCaseWidget.of(context).startShowCase([_two]));
            }

            return Scaffold(
                body: Stack(fit: StackFit.expand, children: [
              CachedNetworkImage(
                imageUrl: _background,
                placeholder: (context, url) => Image.asset(
                  BACKHOLDER,
                  fit: BoxFit.fill,
                ),
                errorWidget: (context, url, error) => Icon(Icons.error),
                fit: BoxFit.fill,
              ),
              GlassContainer(
                padding: EdgeInsets.all(10),
                borderWidth: 0,
                borderColor: Colors.transparent,
                color: Color(0x33999999),
                gradient: const LinearGradient(
                  colors: [Color(0x33FEFEFE), Color(0x33dedede)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                blur: 15.0,
                isFrostedGlass: false,
                alignment: Alignment.center,
                frostedOpacity: 0.5,
                margin: const EdgeInsets.only(top: 8),
                child: SingleChildScrollView(
                  physics: BouncingScrollPhysics(),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _TrendResults.length > 0
                          ? SizedBox(
                              child: Showcase(
                                key: _two,
                                disposeOnTap: true,
                                onTargetClick: () {
                                  ShowCaseWidget.of(context).dismiss();
                                  setState(() {
                                    isfirsttime = false;
                                  });
                                },
                                description:
                                    'Trending Movies and Tv Shows Around the World',
                                title: "Trending Section",
                                blurValue: 0.5,
                                titlePadding: EdgeInsets.all(20),
                                tooltipBackgroundColor: Theme.of(context)
                                    .colorScheme
                                    .inversePrimary,
                                textColor: Colors.white,
                                child: CarouselSlider.builder(
                                  itemCount: _TrendResults.length,
                                  itemBuilder: (BuildContext context, int i,
                                          int pageViewIndex) =>
                                      OpenContainer(
                                          closedShape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(16),
                                          ),
                                          openBuilder: (context, action) {
                                            return ROUTER(
                                                _TrendResults[i]['id']
                                                    .toString(),
                                                _TrendResults[i]['media_type']);
                                          },
                                          transitionDuration:
                                              Duration(milliseconds: 500),
                                          closedBuilder: (context, action) {
                                            return FittedBox(
                                              fit: BoxFit.cover,
                                              child: Container(
                                                  clipBehavior: Clip.hardEdge,
                                                  decoration: BoxDecoration(
                                                      borderRadius:
                                                          BorderRadius.all(
                                                              Radius.circular(
                                                                  10))),
                                                  child: _TrendResults[i]
                                                              ['poster_path'] !=
                                                          null
                                                      ? CachedNetworkImage(
                                                          imageUrl: PREPOSTER300 +
                                                              _TrendResults[i][
                                                                  'poster_path'])
                                                      : Image.asset(
                                                          "assets/defposter.jpg")),
                                            );
                                          }),
                                  options: CarouselOptions(
                                    height: 400,
                                    aspectRatio: 16 / 9,
                                    viewportFraction: 0.8,
                                    initialPage: 0,
                                    enableInfiniteScroll: true,
                                    reverse: false,
                                    autoPlay: true,
                                    autoPlayInterval: Duration(seconds: 3),
                                    autoPlayAnimationDuration:
                                        Duration(milliseconds: 800),
                                    autoPlayCurve: Curves.fastOutSlowIn,
                                    enlargeCenterPage: true,
                                    enlargeFactor: 0.3,
                                    scrollDirection: Axis.horizontal,
                                  ),
                                ),
                              ),
                            )
                          : Text(""),
                      SizedBox(
                        height: 20,
                      ),
                      Container(
                        margin: contentMargin,
                        child: FakeGlass(
                          shape: LiquidRoundedSuperellipse(
                            borderRadius: 20,
                          ),
                          settings: const LiquidGlassSettings(
                              saturation: 3, ambientStrength: 20),
                          child: Container(
                            margin: EdgeInsets.fromLTRB(10, 10, 10, 20),
                            padding: EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              borderRadius:
                                  BorderRadius.all(Radius.circular(20)),
                            ),
                            width: MediaQuery.of(context).size.width,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.start,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              mainAxisSize: MainAxisSize.max,
                              children: [
                                ValueListenableBuilder<List<dynamic>>(
                                  valueListenable: Quotes,
                                  builder: (context, value, child) {
                                    return value.length > 0
                                        ? Column(
                                            children: [
                                              Text(
                                                value[1],
                                                textAlign: TextAlign.center,
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 20,
                                                  fontFamily: "sam700",
                                                ),
                                              ),
                                              Text(
                                                value[2],
                                                style: TextStyle(
                                                    fontSize: 15,
                                                    color: Colors.white),
                                              ),
                                              Text(
                                                value[0],
                                                textAlign: TextAlign.center,
                                                style: TextStyle(
                                                    color: Colors.white),
                                              )
                                            ],
                                          )
                                        : Text("");
                                  },
                                )
                              ],
                            ),
                          ),
                        ),
                      ),
                      titleContainer("Trending Actors", context),
                      Container(
                        margin: contentMargin,
                        child: FakeGlass(
                          shape: LiquidRoundedSuperellipse(
                            borderRadius: 20,
                          ),
                          settings: const LiquidGlassSettings(
                              saturation: 3, ambientStrength: 20),
                          child: FittedBox(
                            child: Container(
                              width: MediaQuery.of(context).size.width,
                              height: 370,
                              decoration: BoxDecoration(
                                borderRadius: borderRadius,
                              ),
                              child: ListView.builder(
                                controller: actCont,
                                physics: BouncingScrollPhysics(),
                                itemCount: _ActResults.length,
                                itemBuilder: (context, i) {
                                  return OpenContainer(
                                    openBuilder: (context, action) {
                                      return ROUTER(
                                        _ActResults[i]['id'].toString(),
                                        "person",
                                      );
                                    },
                                    closedColor:
                                        Color(0x00ffffff).withOpacity(0),
                                    closedShape: i == 0
                                        ? RoundedRectangleBorder(
                                            side: BorderSide(
                                                color: Colors.transparent),
                                            borderRadius: BorderRadius.only(
                                              topLeft: Radius.circular(20),
                                              topRight: Radius.circular(20),
                                            ),
                                          )
                                        : i == _ActResults.length - 1
                                            ? RoundedRectangleBorder(
                                                side: BorderSide(
                                                    color: Colors.transparent),
                                                borderRadius: BorderRadius.only(
                                                  bottomRight:
                                                      Radius.circular(20),
                                                  bottomLeft:
                                                      Radius.circular(20),
                                                ),
                                              )
                                            : RoundedRectangleBorder(),
                                    closedBuilder: (context, action) {
                                      return Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.start,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.max,
                                        children: [
                                          Container(
                                              width: 70,
                                              height: 100,
                                              margin: EdgeInsets.all(10),
                                              decoration: BoxDecoration(
                                                borderRadius: BorderRadius.all(
                                                    Radius.circular(12)),
                                              ),
                                              clipBehavior: Clip.antiAlias,
                                              child: _ActResults[i]
                                                          ['profile_path'] !=
                                                      null
                                                  ? CachedNetworkImage(
                                                      width: 70,
                                                      height: 100,
                                                      fadeInDuration: Duration(
                                                          milliseconds: 500),
                                                      placeholder: (context,
                                                              url) =>
                                                          Image.asset(
                                                              "assets/loading.png"),
                                                      imageUrl: PREPOSTER300 +
                                                          _ActResults[i]
                                                              ['profile_path'],
                                                      errorWidget: (context,
                                                              url, error) =>
                                                          Image.asset(
                                                              "assets/non.jpg"),
                                                      fit: BoxFit.fill,
                                                    )
                                                  : Image.asset(_ActResults[i]
                                                              ['gender'] ==
                                                          2
                                                      ? "assets/male.png"
                                                      : _ActResults[i]
                                                                  ['gender'] ==
                                                              1
                                                          ? "assets/female.png"
                                                          : "assets/non.jpg")),
                                          Container(
                                            width: 230,
                                            margin: EdgeInsets.only(top: 10),
                                            child: Column(
                                              mainAxisSize: MainAxisSize.max,
                                              mainAxisAlignment:
                                                  MainAxisAlignment.start,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  _ActResults[i]['name'],
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: titleTextStyle(),
                                                  maxLines: 1,
                                                ),
                                                Text(
                                                  KnowIn(_ActResults[i]
                                                      ["known_for"]),
                                                  maxLines: 5,
                                                  softWrap: true,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: subtitleStyleList(),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      );
                                    },
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                      titleContainer("Airing Today", context),
                      pageList("airing", context),
                      titleContainer("Upcoming Movies", context),
                      pageList("upcomingmovies", context),
                      titleContainer("Most Popular Movies", context),
                      pageList("mostpopularmovies", context),
                      titleContainer("Most Popular TV Shows", context),
                      pageList("mostpopulartvshows", context)
                    ],
                  ),
                ),
              ),
              Positioned(
                height: 150,
                top: 0,
                left: 0,
                width: MediaQuery.of(context).size.width,
                child: Container(
                  clipBehavior: Clip.hardEdge,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Theme.of(context).colorScheme.inversePrimary,
                        Colors.transparent
                      ], // Customize gradient colors
                    ),
                  ),
                ),
              ),
            ]));
          })
        : Loader();
  }

  @override
  bool get wantKeepAlive => true; // This preserves the state
}
