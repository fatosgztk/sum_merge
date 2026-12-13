/// Bir hücrenin yukarı, aşağı, sol ve sağ komşularının indekslerini döndürür.
List<int> orthogonalNeighbors(int index, int size) {
  final row = index ~/ size;
  final col = index % size;
  final result = <int>[];
  if (row > 0) result.add(index - size);
  if (row < size - 1) result.add(index + size);
  if (col > 0) result.add(index - 1);
  if (col < size - 1) result.add(index + 1);
  return result;
}

bool areAdjacent(int a, int b, int size) =>
    orthogonalNeighbors(a, size).contains(b);

/// Çarpan topları hücrede eksi sayı olarak tutulur: -2 = ×2, -3 = ×3, -4 = ×4.
bool isMultiplier(int? value) => value != null && value < 0;

/// İki hücre birleşirse ortaya çıkacak değer; birleşemezlerse null.
/// - Aynı iki sayı toplanır: 4 + 4 = 8
/// - Sayı ile çarpan topu çarpılır: 4 ve ×3 = 12
/// - İki çarpan topu birleşmez.
int? mergeResult(int? a, int? b) {
  if (a == null || b == null) return null;
  if (a < 0 && b < 0) return null;
  if (a < 0) return b * -a;
  if (b < 0) return a * -b;
  return a == b ? a * 2 : null;
}
