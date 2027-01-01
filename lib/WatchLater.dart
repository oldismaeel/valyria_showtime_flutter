import 'package:animations/animations.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import 'Functions.dart';

class Watchlater extends StatefulWidget {
  @override
  State<Watchlater> createState() => _WatchlaterState();
}

class _WatchlaterState extends State<Watchlater> {
  var _isLoaded = false;

  var _data = [];

  getData() async {
    // var data = await DatabaseHelper.instance.getAllItems("cart");
    var DBH = getAllProductscart(); // إرجاع جميع المنتجات كقائمة

    // var DBH = await DatabaseHelper.instance.getAllItems("history");
    _data = List.from(DBH);
    _isLoaded = true;
    setState(() {
      _data = _data;
      _isLoaded = true;
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
        future: getData(),
        builder: (context, snapshot) {
          if (_isLoaded) {
            return Scaffold(
              appBar: AppBar(
                backgroundColor: _data.length > 0
                    ? Theme.of(context).colorScheme.inversePrimary
                    : Colors.white,
                title: Text(
                  "Watch Later List | " + _data.length.toString(),
                  style: TextStyle(
                      fontSize: 16,
                      color: _data.length > 0
                          ? Colors.white
                          : Theme.of(context).colorScheme.inversePrimary),
                ),
                centerTitle: true,
                iconTheme: IconThemeData(
                    color: _data.length > 0
                        ? Colors.white
                        : Theme.of(context).colorScheme.inversePrimary),
              ),
              body: Container(
                width: MediaQuery.of(context).size.width,
                color: _data.length > 0
                    ? Theme.of(context).colorScheme.inversePrimary
                    : Colors.white,
                height: MediaQuery.of(context).size.height,
                child: _data.length > 0
                    ? ListView.builder(
                        itemCount: _data.length,
                        itemBuilder: (context, i) {
                          return OpenContainer(
                            closedColor:
                                Theme.of(context).colorScheme.inversePrimary,
                            openBuilder: (context, action) {
                              return ROUTER(
                                  _data[i].id.toString(), _data[i].sts);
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
                                        borderRadius: BorderRadius.all(
                                            Radius.circular(12))),
                                    clipBehavior: Clip.antiAlias,
                                    child: CachedNetworkImage(
                                      fit: BoxFit.fill,
                                      width: 70,
                                      height: 100,
                                      fadeInDuration:
                                          Duration(milliseconds: 500),
                                      placeholder: (context, url) =>
                                          Image.asset("assets/loading.png",
                                              fit: BoxFit.cover),
                                      imageUrl: _data[i].img,
                                      errorWidget: (context, url, error) =>
                                          Image.asset(
                                        "assets/nophoto.png",
                                      ),
                                    ),
                                  ),
                                  Container(
                                    width:
                                        MediaQuery.of(context).size.width - 130,
                                    margin: EdgeInsets.fromLTRB(8, 8, 2, 20),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.start,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(children: [
                                          Expanded(
                                            child: Text(
                                              (i + 1).toString() +
                                                  ". " +
                                                  _data[i].name,
                                              overflow: TextOverflow.ellipsis,
                                              style: titleTextStyle(
                                                  color: Colors.white),
                                              maxLines: 1,
                                            ),
                                          ),
                                        ]),
                                        Text(
                                          _data[i].overview,
                                          maxLines: 3,
                                          softWrap: true,
                                          overflow: TextOverflow.ellipsis,
                                          style: subtitleStyleList(
                                              color: Colors.white),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              );
                            },
                          );
                        })
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Image.asset(
                            "assets/nd.png",
                            fit: BoxFit.fill,
                          ),
                        ],
                      ),
              ),
            );
          } else {
            return Container(
              height: MediaQuery.of(context).size.height,
              width: MediaQuery.of(context).size.width,
              color: Colors.white,
            );
          }
        });
  }
}
