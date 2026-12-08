import 'dart:math' as math;
import 'dart:typed_data';

/// Validation error thrown when city sets, GA parameters, or seeds are invalid.
class GaValidationException implements Exception {
  final String message;
  const GaValidationException(this.message);

  @override
  String toString() => message;
}

/// 2D Euclidean city coordinate on the [0, 100] x [0, 100] plane.
class City {
  final int id;
  final double x;
  final double y;

  const City({required this.id, required this.x, required this.y});
}

enum GaSelection {
  tournament('Tournament'),
  roulette('Roulette wheel');

  final String label;
  const GaSelection(this.label);
}

/// Genetic Algorithm configuration matching the website's `GAConfig`.
class GaConfig {
  final int population;
  final int generations;
  final double crossover;
  final double mutation;
  final GaSelection selection;
  final int tournament;
  final int elites;
  final int evolutionSeed;

  const GaConfig({
    this.population = 100,
    this.generations = 200,
    this.crossover = 0.8,
    this.mutation = 0.05,
    this.selection = GaSelection.tournament,
    this.tournament = 3,
    this.elites = 2,
    this.evolutionSeed = 42,
  });

  GaConfig copyWith({
    int? population,
    int? generations,
    double? crossover,
    double? mutation,
    GaSelection? selection,
    int? tournament,
    int? elites,
    int? evolutionSeed,
  }) {
    return GaConfig(
      population: population ?? this.population,
      generations: generations ?? this.generations,
      crossover: crossover ?? this.crossover,
      mutation: mutation ?? this.mutation,
      selection: selection ?? this.selection,
      tournament: tournament ?? this.tournament,
      elites: elites ?? this.elites,
      evolutionSeed: evolutionSeed ?? this.evolutionSeed,
    );
  }
}

/// Single candidate tour with length and reciprocal fitness.
class GaIndividual {
  final List<int> tour;
  final double length;
  final double fitness;

  const GaIndividual({
    required this.tour,
    required this.length,
    required this.fitness,
  });
}

/// Generation summary recorded during GA evolution.
class GaGeneration {
  final int index;
  final GaIndividual best;
  final GaIndividual bestSoFar;
  final double averageFitness;
  final int offspring;
  final int crossoverPairs;
  final int mutations;

  const GaGeneration({
    required this.index,
    required this.best,
    required this.bestSoFar,
    required this.averageFitness,
    required this.offspring,
    required this.crossoverPairs,
    required this.mutations,
  });
}

/// Precomputed pairwise Euclidean distance matrix.
class DistanceMatrix {
  final int size;
  final Float64List distances;

  const DistanceMatrix({required this.size, required this.distances});
}

class GaLimits {
  static const int minCities = 3;
  static const int maxCities = 100;
  static const int minPopulation = 2;
  static const int maxPopulation = 240;
  static const int minGenerations = 1;
  static const int maxGenerations = 1000;
  static const int minSeed = 0;
  static const int maxSeed = 4294967295;
}

void _requireIntRange(int value, int min, int max, String name) {
  if (value < min || value > max) {
    throw GaValidationException('$name must be an integer from $min to $max.');
  }
}

/// Validates [config] against [GaLimits] and inter-parameter constraints.
void validateGaConfig(GaConfig config) {
  _requireIntRange(
    config.population,
    GaLimits.minPopulation,
    GaLimits.maxPopulation,
    'Population',
  );
  _requireIntRange(
    config.generations,
    GaLimits.minGenerations,
    GaLimits.maxGenerations,
    'Generations',
  );
  _requireIntRange(
    config.evolutionSeed,
    GaLimits.minSeed,
    GaLimits.maxSeed,
    'Evolution seed',
  );
  _requireIntRange(config.elites, 0, config.population - 1, 'Elites');
  if (!config.crossover.isFinite ||
      config.crossover < 0 ||
      config.crossover > 1 ||
      !config.mutation.isFinite ||
      config.mutation < 0 ||
      config.mutation > 1) {
    throw const GaValidationException(
      'Crossover and mutation probabilities must be from 0 to 1.',
    );
  }
  if (config.selection == GaSelection.tournament) {
    _requireIntRange(
      config.tournament,
      2,
      config.population,
      'Tournament size',
    );
  }
}

int _imul32(int a, int b) {
  final aHi = (a >> 16) & 0xFFFF;
  final aLo = a & 0xFFFF;
  final bHi = (b >> 16) & 0xFFFF;
  final bLo = b & 0xFFFF;
  return ((aLo * bLo) + (((aHi * bLo + aLo * bHi) & 0xFFFF) << 16)) &
      0xFFFFFFFF;
}

