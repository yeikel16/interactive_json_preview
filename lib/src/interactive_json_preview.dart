import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// {@template special_character_format}
/// Defines how non-printable/control characters are represented when
/// [InteractiveJsonPreview.highlightSpecialCharacters] is enabled.
/// {@endtemplate}
enum SpecialCharacterFormat {
  /// Renders the character code in hexadecimal, e.g. `<0x09>`.
  hexadecimal,

  /// Renders the character code in decimal, e.g. `<009>`.
  decimal,
}

/// {@template interactive_json_preview}
/// A pretty interactive JSON viewer
/// {@endtemplate}
class InteractiveJsonPreview extends StatefulWidget {
  /// {@macro interactive_json_preview}
  const InteractiveJsonPreview({
    required this.data,
    super.key,
    this.backgroundColor = Colors.transparent,
    this.stringColor = Colors.green,
    this.nullColor = Colors.grey,
    this.intColor = Colors.deepOrangeAccent,
    this.boolColor = Colors.pink,
    this.doubleColor = Colors.deepOrange,
    this.curlyBracketColor,
    this.squareBracketColor,
    this.textStyle = const TextStyle(),
    this.indentLength = 36,
    this.keyColor,
    this.commaColor,
    this.colonColor = Colors.deepPurple,
    this.highlightSpecialCharacters = false,
    this.specialCharacterColor = Colors.red,
    this.specialCharacterFormat = SpecialCharacterFormat.hexadecimal,
  });

  /// JSON String
  final dynamic data;

  /// Background color of the Widget
  final Color backgroundColor;

  /// Color of value of type [String]
  final Color stringColor;

  /// Color of value of type null
  final Color nullColor;

  /// Color of value of type [int]
  final Color intColor;

  /// Color of value of type [bool]
  final Color boolColor;

  /// Color of value of type [double]
  final Color doubleColor;

  /// Color of Curly brackets
  final Color? curlyBracketColor;

  /// Color of Square brackets
  final Color? squareBracketColor;

  /// Textstyle of parsed json data
  final TextStyle textStyle;

  /// Indent length in spaces, default to 4
  final int indentLength;

  /// Color of JSON Color Key
  final Color? keyColor;

  /// Color of comma
  final Color? commaColor;

  /// Color of colon
  final Color colonColor;

  /// Whether non-printable/control characters (e.g. tabs, line breaks)
  /// inside [String] values should be replaced by a visible placeholder
  /// and highlighted with [specialCharacterColor].
  ///
  /// When `false`, [String] values are rendered as-is, exactly like in
  /// the original implementation.
  final bool highlightSpecialCharacters;

  /// Color used to highlight non-printable/control characters
  /// (e.g. tabs, line breaks) inside [String] values, when
  /// [highlightSpecialCharacters] is `true`.
  final Color specialCharacterColor;

  /// The numeral system used to represent non-printable/control
  /// characters when [highlightSpecialCharacters] is `true`.
  final SpecialCharacterFormat specialCharacterFormat;

  @override
  InteractiveJsonPreviewState createState() => InteractiveJsonPreviewState();
}

/// Tracks expanded containers in the preview.
class InteractiveJsonPreviewState extends State<InteractiveJsonPreview> {
  final Map<String, bool> _expandedState = {};

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final rows = _buildChildren(widget.data);

