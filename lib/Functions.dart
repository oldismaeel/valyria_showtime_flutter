import 'dart:convert';
import 'dart:math';

import 'package:animations/animations.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:circular_progress_stack/circular_progress_stack.dart';
import 'package:color_shade/color_shade.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:hive/hive.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:lottie/lottie.dart';
import 'package:palette_generator/palette_generator.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:saver_gallery/saver_gallery.dart';
import 'package:url_launcher/url_launcher_string.dart';
import 'package:valyriashowtimes/DatasJson.dart';
import 'package:valyriashowtimes/Episode.dart';
import 'package:valyriashowtimes/FullLister.dart';
import 'package:valyriashowtimes/Network.dart';
import 'package:valyriashowtimes/Person.dart';
import 'package:valyriashowtimes/Posterer.dart';
import 'package:valyriashowtimes/Season.dart';
import 'package:valyriashowtimes/cart.dart';

import 'DMovie.dart';
import 'DTV.dart';
import 'DataModel.dart';
import 'Grids.dart';
import 'main.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

var dio = Dio();

var transitionbuilder = (context, animation, secondaryAnimation, child) {
  const begin = Offset(1.0, 0.5); // Start from the right
  const end = Offset.zero; // End at the center
  const curve = Curves.linear;

  // Create a tween animation
  var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
  var offsetAnimation = animation.drive(tween);

  // Slide the child in from the right
  return SlideTransition(
    position: offsetAnimation,
    child: child,
  );
};

String KnowIn(List known_for) {
  List<String> namedKnowIn = [];
  for (var i = 0; i < known_for.length; i++) {
    if (known_for[i] != null && known_for[i]['title'] != null) {
      if (known_for[i]['media_type'] == "movie") {
        namedKnowIn.add(known_for[i]['title']);
      } else {
        namedKnowIn.add(known_for[i]['name']);
      }
    }
  }
  return namedKnowIn.join("");
}

Future<List<Color>> colorExtractor(String url, {bool asset = false}) async {
  final PaletteGenerator paletteGenerator =
  await PaletteGenerator.fromImageProvider(
    !asset ? NetworkImage(PREPOSTER154 + url) : AssetImage(url),
    maximumColorCount: 2,
  );

  // Safely extract colors, providing default colors if necessary
  Color darkVibrantColor =
      paletteGenerator.dominantColor?.color ?? Colors.grey; // Default color
  Color dominantColor =
      paletteGenerator.dominantColor?.color ?? Colors.grey; // Default color

  return [darkVibrantColor, dominantColor];
}

Future<List<Color?>> colorExtractorPoster(String url,) async {
  final PaletteGenerator paletteGenerator =
  await PaletteGenerator.fromImageProvider(
    NetworkImage(posterOriginal + url),
    maximumColorCount: 10,
  );
  // Safely extract colors, providing default colors if necessary
  Color? darkVibrantColor;

  if (paletteGenerator.vibrantColor?.color != null) {
    darkVibrantColor = paletteGenerator.vibrantColor?.color;
  } else if (paletteGenerator.darkVibrantColor?.color != null) {
    darkVibrantColor = paletteGenerator.darkVibrantColor?.color;
  } else if (paletteGenerator.lightVibrantColor?.color != null) {
    darkVibrantColor = paletteGenerator.lightVibrantColor?.color;
  } else if (paletteGenerator.mutedColor?.color != null) {
    darkVibrantColor = paletteGenerator.mutedColor?.color;
  } else {
    darkVibrantColor = Colors.green; // Default color
  }
  Color? dominantColor = paletteGenerator.dominantColor?.color ??
      Colors.red; // Default color
  return [darkVibrantColor, dominantColor];
}

titleTextStyle({color = 0xff000000}) {
  if (color == 0xff000000) {
    return TextStyle(
        fontFamily: "sam700",
        shadows: textShadows,
        color: Colors.white,
        decoration: TextDecoration.none,
        fontSize: 15);
  } else {
    return TextStyle(
        fontFamily: "sam700",
        shadows: textShadows,
        color: color,
        decoration: TextDecoration.none,
        fontSize: 15,
        fontWeight: FontWeight.bold);
  }
}

slidePage(page) {
  PageRouteBuilder(
    pageBuilder: (context, animation, secondaryAnimation) => page(),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      const begin = Offset(1.0, 0.0); // Start from the right
      const end = Offset.zero; // End at the center
      const curve = Curves.easeInOut;

      // Create a tween animation
      var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
      var offsetAnimation = animation.drive(tween);

      // Slide the child in from the right
      return SlideTransition(
        position: offsetAnimation,
        child: child,
      );
    },
  );
}

subtitleStyleList({color = 0xff000000}) {
  return TextStyle(
      fontFamily: "sam700",
      fontSize: 12,
      decoration: TextDecoration.none,
      shadows: textShadows,
      color: Color(0x80dedede));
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
        return SlideTransition(position: animation.drive(tween), child: child);
      });
}

String typePicker(type, page) {
  var url = "";
  switch (type) {
    case "TD":
      url =
      "$PREAPI/trending/all/day?api_key=57a8578601f52f3ab3457fb2545693b1&page=1";
      ;
      break;
    case "TW":
      url =
      "$PREAPI/trending/all/week?api_key=57a8578601f52f3ab3457fb2545693b1&page=$page";
      break;
    case "TM":
      url =
      "$PREAPI/movie/top_rated?api_key=57a8578601f52f3ab3457fb2545693b1&language=en-US&page=$page";
      break;
    case "TT":
      url =
      "$PREAPI/tv/top_rated?api_key=57a8578601f52f3ab3457fb2545693b1&language=en-US&page=$page";
      break;
    default:
      url = "";
      break;
  }

  return url;
}

Future<List<List>> dataGetter(url) async {
  final response = await dio.get(url);

  if (response.statusCode == 200) {
    var jsonRes = response.data;
    List results = jsonRes['results']; // Get the results from the response
    var Lister = [];
    var _Listcolorstitle = [];
    // Use addAll to append new results to Lister

    // Extract colors for the new results
    List<Future<List<Color?>>> futuresSubTitle = [];
    for (var i = 0; i < results.length; i++) {
      if (results[i]['poster_path'] != null) {
        futuresSubTitle.add(colorExtractor(results[i]['poster_path']));
      } else {
        futuresSubTitle.add(Future.value([Colors.blue, Colors.white]));
      }
    }
    var listt = await Future.wait(futuresSubTitle);

    _Listcolorstitle.addAll(listt);
    Lister.addAll(results);
    return [Lister, _Listcolorstitle];
  } else {
// Handle error
    Fluttertoast.showToast(msg: "Failed to load data");
    return [[], []];
  }
}

