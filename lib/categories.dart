class CategoryGroup {
  final String name;
  final List<String> categories;
  final List<String> sizes;

  const CategoryGroup(
    this.name,
    this.categories, {
    this.sizes = clothingSizes,
  });
}

const List<String> clothingSizes = ['XS', 'S', 'M', 'L', 'XL', 'XXL'];

const List<String> shoeSizes = [
  '35',
  '36',
  '37',
  '38',
  '39',
  '40',
  '41',
  '42',
  '43',
  '44',
  '45',
  '46',
];

const List<String> accessorySizes = ['Univerzalna', ...clothingSizes];

/// Vse kategorije v aplikaciji. Novo vrsto oblačila dodaš samo tukaj.
///
/// Imena skupin naj ostanejo enaka: starejša oblačila v Firestore imajo
/// v polju `category` shranjeno kar ime skupine (npr. »Hlače«).
const List<CategoryGroup> categoryGroups = [
  CategoryGroup('Majice', [
    'Kratka majica',
    'Dolga majica',
    'Top',
    'Srajca',
    'Bluza',
  ]),
  CategoryGroup('Puloverji', [
    'Pulover',
    'Pulover s kapuco',
    'Jopica',
    'Telovnik',
  ]),
  CategoryGroup('Hlače', [
    'Kavbojke',
    'Elegantne hlače',
    'Športne hlače',
    'Pajkice',
    'Kratke hlače',
  ]),
  CategoryGroup('Krila', ['Kratko krilo', 'Dolgo krilo']),
  CategoryGroup('Obleke', [
    'Poletna obleka',
    'Večerna obleka',
    'Kombinezon',
  ]),
  CategoryGroup('Jakne', [
    'Prehodna jakna',
    'Zimska jakna',
    'Jeans jakna',
    'Usnjena jakna',
    'Plašč',
    'Suknjič',
  ]),
  CategoryGroup('Obutev', [
    'Superge',
    'Čevlji',
    'Škornji',
    'Sandali',
  ], sizes: shoeSizes),
  CategoryGroup('Dodatki', [
    'Torba',
    'Kapa',
    'Šal',
    'Pas',
    'Nakit',
  ], sizes: accessorySizes),
  CategoryGroup('Drugo', ['Drugo'], sizes: accessorySizes),
];

CategoryGroup groupOf(String category) {
  final wanted = category.trim().toLowerCase();

  return categoryGroups.firstWhere(
    (group) =>
        group.name.toLowerCase() == wanted ||
        group.categories.any((c) => c.toLowerCase() == wanted),
    orElse: () => categoryGroups.last,
  );
}