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