List<Widget> ListerGetter(List Lister, BuildContext context,
    List<dynamic?> _Listcolorstitle,
    {type = null, simple = true, id = 0, name = ""}) {
  var Widgets = <Widget>[]; // Specify the type as List<Widget>

  late var ImageWid;
  late var imagePath;

  for (var i = 0; i <
      (!simple || type == "season" ? Lister.length : (Lister.length > 3
          ? 3
          : Lister
          .length)); i++) {
    if (Lister[i]['poster_path'] != null) {
      imagePath = PREPOSTER92 + Lister[i]['poster_path'];
    } else if (Lister[i]['profile_path'] != null) {
      imagePath = PREPOSTER92 + Lister[i]['profile_path'];
    } else {
      imagePath = "";
    }
    Widgets.add(OpenContainer(
      openBuilder: (context, action) {
        return ROUTER(
            name: (type == "season" ? name : ""),
            id = (type == "season" ? id : Lister[i]['id']),
            sid: type == "season" ? Lister[i]['season_number'] : 0,
            type != null
                ? type == "custperson" || type == "custpersoncrew"
                ? Lister[i]['media_type']
                : type
                : Lister[i]['media_type']);
      },
      transitionDuration: Duration(milliseconds: 500),
      closedColor: Colors.transparent,
      closedShape: i == 0
          ? RoundedRectangleBorder(
          side: BorderSide(color: Colors.transparent),
          borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20), topRight: Radius.circular(20)))
          : i == Lister.length - 1
          ? RoundedRectangleBorder(
          side: BorderSide(color: Colors.transparent),
          borderRadius: BorderRadius.only(
              bottomRight: Radius.circular(20),
              bottomLeft: Radius.circular(20)))
          : RoundedRectangleBorder(),
      closedBuilder: (context, action) {
        return FittedBox(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 70,
                height: 100,
                margin: EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: _Listcolorstitle[0] != null
                        ? _Listcolorstitle[i][0]
                        : Colors.blue,
                    borderRadius: BorderRadius.all(Radius.circular(12)),
                    boxShadow: [BoxShadow(
                        color: _Listcolorstitle[0] != null
                            ? _Listcolorstitle[i][0]
                            : Colors.transparent,
                        blurRadius: 40.0, offset: Offset(0, 0)
                    ),
                    ]
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(children: [
                  CachedNetworkImage(
                    imageBuilder: (context, imageProvider) =>
                        Stack(
                          children: [
                            Image(
                              image: imageProvider,
                              fit: BoxFit.fill,
                              width: 70,
                              height: 100,
                            ),
                          ],
                        ),
                    width: 70,
                    height: 100,
                    fadeInDuration: Duration(milliseconds: 500),
                    placeholder: (context, url) =>
                        Image.asset(
                          "assets/loading.png",
                          fit: BoxFit.fill,
                        ),
                    imageUrl: Lister[i]['poster_path'] != null
                        ? PREPOSTER92 + Lister[i]['poster_path']
                        : Lister[i]['profile_path'] != null
                        ? PREPOSTER92 + Lister[i]['profile_path']
                        : Lister[i]['img'] != null
                        ? PREPOSTER154 + Lister[i]['img']
                        : "",
                    errorWidget: (context, url, error) =>
                        Image.asset(
                          type == "movie" || type == "tv"
                              ? "assets/defposter.jpg"
                              : Lister[i]['gender'] == 2
                              ? "assets/male.png"
                              : Lister[i]['gender'] == 1
                              ? "assets/female.png"
                              : type == "season"
                              ? "assets/defposter.jpg"
                              : "assets/non.jpg",
                          fit: BoxFit.fill,
                        ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Container(
                          margin: EdgeInsets.all(5),
                          child: Lister[i]['vote_average'] != null
                              ? SingleGradientStackCircularProgressBar(
                            animationDuration: Duration(),
                            isTextShow: false,
                            size: 15,
                            progressStrokeWidth: 4,
                            backStrokeWidth: 5,
                            startAngle: 0,
                            mergeMode: false,
                            maxValue: 10,
                            backColor: const Color(0x80dedede),
                            barValue: Lister[i]['vote_average'],
                            barColores: [
                              Color(0xFFe74c3c),
                              Color(0xFFe67e22),
                              Color(0xFF2ecc71),
                              Color(0xFF9b59b6),
                            ],
                          )
                              : Text("")),
                    ],
                  )
                ]),
              ),
              Container(
                width: MediaQuery
                    .of(context)
                    .size
                    .width - 130,
                margin: EdgeInsets.fromLTRB(8, 8, 2, 20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      child: Row(children: [
                        Row(
                          children: [
                            Text(
                              (i + 1).toString() +
                                  ". " +
                                  (Lister[i]['original_name'] != null
                                      ? Lister[i]['original_name']
                                      : Lister[i]['original_title'] != null
                                      ? Lister[i]['original_title']
                                      : Lister[i]['name']),
                              overflow: TextOverflow.ellipsis,
                              style: titleTextStyle(
                                color: _Listcolorstitle[0] != null
                                    ? _Listcolorstitle[i][0]
                                    : Color(0x80dedede),
                              ),
                              maxLines: 1,
                            ),
                            type != "person" &&
                                Lister[i]['media_type'] != "person"
                                ? Padding(
                              padding: const EdgeInsets.only(left: 4),
                              child: Icon(
                                type == "movie" ||
                                    Lister[i]['media_type'] == "movie"
                                    ? Icons.movie_creation_outlined
                                    : Icons.live_tv_rounded,
                                size: 17,
                                color: _Listcolorstitle[0] != null
                                    ? _Listcolorstitle[i][0]
                                    : Color(0x80dedede),
                              ),
                            )
                                : SizedBox.shrink()
                          ],
                        ),
                      ]),
                    ),
                    Text(
                      type != "custperson" && type != "custpersoncrew"
                          ? Lister[i]['overview'] != null
                          ? Lister[i]['overview']
                          : Lister[i]['character'] != null
                          ? Lister[i]['character']
                          : Lister[i]['job'] != null
                          ? Lister[i]['job']
                          : Lister[i]['roles'] != null &&
                          List
                              .from(Lister[i]['roles'])
                              .length >
                              0
                          ? Lister[i]['roles'][0]['character'] +
                          "\n" +
                          Lister[i]['roles'][0]['episode_count']
                              .toString() +
                          (Lister[i]['roles'][0]
                          ['episode_count']
                              .toString() !=
                              "1"
                              ? " Episodes"
                              : " Episode") +
                          "\n" +
                          "Department of " +
                          Lister[i]['known_for_department']
                              .toString()
                          : Lister[i]['jobs'] != null &&
                          List
                              .from(Lister[i]['jobs'])
                              .length >
                              0
                          ? Lister[i]['jobs'][0]['job'] +
                          "\n" +
                          Lister[i]['jobs'][0]
                          ['episode_count']
                              .toString() +
                          (Lister[i]['jobs'][0]['episode_count']
                              .toString() !=
                              "1"
                              ? " Episodes"
                              : "Episode") +
                          "\n" "Department of " +
                          Lister[i]['known_for_department']
                              .toString()
                          : ""
                          : type == "custpersoncrew"
                          ? Lister[i]['job']
                          : Lister[i]['character'],
                      maxLines: 3,
                      softWrap: true,
                      overflow: TextOverflow.ellipsis,
                      style: subtitleStyleList(
                        color: _Listcolorstitle[0] != null
                            ? _Listcolorstitle[i][1]
                            : Colors.blue,
                      ),
                    ),
                    Text(
                      Lister[i]['release_date'] ??
                          Lister[i]['first_air_date'] ??
                          "",
                      maxLines: 4,
                      softWrap: true,
                      overflow: TextOverflow.ellipsis,
                      style: subtitleStyleList(
                        color: _Listcolorstitle[0] != null
                            ? _Listcolorstitle[i][1]
                            : Colors.blue,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    ));
  }
  return Widgets; // Return the list of widgets
}

ROUTER(ID, sts, {sid = 0, eid = 0, name = ""}) {
  switch (sts) {
    case "tv":
      return DTV(ID: ID.toString(), media_type: sts);
      break;
    case "movie":
      return DMovie(ID: ID.toString(), media_type: sts);
      break;
    case "person":
      return Person(
        ID: ID.toString(),
        media_type: sts,
      );
    case "season":
      return Season(id: ID.toString(), sid: sid.toString(), name: name);
    case "episodes":
      return Episode(id: ID.toString(),
          sid: sid.toString(),
          eid: eid.toString(),
          name: name);
  }
}

QRGenerator(Map<String, dynamic> Links, maincolor, color, sts, id) {
  Links.removeWhere((key, value) => value == null);
  List<Widget> ImagesW = [];
  if (Links.length > 0) {
    if (Links.containsKey("imdb_id")) {
      var url = IMDB_ID + Links['imdb_id'];

      ImagesW.add(QrImageView(
        data: url,
        version: QrVersions.auto,
        size: 100.0,
        dataModuleStyle: QrDataModuleStyle(
          color: maincolor,
        ),
        backgroundColor: color,
        semanticsLabel: valyriaShowLinker(sts, id),
        eyeStyle: QrEyeStyle(color: maincolor),
      ));
    }
    if (Links.containsKey("wikidata_id")) {
      var url = WIKI_BASE + Links['wikidata_id'];

      ImagesW.add(QrImageView(
        data: url,
        version: QrVersions.auto,
        size: 100.0,
        dataModuleStyle: QrDataModuleStyle(
          color: maincolor,
        ),
        backgroundColor: color,
        semanticsLabel: valyriaShowLinker(sts, id),
        eyeStyle: QrEyeStyle(color: maincolor),
      ));
    }
    if (Links.containsKey("facebook_id")) {
      var url = FACEBOOK_BASE + Links['facebook_id'];

      ImagesW.add(QrImageView(
        data: url,
        version: QrVersions.auto,
        size: 100.0,
        dataModuleStyle: QrDataModuleStyle(
          color: maincolor,
        ),
        backgroundColor: color,
        semanticsLabel: valyriaShowLinker(sts, id),
        eyeStyle: QrEyeStyle(color: maincolor),
      ));
    }
    if (Links.containsKey("instagram_id")) {
      var url = INSTAGRAM_BASE + Links['instagram_id'];

      ImagesW.add(QrImageView(
        data: url,
        version: QrVersions.auto,
        size: 100.0,
        dataModuleStyle: QrDataModuleStyle(
          color: maincolor,
        ),
        backgroundColor: color,
        semanticsLabel: valyriaShowLinker(sts, id),
        eyeStyle: QrEyeStyle(color: maincolor),
      ));
    }
    if (Links.containsKey("twitter_id")) {
      var url = TWITTER_BASE + Links['twitter_id'];

      ImagesW.add(QrImageView(
        data: url,
        version: QrVersions.auto,
        size: 100.0,
        dataModuleStyle: QrDataModuleStyle(
          color: maincolor,
        ),
        backgroundColor: color,
        semanticsLabel: valyriaShowLinker(sts, id),
        eyeStyle: QrEyeStyle(color: maincolor),
      ));
    }
  }
  return ImagesW;
}

Widget ExternalIds(Map<String, dynamic> Links) {
  Links.removeWhere((key, value) => value == null);

  if (Links.length > 0) {
    List<dynamic> ImagesW = [];

    if (Links.containsKey("imdb_id")) {
      ImagesW.add(GestureDetector(
        onTap: () {
          var url = IMDB_ID + Links['imdb_id'];
          launchUrlString(url);
        },
        child: Image.asset(
          "assets/icons/imdb.png",
          height: 40,
          width: 40,
        ),
      ));
    }
    if (Links.containsKey("wikidata_id")) {
      ImagesW.add(GestureDetector(
        onTap: () {
          var url = WIKI_BASE + Links['wikidata_id'];
          launchUrlString(url);
        },
        child: Image.asset(
          "assets/icons/wiki.png",
          height: 40,
          width: 40,
        ),
      ));
    }
    if (Links.containsKey("facebook_id")) {
      ImagesW.add(GestureDetector(
        onTap: () {
          var url = FACEBOOK_BASE + Links['facebook_id'];
          launchUrlString(url);
        },
        child: Image.asset(
          "assets/icons/facebook.png",
          height: 40,
          width: 40,
        ),
      ));
    }
    if (Links.containsKey("instagram_id")) {
      ImagesW.add(GestureDetector(
        onTap: () {
          var url = INSTAGRAM_BASE + Links['instagram_id'];
          launchUrlString(url);
        },
        child: Image.asset(
          "assets/icons/instagram.png",
          height: 40,
          width: 40,
        ),
      ));
    }
    if (Links.containsKey("twitter_id")) {
      ImagesW.add(GestureDetector(
        onTap: () {
          var url = TWITTER_BASE + Links['twitter_id'];
          launchUrlString(url);
        },
        child: Image.asset(
          "assets/icons/twitter.png",
          height: 40,
          width: 40,
        ),
      ));
    }

    return FakeGlass(
      shape: LiquidRoundedSuperellipse(
        borderRadius: 20,
      ),
      settings: const LiquidGlassSettings(
        saturation: 3,

      ),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Row(
          spacing: 15,
          mainAxisSize: MainAxisSize.min,
          children: ImagesW.cast<Widget>(),
        ),
      ),
    );
  } else {
    return Text("");
  }
}

void SaveImage(url, Fname) async {
  HapticFeedback.mediumImpact();
  Future.delayed(Duration(microseconds: 800));
  HapticFeedback.mediumImpact();
  Fluttertoast.showToast(msg: "Saving Image...");
  var req = await http.get(Uri.parse(url));
  if (req.statusCode == 200) {
    var save = await SaverGallery.saveImage(
      Uint8List.fromList(req.bodyBytes),
      quality: 100,
      fileName: Fname,
      androidRelativePath: "Pictures/Valyria/Images",
      skipIfExists: true,
    );
    if (save.isSuccess) {
      Fluttertoast.showToast(msg: "Image Saved");
      HapticFeedback.mediumImpact();
    }
  }
}

Widget titleContainer(txt, context,
    {data = "", media_type = "", id = ""}) {
  return Column(
    children: [
      SizedBox(height: 20,),
      GestureDetector(
        onTap: () {
          HapticFeedback.heavyImpact();

          if (media_type == "photos" || media_type == "backdrops" ||
              media_type == "posters") {
            Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (context) =>
                        Grids(name: id,
                          data: data,
                        )));
          }

          else {
            if (media_type != "episode" && media_type != "videos" &&
                media_type != "seasons" && media_type != "prc") {
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (context) =>
                        Fulllister(
                          type: txt,
                          data: data,
                          media_type: media_type,
                          id: id,)),
              );
            }
          }
        },
        child: FakeGlass(
          shape: LiquidRoundedSuperellipse(
            borderRadius: 20,
          ),
          settings: const LiquidGlassSettings(
            blur: 1.5,
            saturation: 3,

          ),

          child: Container(
            padding: EdgeInsets.all(20),
            child: Row(mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  txt,
                  textAlign: TextAlign.center,
                  style: mainTitleStyle,

                ),
                media_type == "tv" || media_type == "movie" ||
                    media_type == "person" || media_type == "cast" ||
                    media_type == "posters" ||
                    media_type == "backdrops" ||
                    media_type == "photos"
                    ?
                Padding(
                  padding: const EdgeInsets.only(left: 8.0),
                  child: Icon(
                    Icons.open_in_new_rounded,
                    size: 14,
                    color: Colors.white,
                    blendMode: BlendMode.exclusion,),
                )
                    : Text("")
              ],
            ),
          ),
        ),
      ), SizedBox(height: 20,)],
  );
}

