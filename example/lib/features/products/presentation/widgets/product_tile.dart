import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../config/app_helper/app_formats.dart';
import '../../domain/entities/product.dart';

class ProductTile extends StatelessWidget {
  const ProductTile({required this.product, super.key});
  final Product product;

  @override
  Widget build(BuildContext context) => ListTile(
    title: Text(product.name, maxLines: 2, overflow: TextOverflow.ellipsis),
    // Below the name, not beside it, so large text has room.
    subtitle: Text(
      AppFormats.money(
        product.priceMinor,
        currency: 'EGP',
        minorDigits: 2,
        locale: context.locale,
      ),
    ),
  );
}
