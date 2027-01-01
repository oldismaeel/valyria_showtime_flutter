import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:lottie/lottie.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:screenshot/screenshot.dart';
import 'package:valyriashowtimes/Functions.dart';
import 'package:valyriashowtimes/main.dart';

class Posterer extends StatefulWidget {
  final String id;
  final String sts;
  final Map<String, dynamic> img;
  final int ns;

  const Posterer({
    super.key,
    required this.id,
    required this.sts,
    required this.img,
    required this.ns,
  });

  @override
  State<Posterer> createState() => _PostererState();
}

class _PostererState extends State<Posterer> {
  var color = Color(0xff000000);
  var maincolor = Color(0xff000000);
  var img = "";
  var vote = 1.0;
  var name = "";
  var link = "";
  var backdrop = "";
  var dio = Dio();
  var id = "";
  var sts = "";
  var quote = "";
  var overview = "";
  var _results = {};
  var _isLoading = true;
  var backdropColor = Color(0xffAA4A44);
  var backdropColormain = Color(0xffAA4A44);
  var orientation = Orientation.portrait;
  Map<String, List<String>> _ERates = {};
  List<DataColumn> _columns = [];
  int maxEpisode = 0;

  ScreenshotController screenshotController = ScreenshotController();

  Future<void> _captureScreenshot() async {
    screenshotController.capture().then((image) async {
      if (image != null) {
        var namePAth = "SCN_" +
            DateTime.now().millisecond.toString() +
            removeSpecialCharacters(name) +
            ".png";
        final filePath =
            '${Directory('/storage/emulated/0/Pictures/').path}' + namePAth;
        File file = File(filePath);
        await file.writeAsBytes(image);
        HapticFeedback.mediumImpact();
        Fluttertoast.showToast(msg: "ScreenShot Saved to $filePath");
        refreshGallery(filePath);
      }
    }).catchError((onError) {
      print(onError);
    });
  }

  handler() async {
    id = this.widget.id;
    sts = this.widget.sts;
    try {
      var seasons = "";
      for (int i = 1; i <= this.widget.ns; i++) {
        seasons += "season/" + i.toString() + ",";
      }
      final req = await dio.get(PREAPI +
          "/$sts/$id?api_key=57a8578601f52f3ab3457fb2545693b1&language=en-US&append_to_response=external_ids,$seasons");
      if (req.statusCode == 200) {
        _results = req.data;
        for (int j = 1; j <= this.widget.ns; j++) {
          var seasonstr = "season/$j";
          _ERates["s" + j.toString()] = [];
          var season = _results[seasonstr]['episodes'];
          if (List.from(season).length > maxEpisode) {
            maxEpisode = List.from(season).length;
          }

          for (int k = 0; k < List.from(season).length; k++) {
            _ERates["s" + j.toString()]
                ?.add(season[k]['vote_average'].toStringAsFixed(1));
          }
        }
        _columns.add(DataColumn(label: Text("data")));

        List<Future<List<Color?>>> futuresSubTitle = [];
        futuresSubTitle.add(colorExtractorPoster(this.widget.img['file_path']));
        var listt = await Future.wait(futuresSubTitle);
        List<Future<List<Color?>>> futuresSubTitleB = [];
        futuresSubTitleB.add(colorExtractorPoster(_results["backdrop_path"]));
        var listtB = await Future.wait(futuresSubTitleB);
        _columns = ["EP/S", ..._ERates.keys]
            .map((season) => DataColumn(
                    label: Text(
                  season.toString(),
                  style: TextStyle(
                      color: listt[0][0] != listt[0][1]!
                          ? listt[0][0]!
                          : Colors.grey),
                )))
            .toList();
        setState(() {
          img = posterOriginal + this.widget.img['file_path'].toString();
          maincolor = listt[0][1]!;
          color = listt[0][0] != listt[0][1]! ? listt[0][0]! : Colors.grey;
          vote = _results['vote_average'];
          name = _results['original_name'] != null
              ? _results['original_name']
              : _results['original_title'] != null
                  ? _results['original_title']
                  : _results['name'];
          link = _results['homepage'];
          id = this.widget.id;
          sts = this.widget.sts;
          quote = _results['tagline'];
          overview = _results['overview'];
          _isLoading = false;
          orientation = MediaQuery.of(context).orientation;
          backdrop = posterOriginal + _results['backdrop_path'];
          backdropColormain = listtB[0][0]!;
          backdropColor = listtB[0][1]!;
        });
      }
    } catch (e) {
      handler();
    }
  }

  @override
  void initState() {
    handler();
    super.initState();
  }