inttominute(int time) {
  if (time > 60) {
    if (time % 60 != 0) {
      return (time ~/ 60).toString() + "h " + (time % 60).toString() + "m";
    } else {
      return (time ~/ 60).toString() + "h";
    }
  } else {
    return time.toString() + "m";
  }
}

String formatDateShort(String date) {
  try {
    final clean = date.replaceAll(RegExp(r'\s+'), ' ');
    final parts = clean.split(',');

    final monthDay = parts[0].trim(); // January 30
    final md = monthDay.split(' ');

    final month = md[0].substring(0, 3).toLowerCase(); // jan
    final day = md[1]; // 30
    return '$day $month';
  } catch (e) {
    return "";
  }
}

Container ActorGenresGenrator(Map genres,
    Color main_color,
    context,) {
  var txt = "";
  List<Widget> ListsGenres = [];
  genres.forEach((key, value) {
    switch (key) {
      case "birthday":
        txt = value;
        break;
      case "known_for_department":
        txt = "Department of " + value;
        break;
      case "deathday":
        txt = "Died in " + value;
        break;
      case "place_of_birth":
        txt = "Born in " + value;
        break;
      default:
        txt = value;
    }
    ListsGenres.add(Container(
      padding: EdgeInsets.all(8),
      margin: EdgeInsets.all(8),
      decoration: BoxDecoration(
          color: Color(0x40dedede),
          borderRadius: BorderRadius.all(Radius.circular(30))),
      child: Text(
        txt,
        softWrap: true,
        style: TextStyle(
          backgroundColor: Colors.transparent,
          color: main_color,
        ),
      ),
    ));
  });

  return Container(
    padding: EdgeInsets.all(8),
    margin: EdgeInsets.only(top: 20, bottom: 20),
    decoration: BoxDecoration(
        color: Color(0x40dedede),
        borderRadius: BorderRadius.all(Radius.circular(20))),
    child: Wrap(
      direction: Axis.horizontal,
      children: ListsGenres,
    ),
  );
}

