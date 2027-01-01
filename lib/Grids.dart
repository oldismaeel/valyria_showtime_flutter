import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:valyriashowtimes/Loader.dart';
import 'package:widget_zoom/widget_zoom.dart';

import 'Functions.dart';
import 'main.dart';

class Grids extends StatefulWidget {
  final dynamic data;
  final String name;

  const Grids({super.key, this.data, required this.name});

  @override
  State<Grids> createState() => _GridsState();
}

class _GridsState extends State<Grids> {
  late List<Widget> images = [];

  void getter() {
    print(this.widget.data);
    late List<Widget> imgs = [];
    var ind = 0;
    for (var item in this.widget.data) {
      ind += 1;
      imgs.add(StaggeredGridTile.count(
          crossAxisCellCount: 1,
          mainAxisCellCount: 1,
          child: WidgetZoom(
            heroAnimationTag: "tag",
            zoomWidget: GestureDetector(
              onLongPress: () {
                SaveImage(
                  posterOriginal + item,
                  this.widget.name + "_PHOTO_" + ind.toString(),
                );
              },
              child: CachedNetworkImage(
                width: 100,
                height: 100,
                imageUrl: PREPOSTER300 + item,
                fit: BoxFit.contain,
                placeholder: (context, url) => Image.asset(
                  "assets/loading.png",
                  fit: BoxFit.contain,
                ),
                errorWidget: (context, url, error) => Icon(Icons.error),
              ),
            ),
          )));
    }
    setState(() {
      images = imgs;
    });
  }

  @override
  Widget build(BuildContext context) {
    getter();
    return images.isNotEmpty
        ? Scaffold(
            backgroundColor: Colors.white,
            appBar: AppBar(
              title: Text(this.widget.name),
            ),
            body: SingleChildScrollView(
              child: Column(
                children: [
                  StaggeredGrid.count(
                    crossAxisCount: 4,
                    mainAxisSpacing: 1,
                    crossAxisSpacing: 0,
                    children: images,
                  ),
                  SizedBox(
                    height: 50,
                  )
                ],
              ),
            ),
          )
        : Loader();
  }
}
