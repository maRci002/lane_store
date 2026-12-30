import 'package:lane_store_demo/domain/failure.dart';
import 'package:material_ui/material_ui.dart';

/// The only place where a failure gets words.
class FailureText extends StatelessWidget {
  const FailureText(this.failure, {super.key});

  final Failure failure;

  @override
  Widget build(BuildContext context) => Text(switch (failure) {
    Failure.offline => 'You are offline.',
    Failure.timeout => 'The server did not answer in time.',
    Failure.unexpected => 'Something went wrong.',
  });
}