Widget genresGenerator(genres, Color main_color, context, {type = "none"}) {
  if (genres.length > 0) {
    List<Widget> ListsGenres = [];
    var name = "";
    var prename = "";
    for (var i = 0; i < genres.length; i++) {
      var txt = "";
      if (type == "none") {
        txt = genres[i]['name'];
      } else if (type == "alter") {
        txt = genres[i]["iso_3166_1"] + ": " + genres[i]['title'];
      } else if (type == "dmovie") {
        switch (i) {
          case 2:
            txt = inttominute(int.parse(genres[i]));
            break;
          case 1:
            txt = "Revenue: \$" +
                NumberFormat().format(int.parse(genres[i])).toString();
          case 3:
            txt = "Budget: \$" +
                NumberFormat().format(int.parse(genres[i])).toString();
            break;
          case 4:
            txt = double.parse(genres[i]).toStringAsFixed(1).toString() + "/10";

            break;
          default:
            txt = genres[i].toString();
            break;
        }
      } else if (type == "dtv") {
        switch (i) {
          case 0:
            txt = "First Episode: " + genres[i].toString();
            break;
          case 1:
            txt = "Last Episode: " + genres[i].toString();

          case 2:
            txt = "Number of Episodes: " + genres[i].toString();

            break;
          case 3:
            txt = genres[i].toStringAsFixed(1).toString() + "/10";

            break;
          case 4:
            txt = "${NumberFormat().format(genres[i]).toString()} Votes";
            break;
          default:
            txt = genres[i].toString();
            break;
        }
      }
      else if (type == "dseason") {
        switch (i) {
          case 1:
            txt = genres[i] + " Episodes";
            break;
          case 2:
            txt = "Season " + genres[i];
            break;
          case 3:
            txt = genres[i] + "/10";
          default:
            txt = genres[i];
            break;
        }
      } else if (type == "depisode") {
        switch (i) {
          case 1:
            txt = "Season " + genres[i].toString();
            break;
          case 2:
            txt = "Episode " + genres[i];
            break;
          case 3:
            txt = double.parse(genres[i]).toStringAsFixed(1).toString() + "/10";
          case 4:
            txt = int.parse(genres[i]) > 0
                ? genres[i].toString() + " Votes"
                : "no Votes";
          default:
            txt = genres[i];
            break;
        }
      } else {
        txt = genres[i];
        name = "";
        prename = "";
      }
      ListsGenres.add(
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: FakeGlass(settings: LiquidGlassSettings(
              blur: 4.0,
              saturation: 2,
              lightIntensity: 20,
              thickness: 20,
              refractiveIndex: 9,
              lightAngle: 5,
              ambientStrength: 50,
            ),
              shape: LiquidRoundedSuperellipse(
                borderRadius: 20,
              ),
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Text(
                  txt,
                  softWrap: true,
                  style: TextStyle(
                      backgroundColor: Colors.transparent,
                      foreground: Paint()
                        ..blendMode = BlendMode.exclusion
                        ..color = Colors.white
                  ),
                ),
              ),
            ),
          ));
    }
    return Column(
      children: [
        SizedBox(height: 20,),
        LiquidGlassLayer(useBackdropGroup: true, fake: true,
            settings: LiquidGlassSettings(
              blur: 4.0,
              saturation: 2,
              lightIntensity: 20,
              thickness: 20,
              refractiveIndex: 9,
              lightAngle: 5,
              ambientStrength: 50,
            ),
            child: LiquidGlass(
              shape: LiquidRoundedSuperellipse(
                borderRadius: 20,
              ),

              child: Wrap(
                direction: Axis.horizontal,
                children: ListsGenres,
              ),
            )),
        SizedBox(height: 20,)
      ],
    );
  }
  return Container();
}

var boxdecoration = BoxDecoration(
    color: Color(0x40dedede),
    borderRadius: BorderRadius.all(Radius.circular(20)));

SimpleList(Lister, context, _Listcolorstitle,
    {type = "", id = 0, name = "", simple = true}) {
  return FittedBox(
      fit: BoxFit.fill,
      child: FakeGlass(
        shape: LiquidRoundedSuperellipse(
          borderRadius: 20,
        ),
        settings: const LiquidGlassSettings(
          saturation: 3,

        ),
        child: SizedBox(height: List
            .from(Lister)
            .length == 1 ? 125 : 250,
          child: SingleChildScrollView(
            child: Column(
              children: ListerGetter(
                  Lister, context, _Listcolorstitle, type: type,
                  id: id,
                  name: name, simple: simple),
            ),
          ),
        ),
      ));
}

