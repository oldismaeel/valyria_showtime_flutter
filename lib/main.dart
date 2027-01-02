import 'dart:io';

import 'package:animations/animations.dart';
import 'package:aptabase_flutter/aptabase_flutter.dart';
import 'package:color_shade/color_shade.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:hive_flutter/adapters.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:quick_actions/quick_actions.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shimmer/shimmer.dart';
import 'package:showcaseview/showcaseview.dart';
import 'package:valyriashowtimes/DataModel.dart';
import 'package:valyriashowtimes/Functions.dart';
import 'package:valyriashowtimes/WatchLater.dart';
import 'package:valyriashowtimes/secrets.dart';
import 'package:valyriashowtimes/theme/Theme.dart';

import 'Home.dart';
import 'Search.dart';
import 'Top.dart';
import 'Trending.dart';
import 'WidgetDataService.dart';
import 'cart.dart';

var X = false;
const DEF_MALE = "https://i.ibb.co/tDjzPmz/male.png";
const DEF_FEMALE = "https://i.ibb.co/5KDtF7d/female.png";
const DEF_POSTER = "https://i.ibb.co/RNk2Cp8/defposter.jpg";
const DEF_BACK = "https://ibb.co/jkT0CZn9";
const PREAPI = "https://api.themoviedb.org/3";
const EPISODE_URL = "https://valyria-showtime.vercel.app/Episode/";
const SEASON_URL = "https://valyria-showtime.vercel.app/Season/";
const PERSON_URL = "https://valyria-showtime.vercel.app/Actor/";
const MEDIA_URL = "https://valyria-showtime.vercel.app/Movie/";
var PAGE = 1;
var isOFFLINE = false;
const String PREPOSTER500 =
    "https://wsrv.nl/?url=https://image.tmdb.org/t/p/w500";
const String PREPOSTER45 =
    "https://wsrv.nl/?url=https://image.tmdb.org/t/p/w45";
const String PREPOSTER300 =
    "https://wsrv.nl/?url=https://image.tmdb.org/t/p/w300";
const String PREPOSTER92 =
    "https://wsrv.nl/?url=https://image.tmdb.org/t/p/w92";
const String PREPOSTER154 =
    "https://wsrv.nl/?url=https://image.tmdb.org/t/p/w154";
const String posterOriginal =
    "https://wsrv.nl/?url=https://image.tmdb.org/t/p/original";
const String BACKHOLDER = "assets/backholder.jpeg";
const FACEBOOK_BASE = "https://www.facebook.com/";
const INSTAGRAM_BASE = "https://www.instagram.com/";
const TWITTER_BASE = "https://twitter.com/";
const TIKTOK_BASE = "https://www.tiktok.com/@";
const YOUTUBE_BASE = "https://www.youtube.com/@";
const YOUTUBE_WATCH = "https://www.youtube.com/watch?v=";
const WIKI_BASE = "https://www.wikidata.org/wiki/";
const IMDB_NAME = "https://www.imdb.com/name/";
const IMDB_ID = "https://www.imdb.com/title/";
const tmdbKey = StmdbKey;
const APTABASE = SAPTABASE;
var titleMargin = EdgeInsets.fromLTRB(50, 20, 50, 20);
var mainPadd = EdgeInsets.all(20);
var grayOP = Color(0x80dedede);
var contentMargin = EdgeInsets.fromLTRB(20, 0, 20, 0);
var borderRadius = BorderRadius.all(Radius.circular(20));
var mainTitleStyle = TextStyle(
    shadows: textShadows,
    fontSize: 15,
    foreground: Paint()
      ..blendMode = BlendMode.exclusion
      ..color = Colors.white);
