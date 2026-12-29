import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/failure_view.dart';
import '../../../../injection_container.dart';
import '../cubit/products_cubit.dart';
import '../cubit/products_state.dart';
import '../widgets/product_tile.dart';

class ProductsScreen extends StatelessWidget {
  const ProductsScreen({super.key});
  static const routeName = '/products';

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt<ProductsCubit>()..load(), // the only first load
    child: const ProductsView(),
  );
}

/// Below the BlocProvider, so `context.read` can find the cubit.
class ProductsView extends StatefulWidget {
  const ProductsView({super.key});

  @override
  State<ProductsView> createState() => _ProductsViewState();
}

class _ProductsViewState extends State<ProductsView> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scroll.position.extentAfter < 300) {
      context.read<ProductsCubit>().loadMore();
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(context.tr('products.title')),
      actions: [
        // Web, desktop and keyboard users have no pull to refresh.
        BlocSelector<ProductsCubit, ProductsState, bool>(
          selector: (state) => state.status == ProductsStatus.loading,
          builder: (context, isLoading) => IconButton(
            onPressed: isLoading ? null : context.read<ProductsCubit>().load,
            icon: const Icon(Icons.refresh),
            tooltip: context.tr('common.refresh'),
          ),
        ),
      ],
    ),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.all(16),
          child: TextField(
            onChanged: context.read<ProductsCubit>().search,
            decoration: InputDecoration(labelText: context.tr('common.search')),
          ),
        ),
        Expanded(
          child: BlocBuilder<ProductsCubit, ProductsState>(builder: _content),
        ),
      ],
    ),
  );

  Widget _content(BuildContext context, ProductsState state) {
    final load = context.read<ProductsCubit>().load;
    final failure = state.failure;
    // An empty page with a cursor still has data after it.
    if (state.items.isEmpty && !state.hasMore) {
      if (failure != null) {
        return Center(
          child: SingleChildScrollView(
            child: FailureView(failure: failure, onRetry: load),
          ),
        );
      }
      return Center(
        child: state.status == ProductsStatus.loading
            ? const CircularProgressIndicator()
            : Text(context.tr('products.empty')),
      );
    }
    return Column(
      children: [
        if (failure != null) FailureView(failure: failure, onRetry: load),
        Expanded(
          child: RefreshIndicator(
            onRefresh: load,
            child: ListView.builder(
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: state.items.length + 1,
              itemBuilder: (context, index) {
                if (index == state.items.length) return _footer(context, state);
                final product = state.items[index];
                return ProductTile(key: ValueKey(product.id), product: product);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _footer(BuildContext context, ProductsState state) {
    final cubit = context.read<ProductsCubit>();
    if (state.isLoadingMore) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.loadMoreFailure case final failure?) {
      return FailureView(
        failure: failure,
        onRetry: () => cubit.loadMore(retry: true),
      );
    }
    if (!state.hasMore) return const SizedBox.shrink();
    // If the items do not fill the screen there is no scroll, so the button is the way to the next page.
    return TextButton(
      onPressed: cubit.loadMore,
      child: Text(context.tr('common.load_more')),
    );
  }
}
