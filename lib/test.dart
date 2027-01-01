// import 'package:cached_network_image/cached_network_image.dart';
// import 'package:circular_progress_stack/circular_progress_stack.dart';
// import 'package:color_shade/color_shade.dart';
// import 'package:dio/dio.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:flutter_animate/flutter_animate.dart';
// import 'package:fluttertoast/fluttertoast.dart';
// import 'package:glass_kit/glass_kit.dart';
// import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
// import 'package:shimmer/shimmer.dart';
// import 'package:typewritertext/typewritertext.dart';
//
// import 'Functions.dart';
// import 'Loader.dart';
// import 'Player.dart';
// import 'main.dart';
//
// class Episode extends StatelessWidget {
//   final String id;
//   final String sid;
//   final String eid;
//   final String name;
//
//   Episode(
//       {super.key,
//         required this.id,
//         required this.sid,
//         required this.eid,
//         required this.name});
//
//   var _results = {};
//   var _season = {};
//   var _isLoaded = false;
//   var _img = "googlr";
//   var _isAsset = false;
//   List<List<Color>> maincolor = [];
//   List<Future<List<Color>>> _colors = [];
//   Color _color = Colors.white;
//   var _name = "";
//   var _datas = [];
//   var dio = Dio();
//
//   Future getEpisode() async {
//     _name = this.name.toString();
//     var id = this.id;
//     var sid = this.sid;
//     var eid = this.eid;
//     try {
//       var req = await dio.get(PREAPI +
//           "/tv/$id/season/$sid/episode/$eid?api_key=57a8578601f52f3ab3457fb2545693b1&language=en-US");
//       if (req.statusCode == 200) {
//         _results = req.data;
//         if (_results['still_path'] != null) {
//           _colors.add(colorExtractor(PREPOSTER154 + _results['still_path']));
//           maincolor = await Future.wait(_colors);
//           _color = maincolor[0][0];
//           _img = PREPOSTER500 + _results['still_path'];
//           _isAsset = false;
//           _datas.add(_results['air_date']);
//           _datas.add(_results['season_number'].toString());
//           _datas.add(_results['episode_number'].toString());
//           _datas.add(_results['vote_average'].toString());
//           _datas.add(_results['vote_count'].toString());
//           var reqs = await dio.get(PREAPI +
//               "/tv/$id/season/$sid?api_key=57a8578601f52f3ab3457fb2545693b1&language=en-US");
//           if (reqs.statusCode == 200) {
//             _season = reqs.data;
//             _isLoaded = true;
//           } else {
//             _isAsset = true;
//             _img = "asseee";
//           }
//         } else {
//           HapticFeedback.lightImpact();
//           Fluttertoast.showToast(msg: "No Network Connection");
//         }
//       }
//     } catch (error) {
//       print(error);
//       HapticFeedback.lightImpact();
//       HapticFeedback.lightImpact();
//       HapticFeedback.lightImpact();
//       Fluttertoast.showToast(msg: "No Network Connection");
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return FutureBuilder(
//         future: getEpisode(),
//         builder: (context, snapshot) {
//           if (_isLoaded) {
//             return Scaffold(
//                 floatingActionButton: LiquidGlassLayer(
//                     settings: LiquidGlassSettings(
//                       blur: 1.0,
//                       saturation: 2,
//                       lightIntensity: 20,
//                       thickness: 20,
//                       refractiveIndex: 8,
//                       lightAngle: 5,
//                       ambientStrength: 50,
//                     ),
//                     child: LiquidStretch(
//                         stretch: 0.9,
//                         hitTestBehavior: HitTestBehavior.translucent,
//                         interactionScale: 1.2,
//                         child: LiquidGlass(
//                           shape: LiquidRoundedSuperellipse(
//                             borderRadius: 20,
//                           ),
//                           child: FloatingActionButton.extended(
//                             onPressed: () async {
//                               HapticFeedback.heavyImpact();
//                               Navigator.push(
//                                 context,
//                                 PageRouteBuilder(
//                                   transitionDuration:
//                                   const Duration(milliseconds: 500),
//                                   pageBuilder: (context, animation,
//                                       secondaryAnimation) =>
//                                       Player(
//                                           sts: "tv",
//                                           id: this.id,
//                                           season: this.sid,
//                                           episode: this.eid),
//                                   transitionsBuilder: (context, animation,
//                                       secondaryAnimation, child) {
//                                     const begin = Offset(
//                                         1.0, 0.0); // start off-screen right
//                                     const end = Offset.zero;
//                                     final tween = Tween(
//                                       begin: begin,
//                                       end: end,
//                                     ).chain(
//                                         CurveTween(curve: Curves.easeInOut));
//
//                                     return SlideTransition(
//                                       position: animation.drive(tween),
//                                       child: child,
//                                     );
//                                   },
//                                 ),
//                               );
//                             },
//                             isExtended: true,
//                             label: Text(
//                               "Play",
//                               style: TextStyle(color: Color(0x80dedede)),
//                             ),
//                             // Use the current value of _watchLaterSTS
//                             icon: Icon(Icons.play_circle),
//                             backgroundColor: Colors.transparent,
//                           ),
//                         ))),
//                 appBar: AppBar(
//                   backgroundColor: _color,
//                   title: Text(
//                     se(this.sid, this.eid),
//                     style: TextStyle(
//                       fontSize: 18,
//                       color: _color.shade200,
//                     ),
//                   ),
//                   centerTitle: true,
//                   automaticallyImplyLeading: true,
//                   iconTheme: IconThemeData(color: _color.shade200),
//                 ),
//                 body: Stack(
//                   fit: StackFit.expand,
//                   children: [
//                     !_isAsset
//                         ? CachedNetworkImage(
//                       imageUrl: _img,
//                       placeholder: (context, url) => Image.asset(
//                         "assets/loading.png",
//                         fit: BoxFit.fill,
//                       ),
//                       errorWidget: (context, url, error) =>
//                           Icon(Icons.error),
//                       fit: BoxFit.fill,
//                     )
//                         : Image.asset("assets/loading.png"),
//                     GlassContainer(
//                       width: MediaQuery.of(context).size.width,
//                       height: MediaQuery.of(context).size.height,
//                       padding: EdgeInsets.all(10),
//                       borderWidth: 0,
//                       borderColor: Colors.transparent,
//                       color: Color(0x33777777),
//                       gradient: const LinearGradient(
//                         colors: [Color(0xff000000), Color(0xff333333)],
//                         begin: Alignment.topLeft,
//                         end: Alignment.bottomRight,
//                       ),
//                       blur: 15.0,
//                       isFrostedGlass: false,
//                       alignment: Alignment.center,
//                       frostedOpacity: 0.5,
//                       margin: const EdgeInsets.all(0),
//                       child: SingleChildScrollView(
//                         physics: BouncingScrollPhysics(),
//                         child: Container(
//                           margin: EdgeInsets.only(left: 15, right: 15),
//                           child: Column(
//                             mainAxisSize: MainAxisSize.max,
//                             mainAxisAlignment: MainAxisAlignment.center,
//                             children: [
//                               Stack(
//                                 alignment: Alignment(1, -1),
//                                 children: [
//                                   GestureDetector(
//                                     onLongPress: () {
//                                       SaveImage(
//                                           _img.replaceFirst("w500", "original"),
//                                           "$name-poster");
//                                     },
//                                     child: Animate(
//                                       effects: [
//                                         ScaleEffect(
//                                             begin: Offset(0, 0),
//                                             end: Offset(1, 1),
//                                             curve: Curves.linear,
//                                             duration:
//                                             Duration(milliseconds: 500)),
//                                         FadeEffect(
//                                             duration:
//                                             Duration(milliseconds: 500),
//                                             curve: Curves.linear,
//                                             begin: 0,
//                                             end: 1)
//                                       ],
//                                       child: Container(
//                                         decoration: BoxDecoration(
//                                           borderRadius: BorderRadius.all(
//                                               Radius.circular(20)),
//                                         ),
//                                         clipBehavior: Clip.hardEdge,
//                                         width:
//                                         MediaQuery.of(context).size.width,
//                                         height: 250,
//                                         child: !_isAsset
//                                             ? CachedNetworkImage(
//                                           fadeInDuration:
//                                           Duration(seconds: 1),
//                                           imageUrl: _img,
//                                           placeholder: (context, url) =>
//                                               Image.asset(
//                                                 "assets/loading.png",
//                                                 fit: BoxFit.fill,
//                                               ),
//                                           errorWidget:
//                                               (context, url, error) =>
//                                               Icon(Icons.error),
//                                           fit: BoxFit.fill,
//                                         )
//                                             : Image.asset(_img),
//                                       ),
//                                     ),
//                                   ),
//                                   Container(
//                                     margin: EdgeInsets.all(10),
//                                     child: GradientStackCircularProgressBar(
//                                       animationDuration: Duration(seconds: 0),
//                                       size: 35,
//                                       progressStrokeWidth: 4,
//                                       backStrokeWidth: 10,
//                                       startAngle: 0,
//                                       mergeMode: true,
//                                       maxValue: 10,
//                                       backColor: const Color(0x80dedede),
//                                       bars: [
//                                         GradientBarValue(
//                                           barColores: [
//                                             _color.shade200,
//                                             _color.shade400,
//                                             _color.shade600,
//                                             _color,
//                                           ],
//                                           barValues:
//                                           _results['vote_average'] ?? 0,
//                                           fullProgressColors: Colors.deepPurple,
//                                         ),
//                                       ],
//                                     ),
//                                   ),
//                                 ],
//                               ),
//                               Column(
//                                 mainAxisAlignment: MainAxisAlignment.center,
//                                 spacing: 20,
//                                 children: [
//                                   Shimmer.fromColors(
//                                     baseColor: _color,
//                                     highlightColor: Color(0xfffefefe),
//                                     child: TypeWriter.text(
//                                       softWrap: false,
//                                       textAlign: TextAlign.center,
//                                       _results['name'],
//                                       style: TextStyle(
//                                           color: _color.shade200,
//                                           fontWeight: FontWeight.bold,
//                                           fontSize: 20,
//                                           fontFamily: "sam700"),
//                                       duration:
//                                       const Duration(milliseconds: 50),
//                                     ),
//                                   ),
//                                   Container(
//                                       margin: EdgeInsets.all(20),
//                                       padding: EdgeInsets.all(20),
//                                       decoration: BoxDecoration(
//                                           color: Color(0x40dedede),
//                                           borderRadius: BorderRadius.all(
//                                               Radius.circular(20))),
//                                       child: Text(
//                                         _results['overview'],
//                                         textAlign: TextAlign.center,
//                                         style: TextStyle(
//                                             color: _color,
//                                             fontWeight: FontWeight.bold,
//                                             fontSize: 12,
//                                             fontFamily: "sam700"),
//                                       )),
//                                   genresGenerator(_datas, _color, context,
//                                       type: "depisode"),
//                                   List.from(_results['crew']).length > 0
//                                       ? titleContainer(
//                                       "Crew (" +
//                                           _results['crew']
//                                               .length
//                                               .toString() +
//                                           ")",
//                                       context)
//                                       : Text(""),
//                                   List.from(_results['crew']).length > 0
//                                       ? SimpleList(_results['crew'], context,
//                                       <dynamic?>[null],
//                                       type: "person", simple: false)
//                                       : Text(""),
//                                   List.from(_results['guest_stars']).length > 0
//                                       ? titleContainer(
//                                       "Guest Stars (" +
//                                           _results['guest_stars']
//                                               .length
//                                               .toString() +
//                                           ")",
//                                       context)
//                                       : Text(""),
//                                   List.from(_results['guest_stars']).length > 0
//                                       ? SimpleList(_results['guest_stars'],
//                                       context, <dynamic?>[null],
//                                       type: "person", simple: false)
//                                       : Text(""),
//                                   _season['episodes'] != null
//                                       ? titleContainer(
//                                       "Episodes (" +
//                                           _season['episodes']
//                                               .length
//                                               .toString() +
//                                           ")",
//                                       context)
//                                       : Text(""),
//                                   _season['episodes'] != null
//                                       ? EpisodesLister(
//                                       "episodes",
//                                       List.from(_season['episodes']),
//                                       _color,
//                                       context)
//                                       : Text("")
//                                 ],
//                               ),
//                             ],
//                           ),
//                         ),
//                       ),
//                     ),
//                   ],
//                 ));
//           } else {
//             return Loader();
//           }
//         });
//   }
// }
