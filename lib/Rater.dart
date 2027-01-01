import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:lottie/lottie.dart';
import 'package:screenshot/screenshot.dart';
import 'package:widget_zoom/widget_zoom.dart';

import 'Functions.dart';
import 'main.dart';

class Rater extends StatefulWidget {
  final String id;
  final int ns;
  final String img;

  const Rater({required this.id, required this.ns, required this.img});

  @override
  State<Rater> createState() => _RaterState();
}

var dio = Dio();
var name = "";
TableRow _seasons_strW = TableRow(children: [Text("data")]);
Map<String, List<String>> _ERates = {};
List<DataColumn> _columns = [];
List<DataRow> _rows = [];
int maxEpisode = 0;
Color? _color = Color(0xffdedede);
Color? _maincolor = Color(0xffdedede);
bool _isLoading = true;
String _tag = "";
String rate = "";
ScreenshotController screenshotController = ScreenshotController();

class _RaterState extends State<Rater> {
  getData() async {
    var id = this.widget.id;
    var seasons = "";
    for (int i = 1; i <= this.widget.ns; i++) {
      seasons += "season/" + i.toString() + ",";
    }
    final req = await dio.get(
        "$PREAPI/tv/$id?api_key=57a8578601f52f3ab3457fb2545693b1&language=en-US&append_to_response=external_ids,$seasons");

    if (req.statusCode == 200) {
      var results = req.data;
      for (int j = 1; j <= this.widget.ns; j++) {
        var seasonstr = "season/$j";
        _ERates["s" + j.toString()] = [];
        var season = results[seasonstr]['episodes'];
        if (List.from(season).length > maxEpisode) {
          maxEpisode = List.from(season).length;
        }

        for (int k = 0; k < List.from(season).length; k++) {
          _ERates["s" + j.toString()]
              ?.add(season[k]['vote_average'].toStringAsFixed(1));
        }
      }
      _columns.add(DataColumn(label: Text("data")));
      _columns = ["EP/S", ..._ERates.keys]
          .map((season) => DataColumn(label: Text(season.toString())))
          .toList();
      List<DataRow> rows = [];

      _ERates.forEach((key, value) {
        var roow = DataRow(cells: []);
        for (int a = 0; a < maxEpisode; a++) {
          if (a < value.length) {
            roow.cells.add(DataCell(Text(value[a].toString())));
          } else {
            roow.cells.add(
                DataCell(Text('k'))); // إضافة خلايا فارغة إذا كانت الحلقات أقل
          }
        }
        rows.add(roow);
      });
      List<Future<List<Color?>>> futuresSubTitleB = [];
      futuresSubTitleB.add(colorExtractorPoster(widget.img));
      var listtB = await Future.wait(futuresSubTitleB);
      setState(() {
        name = results['name'];
        _columns = _columns;
        _rows = rows;
        _maincolor = listtB[0][0];
        _color = listtB[0][1];
        _isLoading = false;
        _tag = results['tagline'];
        rate = results['vote_average'].toStringAsFixed(1);
      });
    }
  }

  @override
  void initState() {
    getData();
    super.initState();
  }

  @override
  void dispose() {
    _columns.clear();
    _ERates.clear();
    super.dispose();
  }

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

  @override
  Widget build(BuildContext context) {
    return !_isLoading && _columns.length > 0
        ? Scaffold(
            appBar: AppBar(
              title: FittedBox(
                child: Text(
                  name,
                  style: TextStyle(color: Colors.black),
                ),
              ),
            ),
            body: SafeArea(
                bottom: true,
                top: true,
                right: true,
                left: true,
                minimum: EdgeInsets.all(15),
                child: Container(
                  decoration: BoxDecoration(
                      color: _maincolor,
                      borderRadius: BorderRadius.only(
                          topRight: Radius.circular(20),
                          topLeft: Radius.circular(20))),
                  child: Screenshot(
                    controller: screenshotController,
                    child: WidgetZoom(
                      zoomWidget: Column(
                        children: [
                          Container(
                              clipBehavior: Clip.hardEdge,
                              decoration: BoxDecoration(
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(20))),
                              child: GestureDetector(
                                onTap: () {
                                  _captureScreenshot();
                                },
                                child: CachedNetworkImage(
                                    imageUrl: posterOriginal + widget.img),
                              )),
                          Text(
                            name,
                            style: TextStyle(color: _color, fontSize: 30),
                          ),
                          Text(
                            _tag,
                            style: TextStyle(
                                color: _color,
                                fontSize: 20,
                                fontFamily: "pacific"),
                          ),
                          Text(
                            rate,
                            style: TextStyle(
                                color: _color,
                                fontSize: 20,
                                fontFamily: "pacific"),
                          ),
                          FittedBox(
                            child: DataTable(
                              dividerThickness: 0,
                              columns: _columns,
                              rows: [
                                for (int ep = 0; ep < maxEpisode; ep++)
                                  DataRow(cells: [
                                    DataCell(Text("EP" + (ep + 1).toString())),
                                    for (String season in _ERates.keys)
                                      DataCell(Container(
                                        padding: EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                            color: ep < _ERates[season]!.length
                                                ? rateColor(
                                                    double.parse(
                                                        _ERates[season]![ep]),
                                                    _color!)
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
                                          style: TextStyle(color: _maincolor),
                                        ),
                                      ))
                                    // إما القيمة أو "-"
                                  ])
                              ],
                            ),
                          ),
                        ],
                      ),
                      heroAnimationTag: 'tag',
                    ),
                  ),
                )))
        : Container(
            child: Lottie.asset("assets/loadcolor.json"),
          );
  }
}
