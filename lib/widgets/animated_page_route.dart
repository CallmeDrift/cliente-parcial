import 'package:flutter/material.dart';
import 'package:animations/animations.dart';

class AnimatedPageRoute<T> extends PageRoute<T> {
  AnimatedPageRoute({
    required this.builder,
    required this.transitionDuration,
    RouteSettings? settings,
  }) : super(settings: settings);

  final WidgetBuilder builder;
  final Duration transitionDuration;

  @override
  Color? get barrierColor => null;

  @override
  String get barrierLabel => '';

  @override
  bool get barrierDismissible => false;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return builder(context);
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return SharedAxisTransition(
      animation: animation,
      secondaryAnimation: secondaryAnimation,
      transitionType: SharedAxisTransitionType.vertical,
      child: child,
    );
  }

  @override
  bool get maintainState => true;

  @override
  bool get isFirst => false;
}