/// Mulberry32 PRNG matching JavaScript `seededRandom` bit-for-bit on 32-bit unsigned seeds.
double Function() seededRandom(int seed) {
  _requireIntRange(seed, GaLimits.minSeed, GaLimits.maxSeed, 'Seed');
  var state = seed & 0xFFFFFFFF;
  return () {
    state = (state + 0x6D2B79F5) & 0xFFFFFFFF;
    var mixed = _imul32(state ^ (state >> 15), state | 1);
    final inner = _imul32(mixed ^ (mixed >> 7), mixed | 61);
    mixed = (mixed ^ ((mixed + inner) & 0xFFFFFFFF)) & 0xFFFFFFFF;
    final out = (mixed ^ (mixed >> 14)) & 0xFFFFFFFF;
    return out / 4294967296.0;
  };
}

/// Generates [count] cities reproducibly on [0, 100] x [0, 100] using [seed].
List<City> generateCities(int count, int seed) {
  _requireIntRange(
    count,
    GaLimits.minCities,
    GaLimits.maxCities,
    'City count',
  );
  final random = seededRandom(seed);
  return [
    for (var id = 0; id < count; id++)
      City(id: id + 1, x: 100.0 * random(), y: 100.0 * random()),
  ];
}

/// Computes symmetric Euclidean distance matrix for [cities].
DistanceMatrix distanceMatrix(List<City> cities) {
  _requireIntRange(
    cities.length,
    GaLimits.minCities,
    GaLimits.maxCities,
    'City count',
  );
  final ids = <int>{};
  for (final city in cities) {
    if (!ids.add(city.id) || !city.x.isFinite || !city.y.isFinite) {
      throw const GaValidationException(
        'Cities need distinct IDs and finite coordinates.',
      );
    }
  }
  final size = cities.length;
  final distances = Float64List(size * size);
  var hasPositive = false;
  for (var i = 0; i < size; i++) {
    for (var j = i + 1; j < size; j++) {
      final dx = cities[i].x - cities[j].x;
      final dy = cities[i].y - cities[j].y;
      final distance = math.sqrt(dx * dx + dy * dy);
      if (!(distance * size).isFinite ||
          (distance > 0 && !(1.0 / distance).isFinite)) {
        throw const GaValidationException(
          'City distances exceed the supported numerical range.',
        );
      }
      distances[i * size + j] = distance;
      distances[j * size + i] = distance;
      if (distance > 0) hasPositive = true;
    }
  }
  if (!hasPositive) {
    throw const GaValidationException(
      'All cities coincide. Tour length and reciprocal fitness must be positive and finite.',
    );
  }
  return DistanceMatrix(size: size, distances: distances);
}

/// Total Euclidean length of closed [tour] under [matrix].
double tourLength(List<int> tour, DistanceMatrix matrix) {
  var length = 0.0;
  for (var i = 0; i < tour.length; i++) {
    final from = tour[i];
    final to = tour[(i + 1) % tour.length];
    length += matrix.distances[from * matrix.size + to];
  }
  return length;
}

/// Normalizes positive finite fitness values into roulette selection probabilities.
List<double> rouletteProbabilities(List<double> fitness) {
  if (fitness.isEmpty || fitness.any((v) => !v.isFinite || v <= 0)) {
    throw const GaValidationException(
      'Roulette selection requires positive, finite fitness.',
    );
  }
  final maxFitness = fitness.reduce(math.max);
  final weights = [for (final v in fitness) v / maxFitness];
  final total = weights.fold(0.0, (sum, w) => sum + w);
  return [for (final w in weights) w / total];
}

/// Permutation-preserving Order Crossover (OX) over slice [low..high] inclusive.
List<int> orderCrossover(List<int> first, List<int> second, int low, int high) {
  final size = first.length;
  final child = List<int>.filled(size, -1);
  final used = <int>{};
  for (var i = low; i <= high; i++) {
    child[i] = first[i];
    used.add(first[i]);
  }
  var next = (high + 1) % size;
  for (var i = 0; i < size; i++) {
    final city = second[(high + 1 + i) % size];
    if (used.contains(city)) continue;
    child[next] = city;
    next = (next + 1) % size;
  }
  return child;
}

/// Returns a copy of [tour] with positions [a] and [b] swapped.
List<int> swapMutation(List<int> tour, int a, int b) {
  final result = List<int>.of(tour);
  final tmp = result[a];
  result[a] = result[b];
  result[b] = tmp;
  return result;
}

