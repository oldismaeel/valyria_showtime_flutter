import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:lottie/lottie.dart';

import 'Functions.dart';
import 'main.dart';

class Day extends StatefulWidget {
  const Day({super.key});

  @override
  _DayState createState() => _DayState();
}

final Controller = ScrollController();

class _DayState extends State<Day> with AutomaticKeepAliveClientMixin {
  var _Listcolorstitle = [];
  List _results = [];
  var _isLoading = true;
  var Controller = ScrollController();
  var pageKey = 0;

  @override
  void initState() {
    Controller.addListener(() {
      if (Controller.position.atEdge) {
        if (Controller.position.pixels > 0) {
          mostPopular();
          setState(() {
            pageKey += 1;
          });
        }
      }
    });
    mostPopular();
    super.initState();
  }

  @override
  bool get wantKeepAlive => true; // This preserves the state
  Future<void> mostPopular() async {
    if (pageKey == 0) {
      setState(() {
        pageKey += 1;
        _isLoading = true;
      });
    } else {
      setState(() {
        pageKey += 1;
      });
    }
    var dio = Dio();
    // Fetch data from the API
    final response = await dio.get(
        "$PREAPI/trending/all/day?api_key=57a8578601f52f3ab3457fb2545693b1&page=$pageKey");
    if (response.statusCode == 200) {
      var jsonRes = response.data;
      List results = jsonRes['results']; // Get the results from the response

      // Use addAll to append new results to _results

      // Extract colors for the new results
      List<Future<List<Color>>> futuresSubTitle = [];
      for (var i = 0; i < results.length; i++) {
        if (results[i]['poster_path'] != null) {
          futuresSubTitle.add(colorExtractor(results[i]['poster_path']));
        } else {
          futuresSubTitle.add(Future.value([Colors.blue, Colors.white]));
        }
      }
      var listt = await Future.wait(futuresSubTitle);
      setState(() {
        _Listcolorstitle.addAll(listt);
        _results.addAll(results);
        _isLoading = false;
      });
    } else {
      // Handle error
      Fluttertoast.showToast(msg: "Failed to load data");
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      body: !_isLoading
          ? ListView(
              physics: BouncingScrollPhysics(),
              controller: Controller,
              children: ListerGetter(_results, context, _Listcolorstitle,
                  simple: false), // Use the returned list of widgets here
            )
          : Lottie.asset("assets/popcorn.json"),
    );
    Lottie.asset("assets/popcorn.json");
  }
}
