import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';
import '../models/database_article.dart';
import '../providers/news_provider.dart';
import '../widgets/animated_news_card.dart';
import '../widgets/loading_widget.dart';
import '../utils/app_theme.dart' as app_theme;

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(newsControllerProvider.notifier).loadNews();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(newsControllerProvider.notifier).loadMoreNews();
    }
  }

  void _onSearchChanged(String query) {
    if (query.trim().isEmpty) {
      setState(() {
        _isSearching = false;
      });
      ref.read(newsControllerProvider.notifier).loadNews();
    } else {
      setState(() {
        _isSearching = true;
      });
    }
  }

  void _onSearchSubmitted(String query) {
    if (query.trim().isNotEmpty) {
      ref.read(newsControllerProvider.notifier).searchNews(query.trim());
      FocusScope.of(context).unfocus();
    }
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _isSearching = false;
    });
    ref.read(newsControllerProvider.notifier).loadNews();
  }

  Future<void> _refresh() async {
    await ref.read(newsControllerProvider.notifier).refreshNews();
  }

  @override
  Widget build(BuildContext context) {
    final newsState = ref.watch(newsControllerProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.colorScheme.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          color: theme.colorScheme.primary,
          child: CustomScrollView(
            controller: _scrollController,
            slivers: [
              // App Bar
              SliverAppBar(
                floating: true,
                snap: true,
                elevation: 0,
                backgroundColor: theme.colorScheme.background,
                title: !_isSearching ? Text(
                  'AI News Hub',
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                ) : null,
                titleSpacing: 16,
                actions: [
                  if (!_isSearching)
                    IconButton(
                      onPressed: () {
                        setState(() {
                          _isSearching = true;
                        });
                      },
                      icon: Icon(
                        Icons.search,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  if (!_isSearching)
                    PopupMenuButton<String>(
                      onSelected: (value) {
                        switch (value) {
                          case 'bookmarks':
                            ref.read(newsControllerProvider.notifier).getBookmarkedNews();
                            break;
                          case 'all':
                            ref.read(newsControllerProvider.notifier).loadNews();
                            break;
                        }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'all',
                          child: Row(
                            children: [
                              Icon(Icons.article_outlined),
                              SizedBox(width: 8),
                              Text('全部新闻'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'bookmarks',
                          child: Row(
                            children: [
                              Icon(Icons.bookmark_outlined),
                              SizedBox(width: 8),
                              Text('收藏新闻'),
                            ],
                          ),
                        ),
                      ],
                    ),
                ],
              ),

              // 搜索栏
              if (_isSearching)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: TextField(
                      controller: _searchController,
                      autofocus: true,
                      onChanged: _onSearchChanged,
                      onSubmitted: _onSearchSubmitted,
                      decoration: InputDecoration(
                        hintText: '搜索新闻...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                onPressed: _clearSearch,
                                icon: const Icon(Icons.clear),
                              )
                            : null,
                        filled: true,
                        fillColor: theme.colorScheme.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                ),

              // 内容区域
              if (newsState.isLoading && newsState.articles.isEmpty)
                const SliverFillRemaining(
                  child: LoadingWidget(message: '正在加载新闻...'),
                )
              else if (newsState.error != null && newsState.articles.isEmpty)
                SliverFillRemaining(
                  child: CustomErrorWidget(
                    message: newsState.error!,
                    onRetry: () => ref.read(newsControllerProvider.notifier).loadNews(),
                  ),
                )
              else if (newsState.articles.isEmpty && !newsState.isLoading)
                const SliverFillRemaining(
                  child: EmptyWidget(
                    message: '暂无新闻内容\n请检查网络连接或稍后重试',
                    icon: Icons.inbox_outlined,
                  ),
                )
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      if (index == newsState.articles.length) {
                        // 加载更多指示器
                        if (newsState.hasMore) {
                          return const Padding(
                            padding: EdgeInsets.all(16),
                            child: Center(
                              child: CircularProgressIndicator(),
                            ),
                          );
                        } else {
                          return Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              '已加载全部新闻',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.inter(
                                color: theme.colorScheme.onSurface.withOpacity(0.5),
                              ),
                            ),
                          );
                        }
                      }

                      final article = newsState.articles[index];
                      return AnimatedNewsCard(
                        article: article,
                        index: index,
                        onTap: () {
                          // 点击卡片时可以执行其他操作
                        },
                      );
                    },
                    childCount: newsState.articles.length + 1, // +1 for loading indicator
                  ),
                ),

              // 底部间距
              const SliverToBoxAdapter(
                child: SizedBox(height: 80),
              ),
            ],
          ),
        ),
      ),
    );
  }
}