int _compareIndividuals(GaIndividual a, GaIndividual b) {
  if (a.length != b.length) return a.length.compareTo(b.length);
  for (var i = 0; i < a.tour.length; i++) {
    if (a.tour[i] != b.tour[i]) return a.tour[i].compareTo(b.tour[i]);
  }
  return 0;
}

(int, int) _indexPair(double Function() random, int size) {
  final first = (random() * size).floor();
  var second = (random() * (size - 1)).floor();
  if (second >= first) second++;
  return first < second ? (first, second) : (second, first);
}

/// Stateful Genetic Algorithm TSP solver matching the website's `createEvolution`.
class GaEvolution {
  final GaConfig config;
  late final DistanceMatrix _matrix;
  late final double Function() _random;
  late List<GaIndividual> _population;
  late GaIndividual _bestSoFar;
  late GaGeneration _current;
  late final GaGeneration initial;

  GaEvolution(List<City> cities, this.config) {
    validateGaConfig(config);
    _matrix = distanceMatrix(cities);
    _random = seededRandom(config.evolutionSeed);

    _population = [
      for (var p = 0; p < config.population; p++) _randomIndividual(cities.length),
    ]..sort(_compareIndividuals);

    _bestSoFar = _population.first;
    _current = _summarize(0);
    initial = _current;
  }

  GaIndividual _score(List<int> tour) {
    final length = tourLength(tour, _matrix);
    final fitness = 1.0 / length;
    if (!fitness.isFinite || fitness <= 0) {
      throw const GaValidationException(
        'The tour fitness is outside the supported range.',
      );
    }
    return GaIndividual(
      tour: List<int>.unmodifiable(tour),
      length: length,
      fitness: fitness,
    );
  }

  GaIndividual _randomIndividual(int count) {
    final tour = [for (var i = 0; i < count; i++) i];
    for (var i = tour.length - 1; i > 0; i--) {
      final j = (_random() * (i + 1)).floor();
      final tmp = tour[i];
      tour[i] = tour[j];
      tour[j] = tmp;
    }
    return _score(tour);
  }

  GaGeneration _summarize(
    int generationIndex, {
    int offspring = 0,
    int crossoverPairs = 0,
    int mutations = 0,
  }) {
    final best = _population.first;
    if (_compareIndividuals(best, _bestSoFar) < 0) {
      _bestSoFar = best;
    }
    final avgFitness = _population.fold(
      0.0,
      (sum, ind) => sum + ind.fitness / _population.length,
    );
    return GaGeneration(
      index: generationIndex,
      best: best,
      bestSoFar: _bestSoFar,
      averageFitness: avgFitness,
      offspring: offspring,
      crossoverPairs: crossoverPairs,
      mutations: mutations,
    );
  }

  GaGeneration get current => _current;
  List<GaIndividual> get population => List.unmodifiable(_population);
  bool get done => _current.index == config.generations;

  /// Advances the population by one generation.
  GaGeneration advance() {
    if (done) return _current;
    final next = <GaIndividual>[
      for (var i = 0; i < config.elites; i++) _population[i],
    ];
    final probabilities = config.selection == GaSelection.roulette
        ? rouletteProbabilities([for (final ind in _population) ind.fitness])
        : null;

    GaIndividual select() {
      if (probabilities != null) {
        var draw = _random();
        for (var i = 0; i < probabilities.length - 1; i++) {
          draw -= probabilities[i];
          if (draw < 0) return _population[i];
        }
        return _population.last;
      }
      var bestIndex = (_random() * _population.length).floor();
      for (var i = 1; i < config.tournament; i++) {
        final candidate = (_random() * _population.length).floor();
        if (candidate < bestIndex) bestIndex = candidate;
      }
      return _population[bestIndex];
    }

    var crossoverPairs = 0;
    var mutations = 0;
    while (next.length < config.population) {
      final first = select().tour;
      final second = select().tour;
      var children = [first, second];
      if (_random() < config.crossover) {
        final (low, high) = _indexPair(_random, _matrix.size);
        children = [
          orderCrossover(first, second, low, high),
          orderCrossover(second, first, low, high),
        ];
        crossoverPairs++;
      }
      for (final tour in children) {
        if (next.length == config.population) break;
        var child = tour;
        if (_random() < config.mutation) {
          final (a, b) = _indexPair(_random, _matrix.size);
          child = swapMutation(tour, a, b);
          mutations++;
        }
        next.add(_score(child));
      }
    }

    _population = next..sort(_compareIndividuals);
    _current = _summarize(
      _current.index + 1,
      offspring: config.population - config.elites,
      crossoverPairs: crossoverPairs,
      mutations: mutations,
    );
    return _current;
  }
}
