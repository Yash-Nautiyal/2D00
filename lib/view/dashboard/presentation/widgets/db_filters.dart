import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

class DbFilters extends StatelessWidget {
  final ThemeData theme;
  const DbFilters({super.key, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        IconButton(
          onPressed: () {},
          icon: SvgPicture.asset(
            'assets/icons/ic-eva_search-fill.svg',
            color: theme.disabledColor,
          ),
        ),
        IconButton(
          onPressed: () {},
          icon: SvgPicture.asset(
            'assets/icons/ic-calender.svg',
            color: theme.disabledColor,
          ),
        ),
        IconButton(
          onPressed: () {},
          icon: SvgPicture.asset(
            'assets/icons/common/solid/ic-solar-tag.svg',
            color: theme.disabledColor,
          ),
        ),
      ],
    );
  }
}
