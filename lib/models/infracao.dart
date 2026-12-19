class Infracao {
  final String id;
  final String infratorId;
  final String infratorNome;
  final String baseId;
  final String proprietarioBaseId;
  final String proprietarioBaseNome;
  final String tipo; // Ex: "INVASAO" ou "ASSASSINATO"
  final int nivel; // Nível da infração (1 a 5+)
  final double x;
  final double y;
  final double z;
  final DateTime primeiraOcorrencia;
  final DateTime ultimaOcorrencia;

  Infracao({
    required this.id,
    required this.infratorId,
    required this.infratorNome,
    required this.baseId,
    required this.proprietarioBaseId,
    required this.proprietarioBaseNome,
    required this.tipo,
    this.nivel = 1,
    required this.x,
    required this.y,
    required this.z,
    required this.primeiraOcorrencia,
    required this.ultimaOcorrencia,
  });

  /// Gera a chave única de monitoramento contínuo por infrator e por base
  static String gerarChaveInvasao(String infratorId, String baseId) {
    return '${infratorId}_$baseId';
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'infratorId': infratorId,
      'infratorNome': infratorNome,
      'baseId': baseId,
      'proprietarioBaseId': proprietarioBaseId,
      'proprietarioBaseNome': proprietarioBaseNome,
      'tipo': tipo,
      'nivel': nivel,
      'x': x,
      'y': y,
      'z': z,
      'primeiraOcorrencia': primeiraOcorrencia.toIso8601String(),
      'ultimaOcorrencia': ultimaOcorrencia.toIso8601String(),
    };
  }

  factory Infracao.fromJson(Map<String, dynamic> json) {
    return Infracao(
      id: json['id'] ?? '',
      infratorId: json['infratorId'] ?? '',
      infratorNome: json['infratorNome'] ?? 'Desconhecido',
      baseId: json['baseId'] ?? '',
      proprietarioBaseId: json['proprietarioBaseId'] ?? '',
      proprietarioBaseNome: json['proprietarioBaseNome'] ?? 'Desconhecido',
      tipo: json['tipo'] ?? 'INVASAO',
      nivel: (json['nivel'] as num?)?.toInt() ?? 1,
      x: (json['x'] as num?)?.toDouble() ?? 0.0,
      y: (json['y'] as num?)?.toDouble() ?? 0.0,
      z: (json['z'] as num?)?.toDouble() ?? 0.0,
      primeiraOcorrencia: json['primeiraOcorrencia'] != null
          ? DateTime.parse(json['primeiraOcorrencia'])
          : DateTime.now(),
      ultimaOcorrencia: json['ultimaOcorrencia'] != null
          ? DateTime.parse(json['ultimaOcorrencia'])
          : DateTime.now(),
    );
  }

  Infracao copyWith({
    String? id,
    String? infratorId,
    String? infratorNome,
    String? baseId,
    String? proprietarioBaseId,
    String? proprietarioBaseNome,
    String? tipo,
    int? nivel,
    double? x,
    double? y,
    double? z,
    DateTime? primeiraOcorrencia,
    DateTime? ultimaOcorrencia,
  }) {
    return Infracao(
      id: id ?? this.id,
      infratorId: infratorId ?? this.infratorId,
      infratorNome: infratorNome ?? this.infratorNome,
      baseId: baseId ?? this.baseId,
      proprietarioBaseId: proprietarioBaseId ?? this.proprietarioBaseId,
      proprietarioBaseNome: proprietarioBaseNome ?? this.proprietarioBaseNome,
      tipo: tipo ?? this.tipo,
      nivel: nivel ?? this.nivel,
      x: x ?? this.x,
      y: y ?? this.y,
      z: z ?? this.z,
      primeiraOcorrencia: primeiraOcorrencia ?? this.primeiraOcorrencia,
      ultimaOcorrencia: ultimaOcorrencia ?? this.ultimaOcorrencia,
    );
  }
}
