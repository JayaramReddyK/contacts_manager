
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';


import '../../domain/repositories/contact_repository.dart';
import 'contact_providers.dart';
import 'contacts_state.dart';

final contactsControllerProvider =
NotifierProvider<ContactsController, ContactsState>(
  ContactsController.new,
);

class ContactsController extends Notifier<ContactsState> {
  static const int pageSize = 10;

  Timer? _debounce;
  int _searchRequestId = 0;
  bool _initialized = false;
  bool _disposed = false;

  late ContactRepository _repository;

  @override
  ContactsState build() {
    _repository = ref.read(contactRepositoryProvider);

    ref.onDispose(() {
      _disposed = true;
      _debounce?.cancel();
    });

    return const ContactsState();
  }

  // Initial loading
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    if (_repository.hasAllRemoteContactsCached()) {
      if (_disposed) return;

      state = state.copyWith(
        hasMore: false,
        currentPage: 20,
      );
      return;
    }

    await loadPage(0);
  }

  // Load a page of contacts
  Future<void> loadPage(int page) async {
    if (_disposed || state.isLoadingMore || !state.hasMore) {
      return;
    }

    state = state.copyWith(
      isLoadingMore: true,
      clearPaginationError: true,
    );

    try {
      final hasMore = await _repository.refreshContacts(
        limit: pageSize,
        skip: page * pageSize,
      );

      if (_disposed) return;

      final allContactsCached =
      _repository.hasAllRemoteContactsCached();

      if (!hasMore && !allContactsCached) {
        state = state.copyWith(
          currentPage: page,
          hasMore: true,
          paginationError:
          'Unable to load contacts. Check your internet connection.',
        );
      } else {
        state = state.copyWith(
          currentPage: page,
          hasMore: hasMore,
        );
      }
    } catch (e) {
      if (_disposed) return;

      state = state.copyWith(
        paginationError:
        'Unable to load contacts. Check your internet connection.',
      );
    } finally {
      if (!_disposed) {
        state = state.copyWith(isLoadingMore: false);
      }
    }
  }

  // Load next page
  Future<void> loadNextPage() async {
    if (state.isLoadingMore || !state.hasMore) return;

    await loadPage(state.currentPage + 1);
  }

  // Pull to refresh
  Future<void> refresh() async {
    if (_disposed) return;

    state = state.copyWith(
      currentPage: 0,
      hasMore: true,
      clearPaginationError: true,
    );

    await loadPage(0);
  }

  // Search with debounce
  void onSearchChanged(String query) {
    _debounce?.cancel();

    final normalizedQuery = query.trim();

    if (normalizedQuery.isEmpty) {
      _searchRequestId++;

      state = state.copyWith(
        searchQuery: '',
        isSearching: false,
        isSearchLoading: false,
        clearSearchResults: true,
      );

      return;
    }

    state = state.copyWith(
      searchQuery: normalizedQuery,
      isSearching: true,
      isSearchLoading: true,
      clearSearchResults: true,
    );

    _debounce = Timer(
      const Duration(milliseconds: 500),
          () => _performSearch(normalizedQuery),
    );
  }

  // Perform search
  Future<void> _performSearch(String query) async {
    final requestId = ++_searchRequestId;

    try {
      final results = await _repository.searchContacts(query);

      if (_disposed || requestId != _searchRequestId) return;

      state = state.copyWith(
        searchResults: results,
        isSearchLoading: false,
      );
    } catch (e) {
      if (_disposed || requestId != _searchRequestId) return;

      state = state.copyWith(
        searchResults: [],
        isSearchLoading: false,
      );
    }
  }

  // Delete contact
  Future<void> deleteContact(String localId) async {
    await _repository.deleteContact(localId);
  }
}
