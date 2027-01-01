import 'package:animations/animations.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:circular_progress_stack/circular_progress_stack.dart';
import 'package:color_shade/color_shade.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:hive/hive.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:quickalert/models/quickalert_type.dart';
import 'package:quickalert/widgets/quickalert_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shimmer/shimmer.dart';
import 'package:showcaseview/showcaseview.dart';
import 'package:valyriashowtimes/main.dart';

import 'DataModel.dart';
import 'Functions.dart';

class Search extends StatefulWidget {
  @override
  State<Search> createState() => _SearchState();
}

late List _savedHistory = [];
var pageKey = 1;

class _SearchState extends State<Search> {
  final searcherCon = TextEditingController();
  var _Sresults = [];
  var _Listcolorstitle = [];
  var _pageKey = 1;
  var _stsLabel = "History";
  var _isHistory = true;
  var isfirsttime = false;
  GlobalKey _three = GlobalKey();

  final PagingController<int, dynamic> _pagingController =
      PagingController<int, dynamic>(firstPageKey: 1);

  getHistory() async {
    var DBH = getAllProducts(); // إرجاع جميع المنتجات كقائمة
    setState(() {
      _stsLabel = "History";
      _isHistory = true;
    });

    // var DBH = await DatabaseHelper.instance.getAllItems("history");
    setState(() {
      _savedHistory = DBH;
    });
  }

  Future<bool> isFirstTimeUser() async {
    final prefs = await SharedPreferences.getInstance();
    final isFirstTime = prefs.getBool("isFirstTime") ?? true;
    setState(() {
      isfirsttime = isFirstTime;
    });
    if (isFirstTime) {
      await prefs.setBool("isFirstTime", false);
    }
    return isFirstTime;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    isFirstTimeUser();
  }

  @override
  void initState() {
    getHistory();
    super.initState();
  }

  void searcher(String word, int pageKey) async {
    if (_isHistory) {
      setState(() {
        _isHistory = false;
        _stsLabel = "Searching...";
      });
    }
    try {
      var dio = Dio();
      // Create a request
      var request = await dio.get(PREAPI +
          "/search/multi?api_key=57a8578601f52f3ab3457fb2545693b1&language=en-US&sort_by=vote_average.desc&include_adult=$X&query=$word&page=1");
      // Send the request
      if (request.statusCode == 200) {
        var Sresults = request.data['results'];
        setState(() {
          _Sresults = Sresults;
          _stsLabel = "Search Results";
        });
        if (_Sresults.length == 0) {
          setState(() {
            _stsLabel = "No Results );";
          });
        }

        List<Future<List<Color?>>> futuresSubTitle = [];
        for (var i = 0; i < Sresults.length; i++) {
          futuresSubTitle.add(colorExtractor(Sresults[i]['poster_path']));
        }
        var titleColors = await Future.wait(futuresSubTitle);
        if (Sresults.isEmpty) {
          _pagingController.appendLastPage([]);
        } else {
          _pagingController.appendPage(Sresults, pageKey + 1);
          _Listcolorstitle.addAll(titleColors);
        }
      } else {
        _pagingController.error = 'Error fetching data';
      }
    } catch (error) {
      print(error.toString());
      _pagingController.error = error;
    }
  }

  Route _createRoute(Widget child) {
    return PageRouteBuilder(
        pageBuilder: (context, animation, secondaryanimation) => child,
        transitionsBuilder: (context, animation, secondaryanimation, child) {
          const begin = Offset(1.1, 0.0);
          const end = Offset.zero;
          const curve = Curves.bounceInOut;
          var tween =
              Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
          return SlideTransition(
              position: animation.drive(tween), child: child);
        });
  }

