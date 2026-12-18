
import '../../domain/entities/contact.dart';

class ContactsState {
  final int currentPage;
  final bool isLoadingMore;
  final bool hasMore;
  final String? paginationError;

  final String searchQuery;
  final List<Contact>? searchResults;
  final bool isSearching;
  final bool isSearchLoading;

  const ContactsState({
    this.currentPage = 0,
    this.isLoadingMore = false,
    this.hasMore = true,
    this.paginationError,
    this.searchQuery = '',
    this.searchResults,
    this.isSearching = false,
    this.isSearchLoading = false,
  });

  ContactsState copyWith({
    int? currentPage,
    bool? isLoadingMore,
    bool? hasMore,
    String? paginationError,
    bool clearPaginationError = false,
    String? searchQuery,
    List<Contact>? searchResults,
    bool clearSearchResults = false,
    bool? isSearching,
    bool? isSearchLoading,
  }) {
    return ContactsState(
      currentPage: currentPage ?? this.currentPage,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      paginationError: clearPaginationError
          ? null
          : paginationError ?? this.paginationError,
      searchQuery: searchQuery ?? this.searchQuery,
      searchResults: clearSearchResults
          ? null
          : searchResults ?? this.searchResults,
      isSearching: isSearching ?? this.isSearching,
      isSearchLoading: isSearchLoading ?? this.isSearchLoading,
    );
  }
}
