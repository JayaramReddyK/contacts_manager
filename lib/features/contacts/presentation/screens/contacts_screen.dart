
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/contact.dart';
import '../providers/contact_providers.dart';
import '../providers/contacts_controller.dart';
import '../providers/contacts_state.dart';

import '../widget/contact_card.dart';
import 'add_contact_screen.dart';

class ContactsScreen extends ConsumerStatefulWidget {
  const ContactsScreen({super.key});

  @override
  ConsumerState<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends ConsumerState<ContactsScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController =
  TextEditingController();

  @override
  void initState() {
    super.initState();

    _scrollController.addListener(_onScroll);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(contactsControllerProvider.notifier).initialize();
    });
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;

    final controllerState = ref.read(contactsControllerProvider);

    if (controllerState.isSearching ||
        controllerState.isLoadingMore ||
        !controllerState.hasMore) {
      return;
    }

    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(contactsControllerProvider.notifier).loadNextPage();
    }
  }

  Future<void> _openAddContact() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const AddContactScreen(),
      ),
    );
  }

  Future<void> _openContact(Contact contact) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddContactScreen(contact: contact),
      ),
    );
  }

  Future<void> _deleteContact(Contact contact) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete contact?'),
          content: Text(
            'Are you sure you want to delete ${contact.fullName}?',
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, true),
              child: const Text(
                'Delete',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );

    if (shouldDelete != true || !mounted) return;

    try {
      await ref
          .read(contactsControllerProvider.notifier)
          .deleteContact(contact.localId);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Contact deleted successfully'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to delete contact'),
        ),
      );
    }
  }

  Future<void> _refresh() async {
    await ref.read(contactsControllerProvider.notifier).refresh();
  }

  Widget _buildSearchBar(ColorScheme colors) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: TextField(
        controller: _searchController,
        onChanged: (value) {
          ref
              .read(contactsControllerProvider.notifier)
              .onSearchChanged(value);
        },
        decoration: InputDecoration(
          hintText: 'Search contacts...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
            icon: const Icon(Icons.close),
            onPressed: () {
              _searchController.clear();
              ref
                  .read(contactsControllerProvider.notifier)
                  .onSearchChanged('');
            },
          )
              : null,
          filled: true,
          fillColor: colors.surface,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 14,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState({
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    final colors = Theme.of(context).colorScheme;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(
          height: MediaQuery.of(context).size.height * 0.35,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 65,
                  color: colors.primary.withValues(alpha: 0.45),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildContactList(
      List<Contact> contacts,
      ContactsState screenState,
      ) {
    final isSearching = screenState.isSearching;

    if (isSearching && screenState.isSearchLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (contacts.isEmpty) {
      return _buildEmptyState(
        title: isSearching
            ? 'No contacts found'
            : 'No contacts yet',
        subtitle: isSearching
            ? 'Try searching with another name or email.'
            : 'Add your first contact to get started.',
        icon: isSearching
            ? Icons.search_off
            : Icons.people_outline,
      );
    }

    return ListView.builder(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(
        top: 8,
        bottom: 100,
      ),
      itemCount: contacts.length +
          ((!isSearching && screenState.isLoadingMore) ? 1 : 0) +
          ((!isSearching && screenState.paginationError != null) ? 1 : 0),
      itemBuilder: (context, index) {
        if (index < contacts.length) {
          final contact = contacts[index];

          return ContactCard(
            contact: contact,
            onTap: () => _openContact(contact),
            onDelete: () => _deleteContact(contact),
          );
        }

        if (screenState.isLoadingMore) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (screenState.paginationError != null) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Text(
                  screenState.paginationError!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
                TextButton.icon(
                  onPressed: () {
                    ref
                        .read(contactsControllerProvider.notifier)
                        .loadNextPage();
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        return const SizedBox.shrink();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Keep the connectivity listener active for automatic sync.
    ref.watch(connectivitySyncServiceProvider);

    final contactsAsync = ref.watch(contactsStreamProvider);
    final screenState = ref.watch(contactsControllerProvider);
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,

      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Contacts',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(
              'Manage your connections',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
      ),

      body: Column(
        children: [
          _buildSearchBar(colors),

          Expanded(
            child: contactsAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(),
              ),
              error: (error, stackTrace) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 48,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 12),
                    const Text('Unable to load contacts'),
                    TextButton(
                      onPressed: _refresh,
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              ),
              data: (contacts) {
                final displayedContacts = screenState.isSearching
                    ? (screenState.searchResults ?? <Contact>[])
                    : contacts;

                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: _buildContactList(
                    displayedContacts,
                    screenState,
                  ),
                );
              },
            ),
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddContact,
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add contact'),
      ),
    );
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }
}
