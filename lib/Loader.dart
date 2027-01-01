import 'package:color_shade/color_shade.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:shimmer/shimmer.dart';

class Loader extends StatelessWidget {
  const Loader({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Theme.of(context).colorScheme.inversePrimary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Shimmer.fromColors(
            baseColor: Color(0xfffefefe),
            highlightColor:
                Theme.of(context).colorScheme.inversePrimary.shade500,
            child: Text(
              "Valyria \n Show \n Time",
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 90,
                  fontFamily: "pacific",
                  decoration: TextDecoration.none),
            ),
          ),
          Lottie.asset("assets/loadcolor.json",
              width: 150,
              frameRate: FrameRate(60),
              renderCache: RenderCache.drawingCommands)
        ],
      ),
    );
  }
}