FakeGlass bigImageList(Lister, context,
    {type = "companies", name = "", poster = ""}) {
  return FakeGlass(
    shape: LiquidRoundedSuperellipse(
      borderRadius: 20,
    ),
    settings: const LiquidGlassSettings(
      saturation: 3,

    ),
    child: Container(
      width: MediaQuery
          .of(context)
          .size
          .width,
      height: 300,
      clipBehavior: Clip.hardEdge,
      padding: EdgeInsets.all(4),
      decoration: BoxDecoration(color: Colors.transparent),
      margin: EdgeInsets.only(left: 8, right: 8),
      child: PageView.builder(
          itemCount: Lister.length,
          itemBuilder: (context, i) {
            var link = "";
            var subname = "";
            var undersubname = "";
            switch (type) {
              case "companies":
                link = "logo_path";
                subname = "origin_country";
                undersubname = "origin_country";
                break;
              case "images":
              case "backdrops":
              case "posters":
              case "logos":
                link = "file_path";
                Lister[i]['name'] = Lister[i]['width'].toString() +
                    "x" +
                    Lister[i]['height'].toString() +
                    " | " +
                    Lister[i]['aspect_ratio'].toString();
                undersubname = "vote_average";
                break;
              case "videos":
                link = "key";
                subname = "name";
                undersubname =
                    Lister[i]['name'] + Lister[i]['published_at'];
                break;
            }
            return Column(children: [
              Flexible(
                child: GestureDetector(
                  onTap: () {
                    if (type == "videos") {
                      var url = YOUTUBE_WATCH + Lister[i]['key'];
                      launchUrlString(url);
                    } else if (type == "companies") {
                      HapticFeedback.heavyImpact();
                      Navigator.push(
                        context,
                        PageRouteBuilder(
                          transitionDuration: const Duration(milliseconds: 500),
                          pageBuilder: (context, animation,
                              secondaryAnimation) =>
                              Network(
                                  id: Lister[i]['id'].toString(),
                                  name: Lister[i]['name'],
                                  type: "company"),
                          transitionsBuilder:
                              (context, animation, secondaryAnimation, child) {
                            const begin = Offset(1.0, 0.0);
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
                    }
                  },
                  onLongPress: () {
                    if (type != "videos") {
                      var url = posterOriginal + Lister[i][link];
                      var Dname = DateTime.now().toString() + "_" + name;
                      SaveImage(url, Dname);
                    }
                  },
                  child: CachedNetworkImage(
                    imageUrl: type != "videos"
                        ? Lister[i][link] != null
                        ? PREPOSTER500 + Lister[i][link]
                        : ""
                        : PREPOSTER500 + poster,

                    imageBuilder: (context, imageProvider) =>
                        Container(clipBehavior: Clip.hardEdge, // مهم جداً

                          width: MediaQuery
                              .of(context)
                              .size
                              .width,
                          height: 200,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.all(Radius.circular(20)),
                            image: DecorationImage(
                              image: imageProvider,
                              fit: type == "companies" ? BoxFit.contain : BoxFit
                                  .cover,
                            ),
                          ),
                        ),

                    fadeInCurve: Curves.linear,
                    fadeInDuration: const Duration(milliseconds: 500),

                    placeholder: (context, url) =>
                        Container(
                          width: MediaQuery
                              .of(context)
                              .size
                              .width,
                          height: 200,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.all(Radius.circular(20)),
                          ),
                          child: Lottie.asset("assets/loadingb.json"),
                        ),

                    errorWidget: (context, url, error) =>
                        Container(
                          width: MediaQuery
                              .of(context)
                              .size
                              .width,
                          height: 200,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.all(Radius.circular(20)),
                            image: DecorationImage(
                              image: AssetImage(
                                type == "videos"
                                    ? "assets/bigloading.png"
                                    : "assets/bignophoto.png",
                              ),
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                  ),
                ),
              ),
              Text(
                Lister[i]['name'],
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(foreground: Paint()
                  ..blendMode = BlendMode.exclusion
                  ..color = Colors.white),
              ),
              Text(Lister[i][undersubname].toString() + "/10", maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(foreground: Paint()
                    ..blendMode = BlendMode.exclusion
                    ..color = Colors.white,))
            ]);
          }),
    ),
  );
}

getReviews(Lister, Fcontext) {
  var ArrLister = List.from(Lister);
  if (ArrLister.length > 0) {
    return FakeGlass(
      shape: LiquidRoundedSuperellipse(
        borderRadius: 20,
      ),
      settings: const LiquidGlassSettings(
        saturation: 3,

      ),
      child: Container(
        width: MediaQuery
            .of(Fcontext)
            .size
            .width,
        height: MediaQuery
            .of(Fcontext)
            .size
            .height,
        margin: EdgeInsets.only(left: 14, right: 14),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.all(Radius.circular(20))),
        child: ListView.builder(
            itemCount: ArrLister.length,
            itemBuilder: (context, i) {
              return Container(
                  margin: EdgeInsets.all(10),
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.all(Radius.circular(20))),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          margin: EdgeInsets.all(10),
                          child: CircleAvatar(
                            radius: 20,
                            backgroundImage: ArrLister[i]['author_details']
                            ['avatar_path'] !=
                                null
                                ? NetworkImage(PREPOSTER92 +
                                ArrLister[i]['author_details']['avatar_path'])
                                : AssetImage("assets/non.jpg"),
                          ),
                        ),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.max,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ArrLister[i]['author'],
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    foreground: Paint()
                                      ..blendMode = BlendMode.exclusion
                                      ..color = Colors.white
                                ),
                              ),
                              Text(
                                ArrLister[i]['content'],
                                style: TextStyle(
                                    foreground: Paint()
                                      ..blendMode = BlendMode.exclusion
                                      ..color = Colors.white
                                ),
                              ),
                              Container(
                                margin: EdgeInsets.only(top: 10),
                                child: Text(
                                  ArrLister[i]['created_at'],
                                  style: TextStyle(
                                      foreground: Paint()
                                        ..blendMode = BlendMode.exclusion
                                        ..color = Colors.white
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ));
            }),
      ),
    );
  } else {
    return Text("");
  }
}

int getDay(String inputDate) {
  String normalizedDate = inputDate.replaceAll(RegExp(r'\s+'), ' ');
  DateTime date = DateFormat('MMMM d, yyyy', 'en_US').parse(normalizedDate);
  return date.day;
}

// Extract month as integer (1-12)
int getMonth(String inputDate) {
  String normalizedDate = inputDate.replaceAll(RegExp(r'\s+'), ' ');
  DateTime date = DateFormat('MMMM d, yyyy', 'en_US').parse(normalizedDate);
  return date.month;
}

// Extract two-digit year as integer
int getTwoDigitYear(String inputDate) {
  String normalizedDate = inputDate.replaceAll(RegExp(r'\s+'), ' ');
  DateTime date = DateFormat('MMMM d, yyyy', 'en_US').parse(normalizedDate);
  return date.year; // Extracts last two digits (e.g., 2025 → 25)
}