  List<Widget> filterposterer() {
    List<Widget> widgets = [];
    var datas = [];
    if (this.widget.sts == "movie") {
      datas.add(_results['spoken_languages'][0]['iso_639_1']
          .toString()
          .toUpperCase());
      datas.add(inttominute(_results['runtime']));
      datas.add(_results['production_countries'][0]['iso_3166_1']);
      datas.add(_results['vote_average'].toStringAsFixed(1));
      datas.add(formatNumbers(_results['vote_count']).toString());
      datas.add(_results['release_date'].toString().split("-")[0]);
    } else {
      datas.add(_results['languages'][0].toString().toUpperCase());
      datas.add(_results["last_episode_to_air"]['runtime'] != null
          ? inttominute(_results["last_episode_to_air"]['runtime'])
          : 0);
      datas.add(_results['origin_country'][0]);
      datas.add(_results['vote_average'].toStringAsFixed(1));
      datas.add(formatNumbers(_results['vote_count']).toString());

      datas.add(_results['first_air_date'].toString().split("-")[0]);
    }
    datas.removeWhere((el) => el == null);
    for (var i = 0; i < datas.length; i++) {
      widgets.add(Container(
        width: 63,
        height: 63,
        padding: EdgeInsets.all(8),
        margin: EdgeInsets.only(top: 3, bottom: 3, left: 12),
        decoration: BoxDecoration(
            color: color.withOpacity(0.75),
            borderRadius: BorderRadius.all(Radius.circular(20))),
        child: !datas[i].toString().contains("png")
            ? FittedBox(
                child: Text(
                  datas[i].toString(),
                  style: TextStyle(color: maincolor),
                ),
              )
            : Image.network(
                PREPOSTER154 + datas[i],
              ),
      ));
    }
    // if (MediaQuery.of(context).orientation == Orientation.landscape) {
    //   widgets.add(
    //     Container(
    //       margin: EdgeInsets.all(8),
    //       clipBehavior: Clip.hardEdge,
    //       decoration: BoxDecoration(
    //           borderRadius: BorderRadius.all(Radius.circular(20))),
    //       child: QrImageView(
    //         data: valyriaShowLinker(sts, id),
    //         version: QrVersions.auto,
    //         size: 70.0,
    //         dataModuleStyle: QrDataModuleStyle(
    //           color: maincolor,
    //         ),
    //         backgroundColor: color,
    //         padding: EdgeInsets.all(8),
    //         semanticsLabel: valyriaShowLinker(sts, id),
    //         eyeStyle: QrEyeStyle(color: maincolor),
    //       ),
    //     ),
    //   );
    // }
    return widgets;
  }

