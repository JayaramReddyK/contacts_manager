
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:async';
import '../providers/contact_providers.dart';
import '../../domain/entities/contact.dart';
import 'add_contact_screen.dart';

class ContactsScreen extends ConsumerStatefulWidget {
  const ContactsScreen({super.key});

  @override
  ConsumerState<ContactsScreen> createState() =>
      _ContactsScreenState();
}

class _ContactsScreenState
    extends ConsumerState<ContactsScreen> {
  final ScrollController _scrollController =
  ScrollController();

  int _currentPage = 0;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _paginationError;

  static const int pageSize = 10;

  final TextEditingController _searchController =
  TextEditingController();

  Timer? _debounce;

  List<Contact>? _searchResults;

  bool _isSearching = false;
  bool _isSearchLoading = false;

  int _searchRequestId = 0;

  @override
  void initState() {
    super.initState();

    _scrollController.addListener(_onScroll);

    Future.microtask(() async {
      final repository = ref.read(contactRepositoryProvider);

      if (repository.hasAllRemoteContactsCached()) {
        if (!mounted) return;

        setState(() {
          _hasMore = false;
          _currentPage = 20;
        });

        debugPrint('All remote contacts are already cached.');
      } else {
        await _loadPage(0);
      }
    });
  }

  void _onScroll() {
    if (_isSearching) return;
    if (!_scrollController.hasClients) return;

    final position = _scrollController.position;

    debugPrint(
      'SCROLL: pixels=${position.pixels}, '
          'max=${position.maxScrollExtent}, '
          'loading=$_isLoadingMore, '
          'hasMore=$_hasMore',
    );

    if (position.pixels >= position.maxScrollExtent - 200 &&
        !_isLoadingMore &&
        _hasMore) {
      debugPrint('TRIGGERING NEXT PAGE');
      _loadNextPage();
    }
  }

  Future<void> _loadPage(int page) async {
    if (_isLoadingMore || !_hasMore) return;

    setState(() {
      _isLoadingMore = true;
      _paginationError = null;
    });

    try {
      final repository =
      ref.read(contactRepositoryProvider);

      final hasMore = await repository.refreshContacts(
        limit: pageSize,
        skip: page * pageSize,
      );

      if (!mounted) return;

      setState(() {
        _currentPage = page;
        _hasMore = hasMore;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _paginationError = 'Unable to load contacts. Check your internet connection.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingMore = false;
        });

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !_scrollController.hasClients) return;

          final position = _scrollController.position;

          if (position.pixels >= position.maxScrollExtent - 200 &&
              !_isLoadingMore &&
              _hasMore) {
            _loadNextPage();
          }
        });
      }
    }
  }

  Future<void> _loadNextPage() async {
    if (_isLoadingMore || !_hasMore) return;

    await _loadPage(_currentPage + 1);
  }

  Future<void> _refresh() async {
    setState(() {
      _currentPage = 0;
      _hasMore = true;
      _paginationError = null;
    });

    await _loadPage(0);
  }

  Future<void> _deleteContact(Contact contact) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Contact'),
          content: Text(
            'Are you sure you want to delete ${contact.fullName}?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (shouldDelete != true) return;

    try {
      final repository = ref.read(contactRepositoryProvider);

      await repository.deleteContact(contact.localId);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Contact deleted successfully.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to delete contact: $e'),
        ),
      );
    }
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();

    final normalizedQuery = query.trim();

    if (normalizedQuery.isEmpty) {
      _searchRequestId++;

      setState(() {
        _isSearching = false;
        _isSearchLoading = false;
        _searchResults = null;
      });

      return;
    }

    setState(() {
      _isSearching = true;
      _isSearchLoading = true;
      _searchResults = null;
    });

    _debounce = Timer(
      const Duration(milliseconds: 500),
          () {
        _performSearch(normalizedQuery);
      },
    );
  }

  Future<void> _performSearch(String query) async {
    final requestId = ++_searchRequestId;

    try {
      final repository = ref.read(contactRepositoryProvider);

      final results = await repository.searchContacts(query);

      if (!mounted || requestId != _searchRequestId) {
        return;
      }

      setState(() {
        _searchResults = results;
        _isSearchLoading = false;
      });
    } catch (e) {
      if (!mounted || requestId != _searchRequestId) {
        return;
      }

      setState(() {
        _searchResults = [];
        _isSearchLoading = false;
      });
    }
  }
  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();

    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(connectivitySyncServiceProvider);
    final contactsAsync =
    ref.watch(contactsStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _searchController,
          onChanged: _onSearchChanged,
          decoration: const InputDecoration(
            hintText: 'Search contacts...',
            border: InputBorder.none,
            prefixIcon: Icon(Icons.search),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Add Contact',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const AddContactScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: contactsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(),
        ),
        error: (error, stackTrace) => Center(
          child: Text('Error: $error'),
        ),
        data: (contacts) {
          final displayedContacts =
          _isSearching ? (_searchResults ?? <Contact>[]) : contacts;
          if (_isSearchLoading) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }
          if (displayedContacts.isEmpty && _isLoadingMore && !_isSearching) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (displayedContacts.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics:
                const AlwaysScrollableScrollPhysics(),
                children:  [
                  SizedBox(height: 200),
                  Center(
                    child: Text(
                      _isSearching
                          ? 'No matching contacts found'
                          : 'No contacts found',
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.builder(
              controller: _scrollController,
              physics:
              const AlwaysScrollableScrollPhysics(),
              itemCount: displayedContacts.length +
                  (!_isSearching &&
                      (_isLoadingMore || _paginationError != null)
                      ? 1
                      : 0),
              itemBuilder: (context, index) {
                if (index == displayedContacts.length) {
                  if (_paginationError != null) {
                    return TextButton(
                      onPressed: _loadNextPage,
                      child: const Text(
                        'Loading failed. Tap to retry.',
                      ),
                    );
                  }

                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                return ContactTile(
                  contact: displayedContacts[index],
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => AddContactScreen(
                          contact: displayedContacts[index],
                        ),
                      ),
                    );
                  },
                  onDelete: () {
                    _deleteContact(displayedContacts[index]);
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class ContactTile extends StatelessWidget {
  final Contact contact;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  const ContactTile({
    super.key,
    required this.contact,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      trailing: IconButton(
        icon: const Icon(
          Icons.delete_outline,
          color: Colors.red,
        ),
        tooltip: 'Delete contact',
        onPressed: onDelete,
      ),
      leading: CircleAvatar(
        radius: 25,

        child: ClipOval(
          child: contact.image != null &&
              contact.image!.isNotEmpty
              ? CachedNetworkImage(
            imageUrl: contact.image!,
            width: 50,
            height: 50,
            fit: BoxFit.cover,
            placeholder: (context, url) =>
            const Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                ),
              ),
            ),
            errorWidget: (context, url, error) =>
                _fallbackAvatar(),
          )
              : _fallbackAvatar(),
        ),
      ),
      title: Text(
        contact.fullName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            contact.email,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(contact.phone),
        ],
      ),
      isThreeLine: true,
    );
  }

  Widget _fallbackAvatar() {
    return Container(
      width: 50,
      height: 50,
      alignment: Alignment.center,
      color: Colors.blue.shade100,
      child: Text(
        contact.firstName.isNotEmpty
            ? contact.firstName[0].toUpperCase()
            : '?',
        style: const TextStyle(
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
