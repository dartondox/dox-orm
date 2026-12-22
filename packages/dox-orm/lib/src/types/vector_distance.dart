/// how pgvector measures the distance of two vectors. A smaller distance
/// is always a better match.
enum VectorDistance {
  /// cosine distance: 0 is the same direction, 2 is the opposite. The
  /// usual choice for text embeddings.
  cosine('<=>', 'vector_cosine_ops'),

  /// euclidean (straight line) distance
  l2('<->', 'vector_l2_ops'),

  /// the NEGATIVE inner product, so a smaller value is still a better
  /// match. The fastest one for vectors of length 1.
  innerProduct('<#>', 'vector_ip_ops');

  /// the pgvector operator
  final String operator;

  /// the operator class of an index for this distance
  final String indexOps;

  const VectorDistance(this.operator, this.indexOps);
}
