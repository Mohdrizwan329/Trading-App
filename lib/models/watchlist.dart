import 'package:uuid/uuid.dart';

/// A named, ordered list of symbols.
class Watchlist {
  final String id;
  final String name;
  final List<String> symbols;

  Watchlist({String? id, required this.name, List<String>? symbols})
    : id = id ?? const Uuid().v4(),
      symbols = List.unmodifiable(symbols ?? const []);

  Watchlist copyWith({String? name, List<String>? symbols}) => Watchlist(
    id: id,
    name: name ?? this.name,
    symbols: symbols ?? this.symbols,
  );

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'symbols': symbols};

  factory Watchlist.fromJson(Map<String, dynamic> json) => Watchlist(
    id: json['id'] as String,
    name: json['name'] as String,
    symbols: List<String>.from(json['symbols'] as List),
  );
}
