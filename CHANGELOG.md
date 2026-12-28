# CHANGELOG

## 0.0.1

- initial release

## 0.0.1+1

- fix pub score
- add example and GIF to README

## 0.1.0

- fix error when data is plane String
- perf(example): add tabs to show different previews

## 0.2.0

- Thanks to [@AndreiLosev](https://github.com/AndreiLosev) for fixing the scalar cast in nested lists ([#2](https://github.com/yeikel16/interactive_json_preview/pull/2)). Nested arrays now retain their brackets, objects and independent expansion state.
- Thanks to [@KaiserYSA](https://github.com/KaiserYSA) for configurable control character highlighting ([#3](https://github.com/yeikel16/interactive_json_preview/pull/3)). Enable it with `highlightSpecialCharacters` to display hexadecimal or decimal markers.
- Copy complete markers as their original characters using Flutter keyboard shortcuts or the Flutter selection menu. Preserve literal marker text and partial selections.
- Update development and example dependencies and add widget tests for rendering, selection and the example tabs.
