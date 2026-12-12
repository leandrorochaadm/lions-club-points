import 'package:flutter_test/flutter_test.dart';
import 'package:tekton_core/tekton_core.dart' show AppButton;

/// The `AppButton` with [label]: with a leading icon the label is rich text, which `find.text` does not read.
Finder findButtonLabel(String label) =>
    find.byWidgetPredicate((widget) => widget is AppButton && widget.label == label);