const List<Shadow> textShadows = [
  Shadow(
    offset: Offset(1, 0),
    blurRadius: 20,
    color: Color(0x40555555),
  ),
  Shadow(
    offset: Offset(1, 0),
    blurRadius: 20,
    color: Colors.transparent,
  ),
];

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Aptabase.init(APTABASE); // 👈 this is where you enter your App Key
  var DeviceData = await getDeviceInfo(withGps: true);
  Aptabase.instance.trackEvent("launch", {'data': DeviceData});
  await Hive.initFlutter();

  Hive.registerAdapter(DataModelAdapter());
  Hive.registerAdapter(cartAdapter());

  if (!Hive.isBoxOpen('history')) {
    await Hive.openBox<DataModel>('history');
  }
  if (!Hive.isBoxOpen('cart')) {
    await Hive.openBox<cart>('cart');
  }

  // Initialize widget data on app start
  await WidgetDataService.initializeDefaultData();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Valyria Showtime',
      theme: MyAppThemes.lightTheme,
      themeMode: ThemeMode.system,
      darkTheme: MyAppThemes.darkTheme,
      home: const MyHomePage(title: 'Valyria Showtime'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final GlobalKey _one = GlobalKey();
  var isfirsttime = false;
  var allMargin = EdgeInsets.zero;

  final List<Tab> tabs = const [
    Tab(icon: Icon(Icons.home)),
    Tab(icon: Icon(Icons.trending_up_rounded)),
    Tab(icon: Icon(Icons.star)),
    Tab(icon: Icon(Icons.search)),
  ];

  final List<Widget> widgetList = [HomeL(), Trending(), Top(), Search()];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: tabs.length, vsync: this);
    _setUpQuickActions();
    _checkAndRequestPermissions();
    _checkFirstTimeUser();
    _checkConnectivity();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _setUpQuickActions() {
    const quickActions = QuickActions();
    quickActions.initialize((shortcutType) {
      if (!mounted) return;
      _tabController.index = int.parse(shortcutType);
    });
    quickActions.setShortcutItems(const [
      ShortcutItem(
        type: '0',
        localizedTitle: 'HOME',
        localizedSubtitle: 'HOME',
        icon: 'chome',
      ),
      ShortcutItem(type: '1', localizedTitle: 'TRENDING', icon: 'ctrend'),
      ShortcutItem(type: '2', localizedTitle: 'TOP', icon: 'cstar'),
      ShortcutItem(type: '3', localizedTitle: 'SEARCH', icon: 'csearch'),
    ]);
  }

  Future<void> _checkConnectivity() async {
    final result = await Connectivity().checkConnectivity();
    isOFFLINE = result.contains(ConnectivityResult.none);
    if (isOFFLINE) {
      Fluttertoast.showToast(msg: "No Network Connection");
      HapticFeedback.mediumImpact();
    }
  }

  Future<void> _checkAndRequestPermissions() async {
    if (Platform.isAndroid) {
      final info = await DeviceInfoPlugin().androidInfo;
      // Android 13+ (SDK 33) uses photos; older versions use storage.
      if (info.version.sdkInt >= 33) {
        await Permission.photos.request();
      } else {
        await Permission.storage.request();
      }
    } else if (Platform.isIOS) {
      await Permission.photos.request();
      if (!mounted) return;
      setState(() {
        allMargin = EdgeInsets.all(MediaQuery.of(context).size.width / 4);
      });
    }
  }

  Future<void> _checkFirstTimeUser() async {
    final prefs = await SharedPreferences.getInstance();
    final isFirstTime = prefs.getBool("isFirstTime") ?? true;
    if (!mounted || !isFirstTime) return;
    setState(() => isfirsttime = true);
    await prefs.setBool("isFirstTime", false);
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
        animationDuration: const Duration(milliseconds: 200),
        length: tabs.length,
        child: ShowCaseWidget(builder: (BuildContext context) {
          if (isfirsttime) {
            isfirsttime = false;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (context.mounted) {
                ShowCaseWidget.of(context).startShowCase([_one]);
              }
            });
          }

          return Scaffold(
            floatingActionButton: Showcase(
              key: _one,
              blurValue: 0.5,
              titlePadding: EdgeInsets.all(20),
              tooltipBackgroundColor:
                  Theme.of(context).colorScheme.inversePrimary,
              textColor: Colors.white,
              disposeOnTap: true,
              onTargetClick: () => ShowCaseWidget.of(context).dismiss(),
              description: 'Save Your Movies and TV Series to Watch Later',
              child: Container(
                margin: allMargin,
                child: LiquidGlassLayer(
                  settings: LiquidGlassSettings(
                    blur: 1.0,
                    saturation: 2,
                    lightIntensity: 20,
                    glassColor: Theme.of(context).colorScheme.inversePrimary,
                    thickness: 20,
                    refractiveIndex: 8,
                    lightAngle: 5,
                    ambientStrength: 50,
                  ),
                  child: LiquidStretch(
                    stretch: 0.9,
                    hitTestBehavior: HitTestBehavior.translucent,
                    interactionScale: 1.2,
                    child: LiquidGlass(
                      shape: LiquidRoundedSuperellipse(borderRadius: 20),
                      child: OpenContainer(
                        closedColor: Colors.transparent,
                        closedShape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.all(Radius.circular(20))),
                        closedElevation: 100,
                        closedBuilder: (context, action) {
                          return FloatingActionButton.extended(
                            backgroundColor: Colors.transparent,
                            tooltip: "Save What you Want to Watch Later",
                            onPressed: action,
                            label: Text("Watch Later"),
                            icon: Icon(Icons.list),
                          );
                        },
                        openBuilder: (context, action) => Watchlater(),
                        transitionDuration: Duration(milliseconds: 500),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            appBar: AppBar(
              backgroundColor: Theme.of(context).colorScheme.inversePrimary,
              title: Shimmer.fromColors(
                baseColor: Color(0xfffefefe),
                highlightColor:
                    Theme.of(context).colorScheme.inversePrimary.shade500,
                child: Text(
                  widget.title,
                  style: TextStyle(color: Colors.white, fontFamily: "pacific"),
                ),
              ),
              bottom: TabBar(
                physics: BouncingScrollPhysics(),
                automaticIndicatorColorAdjustment: true,
                indicatorColor: Theme.of(context).colorScheme.secondary,
                labelColor: Theme.of(context).colorScheme.secondary,
                indicatorSize: TabBarIndicatorSize.tab,
                indicatorWeight: 1,
                unselectedLabelColor: Colors.white,
                dividerColor: Colors.transparent,
                tabs: tabs,
                controller: _tabController,
              ),
            ),
            body: TabBarView(
              physics: BouncingScrollPhysics(),
              dragStartBehavior: DragStartBehavior.start,
              controller: _tabController,
              children: widgetList,
            ),
          );
        }));
  }
}
