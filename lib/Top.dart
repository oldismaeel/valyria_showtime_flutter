import 'package:color_shade/color_shade.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'package:valyriashowtimes/Movie.dart';

import 'TV.dart';

class Top extends StatefulWidget {
  @override
  _TopState createState() => _TopState();
}

var _index = 0;
late TabController _tabController;

List<Tab> tabs = [
  Tab(
    text: "MOVIE",
    icon: Icon(Icons.movie_filter_rounded),
  ),
  Tab(
    text: "TV",
    icon: Icon(Icons.live_tv_rounded),
  ),
];
List<Widget> widgetList = [Movie(), TV()];

class _TopState extends State<Top>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  var _index = 0;
  late TabController _tabController;

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  bool get wantKeepAlive => true; // This preserves the state
  @override
  void initState() {
    _tabController = TabController(length: tabs.length, vsync: this);

    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return DefaultTabController(
        initialIndex: 0,
        animationDuration: Duration(milliseconds: 200),
        length: tabs.length,
        child: Scaffold(
          appBar: AppBar(
            backgroundColor: Theme.of(context).colorScheme.inversePrimary,
            title: Shimmer.fromColors(
              baseColor: Color(0xfffefefe),
              highlightColor:
                  Theme.of(context).colorScheme.inversePrimary.shade500,
              child: Text(
                "Top Rated",
                style: TextStyle(color: Colors.white, fontFamily: "pacific"),
              ),
            ),
            bottom: TabBar(
              physics: BouncingScrollPhysics(),
              automaticIndicatorColorAdjustment: true,
              indicatorColor: Theme.of(context).colorScheme.secondary,
              labelColor: Theme.of(context).colorScheme.secondary,
              indicatorSize: TabBarIndicatorSize.tab,
              indicatorWeight: 1,
              unselectedLabelColor: Colors.white,
              dividerColor: Colors.transparent,
              onTap: (index) {
                setState(() {
                  _index = index;
                });
              },
              tabs: tabs,
              controller: _tabController,
            ),
          ),
          body: Center(
            child: TabBarView(
              physics:
                  BouncingScrollPhysics(), // Enable bouncing effect on swipe

              dragStartBehavior: DragStartBehavior.start,
              controller: _tabController,
              children: widgetList,
            ),
          ),
        ));
  }
}