  @override
  Widget build(BuildContext context) {
    return ShowCaseWidget(builder: (BuildContext context) {
      if (isfirsttime) {
        WidgetsBinding.instance.addPostFrameCallback(
            (_) => ShowCaseWidget.of(context).startShowCase([_three]));
      }
      return Scaffold(
          backgroundColor: Theme.of(context).colorScheme.inversePrimary,
          appBar: AppBar(
            toolbarHeight: 150,
            backgroundColor: Theme.of(context).colorScheme.inversePrimary,
            title: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Showcase(
                  key: _three,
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
                  description: 'Search for any Movie, Tv Show or Actor...',
                  child: Container(
                    margin: EdgeInsets.only(bottom: 10),
                    child: TextField(
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.secondary),
                      controller: searcherCon,
                      onChanged: (txt) {
                        if (txt.length == 0 || txt == '') {
                          getHistory();
                        } else if (txt.lastIndexOf(" ") == txt.length - 1) {
                          searcher(txt, pageKey);
                          setState(() {
                            _isHistory = false;
                          });
                        }
                      },
                      onSubmitted: (txt) {
                        searcher(txt, pageKey);
                      },
                      textAlign: TextAlign.left,
                      cursorColor: Theme.of(context).colorScheme.secondary,
                      decoration: InputDecoration(
                        hintText: "Search...",
                        border: OutlineInputBorder(
                            borderSide: BorderSide(width: 3)),
                        filled: true,
                        enabled: !isOFFLINE,
                        hintTextDirection: TextDirection.ltr,
                        icon: GestureDetector(
                          onLongPress: () {
                            X = true;
                          },
                          child: IconButton(
                            icon: Icon(
                              size: 35,
                              Icons.search_rounded,
                              color: Theme.of(context).colorScheme.secondary,
                            ),
                            onPressed: () {},
                          ),
                        ),
                        hintStyle: const TextStyle(color: Color(0xffdedede)),
                        suffixStyle: TextStyle(
                            color: Theme.of(context).colorScheme.secondary),
                        fillColor: Theme.of(context).colorScheme.inversePrimary,
                        focusedBorder: OutlineInputBorder(
                          borderSide: BorderSide(
                              color: Theme.of(context).colorScheme.secondary,
                              width: 2),
                          borderRadius: BorderRadius.all(Radius.circular(50.0)),
                        ),
                        enabledBorder: const OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(50.0)),
                          borderSide: BorderSide(color: Colors.red),
                        ),
                      ),
                    ),
                  ),
                ),
                Column(
                    mainAxisSize: MainAxisSize.max,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Shimmer.fromColors(
                        baseColor: Color(0xfffefefe),
                        highlightColor: Theme.of(context)
                            .colorScheme
                            .inversePrimary
                            .shade500,
                        child: Text(
                          _stsLabel,
                          textAlign: TextAlign.left,
                          style: TextStyle(
                              fontSize: 20,
                              fontFamily: "pacific",
                              color: Colors.white),
                        ),
                      ),
                    ]),
              ],
            ),
          ),
          body: _isHistory == false && _Sresults.length > 0
              ? ListView.builder(
                  itemCount: _Sresults.length,
                  itemBuilder: (context, i) {
                    return OpenContainer(
                      closedColor: Theme.of(context).colorScheme.inversePrimary,
                      openBuilder: (context, action) {
                        return ROUTER(_Sresults[i]['id'].toString(),
                            _Sresults[i]['media_type']);
                      },
                      transitionDuration: Duration(milliseconds: 500),
                      closedBuilder: (context, action) {
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.start,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.max,
                          children: [
                            Container(
                              width: 70,
                              height: 100,
                              margin: EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(12))),
                              clipBehavior: Clip.antiAlias,
                              child: Stack(children: [
                                CachedNetworkImage(
                                  imageBuilder: (context, imageProvider) =>
                                      Stack(
                                    children: [
                                      Image(
                                        image: imageProvider,
                                        fit: BoxFit.cover,
                                        width: 70,
                                        height: 100,
                                      ),
                                    ],
                                  ),
                                  width: 70,
                                  height: 100,
                                  fadeInDuration: Duration(milliseconds: 500),
                                  placeholder: (context, url) => Image.asset(
                                      "assets/loading.png",
                                      fit: BoxFit.cover),
                                  imageUrl:
                                      (_Sresults[i]['media_type'] != "person"
                                          ? _Sresults[i]['poster_path'] == null
                                              ? "assets/nophoto.png"
                                              : PREPOSTER500 +
                                                  _Sresults[i]['poster_path']
                                          : _Sresults[i]['profile_path'] == null
                                              ? (_Sresults[i]['gender'] == 1
                                                  ? "assets/female.png"
                                                  : "assets/male.png")
                                              : PREPOSTER500 +
                                                  _Sresults[i]['profile_path']),
                                  errorWidget: (context, url, error) =>
                                      Image.asset(
                                    "assets/nophoto.png",
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                (_Sresults[i]['media_type'] != "person"
                                    ? Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,
                                        mainAxisSize: MainAxisSize.max,
                                        children: [
                                          Container(
                                              margin: EdgeInsets.all(5),
                                              child:
                                                  GradientStackCircularProgressBar(
                                                animationDuration:
                                                    Duration(seconds: 0),
                                                size: 15,
                                                progressStrokeWidth: 4,
                                                backStrokeWidth: 5,
                                                startAngle: 0,
                                                mergeMode: true,
                                                maxValue: 10,
                                                backColor:
                                                    const Color(0x80dedede),
                                                bars: [
                                                  GradientBarValue(
                                                    barColores: [
                                                      Color(0xFFe74c3c),
                                                      Color(0xFFe67e22),
                                                      Color(0xFF2ecc71),
                                                      Color(0xFF9b59b6),
                                                    ],
                                                    barValues: _Sresults[i]
                                                        ['vote_average'],
                                                    fullProgressColors:
                                                        Colors.deepPurple,
                                                  ),
                                                ],
                                              ))
                                        ],
                                      )
                                    : Text(""))
                              ]),
                            ),
                            Container(
                              width: MediaQuery.of(context).size.width - 130,
                              margin: EdgeInsets.fromLTRB(8, 8, 2, 20),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.start,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(children: [
                                    Expanded(
                                      child: Text(
                                        (i + 1).toString() +
                                            ". " +
                                            (_Sresults[i]['original_title'] ??
                                                _Sresults[i]['original_name']),
                                        overflow: TextOverflow.ellipsis,
                                        style:
                                            titleTextStyle(color: Colors.white),
                                        maxLines: 1,
                                      ),
                                    ),
                                  ]),
                                  Text(
                                    _Sresults[i]['overview'] ?? "no Overview",
                                    maxLines: 2,
                                    softWrap: true,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                        subtitleStyleList(color: Colors.white),
                                  ),
                                  Text(
                                    (_Sresults[i]['media_type'] != "person"
                                        ? _Sresults[i]['release_date'] ??
                                            _Sresults[i]['first_air_date']
                                        : _Sresults[i]['known_for_department']),
                                    maxLines: 5,
                                    softWrap: true,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                        subtitleStyleList(color: Colors.white),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    );
                  })
              : _isHistory && _savedHistory.length == 0
                  ? SingleChildScrollView(
                      child: Column(
                          mainAxisSize: MainAxisSize.max,
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Image.asset(
                              "assets/nores.png",
                              fit: BoxFit.cover,
                            ),
                            Text(
                              "No History Try To Visit Some Medias",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.secondary,
                                fontSize: 25,
                              ),
                            )
                          ]),
                    )
                  : _isHistory && _savedHistory.length > 0
                      ? ListView.builder(
                          itemBuilder: (context, i) {
                            return GestureDetector(
                              onLongPress: () {
                                QuickAlert.show(
                                    showCancelBtn: true,
                                    context: context,
                                    type: QuickAlertType.warning,
                                    title: _savedHistory[i].name,
                                    text: 'Do you want to Remove From History?',
                                    confirmBtnText: 'Yes',
                                    cancelBtnText: 'No',
                                    headerBackgroundColor: Colors.red,
                                    confirmBtnColor: Colors.red,
                                    onConfirmBtnTap: () {
                                      // DatabaseHelper.instance.deleteItem(
                                      //     "history",
                                      //     _savedHistory[i].id,
                                      //     _savedHistory[i].sts
                                      // _savedHistory.removeAt(i));
                                      final box = Hive.box<DataModel>(
                                          'history'); // فتح الصندوق
                                      var key = box.keys.firstWhere(
                                          (key) =>
                                              box.get(key)!.id ==
                                              _savedHistory[i].id,
                                          orElse: () => null);

                                      deleteProduct(key);
                                      _savedHistory.removeAt(i);
                                      setState(() {
                                        _savedHistory = _savedHistory;
                                      });
                                      Navigator.of(context).pop();
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          duration: Duration(seconds: 5),
                                          behavior: SnackBarBehavior.floating,
                                          showCloseIcon: true,
                                          closeIconColor: Colors.redAccent,
                                          content: Text(
                                            "Remove From History",
                                            style: TextStyle(
                                                color: Colors.redAccent),
                                          ),
                                          backgroundColor: Colors.black,
                                        ),
                                      );
                                    });
                              },
                              child: OpenContainer(
                                closedColor: Theme.of(context)
                                    .colorScheme
                                    .inversePrimary,
                                openBuilder: (context, action) {
                                  return ROUTER(_savedHistory[i].id.toString(),
                                      _savedHistory[i].sts.toString());
                                },
                                transitionDuration: Duration(milliseconds: 500),
                                closedBuilder: (context, action) {
                                  return Row(
                                    mainAxisAlignment: MainAxisAlignment.start,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.max,
                                    children: [
                                      Container(
                                          width: 70,
                                          height: 100,
                                          margin: EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius: BorderRadius.all(
                                                  Radius.circular(12))),
                                          clipBehavior: Clip.antiAlias,
                                          child: _savedHistory[i]
                                                  .img
                                                  .toString()
                                                  .contains("assets")
                                              ? Image.asset(
                                                  _savedHistory[i].img,
                                                  fit: BoxFit.cover,
                                                )
                                              : CachedNetworkImage(
                                                  placeholder: (context, url) =>
                                                      Image.asset(
                                                        "assets/loading.png",
                                                        fit: BoxFit.fill,
                                                      ),
                                                  imageUrl:
                                                      _savedHistory[i].img,
                                                  fit: BoxFit.cover,
                                                  errorWidget: (context, url,
                                                          error) =>
                                                      Image.asset(
                                                          "assets/nonetwork.png"))),
                                      Container(
                                        width:
                                            MediaQuery.of(context).size.width -
                                                130,
                                        margin:
                                            EdgeInsets.fromLTRB(8, 8, 2, 20),
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.start,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(children: [
                                              Expanded(
                                                child: Text(
                                                  _savedHistory[i].name,
                                                  style: TextStyle(
                                                      color: Colors.white),
                                                ),
                                              ),
                                            ]),
                                            Text(
                                              _savedHistory[i].overview,
                                              maxLines: 2,
                                              softWrap: true,
                                              overflow: TextOverflow.ellipsis,
                                              style: subtitleStyleList(
                                                  color: Colors.white.shade500),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            );
                          },
                          itemCount: _savedHistory.length,
                        )
                      : Text(""));
    });
  }

  @override
  void dispose() {
    super.dispose();
  }
}
