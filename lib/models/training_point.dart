class Pontodetreino {
  final DateTime tempo;
  final double lat, long, velocidade, distanciaAcumulada, tempoAtivo;
  final int cadencia, frequenciaCardiaca, segmento;

  const Pontodetreino({required this.tempo, required this.lat, required this.long,
    required this.velocidade, required this.cadencia, required this.frequenciaCardiaca,
    this.distanciaAcumulada = 0, this.tempoAtivo = 0, this.segmento = 0});

  Map<String, Object> toJson() => {'time': tempo.toUtc().toIso8601String(),
    'lat': lat, 'lon': long, 'speed': velocidade, 'cadence': cadencia,
    'hr': frequenciaCardiaca, 'distance': distanciaAcumulada,
    'active': tempoAtivo, 'segment': segmento};

  factory Pontodetreino.fromJson(Map<String, Object?> json) => Pontodetreino(
    tempo: DateTime.parse(json['time'] as String), lat: (json['lat'] as num).toDouble(),
    long: (json['lon'] as num).toDouble(), velocidade: (json['speed'] as num).toDouble(),
    cadencia: (json['cadence'] as num).toInt(), frequenciaCardiaca: (json['hr'] as num).toInt(),
    distanciaAcumulada: (json['distance'] as num).toDouble(),
    tempoAtivo: (json['active'] as num).toDouble(), segmento: (json['segment'] as num).toInt());
}
