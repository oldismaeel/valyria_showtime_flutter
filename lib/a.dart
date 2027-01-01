// import 'dart:convert';
//
// import 'package:cached_network_image/cached_network_image.dart';
// import 'package:circular_progress_stack/circular_progress_stack.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_emoji/flutter_emoji.dart';
// import 'package:glass_kit/glass_kit.dart';
// import 'package:http/http.dart' as http;
// import 'package:palette_generator/palette_generator.dart';
// import 'package:skeletonizer/skeletonizer.dart';
// import 'package:valyriashowtimes/Functions.dart';
//
// import 'main.dart';
//
// class Home extends StatefulWidget {
//   @override
//   _HomeState createState() => _HomeState();
// }
//
// class _HomeState extends State<Home> {
//   var _background = BACKHOLDER; // Default to BACKHOLDER initially
//   var _mainColor = Color(0xffdedede);
//   var _ActResults = [];
//   var _TrendResults = [];
//   var _Airing = [];
//   var _Airingcolorstitle = [];
//   var _UpComingMovie = [];
//   var _UpComingMoviecolorstitle = [];
//   var _mostPopularMovie = [];
//   var _mostPopularMoviecolorstitle = [];
//   var _mostPopularTV = [];
//   var _mostPopularTVcolorstitle = [];
//   var titleMargin = EdgeInsets.fromLTRB(50, 20, 50, 20);
//   var mainPadd = EdgeInsets.all(20);
//   var grayOP = Color(0x80dedede);
//   var contentMargin = EdgeInsets.fromLTRB(20, 0, 20, 0);
//   var borderRadius = BorderRadius.all(Radius.circular(20));
//   var mainTitleStyle =
//   TextStyle(shadows: textShadows, fontSize: 15, color: Color(0xffdedede));
//   static const List<Shadow> textShadows = [
//     Shadow(
//       offset: Offset(0, 0),
//       blurRadius: 30.0,
//       color: Color(0x80000000),
//     ),
//     Shadow(
//       offset: Offset(0, 0),
//       blurRadius: 30.0,
//       color: Colors.black26,
//     ),
//   ];
//
//   titleTextStyle({color = 0xffdedede}) {
//     if (color == 0xffdedede) {
//       return TextStyle(
//           fontFamily: "sam700", shadows: textShadows, color: Color(0xffdedede));
//     } else {
//       return TextStyle(
//           fontFamily: "sam700", shadows: textShadows, color: color);
//     }
//   }
//
//   Future<List<Color>> colorExtractor(String url) async {
//     final PaletteGenerator paletteGenerator =
//     await PaletteGenerator.fromImageProvider(
//       NetworkImage(PREPOSTER45 + url),
//       maximumColorCount: 10,
//     );
//
//     return [
//       paletteGenerator.dominantColor!.color,
//       paletteGenerator.dominantColor!.bodyTextColor
//     ];
//   }
//
//   subtitleStyleList({color = 0x80dedede}) {
//     if (color == 0x80dedede) {
//       return TextStyle(
//           fontFamily: "sam700",
//           fontSize: 12,
//           shadows: textShadows,
//           color: Color(0xffdedede));
//     } else {
//       return TextStyle(
//           fontFamily: "sam700",
//           fontSize: 12,
//           shadows: textShadows,
//           color: color);
//     }
//   }
//
//   static String WELCOME = """Welcome.
// Millions of Movies, TV Shows and Actors to Discover, Explore Now.""";
//   var _isLoadingMain = true;
//
//   void getTrend() async {
//     var res = await http.get(Uri.parse(
//         '$PREAPI/trending/all/day?api_key=57a8578601f52f3ab3457fb2545693b1&page=$PAGE&include_adult=false'));
//     if (res.statusCode == 200) {
//       var jsonRes = jsonDecode(res.body);
//       var results = jsonRes['results'];
//       var backdrop = results[0]['poster_path'];
//       var backGround = "$PREPOSTER300$backdrop"; // F
//       final PaletteGenerator paletteGenerator =
//       await PaletteGenerator.fromImageProvider(
//         NetworkImage(backGround),
//         maximumColorCount: 10,
//       );
//       setState(() {
//         _mainColor = paletteGenerator.dominantColor!.color;
//         _background = backGround;
//         _isLoadingMain = false;
//       });
//       trendActors();
//     }
//   }
//
//   void trendActors() async {
//     var res = await http.get(Uri.parse(PREAPI +
//         "/person/popular?api_key=57a8578601f52f3ab3457fb2545693b1&language=en-US"));
//
//     if (res.statusCode == 200) {
//       var jsonRes = jsonDecode(res.body);
//       var results = jsonRes['results'];
//       setState(() {
//         _ActResults = results;
//       });
//     }
//   }
//
//   @override
//   void initState() {
//     super.initState();
//     getTrend();
//   }
//
//   Container titleContainer(txt) {
//     return Container(
//       width: MediaQuery.of(context).size.width,
//       padding: mainPadd,
//       margin: titleMargin,
//       decoration: BoxDecoration(color: grayOP, borderRadius: borderRadius),
//       child: Text(
//         txt,
//         textAlign: TextAlign.center,
//         style: mainTitleStyle,
//       ),
//     );
//   }
//
//   void getAiring() async {
//     var httpReq = await http.get(Uri.parse(PREAPI +
//         "/tv/airing_today?api_key=57a8578601f52f3ab3457fb2545693b1&language=en-US"));
//     if (httpReq.statusCode == 200) {
//       var jsonRes = jsonDecode(httpReq.body);
//       var results = jsonRes['results'];
//       List<Color> colors = [];
//       List<Future<List<Color>>> futuresSubTitle = [];
//       for (var i = 0; i < results.length; i++) {
//         futuresSubTitle.add(colorExtractor(results[i]['poster_path']));
//       }
//       var titleColors = await Future.wait(futuresSubTitle);
//       setState(() {
//         _Airing = results;
//         _Airingcolorstitle = titleColors;
//       });
//     }
//   }
//
//   void upcoming() async {
//     var httpReq = await http.get(Uri.parse(PREAPI +
//         "/movie/upcoming?api_key=57a8578601f52f3ab3457fb2545693b1&language=en-US"));
//     if (httpReq.statusCode == 200) {
//       var jsonRes = jsonDecode(httpReq.body);
//       var results = jsonRes['results'];
//       List<Future<List<Color>>> futuresSubTitle = [];
//       for (var i = 0; i < results.length; i++) {
//         futuresSubTitle.add(colorExtractor(results[i]['poster_path']));
//       }
//       var titleColors = await Future.wait(futuresSubTitle);
//       setState(() {
//         _UpComingMovie = results;
//         _UpComingMoviecolorstitle = titleColors;
//       });
//     }
//   }
//
//   void mostPopular(type) async {
//     var httpReq = await http.get(Uri.parse(PREAPI +
//         "/discover/$type?api_key=57a8578601f52f3ab3457fb2545693b1&language=en-US&sort_by=popularity.desc&include_video=false&with_watch_monetization_types=flatrate"));
//     if (httpReq.statusCode == 200) {
//       var jsonRes = jsonDecode(httpReq.body);
//       var results = jsonRes['results'];
//       List<Future<List<Color>>> futuresSubTitle = [];
//       for (var i = 0; i < results.length; i++) {
//         futuresSubTitle.add(colorExtractor(results[i]['poster_path']));
//       }
//       var titleColors = await Future.wait(futuresSubTitle);
//       setState(() {
//         _mostPopularTV = results;
//         _mostPopularTVcolorstitle = titleColors;
//       });
//     }
//   }
//
//   Container pageList(type) {
//     var Lister = [];
//     var ListerColor = [];
//     switch (type) {
//       case "airing":
//         getAiring();
//         Lister = _Airing;
//         ListerColor = _Airingcolorstitle;
//       case "upcomingmovies":
//         upcoming();
//         Lister = _UpComingMovie;
//         ListerColor = _UpComingMoviecolorstitle;
//       case "mostpopularmovies":
//         mostPopular("movie");
//         Lister = _mostPopularMovie;
//         ListerColor = _mostPopularMoviecolorstitle;
//       case "mostpopulartvshows":
//         mostPopular("tv");
//         Lister = _mostPopularMovie;
//         ListerColor = _mostPopularMoviecolorstitle;
//     }
//     return Container(
//       width: MediaQuery.of(context).size.width,
//       height: 370,
//       margin: mainPadd,
//       padding: EdgeInsets.only(top: 10, bottom: 10),
//       decoration: BoxDecoration(
//         color: grayOP,
//         borderRadius: borderRadius,
//       ),
//       child: ListView.builder(
//         itemCount: Lister.length,
//         itemBuilder: (context, i) {
//           return Row(
//             mainAxisAlignment: MainAxisAlignment.start,
//             crossAxisAlignment: CrossAxisAlignment.start,
//             mainAxisSize: MainAxisSize.max,
//             children: [
//               Container(
//                 width: 70,
//                 height: 100,
//                 margin: EdgeInsets.all(10),
//                 decoration: BoxDecoration(
//                     borderRadius: BorderRadius.all(Radius.circular(12))),
//                 clipBehavior: Clip.antiAlias,
//                 child: Stack(children: [
//                   CachedNetworkImage(
//                     imageBuilder: (context, imageProvider) => Stack(
//                       children: [
//                         Image(
//                           image: imageProvider,
//                           fit: BoxFit.fill,
//                           width: 70,
//                           height: 100,
//                         ),
//                       ],
//                     ),
//                     width: 70,
//                     height: 100,
//                     fadeInDuration: Duration(milliseconds: 500),
//                     placeholder: (context, url) =>
//                         Image.asset("assets/backholder.jpeg"),
//                     imageUrl: PREPOSTER500 + Lister[i]['poster_path'],
//                     errorWidget: (context, url, error) => Icon(Icons.error),
//                   ),
//                   Row(
//                     mainAxisAlignment: MainAxisAlignment.end,
//                     children: [
//                       Container(
//                           margin: EdgeInsets.all(5),
//                           child: GradientStackCircularProgressBar(
//                             animationDuration: Duration(seconds: 0),
//                             size: 15,
//                             progressStrokeWidth: 4,
//                             backStrokeWidth: 5,
//                             startAngle: 0,
//                             mergeMode: true,
//                             maxValue: 10,
//                             backColor: const Color(0x80dedede),
//                             bars: [
//                               GradientBarValue(
//                                 barColores: [
//                                   Color(0xFFe74c3c),
//                                   Color(0xFFe67e22),
//                                   Color(0xFF2ecc71),
//                                   Color(0xFF9b59b6),
//                                 ],
//                                 barValues: Lister[i]['vote_average'],
//                                 fullProgressColors: Colors.deepPurple,
//                               ),
//                             ],
//                           ))
//                     ],
//                   )
//                 ]),
//               ),
//               Container(
//                 width: 230,
//                 margin: EdgeInsets.only(top: 10),
//                 child: Column(
//                   mainAxisSize: MainAxisSize.max,
//                   mainAxisAlignment: MainAxisAlignment.start,
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Row(children: [
//                       Text(
//                         Lister[i]['original_title'] ??
//                             Lister[i]['original_name'],
//                         overflow: TextOverflow.ellipsis,
//                         style: titleTextStyle(color: ListerColor[i][0]),
//                         maxLines: 1,
//                       ),
//                       EmojiParser().getEmoji("movie")
//                     ]),
//                     Text(
//                       Lister[i]['overview'],
//                       maxLines: 2,
//                       softWrap: true,
//                       overflow: TextOverflow.ellipsis,
//                       style: subtitleStyleList(color: ListerColor[i][1]),
//                     ),
//                     Text(
//                       Lister[i]['release_date'] ?? Lister[i]['first_air_date'],
//                       maxLines: 5,
//                       softWrap: true,
//                       overflow: TextOverflow.ellipsis,
//                       style: subtitleStyleList(color: ListerColor[i][1]),
//                     ),
//                   ],
//                 ),
//               ),
//             ],
//           );
//         },
//       ),
//     );
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       body: Stack(
//         fit: StackFit.expand,
//         children: [
//           CachedNetworkImage(
//             imageUrl: _background,
//             placeholder: (context, url) => Image.asset(
//               BACKHOLDER,
//               fit: BoxFit.fill,
//             ),
//             errorWidget: (context, url, error) => Icon(Icons.error),
//             fit: BoxFit.fill,
//           ),
//           GlassContainer(
//               padding: EdgeInsets.all(10),
//               borderWidth: 0,
//               borderColor: Colors.transparent,
//               color: Color(0x33999999),
//               gradient: const LinearGradient(
//                 colors: [Color(0x33FEFEFE), Color(0x33dedede)],
//                 begin: Alignment.topLeft,
//                 end: Alignment.bottomRight,
//               ),
//               blur: 15.0,
//               isFrostedGlass: false,
//               alignment: Alignment.center,
//               frostedOpacity: 0.5,
//               margin: const EdgeInsets.all(0),
//               child: SingleChildScrollView(
//                   child: Column(
//                       mainAxisSize: MainAxisSize.max,
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         StatefulBuilder(
//                           builder: (BuildContext context, StateSetter setState) {
//                             return Column(children: [
//                               Skeletonizer(
//                                 enabled: _isLoadingMain,
//                                 child: Text(
//                                   WELCOME,
//                                   style: TextStyle(
//                                     color: _mainColor,
//                                     fontSize: 50,
//                                     fontFamily: "sam700",
//                                     fontWeight: FontWeight.bold,
//                                     shadows: <Shadow>[
//                                       Shadow(
//                                         offset: Offset(0, 0),
//                                         // x and y offset
//                                         blurRadius: 5.0,
//                                         // blur radius
//                                         color: Color(0x40dedede)
//                                             .withAlpha(200), // shadow color
//                                       ),
//                                       Shadow(
//                                         offset: Offset(0, 0),
//                                         blurRadius: 5.0,
//                                         color: Color(0x40dedede)
//                                             .withAlpha(200), // shadow color
//                                       ),
//                                     ],
//                                   ),
//                                 ),
//                               ),
//                               Container(
//                                 margin: EdgeInsets.fromLTRB(20, 150, 20, 20),
//                                 padding: EdgeInsets.all(10),
//                                 decoration: BoxDecoration(
//                                     color: Color(0x80dedede),
//                                     borderRadius:
//                                     BorderRadius.all(Radius.circular(20))),
//                                 height: 100,
//                                 width: MediaQuery.of(context).size.width,
//                                 child: Column(
//                                   //quote column
//                                   mainAxisAlignment: MainAxisAlignment.start,
//                                   crossAxisAlignment: CrossAxisAlignment.center,
//                                   mainAxisSize: MainAxisSize.max,
//                                   children: [
//                                     Text(
//                                       "start",
//                                       style: TextStyle(
//                                           color: _mainColor,
//                                           fontSize: 15,
//                                           fontFamily: "sam700"),
//                                     ),
//                                     Text("googlesdffdfsdfsdf")
//                                   ],
//                                 ),
//                               ),
//                               titleContainer("Trending Actors"),
//                               Container(
//                                 width: MediaQuery.of(context).size.width,
//                                 height: 370,
//                                 margin: mainPadd,
//                                 padding: EdgeInsets.only(top: 10),
//                                 decoration: BoxDecoration(
//                                   color: grayOP,
//                                   borderRadius: borderRadius,
//                                 ),
//                                 child: ListView.builder(
//                                   itemCount: _ActResults.length,
//                                   itemBuilder: (context, i) {
//                                     return Row(
//                                       mainAxisAlignment: MainAxisAlignment.start,
//                                       crossAxisAlignment: CrossAxisAlignment.start,
//                                       mainAxisSize: MainAxisSize.max,
//                                       children: [
//                                         Container(
//                                           width: 70,
//                                           height: 100,
//                                           margin: EdgeInsets.all(10),
//                                           decoration: BoxDecoration(
//                                               borderRadius: BorderRadius.all(
//                                                   Radius.circular(12))),
//                                           clipBehavior: Clip.antiAlias,
//                                           child: CachedNetworkImage(
//                                             width: 70,
//                                             height: 100,
//                                             fadeInDuration:
//                                             Duration(milliseconds: 500),
//                                             placeholder: (context, url) =>
//                                                 Image.asset("assets/loading.png"),
//                                             imageUrl: PREPOSTER500 +
//                                                 _ActResults[i]['profile_path'],
//                                             errorWidget: (context, url, error) =>
//                                                 Image.asset("assets/nonetwork.png"),
//                                             fit: BoxFit
//                                                 .fill, // Use BoxFit.cover for better aspect ratio
//                                           ),
//                                         ),
//                                         Container(
//                                           width: 230,
//                                           margin: EdgeInsets.only(top: 10),
//                                           child: Column(
//                                             mainAxisSize: MainAxisSize.max,
//                                             mainAxisAlignment:
//                                             MainAxisAlignment.start,
//                                             crossAxisAlignment:
//                                             CrossAxisAlignment.start,
//                                             children: [
//                                               Text(
//                                                 _ActResults[i]['name'],
//                                                 overflow: TextOverflow.ellipsis,
//                                                 style: titleTextStyle(),
//                                                 maxLines: 1,
//                                               ),
//                                               Text(
//                                                 KnowIn(_ActResults[i]["known_for"]),
//                                                 maxLines: 5,
//                                                 softWrap: true,
//                                                 overflow: TextOverflow.ellipsis,
//                                                 style: subtitleStyleList(),
//                                               ),
//                                             ],
//                                           ),
//                                         ),
//                                       ],
//                                     );
//                                   },
//                                 ),
//                               ),
//                               titleContainer("Airing Today"),
//                               pageList("airing"),
//                               titleContainer("Upcoming Movies"),
//                               pageList("upcomingmovies"),
//                               titleContainer("Most Popular Movies"),
//                               pageList("mostpopularmovies"),
//                               titleContainer("Most Popular TV Shows"),
//                               pageList("mostpopulartvshows"),
//                             ]);
//                           },
//                         ),
//                       ])))
//         ],
//       ),
//     );
//   }
// }