  lander() {
    return Expanded(
      child: Screenshot(
          controller: screenshotController,
          child: Stack(
            children: [
              Image.network(
                width: MediaQuery.of(context).size.width,
                backdrop,
                fit: BoxFit.fitWidth,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  SafeArea(
                    top: true,
                    left: true,
                    right: true,
                    bottom: true,
                    minimum: EdgeInsets.all(20),
                    child: ClipRRect(
                      borderRadius: BorderRadius.all(Radius.circular(20)),
                      child: Image.network(
                        img,
                        fit: BoxFit.cover,
                        height: 400,
                      ),
                    ),
                  ),
                  Container(
                    width: MediaQuery.of(context).size.width / 2,
                    margin: EdgeInsets.all(10),
                    padding: EdgeInsets.all(10),
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.all(Radius.circular(20)),
                        color: backdropColormain.withOpacity(0.75)),
                    child: Column(
                      children: [
                        GestureDetector(
                          onTap: () {
                            HapticFeedback.mediumImpact();
                            _captureScreenshot();
                          },
                          child: Text(
                            name,
                            style: TextStyle(color: maincolor, fontSize: 40),
                          ),
                        ),
                        Text(
                          quote,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: maincolor,
                              fontSize: 20,
                              fontFamily: "pacific"),
                        ),
                        Flexible(
                          child: Text(
                            overview,
                            style: TextStyle(color: maincolor),
                          ),
                        )
                      ],
                    ),
                  ),
                  Wrap(
                    direction: Axis.vertical,
                    alignment: WrapAlignment.start,
                    children: filterposterer(),
                  )
                ],
              ),
              Positioned(
                bottom: 0,
                child: Container(
                  width: MediaQuery.of(context).size.width,
                  height: 150,
                  decoration: BoxDecoration(
                      gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [backdropColor, Colors.transparent])),
                ),
              )
            ],
          )),
    );
  }

  portrayer() {
    return SingleChildScrollView(
      child: Screenshot(
        controller: screenshotController,
        child: Container(
          color: maincolor,
          child: SafeArea(
            left: false,
            right: true,
            top: true,
            bottom: true,
            minimum: EdgeInsets.all(20),
            maintainBottomViewPadding: true,
            child: Column(
              mainAxisSize: MainAxisSize.max,
              children: [
                Row(
                  children: [
                    Stack(children: [
                      ClipRRect(
                        borderRadius: BorderRadius.all(Radius.circular(20)),
                        child: Image.network(
                          img,
                          fit: BoxFit.cover,
                          height: 400,
                          width: 270,
                        ),
                      ),
                      Positioned(
                          bottom: 0,
                          child: Container(
                            width: 270,
                            height: 200,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [Colors.transparent, maincolor],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                stops: [0.0, 1], // Optional stops
                              ),
                              borderRadius: BorderRadius.circular(
                                  20), // Optional rounded corners
                            ),
                          )),
                      Positioned(
                          top: 0,
                          child: Container(
                            width: 270,
                            height: 150,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [maincolor, Colors.transparent],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                stops: [0.0, 0.50], // Optional stops
                              ),
                              borderRadius: BorderRadius.circular(
                                  20), // Optional rounded corners
                            ),
                          )),
                      Positioned(
                          left: 0,
                          child: Container(
                            height: 400,
                            width: 50,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  maincolor,
                                  maincolor.withOpacity(0.3),
                                  Colors.transparent,
                                ],
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                              ),
                              // Optional rounded corners
                            ),
                          )),
                      Positioned(
                          right: 0,
                          child: Container(
                            height: 400,
                            width: 50,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.transparent,
                                  maincolor.withOpacity(0.1),
                                  maincolor,
                                ],
                                end: Alignment.centerRight,
                                begin: Alignment.centerLeft,
                              ),
                            ),
                          )),
                    ]),
                    Expanded(
                      child: Column(
                        spacing: 2,
                        mainAxisAlignment: MainAxisAlignment.start,
                        mainAxisSize: MainAxisSize.max,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: filterposterer(),
                      ),
                    )
                  ],
                ),
                GestureDetector(
                  onTap: () {
                    HapticFeedback.mediumImpact();
                    _captureScreenshot();
                  },
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8.0, bottom: 8),
                    child: Text(
                      name,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: color, fontSize: 28, fontFamily: "sam700"),
                    ),
                  ),
                ),
                FittedBox(
                  child: Text(
                    quote,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: color, fontSize: 40, fontFamily: "pacific"),
                  ),
                ),
                Container(
                  margin: EdgeInsets.only(left: 20, right: 20, top: 10),
                  child: Text(
                    overview,
                    style: TextStyle(color: color),
                  ),
                ),
                SizedBox(
                  height: 30,
                ),
                this.widget.sts == "tv"
                    ? Column(
                        children: [
                          FittedBox(
                            child: DataTable(
                              dividerThickness: 0,
                              columns: _columns,
                              rows: [
                                for (int ep = 0; ep < maxEpisode; ep++)
                                  DataRow(cells: [
                                    DataCell(Text(
                                      "EP" + (ep + 1).toString(),
                                      style: TextStyle(color: color),
                                    )),
                                    for (String season in _ERates.keys)
                                      DataCell(Container(
                                        padding: EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                            color: ep < _ERates[season]!.length
                                                ? rateColor(
                                                    double.parse(
                                                        _ERates[season]![ep]),
                                                    color!)
                                                : Colors.transparent,
                                            borderRadius:
                                                ep < _ERates[season]!.length
                                                    ? BorderRadius.all(
                                                        Radius.circular(8))
                                                    : BorderRadius.zero),
                                        child: Text(
                                          ep < _ERates[season]!.length
                                              ? _ERates[season]![ep].toString()
                                              : '',
                                          style: TextStyle(color: maincolor),
                                        ),
                                      ))
                                    // إما القيمة أو "-"
                                  ])
                              ],
                            ),
                          ),
                          SizedBox(
                            height: 20,
                          )
                        ],
                      )
                    : Text(""),
                Wrap(
                  runSpacing: 10,
                  spacing: 10,
                  children: [
                    QrImageView(
                      data: valyriaShowLinker(sts, id),
                      version: QrVersions.auto,
                      size: 100.0,
                      dataModuleStyle: QrDataModuleStyle(
                        color: maincolor,
                      ),
                      backgroundColor: color,
                      semanticsLabel: valyriaShowLinker(sts, id),
                      eyeStyle: QrEyeStyle(color: Color(0xffdedede)),
                    ),
                    ...QRGenerator(
                        _results['external_ids'], maincolor, color, sts, id)
                  ],
                )
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return !_isLoading
        ? Scaffold(
            appBar: AppBar(
              centerTitle: true,
              title: Text(
                "Poster Maker",
                style: TextStyle(color: Colors.black),
              ),
            ),
            body: MediaQuery.of(context).orientation == Orientation.portrait
                ? portrayer()
                : lander(),
          )
        : Container(
            child: Lottie.asset("assets/loadcolor.json"),
          );
  }
}