    return Padding(
      padding: const EdgeInsets.all(8),
      child: ListView.builder(
        itemCount: rows.length,
        itemBuilder: (context, index) {
          return Row(
            children: [
              Container(
                alignment: Alignment.centerRight,
                margin: const EdgeInsets.only(right: 8),
                child: Text(
                  '${index + 1}: ',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.grey,
                  ),
                ),
              ),
              Expanded(
                child: rows[index],
              ),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _buildJsonMapView(
    Map<String, dynamic> jsonData,
    String parentKey,
    int depth,
  ) {
    final jsonView = <Widget>[];

    if (depth == 0) {
      jsonView.add(
        SelectableText(
          '{',
          style: bodySmall?.copyWith(
            color: widget.curlyBracketColor,
          ),
        ),
      );
    }

    for (final entry in jsonData.entries) {
      final (String key, dynamic value) = (entry.key, entry.value);

      final nodeKey = '$parentKey.m${key.length}:$key';
      final isExpanded = _expandedState[nodeKey] ?? true;

      final isMap = value is Map;
      final isList = value is List;

      final valueLength = _getLengthOfValue(value);

      final leftPadding = depth * widget.indentLength.toDouble();
      jsonView.add(
        Padding(
          padding: EdgeInsets.only(left: max(leftPadding, 6)),
          child: GestureDetector(
            onTap: () {
              if (!isMap && !isList) return;
              setState(() {
                _expandedState[nodeKey] = !isExpanded;
              });
            },
            child: Row(
              children: [
                if (isMap || isList)
                  Icon(
                    isExpanded ? Icons.expand_less_rounded : Icons.expand_more,
                    size: 16,
                    color: Colors.grey,
                  ),
                Expanded(
                  child: _selectable(
                    value,
                    TextSpan(
                      text: '"$key": ',
                      style: bodySmall?.copyWith(
                        color: widget.keyColor,
                      ),
                      children: [
                        if (isExpanded && isMap)
                          TextSpan(
                            text: ' {',
                            style: bodySmall?.copyWith(
                              color: widget.curlyBracketColor,
                            ),
                          ),
                        if (isExpanded && isList)
                          TextSpan(
                            text: ' [',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: widget.squareBracketColor),
                          ),
                        if (!isExpanded && (isMap || isList)) ...[
                          TextSpan(
                            text: isMap ? '{...}' : '[...]',
                            style: bodySmall?.copyWith(
                              color: isMap
                                  ? widget.curlyBracketColor
                                  : widget.squareBracketColor,
                            ),
                          ),
                          TextSpan(
                            text: ' // $valueLength items',
                            style: TextStyle(
                              color: Colors.grey[400],
                              fontSize: 12,
                            ),
                          ),
                        ],
                        if (!isList && !isMap)
                          TextSpan(
                            children: [
                              ..._buildValueSpans(value),
                              TextSpan(
                                text: ',',
                                style: bodySmall?.copyWith(
                                  color: widget.commaColor,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      if (isExpanded) {
        if (isMap) {
          jsonView
            ..addAll(
              _buildJsonMapView(
                value.map((k, v) => MapEntry(k.toString(), v)),
                nodeKey,
                depth + 1,
              ),
            )
            ..add(
              Padding(
                padding: EdgeInsets.only(
                  left: depth * widget.indentLength.toDouble(),
                ),
                child: SelectableText(
                  ' },',
                  style: bodySmall?.copyWith(
                    color: widget.curlyBracketColor,
                  ),
                ),
              ),
            );
        } else if (isList) {
          jsonView
            ..addAll(
              _buildJsonObjectListView(
                value,
                nodeKey,
                depth + 1,
              ),
            )
            ..add(
              Padding(
                padding: EdgeInsets.only(
                  left: depth * widget.indentLength.toDouble(),
                ),
                child: SelectableText(
                  ' ],',
                  style: bodySmall?.copyWith(
                    color: widget.curlyBracketColor,
                  ),
                ),
              ),
            );
        }
      }
    }

    if (depth == 0) {
      jsonView.add(
        SelectableText(
          '}',
          style: bodySmall?.copyWith(
            color: widget.curlyBracketColor,
          ),
        ),
      );
    }

    return jsonView;
  }

  List<Widget> _buildJsonObjectListView(
    List<dynamic> jsonData,
    String parentKey,
    int depth,
  ) {
    final jsonObjectView = <Widget>[];

    if (depth == 0) {
      jsonObjectView.add(
        SelectableText(
          '[',
          style: bodySmall?.copyWith(
            color: widget.squareBracketColor,
          ),
        ),
      );
    }

    for (final (index, value) in jsonData.indexed) {
      final stateKey = '$parentKey.l$index';

      final isExpanded = _expandedState[stateKey] ?? true;

      final isMap = value is Map;
      final isList = value is List;

      final valueLength = _getLengthOfValue(value);

      jsonObjectView.add(
        Padding(
          padding:
              EdgeInsets.only(left: depth * widget.indentLength.toDouble()),
          child: GestureDetector(
            onTap: () {
              if (!isMap && !isList) return;
              setState(() {
                _expandedState[stateKey] = !isExpanded;
              });
            },
            child: Row(
              children: [
                if (isMap || isList)
                  Icon(
                    isExpanded ? Icons.expand_less : Icons.expand_more,
                    size: 16,
                    color: Colors.grey,
                  ),
                if (!isExpanded && (isMap || isList))
                  Text.rich(
                    TextSpan(
                      text: isMap ? '{...}' : '[...]',
                      style: bodySmall?.copyWith(
                        color: isMap
                            ? widget.curlyBracketColor
                            : widget.squareBracketColor,
                      ),
                      children: [
                        TextSpan(
                          text: ' // $valueLength items',
                          style:
                              TextStyle(color: Colors.grey[400], fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                if (!isList && !isMap)
                  Expanded(
                    child: _selectable(
                      value,
                      TextSpan(
                        children: [
                          ..._buildValueSpans(value),
                          TextSpan(
                            text: ',',
                            style: bodySmall?.copyWith(
                              color: widget.commaColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (isExpanded)
                  SelectableText(
                    isMap ? ' {' : ' [',
                    style: bodySmall?.copyWith(
                      color: isMap
                          ? widget.curlyBracketColor
                          : widget.squareBracketColor,
                    ),
                  ),
              ],
            ),
          ),
        ),
      );

      if (isExpanded) {
        if (isMap) {
          jsonObjectView
            ..addAll(
              _buildJsonMapView(
                value.map((k, v) => MapEntry(k.toString(), v)),
                stateKey,
                depth + 1,
              ),
            )
            ..add(
              Padding(
                padding: EdgeInsets.only(
                  left: depth * widget.indentLength.toDouble(),
                ),
                child: SelectableText(
                  ' },',
                  style: bodySmall?.copyWith(
                    color: widget.curlyBracketColor,
                  ),
                ),
              ),
            );
        } else if (isList) {
          jsonObjectView
            ..addAll(_buildJsonObjectListView(value, stateKey, depth + 1))
            ..add(
              Padding(
                padding: EdgeInsets.only(
                  left: depth * widget.indentLength.toDouble(),
                ),
                child: SelectableText(
                  ' ],',
                  style: bodySmall?.copyWith(
                    color: widget.squareBracketColor,
                  ),
                ),
              ),
            );
        }
      }
    }

    if (depth == 0) {
      jsonObjectView.add(
        SelectableText(
          ']',
          style: bodySmall?.copyWith(
            color: widget.squareBracketColor,
          ),
        ),
      );
    }
    return jsonObjectView;
  }

  int _getLengthOfValue(dynamic value) {
    final valueLength = switch (value) {
      final Map<String, dynamic> map => map.length,
      final List<dynamic> list => list.length,
      _ => 0,
    };
    return valueLength;
  }

  String _formatValue(dynamic value) {
    if (value is String) {
      return '"$value"';
    }
    if (value == null) {
      return 'null';
    }
    if (value is bool) {
      return value ? 'true' : 'false';
    }
    return value.toString();
  }

  /// Current text theme
  TextTheme get textTheme => Theme.of(context).textTheme;

  /// Current small body text theme
  TextStyle? get bodySmall => textTheme.bodySmall?.copyWith(
        overflow: TextOverflow.ellipsis,
      );

  TextStyle? _getValueTextStyle(dynamic value) {
    if (value is String) {
      return bodySmall?.copyWith(color: widget.stringColor);
    }
    if (value == null) {
      return bodySmall?.copyWith(color: widget.nullColor);
    }
    if (value is int) {
      return bodySmall?.copyWith(color: widget.intColor);
    }
    if (value is bool) {
      return bodySmall?.copyWith(color: widget.boolColor);
    }
    if (value is double) {
      return bodySmall?.copyWith(color: widget.doubleColor);
    }
    return widget.textStyle;
  }

  /// Builds the list of [InlineSpan]s used to render [value], highlighting
  /// non-printable/control characters (e.g. tabs, line breaks) inside
  /// [String] values with [InteractiveJsonPreview.specialCharacterColor],
  /// when [InteractiveJsonPreview.highlightSpecialCharacters] is `true`.
  ///
  /// Non-printable characters are replaced by a visible placeholder
  /// (e.g. `<0x09>` or `<009>`, depending on
  /// [InteractiveJsonPreview.specialCharacterFormat]), since they would
  /// otherwise be rendered as blank/invisible whitespace.
  List<InlineSpan> _buildValueSpans(dynamic value, {bool quoted = true}) {
    final baseStyle = _getValueTextStyle(value);

    if (value is! String || !widget.highlightSpecialCharacters) {
      return [TextSpan(text: _formatValue(value), style: baseStyle)];
    }

    final spans = <InlineSpan>[];
    final buffer = StringBuffer();
    if (quoted) buffer.write('"');

    void flushBuffer() {
      if (buffer.isNotEmpty) {
        spans.add(TextSpan(text: buffer.toString(), style: baseStyle));
        buffer.clear();
      }
    }

    for (final rune in value.runes) {
      final isPrintable = rune >= 0x20 && (rune < 0x7F || rune > 0x9F);
      if (isPrintable) {
        buffer.writeCharCode(rune);
      } else {
        flushBuffer();
        spans.add(
          _ControlSpan(
            rune,
            text: _formatSpecialCharacter(rune),
            style: baseStyle?.copyWith(
              color: widget.specialCharacterColor,
              fontWeight: FontWeight.bold,
            ),
          ),
        );
      }
    }
    if (quoted) buffer.write('"');
    flushBuffer();

    return spans;
  }

  /// Formats a non-printable/control character [rune] according to
  /// [InteractiveJsonPreview.specialCharacterFormat].
  String _formatSpecialCharacter(int rune) {
    switch (widget.specialCharacterFormat) {
      case SpecialCharacterFormat.decimal:
        return '<${rune.toString().padLeft(3, '0')}>';
      case SpecialCharacterFormat.hexadecimal:
        return '<0x${rune.toRadixString(16).padLeft(2, '0').toUpperCase()}>';
    }
  }

  Widget _selectable(dynamic value, TextSpan span) {
    if (widget.highlightSpecialCharacters &&
        value is String &&
        value.contains(RegExp(r'[\x00-\x1f\x7f-\x9f]'))) {
      return _HighlightedLine(span);
    }
    return SelectableText.rich(span, maxLines: 1);
  }

  List<Widget> _buildChildren(dynamic data) {
    if (data is String) {
      if ((data.startsWith('[') && data.endsWith(']')) ||
          (data.startsWith('{') && data.endsWith('}'))) {
        final json = jsonDecode(data);
        return _buildChildren(json);
      }

      if (widget.highlightSpecialCharacters) {
        return [
          _selectable(
            data,
            TextSpan(children: _buildValueSpans(data, quoted: false)),
          ),
        ];
      }
      return [
        Text(
          data,
          style: bodySmall?.copyWith(color: widget.stringColor),
        ),
      ];
    } else if (data is List) {
      return _buildJsonObjectListView(data, '', 0);
    } else if (data is Map) {
      return _buildJsonMapView(data as Map<String, dynamic>, '', 0);
    }

    return [];
  }
}

class _ControlSpan extends TextSpan {
  const _ControlSpan(this.code, {required super.text, super.style});
  final int code;
}

class _HighlightedLine extends StatefulWidget {
  const _HighlightedLine(this.span);
  final TextSpan span;

  @override
  State<_HighlightedLine> createState() => _HighlightedLineState();
}

class _HighlightedLineState extends State<_HighlightedLine> {
  TextSelection? _selection;

  // Only complete generated markers represent control characters. Literal
  // lookalikes and fragments of markers keep the selected display text.
  Future<void> _copy(TextSelection? selection) async {
    if (selection == null || !selection.isValid || selection.isCollapsed) {
      return;
    }
    final result = StringBuffer();
    var offset = 0;
    widget.span.visitChildren((span) {
      final text = (span as TextSpan).text ?? '';
      final start = max(0, selection.start - offset);
      final end = min(text.length, selection.end - offset);
      if (start < end) {
        if (span is _ControlSpan && start == 0 && end == text.length) {
          result.writeCharCode(span.code);
        } else {
          result.write(text.substring(start, end));
        }
      }
      offset += text.length;
      return offset < selection.end;
    });
    await Clipboard.setData(ClipboardData(text: result.toString()));
  }

  @override
  Widget build(BuildContext context) {
    return Actions(
      actions: {
        CopySelectionTextIntent: CallbackAction<CopySelectionTextIntent>(
          onInvoke: (_) => _copy(_selection),
        ),
      },
      child: SelectableText.rich(
        widget.span,
        maxLines: 1,
        onSelectionChanged: (selection, cause) => _selection = selection,
        contextMenuBuilder: (context, state) {
          return AdaptiveTextSelectionToolbar.buttonItems(
            anchors: state.contextMenuAnchors,
            buttonItems: [
              for (final item in state.contextMenuButtonItems)
                if (item.type == ContextMenuButtonType.copy)
                  item.copyWith(
                    onPressed: () async {
                      state.hideToolbar();
                      await _copy(state.textEditingValue.selection);
                    },
                  )
                else
                  item,
            ],
          );
        },
      ),
    );
  }
}
