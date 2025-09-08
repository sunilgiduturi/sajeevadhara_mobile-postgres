import 'package:flutter/material.dart';

class TeluguText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  const TeluguText(
    this.text, {
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    Key? key,
  }) : super(key: key);

  bool _containsTelugu(String text) {
    return text.runes.any((rune) => rune >= 0x0C00 && rune <= 0x0C7F);
  }

  @override
  Widget build(BuildContext context) {
    final isTelugu = _containsTelugu(text);
    final defaultStyle = Theme.of(context).textTheme.bodyMedium ?? TextStyle();

    return Text(
      text,
      style: isTelugu
          ? (style ?? defaultStyle).copyWith(fontFamily: 'NotoSansTelugu')
          : style ?? defaultStyle,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}