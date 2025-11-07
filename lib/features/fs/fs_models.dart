enum FsItemType { file, folder }

class FsItem {
  final String name;
  final FsItemType type;
  final int? size;
  final DateTime? modifiedAt;

  FsItem({
    required this.name,
    required this.type,
    this.size,
    this.modifiedAt,
  });

  factory FsItem.fromJson(Map<String, dynamic> json) {
    return FsItem(
      name: json['name'],
      type: json['type'] == 'folder' ? FsItemType.folder : FsItemType.file,
      size: json['size'],
      modifiedAt: json['modifiedAt'] != null
          ? DateTime.tryParse(json['modifiedAt'].toString())
          : null,
    );
  }
}
