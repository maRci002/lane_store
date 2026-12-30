/// Lets a `copyWith` tell "keep it" from "set it to null".
///
/// Leaving the argument out keeps the field, `() => null` clears it. This is the
/// `ValueGetter` of Flutter, copied so that a state needs no Flutter import.
/// See https://stackoverflow.com/a/72099971/4609658.
typedef ValueGetter<T> = T Function();
