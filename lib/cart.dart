import 'package:hive/hive.dart';

part 'cart.g.dart'; // تأكد أن هذا السطر موجود وصحيح

@HiveType(typeId: 1)
class cart extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String name;

  @HiveField(2)
  String overview;

  @HiveField(3)
  String img;

  @HiveField(4)
  String sts;

  cart(
      {required this.id,
      required this.name,
      required this.overview,
      required this.img,
      required this.sts});
}
