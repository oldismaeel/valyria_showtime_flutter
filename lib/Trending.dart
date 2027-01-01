import 'package:color_shade/color_shade.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'package:valyriashowtimes/Week.dart';

import 'Day.dart';

class Trending extends StatefulWidget {
  @override
  _TrendingState createState() => _TrendingState();
}

var _index = 0;
late TabController _tabController;

List<Tab> tabs = [
  Tab(text: "DAY"),
  Tab(
    text: "WEEK",
  ),
];
List<Widget> widgetList = [Day(), Week()];

class _TrendingState extends State<Trending>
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
                "Trending",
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