dateformatter(String inputDate) {
  return getDay(inputDate) + getMonth(inputDate) + getTwoDigitYear(inputDate);
}


List<Widget> SeasonsLister(List Lister, BuildContext context,
    {type = null, sid = 0}) {
  var Widgets = <Widget>[]; // Specify the type as List<Widget>

  late var ImageWid;
  late var imagePath;

  for (var i = 0; i < Lister.length; i++) {
    if (Lister[i]['poster_path'] != null) {
      imagePath = PREPOSTER92 + Lister[i]['poster_path'];
    } else if (Lister[i]['profile_path'] != null) {
      imagePath = PREPOSTER92 + Lister[i]['profile_path'];
    } else {
      imagePath = "";
    }

    Widgets.add(
      OpenContainer(
        openBuilder: (context, action) {
          return ROUTER(
            Lister[i]['id'].toString(),
            type != null
                ? type == "custperson"
                ? Lister[i]['media_type']
                : type
                : Lister[i]['media_type'],
          );
        },
        transitionDuration: Duration(milliseconds: 500),
        closedColor: Colors.transparent,
        closedShape: i == 0
            ? RoundedRectangleBorder(
            side: BorderSide(color: Colors.transparent),
            borderRadius: BorderRadius.only(
                topLeft: Radius.circular(20), topRight: Radius.circular(20)))
            : i == Lister.length - 1
            ? RoundedRectangleBorder(
            side: BorderSide(color: Colors.transparent),
            borderRadius: BorderRadius.only(
                bottomRight: Radius.circular(20),
                bottomLeft: Radius.circular(20)))
            : RoundedRectangleBorder(),
        closedBuilder: (context, action) {
          return FittedBox(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 70,
                  height: 100,
                  margin: EdgeInsets.all(10),
                  decoration: BoxDecoration(
                      color: Colors.black,
                      borderRadius: BorderRadius.all(Radius.circular(12))),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(children: [
                    CachedNetworkImage(
                      imageBuilder: (context, imageProvider) =>
                          Stack(
                            children: [
                              Image(
                                image: imageProvider,
                                fit: BoxFit.fill,
                                width: 70,
                                height: 100,
                              ),
                            ],
                          ),
                      width: 70,
                      height: 100,
                      fadeInDuration: Duration(milliseconds: 500),
                      placeholder: (context, url) =>
                          Image.asset(
                            "assets/loading.png",
                            fit: BoxFit.fill,
                          ),
                      imageUrl: Lister[i]['poster_path'] != null
                          ? PREPOSTER92 + Lister[i]['poster_path']
                          : Lister[i]['profile_path'] != null
                          ? PREPOSTER92 + Lister[i]['profile_path']
                          : Lister[i]['img'] != null
                          ? PREPOSTER154 + Lister[i]['img']
                          : "",
                      errorWidget: (context, url, error) =>
                          Image.asset(
                            type == "movie" || type == "tv"
                                ? "assets/defposter.jpg"
                                : Lister[i]['gender'] == 2
                                ? "assets/male.png"
                                : Lister[i]['gender'] == 1
                                ? "assets/female.png"
                                : "assets/non.jpg",
                            fit: BoxFit.cover,
                          ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Container(
                          margin: EdgeInsets.all(5),
                          child: Lister[i]['vote_average'] != null
                              ? SingleGradientStackCircularProgressBar(
                            animationDuration: Duration(),
                            isTextShow: false,
                            size: 15,
                            progressStrokeWidth: 4,
                            backStrokeWidth: 5,
                            startAngle: 0,
                            mergeMode: false,
                            maxValue: 10,
                            backColor: const Color(0x80dedede),
                            barValue: Lister[i]['vote_average'],
                            barColores: [
                              Color(0xFFe74c3c),
                              Color(0xFFe67e22),
                              Color(0xFF2ecc71),
                              Color(0xFF9b59b6),
                            ],
                          )
                              : Text(""),
                        ),
                      ],
                    )
                  ]),
                ),
                Container(
                  width: MediaQuery
                      .of(context)
                      .size
                      .width - 130,
                  margin: EdgeInsets.fromLTRB(8, 8, 2, 20),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        child: Row(children: [
                          Row(
                            children: [
                              Text(
                                (i + 1).toString() +
                                    ". " +
                                    (Lister[i]['original_name'] != null
                                        ? Lister[i]['original_name']
                                        : Lister[i]['original_title'] != null
                                        ? Lister[i]['original_title']
                                        : Lister[i]['name']),
                                overflow: TextOverflow.ellipsis,
                                style: titleTextStyle(
                                  color: Colors.white,
                                ),
                                maxLines: 1,
                              ),
                              type != "person" &&
                                  Lister[i]['media_type'] != "person"
                                  ? Padding(
                                padding: const EdgeInsets.only(left: 4),
                                child: Icon(
                                  type == "movie" ||
                                      Lister[i]['media_type'] == "movie"
                                      ? Icons.movie_creation_outlined
                                      : Icons.live_tv_rounded,
                                  size: 17,
                                  color: Colors.white,
                                ),
                              )
                                  : SizedBox.shrink()
                            ],
                          ),
                        ]),
                      ),
                      Text(
                        type != "custperson" && type != "custpersoncrew"
                            ? Lister[i]['overview'] != null
                            ? Lister[i]['overview']
                            : Lister[i]['character'] != null
                            ? Lister[i]['character']
                            : Lister[i]['job'] != null
                            ? Lister[i]['job']
                            : Lister[i]['roles'] != null &&
                            List
                                .from(Lister[i]['roles'])
                                .length >
                                0
                            ? Lister[i]['roles'][0]['character'] +
                            "\n" +
                            Lister[i]['roles'][0]['episode_count']
                                .toString() +
                            (Lister[i]['roles'][0]['episode_count']
                                .toString() !=
                                "1"
                                ? " Episodes"
                                : " Episode") +
                            "\n" +
                            "Department of " +
                            Lister[i]['known_for_department']
                                .toString()
                            : Lister[i]['jobs'] != null &&
                            List
                                .from(Lister[i]['jobs'])
                                .length >
                                0
                            ? Lister[i]['jobs'][0]['job'] +
                            "\n" +
                            Lister[i]['jobs'][0]['episode_count']
                                .toString() +
                            (Lister[i]['jobs'][0]['episode_count']
                                .toString() !=
                                "1"
                                ? " Episodes"
                                : " Episode") +
                            "\n" +
                            "Department of " +
                            Lister[i]['known_for_department']
                                .toString()
                            : ""
                            : type == "custpersoncrew"
                            ? Lister[i]['job']
                            : Lister[i]['character'],
                        maxLines: 4,
                        softWrap: true,
                        overflow: TextOverflow.ellipsis,
                        style: subtitleStyleList(
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        Lister[i]['release_date'] ??
                            Lister[i]['first_air_date'] ??
                            "",
                        maxLines: 5,
                        softWrap: true,
                        overflow: TextOverflow.ellipsis,
                        style: subtitleStyleList(
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  return Widgets; // Return the list of widgets
}

getQuote() async {
  var quoteReq = await dio.get(
      "https://quotes.alakhpc.com/quotes/1");
  if (quoteReq.statusCode == 200 && quoteReq.data.length > 0) {
    var Quote = quoteReq.data;
    return [
      Quote['text'].toString(),
      Quote['show'].toString(),
      Quote['character'].toString()
    ];
  }
  else {
    return ["", "", ""];
  }
}

EpisodesLister(type, List Lister, Color color, context) {
  List<Widget> Widgets = [];
  for (var i = 0; i < Lister.length; i++) {
    Widgets.add(OpenContainer(
      openBuilder: (context, action) {
        return ROUTER(
            Lister[i]['show_id'], type, sid: Lister[i]['season_number'],
            eid: Lister[i]['episode_number']);
      },
      transitionDuration: Duration(milliseconds: 500),
      closedColor: Colors.transparent,
      closedShape: i == 0
          ? RoundedRectangleBorder(
          side: BorderSide(color: Colors.transparent),
          borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20), topRight: Radius.circular(20)))
          : i == Lister.length - 1
          ? RoundedRectangleBorder(
          side: BorderSide(color: Colors.transparent),
          borderRadius: BorderRadius.only(
              bottomRight: Radius.circular(20),
              bottomLeft: Radius.circular(20)))
          : RoundedRectangleBorder(),
      closedBuilder: (context, action) {
        return Column(children: [
          Container(
            height: 210,
            width: 320,
            clipBehavior: Clip.hardEdge,
            decoration: BoxDecoration(
                borderRadius: BorderRadius.all(Radius.circular(10))),
            child: CachedNetworkImage(
              imageBuilder: (context, imageProvider) =>
                  Stack(
                    children: [
                      Image(
                        image: imageProvider,
                        fit: BoxFit.fill,
                        width: MediaQuery
                            .of(context)
                            .size
                            .width,
                        height: 200,
                      ),
                    ],
                  ),
              width: MediaQuery
                  .of(context)
                  .size
                  .width,
              height: 200,
              fadeInDuration: Duration(milliseconds: 500),
              placeholder: (context, url) =>
                  Image.asset(
                    "assets/loading.png",
                    fit: BoxFit.fill,
                  ),
              imageUrl: Lister[i]['still_path'] != null
                  ? PREPOSTER300 + Lister[i]['still_path']
                  : "",
              errorWidget: (context, url, error) =>
                  Image.asset("assets/defposter.jpg"),
            ),
          ),
          Text(
            Lister[i]['name'],
            style: TextStyle(color: Color(0x80dedede)),
          ),
          Text(Lister[i]["vote_average"].toStringAsFixed(1).toString() + "/10",
              style: TextStyle(color: Color(0x80dedede)))
        ]);
      },
    ));
  }
  return Container(
    width: MediaQuery
        .of(context)
        .size
        .width,
    height: 300,
    padding: EdgeInsets.all(8),
    margin: EdgeInsets.only(top: 20, bottom: 20),
    decoration: BoxDecoration(
        color: Color(0x40dedede),
        borderRadius: BorderRadius.all(Radius.circular(20))),
    child: SingleChildScrollView(
      child: Column(
        children: Widgets,
      ),
    ),
  );
}

se(s, e) {
  var l = [int.parse(s), int.parse(e)];
  var x = "";
  for (var i = 0; i < l.length; i++) {
    var y = "";

    if (l[i] < 10) {
      y += "0" + l[i].toString();
    }
    else {
      y = l[i].toString();
    }
    if (i == 0) {
      x += "S" + y;
    }
    else {
      x += "E" + y;
    }
  }
  return x;
}

vidgetter(type, id) {
  String? vid = "";
  id = int.parse(id);
  if (type == "tv") {
    vid = DatasJson.sound_ids_tv[id]?[Random().nextInt(
        DatasJson.sound_ids_tv[id]!.length)];
  }
  else {
    vid = DatasJson.sound_ids_movie[id]?[Random().nextInt(
        DatasJson.sound_ids_movie[id]!.length)];
  }
  Fluttertoast.showToast(msg: vid.toString());
  if (vid == null) {
    return "";
  }
  else {
    return vid;
  }
}


ImageSlider(images, context, name) {
  return CarouselSlider.builder(
    itemCount: List
        .from(images)
        .length,
    itemBuilder: (BuildContext context, int i,
        int pageViewIndex) =>
        GestureDetector(
          onLongPress: () {
            var url = posterOriginal + images[i]['file_path'];
            var Dname = DateTime.now().toString() + "_" + name;
            SaveImage(url, Dname);
          },
          child: FittedBox(
            child: Container(
              clipBehavior: Clip.hardEdge,
              decoration: BoxDecoration(
                  borderRadius:
                  BorderRadius.all(
                      Radius.circular(20))),
              child: CachedNetworkImage(
                  imageUrl: PREPOSTER300 + images[i]['file_path']),
            ),
          ),
        ),
    options: CarouselOptions(
      height: 440,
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
  );
}

String removeSpecialCharacters(String input) {
  // This regex matches any character that is not a letter, digit, or whitespace
  return input.replaceAll(RegExp(r'[^a-zA-Z0-9\s]'), '');
}

ImageSliderNAV(id, sts, name, images, context, {ns = 0}) {
  return CarouselSlider.builder(
      options: CarouselOptions(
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
      itemCount: List
          .from(images)
          .length,
      itemBuilder: (BuildContext context, int i,
          int pageViewIndex) =>
          OpenContainer(
              openBuilder: (context, action) {
                return Posterer(id: id, sts: sts,
                  img: images[i], ns: ns,);
              },
              transitionDuration: Duration(milliseconds: 500),
              closedColor: Colors.transparent,
              closedShape: i == 0
                  ? RoundedRectangleBorder(
                  side: BorderSide(color: Colors.transparent),
                  borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(20),
                      topRight: Radius.circular(20)))
                  : i == images.length - 1
                  ? RoundedRectangleBorder(
                  side: BorderSide(color: Colors.transparent),
                  borderRadius: BorderRadius.only(
                      bottomRight: Radius.circular(20),
                      bottomLeft: Radius.circular(20)))
                  : RoundedRectangleBorder(),
              closedBuilder: (context, action) {
                return FittedBox(
                    child: Row(children: [
                      GestureDetector(
                        onLongPress: () {
                          var url = posterOriginal + images[i]['file_path'];
                          var Dname = DateTime.now().toString() + "_" +
                              removeSpecialCharacters(name);
                          SaveImage(url, Dname);
                        },
                        child: FittedBox(
                          child: Container(
                            clipBehavior: Clip.hardEdge,
                            decoration: BoxDecoration(
                                borderRadius:
                                BorderRadius.all(
                                    Radius.circular(20))),
                            child: CachedNetworkImage(
                                imageUrl: PREPOSTER300 +
                                    images[i]['file_path']),
                          ),
                        ),
                      ),
                    ]
                    ));
              }));
}

valyriaShowLinker(sts, id) {
  return "$MEDIA_URL/$sts/$id/";
}

Future<void> deleteProduct(dynamic key) async {
  final box = Hive.box<DataModel>("history");
  await box.delete(key);
}

Future<void> deleteProductcart(dynamic key) async {
  final box = Hive.box<cart>('cart');
  await box.delete(key);
}

Future<DataModel?> getProductByKey(dynamic key) async {
  final box = Hive.box<DataModel>('history'); // فتح الصندوق
  final product = box.get(key); // الحصول على العنصر باستخدام المفتاح

  return product; // إذا كان العنصر موجودًا، سيُرجع العنصر، وإذا لم يكن موجودًا، سيُرجع null
}

Future<cart?> getProductByKeycart(dynamic key) async {
  final box = Hive.box<cart>('cart'); // فتح الصندوق
  final product = box.get(key); // الحصول على العنصر باستخدام المفتاح

  return product; // إذا كان العنصر موجودًا، سيُرجع العنصر، وإذا لم يكن موجودًا، سيُرجع null
}

Future<bool?> isinbox(dynamic key) async {
  final box = Hive.box<DataModel>('history'); // فتح الصندوق
  final product = box
      .get(key)
      ?.isInBox; // الحصول على العنصر باستخدام المفتاح

  return product; // إذا كان العنصر موجودًا، سيُرجع العنصر، وإذا لم يكن موجودًا، سيُرجع null
}

Future<bool?> isinboxcart(dynamic key) async {
  final box = Hive.box<cart>('cart'); // فتح الصندوق
  final product = box
      .get(key)
      ?.isInBox; // الحصول على العنصر باستخدام المفتاح

  return product; // إذا كان العنصر موجودًا، سيُرجع العنصر، وإذا لم يكن موجودًا، سيُرجع null
}

getAllProducts() {
  final box = Hive.box<DataModel>('history');
  return box.values
      .toList()
      .reversed
      .toList(); // ✅ Reverse the list
}

getAllProductscart() {
  final box = Hive.box<cart>('cart');
  return box.values
      .toList()
      .reversed
      .toList(); // ✅ Reverse the list
}

Future<void> addProduct(DataModel product, {table = "history"}) async {
  final box = Hive.box<DataModel>(table);
  await box.add(product);
}

Future<void> addProductcart(cart product) async {
  final box = Hive.box<cart>('cart');
  await box.add(product);
}


// void updateData(String id, String newName) async {
//   var box = Hive.box('database');
//   var data = box.get(id) as DataModel?;
//
//   if (data != null) {
//     data.name = newName;
//     await data.save(); // تحديث البيانات
//     print("Data updated!");
//   } else {
//     print("No data found!");
//   }
// }
String formatNumbers(int number) {
  if (number >= 1000000) {
    return '${(number / 1000000).toStringAsFixed(1)}M'; // Millions
  } else if (number >= 1000) {
    return '${(number / 1000).toStringAsFixed(1)}k'; // Thousands
  } else {
    return number.toString(); // Less than 1000
  }
}

Future<void> refreshGallery(String filePath) async {
  const platform = MethodChannel('com.example.gallery_update');
  try {
    await platform.invokeMethod('refreshGallery', {'path': filePath});
  } on PlatformException catch (e) {
    print("Failed to refresh gallery: ${e.message}");
  }
}

randomQuote(id, sts) {
  var quote = DatasJson.quotes[int.parse(id)]?[Random().nextInt(
      DatasJson.quotes[int.parse(id)]!.length)];
  HapticFeedback.mediumImpact();
  return quote.toString();
}

rateColor(rate, Color color) {
  if (rate >= 9) {
    return color;
  }
  else if (rate >= 8 && rate < 9) {
    return color.shade800;
  } else if (rate >= 7 && rate < 8) {
    return color.shade700;
  } else if (rate >= 6 && rate < 7) {
    return color.shade600;
  } else if (rate >= 5 && rate < 6) {
    return color.shade500;
  } else if (rate < 5) {
    return color.shade400;
  }
}

Widget sectionTitle(String title) {
  return Padding(
    padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
    child: Text(
      title,
      style: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: Colors.white,
      ),
    ),
  );
}

Widget personTile({required String name,
  required String role,
  required String image,
  required context,
  required id, department}) {
  return GestureDetector(
    onTap: () {
      HapticFeedback.heavyImpact();
      Navigator.push(
        context,
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 500),
          pageBuilder: (context, animation, secondaryAnimation) =>
              Person(ID: id, media_type: "person"),
          transitionsBuilder:
              (context, animation, secondaryAnimation, child) {
            const begin = Offset(1.0, 0.0); // start off-screen right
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
    child: Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white24,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.all(Radius.circular(5))),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: CachedNetworkImage(
                  width: 70,
                  height: 100,
                  fit: BoxFit.cover,
                  fadeInDuration: const Duration(milliseconds: 500),
                  placeholder: (context, url) =>
                      Container(
                        child: Lottie.asset(
                          "assets/loadingb.json",
                        ),
                        decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.all(
                                Radius.circular(20))),
                      ),
                  imageUrl: image,
                  errorWidget: (context, url, error) =>
                      Image.asset(
                        "assets/non.jpg",
                        fit: BoxFit.cover,
                      ),
                ),
              )),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                if(department != null )
                  Text(
                    "$role • " + department,
                    style: TextStyle(
                      color: Colors.white.withOpacity(.6),
                      fontSize: 12,
                    ),
                  )
                else
                  Text(
                    role,
                    style: TextStyle(
                      color: Colors.white.withOpacity(.6),
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}


Future<Object> getDeviceInfo({bool withGps = false}) async {
  final plugin = DeviceInfoPlugin();
  final Map<String, dynamic> info;

  // ---- Device info ----
  if (kIsWeb) {
    final i = await plugin.webBrowserInfo;
    info = {
      'platform': 'web',
      'browser': i.browserName.name,
      'userAgent': i.userAgent,
      'os': i.platform,
    };
  } else if (defaultTargetPlatform == TargetPlatform.android) {
    final i = await plugin.androidInfo;
    info = {
      'platform': 'android',
      'brand': i.brand,
      'model': i.model,
      'os': 'Android ${i.version.release}',
      'sdk': i.version.sdkInt,
    };
  } else if (defaultTargetPlatform == TargetPlatform.iOS) {
    final i = await plugin.iosInfo;
    info = {
      'platform': 'ios',
      'model': i.utsname.machine,
      'os': '${i.systemName} ${i.systemVersion}',
    };
  } else {
    info = {'platform': 'other'};
  }

  // ---- Location ----
  if (withGps) {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        info['locationError'] = 'Location services disabled';
        return info;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        info['locationError'] = 'Location permission denied';
        return info;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high),
      );
      info['latitude'] = pos.latitude;
      info['longitude'] = pos.longitude;

      try {
        final res = await Dio().get(
          'https://api.bigdatacloud.net/data/reverse-geocode-client',
          queryParameters: {
            'latitude': pos.latitude,
            'longitude': pos.longitude,
            'localityLanguage': 'en',
          },
        );
        info['country'] = res.data['countryName'];
        info['countryCode'] = res.data['countryCode'];
      } catch (_) {
        // Coordinates are still returned if the country lookup fails
      }
    } catch (e) {
      info['locationError'] = e.toString();
    }
  }


  return jsonEncode(info);
}