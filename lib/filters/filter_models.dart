
class FilterModel {
  final String id;
  final String name;
  final String assetPath;

  FilterModel({required this.id, required this.name, required this.assetPath});
}

final List<FilterModel> defaultFilters = [
  FilterModel(id: 'none', name: 'None', assetPath: ''),
  FilterModel(id: 'glasses', name: 'Glasses', assetPath: 'assets/filters/glasses.png'),
  FilterModel(id: 'mask', name: 'Mask', assetPath: 'assets/filters/mask.png'),
];