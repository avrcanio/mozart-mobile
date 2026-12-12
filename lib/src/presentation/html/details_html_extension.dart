// Adapted from `DetailsElementBuiltIn` in flutter_html 3.0.0
// (lib/src/builtins/details_element_builtin.dart,
// https://github.com/Sub6Resources/flutter_html), distributed under the
// following license:
//
// MIT License
//
// Copyright (c) 2019-2025 The flutter_html developers
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in
// all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.
//
// Modifications for Ordino:
// - builds `ExpansionTile` from `package:material_ui` instead of
//   `package:flutter/material.dart`;
// - localizes the missing-summary fallback title (Croatian by default);
// - honours the standard HTML `open` attribute;
// - uses the first `<summary>` child as the title even when it is not the
//   first child, as the HTML specification defines.

import 'package:flutter_html/flutter_html.dart';
import 'package:material_ui/material_ui.dart';

/// Renders `<details>` elements in [Html] with the `material_ui` [ExpansionTile].
///
/// This is an adapted copy of flutter_html 3.0.0's `DetailsElementBuiltIn`
/// (see the license notice at the top of this file).
///
/// Why it exists: the built-in uses the legacy `ExpansionTile` from the
/// deprecated `package:flutter/material.dart`. That widget needs the legacy
/// `MaterialLocalizations`, which are no longer provided once the app uses
/// `material_ui`. flutter_html checks registered extensions before its
/// built-ins, so this extension takes over the `details` tag with the same
/// layout and behaviour as the built-in.
class DetailsHtmlExtension extends HtmlExtension {
  const DetailsHtmlExtension({this.fallbackSummary = 'Detalji'});

  /// Title shown when a `<details>` element has no `<summary>` child.
  final String fallbackSummary;

  @override
  Set<String> get supportedTags => {'details'};

  @override
  StyledElement prepare(
    ExtensionContext context,
    List<StyledElement> children,
  ) {
    return StyledElement(
      name: context.elementName,
      children: children,
      style: Style(),
      node: context.node,
    );
  }

  @override
  InlineSpan build(ExtensionContext context) {
    final childEntries = context.builtChildrenMap!.entries.toList();
    final summaryIndex = childEntries.indexWhere(
      (entry) => entry.key.name == 'summary',
    );
    final summary = summaryIndex < 0 ? null : childEntries[summaryIndex].value;
    final body = [
      for (var i = 0; i < childEntries.length; i++)
        if (i != summaryIndex) childEntries[i].value,
    ];
    final style = context.styledElement!.style;

    return WidgetSpan(
      child: ExpansionTile(
        key: AnchorKey.of(context.parser.key, context.styledElement!),
        initiallyExpanded: context.attributes.containsKey('open'),
        expandedAlignment: Alignment.centerLeft,
        title: summary == null
            ? Text(fallbackSummary)
            : CssBoxWidget.withInlineSpanChildren(
                children: [summary],
                style: style,
              ),
        children: [
          CssBoxWidget.withInlineSpanChildren(children: body, style: style),
        ],
      ),
    );
  }
}
