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
import 'package:valyriashowtimes/theme/Theme.dart';

import 'Home.dart';
import 'Search.dart';
import 'Top.dart';
import 'Trending.dart';
import 'WidgetDataService.dart';
import 'cart.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Aptabase.init(
      "A-EU-8731513846"); // 👈 this is where you enter your App Key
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

  runApp(MyApp());
}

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
  var _index = 0;
  late TabController _tabController;
  GlobalKey _one = GlobalKey();
  GlobalKey _widgetShowcaseKey = GlobalKey();
  var isfirsttime = false;
  var allMargin = EdgeInsets.all(0);

  // List<WidgetItem> _widgetItems = [];

  Future<void> _checkConnectivity() async {
    var result = await Connectivity().checkConnectivity();
    if (result.contains(ConnectivityResult.wifi) ||
        result.contains(ConnectivityResult.mobile)) {
      isOFFLINE = false;
    } else if (result.contains(ConnectivityResult.none)) {
      isOFFLINE = true;
      Fluttertoast.showToast(msg: "No Network Connection");
      HapticFeedback.mediumImpact();
    }
  }

  Future<bool> checkAndRequestPermissions({required bool skipIfExists}) async {
    if (!Platform.isAndroid && !Platform.isIOS) {
      return false;
    }

    if (Platform.isAndroid) {
      final deviceInfo = await DeviceInfoPlugin().androidInfo;
      final sdkInt = deviceInfo.version.sdkInt;

      var p = await Permission.photos.request();
      if (p.isDenied) {
        Permission.storage.request();
      }
    } else if (Platform.isIOS) {
      return skipIfExists
          ? await Permission.photos.request().isGranted
          : await Permission.photosAddOnly.request().isGranted;
    }
    var margin = EdgeInsets.all(0);
    if (Platform.isAndroid) {
      margin = EdgeInsets.all(0);
    } else {
      margin = EdgeInsets.all(MediaQuery.of(context).size.width / 4);
    }
    setState(() {
      allMargin = margin;
    });
    return false;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    isFirstTimeUser();
    // _loadWidgetItems();
  }

  // Future<void> _loadWidgetItems() async {
  //   final items = await WidgetDataService.getWidgetData();
  //   setState(() {
  //     _widgetItems = items;
  //   });
  // }
  //
  // Future<void> _addWidgetItem(String text, String imageUrl) async {
  //   final newItem = WidgetItem(text: text, imageUrl: imageUrl);
  //   setState(() {
  //     _widgetItems.add(newItem);
  //   });
  //
  //   await WidgetDataService.saveWidgetData(_widgetItems);
  //   await WidgetDataService.updateWidgetDataInPrefs(_widgetItems);
  //
  //   Fluttertoast.showToast(msg: "Item added to widget!");
  // }
  //
  // Future<void> _removeWidgetItem(int index) async {
  //   if (index >= 0 && index < _widgetItems.length) {
  //     setState(() {
  //       _widgetItems.removeAt(index);
  //     });
  //
  //     await WidgetDataService.saveWidgetData(_widgetItems);
  //     await WidgetDataService.updateWidgetDataInPrefs(_widgetItems);
  //
  //     Fluttertoast.showToast(msg: "Item removed from widget!");
  //   }
  // }

  List<Tab> tabs = [
    Tab(icon: Icon(Icons.home)),
    Tab(icon: Icon(Icons.trending_up_rounded)),
    Tab(icon: Icon(Icons.star)),
    Tab(icon: Icon(Icons.search)),
  ];

  List<Widget> widgetList = [HomeL(), Trending(), Top(), Search()];

  Future<bool> isFirstTimeUser() async {
    final prefs = await SharedPreferences.getInstance();
    final isFirstTime = prefs.getBool("isFirstTime") ?? true;
    setState(() {
      isfirsttime = isFirstTime;
    });
    prefs.setBool("isFirstTime", isFirstTime);
    return isFirstTime;
  }

  @override
  void initState() {
    checkAndRequestPermissions(skipIfExists: true);

    final QuickActions quickActions = const QuickActions();
    quickActions.initialize((shortcutType) {
      setState(() {
        _index = int.parse(shortcutType);
      });
      _tabController.index = int.parse(shortcutType);
    });

    quickActions.setShortcutItems(<ShortcutItem>[
      const ShortcutItem(
        type: '0',
        localizedTitle: 'HOME',
        localizedSubtitle: "HOME",
        icon: "@drawable/chome",
      ),
      const ShortcutItem(
        type: '1',
        localizedTitle: 'TRENDING',
        icon: '@drawable/ctrend',
      ),
      const ShortcutItem(
          type: "2", localizedTitle: "TOP", icon: "@drawable/cstar"),
      const ShortcutItem(
          type: "3", localizedTitle: "SEARCH", icon: "@drawable/csearch"),
    ]).then((void _) {});

    _tabController = TabController(length: tabs.length, vsync: this);

    super.initState();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _checkConnectivity();
    return DefaultTabController(
        initialIndex: 0,
        animationDuration: Duration(milliseconds: 200),
        length: tabs.length,
        child: ShowCaseWidget(builder: (BuildContext context) {
          if (isfirsttime) {
            WidgetsBinding.instance.addPostFrameCallback((_) =>
                ShowCaseWidget.of(context)
                    .startShowCase([_one, _widgetShowcaseKey]));
          }

          return Scaffold(
            floatingActionButton: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // WIDGET MANAGEMENT BUTTON
                // Showcase(
                //   key: _widgetShowcaseKey,
                //   blurValue: 0.5,
                //   titlePadding: EdgeInsets.all(20),
                //   tooltipBackgroundColor:
                //       Theme.of(context).colorScheme.inversePrimary,
                //   textColor: Colors.white,
                //   disposeOnTap: true,
                //   onTargetClick: () {
                //     ShowCaseWidget.of(context).dismiss();
                //     setState(() {
                //       isfirsttime = false;
                //     });
                //   },
                //   description: 'Manage your home screen widget items',
                //   child: Container(
                //     margin: EdgeInsets.only(bottom: 10),
                //     child: OpenContainer(
                //       closedColor: Colors.transparent,
                //       closedShape: RoundedRectangleBorder(
                //           borderRadius: BorderRadius.all(Radius.circular(20))),
                //       closedElevation: 100,
                //       closedBuilder: (context, action) {
                //         return FloatingActionButton(
                //           backgroundColor: Colors.orange,
                //           tooltip: "Manage Widget Items",
                //           onPressed: action,
                //           child: Icon(Icons.widgets),
                //           shape: RoundedRectangleBorder(
                //               side: BorderSide(width: 2, color: Colors.white),
                //               borderRadius: BorderRadius.circular(100)),
                //         );
                //       },
                //       openBuilder: (context, action) {
                //         return WidgetManagementScreen(
                //           items: _widgetItems,
                //           onItemAdded: _addWidgetItem,
                //           onItemRemoved: _removeWidgetItem,
                //         );
                //       },
                //       transitionDuration: Duration(milliseconds: 500),
                //     ),
                //   ),
                // ),
                // WATCH LATER BUTTON
                Showcase(
                    key: _one,
                    blurValue: 0.5,
                    titlePadding: EdgeInsets.all(20),
                    tooltipBackgroundColor:
                        Theme.of(context).colorScheme.inversePrimary,
                    textColor: Colors.white,
                    disposeOnTap: true,
                    onTargetClick: () {
                      ShowCaseWidget.of(context).dismiss();
                      setState(() {
                        isfirsttime = false;
                      });
                    },
                    description:
                        'Save Your Movies and TV Series to Watch Later',
                    child: Container(
                      margin: allMargin,
                      child: LiquidGlassLayer(
                        settings: LiquidGlassSettings(
                          blur: 1.0,
                          saturation: 2,
                          lightIntensity: 20,
                          glassColor:
                              Theme.of(context).colorScheme.inversePrimary,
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
                            shape: LiquidRoundedSuperellipse(
                              borderRadius: 20,
                            ),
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
                              openBuilder: (context, action) {
                                return Watchlater();
                              },
                              transitionDuration: Duration(milliseconds: 500),
                            ),
                          ),
                        ),
                      ),
                    ))
              ],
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
                onTap: (index) {
                  setState(() {
                    _index = index;
                  });
                },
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
