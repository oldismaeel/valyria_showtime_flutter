import 'package:animations/animations.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:valyriashowtimes/Loader.dart';
import 'package:valyriashowtimes/main.dart';

import 'Functions.dart';

class Fulllister extends StatefulWidget {
  final String type;
  final dynamic data;

  final String media_type;
  final String id;
  final bool isHome;

  const Fulllister({
    super.key,
    required this.type,
    required this.data,
    required this.media_type,
    required this.id,
    this.isHome = false,
  });

  @override
  State<Fulllister> createState() => _FulllisterState();
}

class _FulllisterState extends State<Fulllister> {
  var Controller = ScrollController();
  var pageKey = 1;
  var dio = Dio();
  dynamic res = [];
  var _isLoading = false;
  var media_type = "";

  @override
  void initState() {
    print(this.widget.data);
    Controller.addListener(() {
      if (Controller.position.atEdge) {
        if (Controller.position.pixels > 0) {
          print(Controller.position.pixels.toString());
          getter();
        }
      }
    });
    setState(() {
      media_type = this.widget.media_type;
    });
    if (this.widget.data != "") {
      var ress = this.widget.data;
      if (media_type == "person" || media_type == "cast") {
        ress = this.widget.data;
      } else {
        ress = this.widget.data['results'];
      }
      setState(() {
        res = ress;
      });
    } else {
      setState(() {
        _isLoading = true;
        pageKey = 0;
      });
      getter();
    }

    super.initState();
  }

  Future<void> getter() async {
    if (this.widget.type != "person") {
      HapticFeedback.mediumImpact();
      setState(() {
        pageKey += 1;
      });
      // Fetch data from the API

      var link = "";
      if (!this.widget.isHome) {
        link =
            "$PREAPI/${media_type}/${this.widget.id}/${this.widget.type.toString().toLowerCase()}?language=en-US&page=${pageKey}&api_key=57a8578601f52f3ab3457fb2545693b1";
      } else {
        switch (this.widget.type) {
          case "Trending Actors":
            link =
                "$PREAPI/person/popular?api_key=57a8578601f52f3ab3457fb2545693b1&language=en-US&page=${pageKey}";
            media_type = "person";
            setState(() {
              media_type = "person";
            });
            break;
          case "Airing Today":
            link = PREAPI +
                "/tv/airing_today?api_key=57a8578601f52f3ab3457fb2545693b1&language=en-US&page=${pageKey}";
            setState(() {
              media_type = "tv";
            });
            break;
          case "Upcoming Movies":
            link = PREAPI +
                "/movie/upcoming?api_key=57a8578601f52f3ab3457fb2545693b1&language=en-US&page=${pageKey}";
            setState(() {
              media_type = "movie";
            });
            break;
          case "Most Popular Movies":
            link = PREAPI +
                "/discover/movie?api_key=57a8578601f52f3ab3457fb2545693b1&language=en-US&sort_by=popularity.desc&include_video=false&with_watch_monetization_types=flatrate&page=${pageKey}";
            setState(() {
              media_type = "movie";
            });
            break;
          case "Most Popular TV Shows":
            link = PREAPI +
                "/discover/tv?api_key=57a8578601f52f3ab3457fb2545693b1&language=en-US&sort_by=popularity.desc&include_video=false&with_watch_monetization_types=flatrate&page=${pageKey}";
            setState(() {
              media_type = "tv";
            });
            break;
        }
      }
      print(link);

      final response = await dio.get(link);

      if (response.statusCode == 200) {
        var jsonRes = response.data;
        setState(() {
          res.addAll(jsonRes['results']);
        });
        print(res);
      } else {
        // Handle error
        Fluttertoast.showToast(msg: "Failed to load data");
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(
          this.widget.type,
          style: TextStyle(color: Colors.white),
        ),
        iconTheme: IconThemeData(color: Colors.white),
      ),
      body: Container(
        width: MediaQuery.of(context).size.width,
        color: Colors.white,
        height: MediaQuery.of(context).size.height,
        child: res.length > 0
            ? ListView.builder(
                controller: Controller,
                itemCount: res.length,
                itemBuilder: (context, i) {
                  final title = res[i]['original_title'];
                  final fallback = res[i]['original_name'] ?? 'Untitled';
                  return OpenContainer(
                    closedColor: Colors.white,
                    openBuilder: (context, action) {
                      return ROUTER(
                          res[i]['id'].toString(),
                          media_type == "cast"
                              ? res[i]['media_type']
                              : media_type);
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
                                color: Colors.black,
                                borderRadius:
                                    BorderRadius.all(Radius.circular(12))),
                            clipBehavior: Clip.hardEdge,
                            child: CachedNetworkImage(
                              imageBuilder: (context, imageProvider) => Stack(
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
                              placeholder: (context, url) => Image.asset(
                                "assets/loading.png",
                                fit: BoxFit.fill,
                              ),
                              imageUrl: res[i]['poster_path'] != null
                                  ? PREPOSTER92 + res[i]['poster_path']
                                  : res[i]['profile_path'] != null
                                      ? PREPOSTER92 + res[i]['profile_path']
                                      : res[i]['img'] != null
                                          ? PREPOSTER154 + res[i]['img']
                                          : "",
                              errorWidget: (context, url, error) => Image.asset(
                                this.widget.type == "movie" ||
                                        this.widget.type == "tv"
                                    ? "assets/defposter.jpg"
                                    : res[i]['gender'] == 2
                                        ? "assets/male.png"
                                        : res[i]['gender'] == 1
                                            ? "assets/female.png"
                                            : "assets/non.jpg",
                                fit: BoxFit.cover,
                              ),
                            ),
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
                                      "${i + 1}. ${title ?? fallback}",
                                      overflow: TextOverflow.ellipsis,
                                      style: titleTextStyle(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .inversePrimary),
                                      maxLines: 1,
                                    ),
                                  ),
                                ]),
                                Text(
                                  widget.media_type != "person" &&
                                          widget.media_type != "cast"
                                      ? (res[i]['overview'] ?? '')
                                      : res[i]['job'] ??
                                          res[i]['character'] ??
                                          '',
                                  maxLines: 2,
                                  softWrap: true,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: Colors.black),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  );
                })
            : !_isLoading
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Image.asset(
                        "assets/nd.png",
                        fit: BoxFit.fill,
                      ),
                    ],
                  )
                : Loader(),
      ),
    );
  }
}
