import 'package:hive/hive.dart';

part 'DataModel.g.dart'; // تأكد أن هذا السطر موجود وصحيح

@HiveType(typeId: 0)
class DataModel extends HiveObject {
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

  @override
  String toString() {
    return 'DataModel{id: $id, name: $name, overview: $overview, img: $img}';
  }

  DataModel(
      {required this.id,
      required this.name,
      required this.overview,
      required this.img,
      required this.sts});
}
