import 'package:equatable/equatable.dart';
import 'package:lane_store_demo/domain/failure.dart';
import 'package:lane_store_demo/domain/value_getter.dart';

/// How the simulated server behaves at the moment.
final class SimulatedServerState extends Equatable {
  const SimulatedServerState() : this._();

  const SimulatedServerState._({
    this.latency = const Duration(milliseconds: 500),
    this.failure,
    this.holdsPages = false,
    this.heldPages = 0,
    this.isConnected = true,
  });

  /// How long a request takes.
  final Duration latency;

  /// What every request fails with, or null if they succeed.
  final Failure? failure;

  /// Whether a request for a next page has to wait until it is released.
  final bool holdsPages;

  /// How many of them are waiting.
  final int heldPages;

  /// Whether the price feed is connected.
  final bool isConnected;

  SimulatedServerState copyWith({
    Duration? latency,
    ValueGetter<Failure?>? failure,
    bool? holdsPages,
    int? heldPages,
    bool? isConnected,
  }) => SimulatedServerState._(
    latency: latency ?? this.latency,
    failure: failure != null ? failure() : this.failure,
    holdsPages: holdsPages ?? this.holdsPages,
    heldPages: heldPages ?? this.heldPages,
    isConnected: isConnected ?? this.isConnected,
  );

  @override
  List<Object?> get props => [
    latency,
    failure,
    holdsPages,
    heldPages,
    isConnected,
  ];
}
