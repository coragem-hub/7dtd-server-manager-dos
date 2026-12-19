class BaseProtecao {
  final String id;
  final String proprietarioId;
  final String proprietarioNome;
  final double x;
  final double y;
  final double z;
  final bool protegida;
  final double multiplicador;
  final bool ehZonaPve;
  final List<String> permitidos;
  final DateTime ultimaAtualizacao;

  BaseProtecao({
    required this.id,
    required this.proprietarioId,
    required this.proprietarioNome,
    required this.x,
    required this.y,
    required this.z,
    required this.protegida,
    required this.multiplicador,
    required this.ehZonaPve,
    List<String>? permitidos,
    DateTime? ultimaAtualizacao,
  }) : permitidos = _inicializarPermitidos(proprietarioId, permitidos),
       ultimaAtualizacao = ultimaAtualizacao ?? DateTime.now();

  /// Garante que o proprietário esteja sempre presente na lista de permitidos
  static List<String> _inicializarPermitidos(
    String propId,
    List<String>? listaExistente,
  ) {
    final lista = List<String>.from(listaExistente ?? []);
    final propClean = propId.trim();
    if (propClean.isNotEmpty &&
        !lista.any((p) => p.trim().toLowerCase() == propClean.toLowerCase())) {
      lista.add(propClean);
    }
    return lista;
  }

  /// Verifica se o número Steam / platformId consta na lista de permitidos
  bool ehPermitido(String playerPlatformId) {
    final pClean = playerPlatformId.trim().toLowerCase();
    if (pClean.isEmpty) return false;
    return permitidos.any((p) => p.trim().toLowerCase() == pClean);
  }

  static String gerarId(String eosId, double x, double y, double z) {
    return '${eosId}_${x.toInt()}_${y.toInt()}_${z.toInt()}';
  }

  List<double> obterRetangulo(double raio) {
    return [x - raio, x + raio, z - raio, z + raio];
  }

  bool contemPonto(double px, double pz, double raio) {
    return px >= (x - raio) &&
        px <= (x + raio) &&
        pz >= (z - raio) &&
        pz <= (z + raio);
  }

  BaseProtecao copyWith({
    String? proprietarioNome,
    bool? protegida,
    double? multiplicador,
    bool? ehZonaPve,
    List<String>? permitidos,
    DateTime? ultimaAtualizacao,
  }) {
    return BaseProtecao(
      id: id,
      proprietarioId: proprietarioId,
      proprietarioNome: proprietarioNome ?? this.proprietarioNome,
      x: x,
      y: y,
      z: z,
      protegida: protegida ?? this.protegida,
      multiplicador: multiplicador ?? this.multiplicador,
      ehZonaPve: ehZonaPve ?? this.ehZonaPve,
      permitidos: permitidos ?? List<String>.from(this.permitidos),
      ultimaAtualizacao: ultimaAtualizacao ?? this.ultimaAtualizacao,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'proprietarioId': proprietarioId,
    'proprietarioNome': proprietarioNome,
    'x': x,
    'y': y,
    'z': z,
    'protegida': protegida,
    'multiplicador': multiplicador,
    'ehZonaPve': ehZonaPve,
    'permitidos': permitidos,
    'ultimaAtualizacao': ultimaAtualizacao.toIso8601String(),
  };

  factory BaseProtecao.fromJson(Map<String, dynamic> json) {
    return BaseProtecao(
      id: json['id'] ?? '',
      proprietarioId: json['proprietarioId'] ?? '',
      proprietarioNome: json['proprietarioNome'] ?? 'Desconhecido',
      x: (json['x'] as num?)?.toDouble() ?? 0.0,
      y: (json['y'] as num?)?.toDouble() ?? 0.0,
      z: (json['z'] as num?)?.toDouble() ?? 0.0,
      protegida: json['protegida'] ?? false,
      multiplicador: (json['multiplicador'] as num?)?.toDouble() ?? 1.0,
      ehZonaPve: json['ehZonaPve'] ?? false,
      permitidos: List<String>.from(json['permitidos'] ?? []),
      ultimaAtualizacao: json['ultimaAtualizacao'] != null
          ? DateTime.tryParse(json['ultimaAtualizacao']) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}
